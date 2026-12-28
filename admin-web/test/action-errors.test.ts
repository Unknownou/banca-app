import { describe, expect, it, vi } from 'vitest';

/**
 * Em produção o Next apaga a mensagem de uma excepção lançada por uma Server
 * Action. O que o administrador deve ler tem de vir no valor devolvido.
 */
vi.mock('next/cache', () => ({ revalidatePath: vi.fn() }));
vi.mock('@/lib/auth', () => ({ requireAdmin: async () => ({ id: 'adm-1' }) }));
vi.mock('@/lib/supabase-admin', () => ({
  supabaseAdmin: () => ({
    from: () => ({ update: () => ({ eq: async () => ({ error: { message: 'sem rede' } }) }) }),
  }),
}));
vi.mock('@/lib/supabase-session', () => ({
  supabaseSession: async () => ({
    auth: { getSession: async () => ({ data: { session: null } }) },
  }),
}));

const support = await import('@/app/(painel)/suporte/actions');
const marketing = await import('@/app/(painel)/marketing/actions');
const treasury = await import('@/app/(painel)/tesouraria/actions');

function form(fields: Record<string, string>) {
  const data = new FormData();
  for (const [k, v] of Object.entries(fields)) data.set(k, v);
  return data;
}

describe('erros de Server Actions', () => {
  it('devolve a validação do suporte', async () => {
    await expect(support.replySupportTicket(form({}))).resolves.toEqual({
      error: 'Mensagem inválida.',
    });
  });

  it('devolve a validação do marketing', async () => {
    await expect(marketing.createAdminCoupon(form({ code: 'a' }))).resolves.toEqual({
      error: 'Código ou tipo de desconto inválido.',
    });
  });

  it('devolve a falha da base de dados', async () => {
    await expect(
      marketing.setCampaignStatus(form({ id: 'c-1', status: 'paused' })),
    ).resolves.toEqual({ error: 'Falha ao actualizar campanha: sem rede' });
  });

  it('devolve a validação e a sessão expirada da tesouraria', async () => {
    await expect(treasury.requestCommissionWithdrawal(form({ amount: '-1' }))).resolves.toEqual({
      error: 'Introduza um valor válido em MT.',
    });
    await expect(treasury.issueCommissionOtp('w-1')).resolves.toEqual({
      error: 'Sessão expirada. Entre novamente.',
    });
  });
});
