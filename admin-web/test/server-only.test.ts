import { readFileSync, readdirSync, statSync } from 'node:fs';
import { basename, join } from 'node:path';

import { describe, expect, it } from 'vitest';

/**
 * O que impede mesmo a chave de serviço de chegar ao browser é o marcador
 * `server-only`: um componente de cliente que importe um módulo marcado faz o
 * build falhar, com "'server-only' cannot be imported from a Client Component".
 * Verificado em concreto, com um componente de cliente a importar
 * `supabase-admin`: o build terminou com erro.
 *
 * Procurar a chave no pacote do browser NÃO serve de guarda: o Next 16 não
 * injecta variáveis sem o prefixo NEXT_PUBLIC_ no código do cliente — deixa lá
 * a leitura `process.env.X`, que no browser não dá valor nenhum. Um grep pelo
 * valor nunca dispara, nem com uma fuga deliberada. Também verificado.
 *
 * Por isso a guarda é esta: se alguém juntar um módulo que fala com a base de
 * dados e se esquecer do marcador, o teste reprova antes de o build o deixar
 * passar para um componente de cliente.
 */

const RAIZ = join(__dirname, '..', 'src');

function ficheirosDe(pasta: string): string[] {
  const caminho = join(RAIZ, pasta);
  return readdirSync(caminho)
    .filter((n) => n.endsWith('.ts') && !n.endsWith('.d.ts'))
    .map((n) => join(caminho, n))
    .filter((p) => statSync(p).isFile());
}

/** Tudo em `src/data` fala com a base de dados, mais estes três de `src/lib`. */
const PROTEGIDOS = [
  ...ficheirosDe('data'),
  join(RAIZ, 'lib', 'supabase-admin.ts'),
  join(RAIZ, 'lib', 'supabase-session.ts'),
  join(RAIZ, 'lib', 'auth.ts'),
];

describe("marcador server-only", () => {
  it('há módulos para verificar (o teste não passa por estar vazio)', () => {
    expect(PROTEGIDOS.length).toBeGreaterThanOrEqual(7);
  });

  it.each(PROTEGIDOS)('%s importa server-only', (caminho) => {
    const fonte = readFileSync(caminho, 'utf8');
    expect(fonte).toMatch(/^import ['"]server-only['"];/m);
  });

  it('a chave de serviço é lida num módulo só', () => {
    // Quanto menos sítios a lerem, menos sítios podem deixá-la escapar.
    const leitores = [...ficheirosDe('data'), ...ficheirosDe('lib')].filter((p) =>
      readFileSync(p, 'utf8').includes('SUPABASE_SERVICE_ROLE_KEY'),
    );
    expect(leitores.map((p) => basename(p))).toEqual(['env.ts']);
  });

  it('a chave de serviço nunca ganha o prefixo que a tornaria pública', () => {
    for (const p of [...ficheirosDe('data'), ...ficheirosDe('lib')]) {
      expect(readFileSync(p, 'utf8')).not.toContain(
        'NEXT_PUBLIC_SUPABASE_SERVICE_ROLE_KEY',
      );
    }
  });
});
