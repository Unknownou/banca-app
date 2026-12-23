import { beforeEach, describe, expect, it, vi } from 'vitest';

const requireAdmin = vi.fn();
const invoke = vi.fn();

vi.mock('@/lib/auth', () => ({ requireAdmin }));
vi.mock('@/lib/supabase-session', () => ({
  supabaseSession: async () => ({ functions: { invoke } }),
}));
vi.mock('next/cache', () => ({ revalidatePath: vi.fn() }));

const { decidir } = await import('@/app/(painel)/candidaturas/[id]/actions');

function form(campos: Record<string, string>): FormData {
  const f = new FormData();
  for (const [k, v] of Object.entries(campos)) f.append(k, v);
  return f;
}

beforeEach(() => {
  requireAdmin.mockReset();
  requireAdmin.mockResolvedValue({ id: 'adm', email: 'a@b.c', fullName: 'Admin' });
  invoke.mockReset();
  invoke.mockResolvedValue({ data: { success: true }, error: null });
});

describe('decidir', () => {
  it('exige ser administrador antes de tocar na rede', async () => {
    requireAdmin.mockRejectedValue(new Error('sem permissão'));
    await expect(
      decidir({}, form({ kycId: 'k1', accao: 'approved' })),
    ).rejects.toThrow('sem permissão');
    expect(invoke).not.toHaveBeenCalled();
  });

  it('recusa uma acção que não existe', async () => {
    const r = await decidir({}, form({ kycId: 'k1', accao: 'apagar' }));
    expect(r.erro).toBe('Pedido inválido.');
    expect(invoke).not.toHaveBeenCalled();
  });

  it('recusa sem identificador de candidatura', async () => {
    const r = await decidir({}, form({ accao: 'approved' }));
    expect(r.erro).toBe('Pedido inválido.');
    expect(invoke).not.toHaveBeenCalled();
  });

  it('não deixa rejeitar sem motivo', async () => {
    // O vendedor vê este texto: "rejeitado" sozinho não lhe diz o que corrigir.
    const r = await decidir({}, form({ kycId: 'k1', accao: 'rejected' }));
    expect(r.erro).toContain('é preciso dizer porquê');
    expect(invoke).not.toHaveBeenCalled();
  });

  it('não aceita um motivo que é só espaços', async () => {
    const r = await decidir({}, form({ kycId: 'k1', accao: 'rejected', motivo: '   ' }));
    expect(r.erro).toContain('é preciso dizer porquê');
    expect(invoke).not.toHaveBeenCalled();
  });

  it('aprova pela Edge Function, e não escrevendo na base', async () => {
    const r = await decidir({}, form({ kycId: 'k1', accao: 'approved' }));
    expect(invoke).toHaveBeenCalledWith('admin-review-kyc', {
      body: { kyc_id: 'k1', action: 'approved' },
    });
    expect(r.feito).toContain('aprovada');
    expect(r.erro).toBeUndefined();
  });

  it('não envia motivo nenhum numa aprovação', async () => {
    await decidir({}, form({ kycId: 'k1', accao: 'approved', motivo: 'ignorado' }));
    expect(invoke.mock.calls[0][1].body).not.toHaveProperty('rejection_reason');
  });

  it('envia o motivo na rejeição', async () => {
    const r = await decidir(
      {},
      form({ kycId: 'k1', accao: 'rejected', motivo: 'BI ilegível' }),
    );
    expect(invoke).toHaveBeenCalledWith('admin-review-kyc', {
      body: { kyc_id: 'k1', action: 'rejected', rejection_reason: 'BI ilegível' },
    });
    expect(r.feito).toContain('rejeitada');
  });

  it('mostra o motivo que a função deu, em vez de inventar sucesso', async () => {
    invoke.mockResolvedValue({
      data: null,
      error: {
        message: 'Edge Function returned a non-2xx status code',
        context: new Response(JSON.stringify({ error: 'Forbidden: admin only' }), {
          status: 403,
        }),
      },
    });
    const r = await decidir({}, form({ kycId: 'k1', accao: 'approved' }));
    expect(r.erro).toBe('Forbidden: admin only');
    expect(r.feito).toBeUndefined();
  });

  it('não dá a decisão por feita quando a função devolve erro no corpo', async () => {
    invoke.mockResolvedValue({ data: { error: 'Candidatura não encontrada' }, error: null });
    const r = await decidir({}, form({ kycId: 'k1', accao: 'approved' }));
    expect(r.erro).toBe('Candidatura não encontrada');
    expect(r.feito).toBeUndefined();
  });

  it('diz que o acesso foi revogado quando se rejeita uma candidatura já aprovada', async () => {
    invoke.mockResolvedValue({
      data: { success: true, ok: true, revogou_acesso: true },
      error: null,
    });
    const r = await decidir({}, form({ kycId: 'k1', accao: 'rejected', motivo: 'Documentos falsos' }));
    expect(r.feito).toContain('revogado');
    expect(r.erro).toBeUndefined();
  });

  it('uma rejeição normal não fala em revogação', async () => {
    invoke.mockResolvedValue({ data: { success: true, ok: true, revogou_acesso: false }, error: null });
    const r = await decidir({}, form({ kycId: 'k1', accao: 'rejected', motivo: 'Documentos ilegíveis' }));
    expect(r.feito).not.toContain('revogado');
  });

  it('numa falha de transporte não afirma que a decisão não foi gravada', async () => {
    // Sem `context` com uma Response: o pedido não teve resposta nenhuma. A
    // função pode ter corrido até ao fim, por isso não se pode dizer o contrário.
    invoke.mockResolvedValue({
      data: null,
      error: { message: 'Failed to send a request to the Edge Function' },
    });
    const r = await decidir({}, form({ kycId: 'k1', accao: 'approved' }));
    expect(r.erro).toContain('não sabemos se a decisão ficou gravada');
    expect(r.erro).not.toMatch(/não foi gravada/);
    expect(r.feito).toBeUndefined();
  });
});
