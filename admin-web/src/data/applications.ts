import 'server-only';

import type { KycApplication, KycStatus } from '@/lib/types';
import { supabaseAdmin } from '@/lib/supabase-admin';

const KYC_BUCKET = 'kyc-documents';

/** Minutos, não horas: são documentos de identificação. */
const SIGNED_URL_SECONDS = 300;

type KycRow = {
  id: string;
  user_id: string;
  nuit: string;
  bi_number: string;
  bi_photo_front_url: string | null;
  bi_photo_back_url: string | null;
  selfie_url: string | null;
  establishment_photo_url: string | null;
  store_name: string;
  store_category: string;
  status: KycStatus;
  rejection_reason: string | null;
  reviewed_by: string | null;
  reviewed_at: string | null;
  created_at: string;
};

const SELECT = `
  id, user_id, nuit, bi_number,
  bi_photo_front_url, bi_photo_back_url, selfie_url, establishment_photo_url,
  store_name, store_category,
  status, rejection_reason, reviewed_by, reviewed_at, created_at
`;

type Pessoa = { full_name: string | null; phone: string | null; province: string | null };

/** Quantos ids vão em cada pedido. 100 ids ≈ 4 KB de URL, bem dentro do limite. */
export const LOTE_IDS = 100;

/** Parte uma lista em blocos de `tamanho`, pela ordem original. */
export function partir<T>(itens: T[], tamanho: number): T[][] {
  const blocos: T[][] = [];
  for (let i = 0; i < itens.length; i += tamanho) {
    blocos.push(itens.slice(i, i + tamanho));
  }
  return blocos;
}

/**
 * Os perfis e as lojas de um conjunto de utilizadores, numa consulta cada.
 *
 * Não dá para pedir isto ao PostgREST junto com a candidatura: a chave
 * estrangeira de `seller_kyc.user_id` aponta para `auth.users` e não para
 * `public.profile`, e sem relação entre as duas tabelas o pedido é recusado
 * com PGRST200. Duas consultas extra para a página toda, não uma por linha.
 */
async function contexto(ids: string[]): Promise<{
  pessoas: Map<string, Pessoa>;
  lojas: Map<string, string>;
}> {
  const pessoas = new Map<string, Pessoa>();
  const lojas = new Map<string, string>();

  if (ids.length === 0) return { pessoas, lojas };

  const db = supabaseAdmin();

  // O `.in()` vai no URL, à razão de ~40 bytes por id. Medido com o
  // postgrest-js instalado: 300 ids dão um URL de ~12 KB, acima do que o
  // gateway aceita. Sem lotes, o separador "Aprovadas" passava a dar erro 500
  // a todos os administradores assim que houvesse umas centenas de vendedores.
  const lotes = partir(ids, LOTE_IDS);
  const respostas = await Promise.all(
    lotes.map((lote) =>
      Promise.all([
        db.from('profile').select('id, full_name, phone, province').in('id', lote),
        db.from('seller_profile').select('profile_id, slug').in('profile_id', lote),
      ]),
    ),
  );

  const perfisLidos: Array<Record<string, unknown>> = [];
  for (const [perfis, slugs] of respostas) {
    if (perfis.error) {
      throw new Error(`Falha a ler os perfis: ${perfis.error.message}`);
    }
    perfisLidos.push(...((perfis.data ?? []) as Array<Record<string, unknown>>));

    // A loja é acessório na lista: sem ela a candidatura mostra-se à mesma,
    // só sem endereço. Um erro aqui não deve esconder a fila inteira.
    if (!slugs.error) {
      for (const l of slugs.data ?? []) {
        lojas.set(l.profile_id as string, l.slug as string);
      }
    }
  }

  for (const p of perfisLidos) {
    pessoas.set(p.id as string, {
      full_name: p.full_name as string | null,
      phone: p.phone as string | null,
      province: p.province as string | null,
    });
  }

  return { pessoas, lojas };
}

export function toApplication(
  row: KycRow,
  pessoas: Map<string, Pessoa>,
  lojas: Map<string, string>,
  revisores: Map<string, string> = new Map(),
): KycApplication {
  const dono = pessoas.get(row.user_id);

  return {
    id: row.id,
    userId: row.user_id,
    storeName: row.store_name,
    storeCategory: row.store_category,
    slug: lojas.get(row.user_id) ?? null,
    ownerName: dono?.full_name ?? '(proprietário sem perfil)',
    ownerPhone: dono?.phone ?? null,
    province: dono?.province ?? '—',
    nuit: row.nuit,
    biNumber: row.bi_number,
    status: row.status,
    rejectionReason: row.rejection_reason,
    reviewedBy: row.reviewed_by,
    reviewedByName: row.reviewed_by ? (revisores.get(row.reviewed_by) ?? null) : null,
    submittedAt: row.created_at,
    reviewedAt: row.reviewed_at,
    documents: {
      biFront: row.bi_photo_front_url,
      biBack: row.bi_photo_back_url,
      selfie: row.selfie_url,
      establishment: row.establishment_photo_url,
    },
  };
}

/**
 * As candidaturas com um dado estado, mais antiga primeiro — quem espera há
 * mais tempo aparece em cima.
 */
export async function applicationsByStatus(
  status: KycStatus,
): Promise<KycApplication[]> {
  const { data, error } = await supabaseAdmin()
    .from('seller_kyc')
    .select(SELECT)
    .eq('status', status)
    .order('created_at', { ascending: true });

  if (error) {
    throw new Error(`Falha a ler as candidaturas: ${error.message}`);
  }

  const linhas = (data ?? []) as unknown as KycRow[];
  const { pessoas, lojas } = await contexto(linhas.map((l) => l.user_id));

  return linhas.map((l) => toApplication(l, pessoas, lojas));
}

/** Uma candidatura pelo seu `seller_kyc.id`. */
export async function applicationById(
  id: string,
): Promise<KycApplication | null> {
  const { data, error } = await supabaseAdmin()
    .from('seller_kyc')
    .select(SELECT)
    .eq('id', id)
    .maybeSingle();

  if (error) {
    throw new Error(`Falha a ler a candidatura: ${error.message}`);
  }
  if (!data) return null;

  const linha = data as unknown as KycRow;
  const { pessoas, lojas } = await contexto([linha.user_id]);

  // Quem reviu, se já foi revista. `reviewed_by` aponta para auth.users, por
  // isso o nome vem do perfil com o mesmo id, quando existe.
  const revisores = new Map<string, string>();
  if (linha.reviewed_by) {
    const { data: revisor } = await supabaseAdmin()
      .from('profile')
      .select('id, full_name')
      .eq('id', linha.reviewed_by)
      .maybeSingle();
    if (revisor?.full_name) {
      revisores.set(revisor.id as string, revisor.full_name as string);
    }
  }

  return toApplication(linha, pessoas, lojas, revisores);
}

/** Quantas estão à espera de decisão. */
export async function pendingCount(): Promise<number> {
  const { count, error } = await supabaseAdmin()
    .from('seller_kyc')
    .select('*', { count: 'exact', head: true })
    .eq('status', 'pending');

  if (error) {
    throw new Error(`Falha a contar as candidaturas: ${error.message}`);
  }

  return count ?? 0;
}

/**
 * Transforma o valor guardado na coluna num URL que o browser consegue abrir.
 *
 * O bucket `kyc-documents` é privado, por isso só funciona com URL assinado,
 * gerado aqui no servidor e válido por poucos minutos.
 *
 * O que as colunas guardam é, por decisão, o caminho do objecto dentro do
 * bucket. Como a app ainda grava valores de demonstração (`mock_path_...`),
 * esta função distingue três casos e di-lo em vez de rebentar:
 *   - um caminho verdadeiro  → devolve o URL assinado;
 *   - um valor `mock_path_*` → assinala que não há ficheiro nenhum;
 *   - um URL completo        → devolve-o como está, para trás-compatibilidade.
 */
export type DocumentLink =
  | { kind: 'signed'; url: string }
  | { kind: 'placeholder'; raw: string }
  | { kind: 'missing' }
  | { kind: 'error'; message: string };

export async function documentLink(
  storedValue: string | null,
): Promise<DocumentLink> {
  if (!storedValue || storedValue.trim() === '') {
    return { kind: 'missing' };
  }

  if (storedValue.startsWith('mock_path')) {
    return { kind: 'placeholder', raw: storedValue };
  }

  if (storedValue.startsWith('http://') || storedValue.startsWith('https://')) {
    return { kind: 'signed', url: storedValue };
  }

  const { data, error } = await supabaseAdmin()
    .storage.from(KYC_BUCKET)
    .createSignedUrl(storedValue, SIGNED_URL_SECONDS);

  if (error || !data) {
    return { kind: 'error', message: error?.message ?? 'URL não gerado' };
  }

  return { kind: 'signed', url: data.signedUrl };
}
