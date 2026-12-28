import { describe, expect, it } from 'vitest';

import { fetchAll } from '@/lib/fetch-all';

const dados = Array.from({ length: 2500 }, (_, i) => i);

describe('fetchAll', () => {
  it('lê para além das 1000 linhas de um pedido', async () => {
    const { data, error } = await fetchAll<number>(async (n) => ({
      data: dados.slice(n, n + 1000),
      error: null,
    }));
    expect(error).toBeNull();
    expect(data).toEqual(dados);
  });

  it('não pára cedo quando o max-rows é menor que a página pedida', async () => {
    const { data } = await fetchAll<number>(async (n) => ({
      data: dados.slice(n, n + 300),
      error: null,
    }));
    expect(data).toEqual(dados);
  });

  it('devolve o erro de uma página a meio', async () => {
    const { error } = await fetchAll<number>(async (n) =>
      n === 0
        ? { data: dados.slice(0, 1000), error: null }
        : { data: null, error: { message: 'caiu' } },
    );
    expect(error?.message).toBe('caiu');
  });
});
