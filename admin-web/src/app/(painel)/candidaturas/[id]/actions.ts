'use server';

import { revalidatePath } from 'next/cache';

import { requireAdmin } from '@/lib/auth';
import { supabaseSession } from '@/lib/supabase-session';

export type DecisionState = { erro?: string; feito?: string };

/**
 * Aprova ou rejeita uma candidatura, através da Edge Function
 * `admin-review-kyc`.
 *
 * O portal não escreve nas tabelas da decisão. A função é o único caminho de
 * escrita: verifica o JWT de quem chama, confirma `is_admin` com a chave de
 * serviço, cria a loja, muda o papel, actualiza a candidatura e deixa registo
 * em `admin_audit_log`. Se o portal escrevesse também, a autorização e a
 * auditoria passariam a viver em dois sítios — e um deles acabaria por
 * divergir.
 *
 * `requireAdmin()` é chamado aqui à mesma: serve para recusar já, sem gastar
 * um pedido de rede, e porque uma Server Action é um ponto de entrada como
 * outro qualquer. A autorização que conta é a da função.
 */
export async function decidir(
  _anterior: DecisionState,
  formData: FormData,
): Promise<DecisionState> {
  await requireAdmin();

  const kycId = String(formData.get('kycId') ?? '');
  const accao = String(formData.get('accao') ?? '');
  const motivo = String(formData.get('motivo') ?? '').trim();

  if (!kycId || (accao !== 'approved' && accao !== 'rejected')) {
    return { erro: 'Pedido inválido.' };
  }
  if (accao === 'rejected' && motivo === '') {
    return { erro: 'Para rejeitar é preciso dizer porquê — o vendedor vê este motivo.' };
  }

  const supabase = await supabaseSession();
  const { data, error } = await supabase.functions.invoke('admin-review-kyc', {
    body: {
      kyc_id: kycId,
      action: accao,
      ...(accao === 'rejected' ? { rejection_reason: motivo } : {}),
    },
  });

  if (error) {
    // A função devolve o motivo no corpo; `invoke` só traz a mensagem do HTTP.
    const corpo = await lerErro(error);
    if (corpo) return { erro: corpo };

    // Sem corpo, o pedido nem chegou a ter resposta: uma ligação cortada, um
    // tempo esgotado, um 504. Dizer "não foi gravada" seria afirmar o que não
    // se sabe — a função pode ter corrido até ao fim e a resposta ter-se
    // perdido. Dito isto, o administrador recarrega e vê o estado verdadeiro,
    // em vez de voltar a decidir às cegas.
    return {
      erro:
        'Não houve resposta do servidor, por isso não sabemos se a decisão ficou ' +
        `gravada. Recarregue a página e confirme o estado antes de repetir. (${error.message})`,
    };
  }
  if (data && typeof data === 'object' && 'error' in data) {
    return { erro: String((data as { error: unknown }).error) };
  }

  revalidatePath('/candidaturas');
  revalidatePath(`/candidaturas/${kycId}`);
  revalidatePath('/');

  // Já não há aviso de auditoria a dar: o registo é escrito na mesma transação
  // que a decisão, por isso ou ficam os dois ou não fica nenhum.
  const revogou =
    data && typeof data === 'object' && (data as { revogou_acesso?: unknown }).revogou_acesso === true;

  return {
    feito:
      accao === 'approved'
        ? 'Candidatura aprovada. A loja foi criada e o vendedor já pode publicar.'
        : revogou
          ? 'Candidatura rejeitada. O acesso de vendedor foi revogado e a loja deixou de estar verificada.'
          : 'Candidatura rejeitada. O vendedor vê o motivo na aplicação.',
  };
}

/** O corpo de erro da função, quando `invoke` o traz dentro da resposta. */
async function lerErro(error: unknown): Promise<string | null> {
  const resposta = (error as { context?: unknown })?.context;
  if (!(resposta instanceof Response)) return null;
  try {
    const corpo = await resposta.json();
    const mensagem = (corpo as { error?: unknown })?.error;
    return typeof mensagem === 'string' ? mensagem : null;
  } catch {
    return null;
  }
}
