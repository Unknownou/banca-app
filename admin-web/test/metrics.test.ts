import { describe, expect, it, vi } from 'vitest';

/** 2500 encomendas liquidadas: mais do que um pedido ao Supabase devolve. */
const encomendas = Array.from({ length: 2500 }, (_, i) => ({
  id: String(i).padStart(6, '0'),
  total: 10,
  commission: 1,
}));

/** Imita o PostgREST: aplica `gt`/`limit` e nunca devolve mais de 1000. */
function consulta() {
  let after = '';
  let limit = Infinity;
  const q = {
    select: () => q,
    eq: () => q,
    in: () => q,
    order: () => q,
    gt: (_: string, id: string) => ((after = id), q),
    limit: (n: number) => ((limit = n), q),
    then: (resolve: (v: unknown) => unknown) =>
      resolve({
        data: encomendas.filter((e) => e.id > after).slice(0, Math.min(limit, 1000)),
        count: encomendas.length,
        error: null,
      }),
  };
  return q;
}

vi.mock('@/lib/supabase-admin', () => ({
  supabaseAdmin: () => ({
    from: () => consulta(),
    rpc: async () => ({ data: {}, error: null }),
  }),
}));

const { platformMetrics } = await import('@/data/metrics');

describe('platformMetrics', () => {
  it('soma a receita e a comissão de todas as encomendas, não só das primeiras 1000', async () => {
    const m = await platformMetrics('adm-1');
    expect(m.revenue).toBe(25_000);
    expect(m.commission).toBe(2_500);
  });
});
