/** Linhas por pedido. O Supabase corta cada resposta em 1000 (`max-rows`). */
export const PAGE_SIZE = 1000;

type Page<T> = { data: T[] | null; error: { message: string } | null };

/**
 * Lê uma consulta até ao fim, página a página.
 *
 * `page` recebe quantas linhas já vieram e a última delas, para avançar por
 * posição (`range`) ou por cursor (`gt`). Só pára numa página vazia: uma página
 * curta não prova o fim, porque o `max-rows` do projecto pode ser menor.
 */
export async function fetchAll<T>(
  page: (loaded: number, last: T | undefined) => PromiseLike<Page<T>>,
): Promise<{ data: T[]; error: Page<T>['error'] }> {
  const rows: T[] = [];
  for (;;) {
    const { data, error } = await page(rows.length, rows[rows.length - 1]);
    if (error) return { data: rows, error };
    if (!data || data.length === 0) return { data: rows, error: null };
    for (const row of data) rows.push(row);
  }
}
