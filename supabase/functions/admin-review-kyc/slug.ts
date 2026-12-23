/**
 * O endereço público da loja, a partir do nome que o vendedor escreveu.
 *
 * Sem dependências de propósito: a Edge Function corre em Deno e os testes do
 * portal correm em Node, e estas regras têm de ser as mesmas nos dois sítios.
 *
 * A coluna `seller_profile.slug` é NOT NULL, única, e tem um CHECK:
 *   ^[a-z0-9]+(-[a-z0-9]+)*$  com 3 a 40 caracteres.
 */

const MIN = 3;
const MAX = 40;

/** O slug a partir do nome da loja, dentro do que o CHECK da tabela aceita. */
export function slugBase(storeName: string): string {
  // "Banca do Zé" -> "banca-do-ze": sem a transliteração, os acentos caíam no
  // mesmo saco dos símbolos e viravam hífenes.
  const semAcentos = storeName.normalize('NFD').replace(/[\u0300-\u036f]/g, '');

  let s = semAcentos
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+/, '')
    .replace(/-+$/, '');

  if (s.length > MAX) s = s.slice(0, MAX).replace(/-+$/, '');
  // O mínimo é 3: uma loja chamada "Zé" daria "ze", que a tabela recusa.
  if (s.length < MIN) s = s.length > 0 ? `${s}-loja` : 'loja';

  return s;
}

/** O candidato número `n` (1 = sem sufixo), sempre dentro dos 40 caracteres. */
export function slugCandidato(base: string, n: number): string {
  if (n <= 1) return base;
  const sufixo = `-${n}`;
  const cortado = base.slice(0, MAX - sufixo.length).replace(/-+$/, '');
  return `${cortado.length >= MIN ? cortado : 'loja'}${sufixo}`;
}

/** O número de endereços alternativos a tentar antes de desistir. */
export const MAX_CANDIDATOS = 25;

/**
 * Todos os candidatos a slug para um nome de loja, por ordem de preferência.
 *
 * É esta lista que vai para a função SQL, que escolhe o primeiro livre dentro
 * da transação. A geração fica aqui porque é este código que está testado
 * contra o CHECK da coluna; a escolha é que tem de ser feita na base de dados
 * para ser atómica.
 */
export function candidatosSlug(storeName: string): string[] {
  const base = slugBase(storeName);
  return Array.from(
    { length: MAX_CANDIDATOS },
    (_, i) => slugCandidato(base, i + 1),
  );
}
