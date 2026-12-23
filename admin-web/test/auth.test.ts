import { beforeEach, describe, expect, test, vi } from 'vitest';

/**
 * Testes do portão de autorização.
 *
 * É a parte do portal onde um erro custa mais: quem passa aqui lê a
 * plataforma inteira com a chave de serviço, que ignora o RLS. Cada teste
 * trava um caminho pelo qual alguém poderia entrar sem ter direito.
 */

/** `redirect()` do Next interrompe a execução lançando. Imitamos isso. */
class RedirectError extends Error {
  constructor(public readonly to: string) {
    super(`redirect:${to}`);
  }
}

const redirect = vi.fn((to: string) => {
  throw new RedirectError(to);
});

vi.mock('next/navigation', () => ({
  redirect: (to: string) => redirect(to),
}));

let sessionUser: { id: string; email: string } | null = null;
let profileRow: { id: string; full_name: string | null; is_admin: boolean; status: string } | null = null;
let profileError: { message: string } | null = null;

vi.mock('@/lib/supabase-session', () => ({
  supabaseSession: async () => ({
    auth: {
      getUser: async () => ({ data: { user: sessionUser } }),
    },
  }),
}));

vi.mock('@/lib/supabase-admin', () => ({
  supabaseAdmin: () => ({
    from: () => {
      const query: any = {
        select: () => query,
        eq: () => query,
        maybeSingle: async () => ({ data: profileRow, error: profileError }),
      };
      return query;
    },
  }),
}));

const { currentAdmin, requireAdmin } = await import('@/lib/auth');

beforeEach(() => {
  redirect.mockClear();
  sessionUser = null;
  profileRow = null;
  profileError = null;
});

async function redirectFrom(fn: () => Promise<unknown>): Promise<string> {
  try {
    await fn();
  } catch (error) {
    if (error instanceof RedirectError) return error.to;
    throw error;
  }
  throw new Error('esperava-se um encaminhamento, e não houve nenhum');
}

describe('requireAdmin', () => {
  test('sem sessão, encaminha para a entrada', async () => {
    expect(await redirectFrom(requireAdmin)).toBe('/entrar');
  });

  test('com sessão mas sem perfil, recusa', async () => {
    sessionUser = { id: 'u1', email: 'alguem@exemplo.mz' };
    profileRow = null;

    expect(await redirectFrom(requireAdmin)).toBe('/entrar?erro=sem-permissao');
  });

  test('com sessão válida mas is_admin falso, recusa', async () => {
    sessionUser = { id: 'u1', email: 'comprador@exemplo.mz' };
    profileRow = { id: 'u1', full_name: 'Um Comprador', is_admin: false, status: 'active' };

    expect(await redirectFrom(requireAdmin)).toBe('/entrar?erro=sem-permissao');
  });

  test('is_admin que não seja exactamente true não passa', async () => {
    sessionUser = { id: 'u1', email: 'alguem@exemplo.mz' };
    // Uma coluna nula, ou um valor que o JavaScript considere verdadeiro por
    // acidente, não pode abrir a porta.
    for (const valor of [null, undefined, 'true', 1, {}]) {
      profileRow = {
        id: 'u1',
        full_name: 'Alguém',
        is_admin: valor as unknown as boolean,
        status: 'active',
      };
      expect(await redirectFrom(requireAdmin)).toBe('/entrar?erro=sem-permissao');
    }
  });

  test('se a consulta ao perfil falhar, rebenta em vez de deixar passar', async () => {
    sessionUser = { id: 'u1', email: 'alguem@exemplo.mz' };
    profileError = { message: 'ligação perdida' };

    await expect(requireAdmin()).rejects.toThrow(/não foi possível verificar as permissões/i);
    expect(redirect).not.toHaveBeenCalled();
  });

  test('com sessão e is_admin verdadeiro, devolve o administrador', async () => {
    sessionUser = { id: 'adm', email: 'admin@banca.co.mz' };
    profileRow = { id: 'adm', full_name: 'Administradora', is_admin: true, status: 'active' };

    await expect(requireAdmin()).resolves.toEqual({
      id: 'adm',
      email: 'admin@banca.co.mz',
      fullName: 'Administradora',
    });
    expect(redirect).not.toHaveBeenCalled();
  });

  test('um perfil sem nome não impede a entrada', async () => {
    sessionUser = { id: 'adm', email: 'admin@banca.co.mz' };
    profileRow = { id: 'adm', full_name: null, is_admin: true, status: 'active' };

    await expect(requireAdmin()).resolves.toMatchObject({
      fullName: 'Administrador',
    });
  });
});

describe('currentAdmin', () => {
  test('devolve null em vez de encaminhar, quando não há sessão', async () => {
    await expect(currentAdmin()).resolves.toBeNull();
    expect(redirect).not.toHaveBeenCalled();
  });

  test('devolve null para quem tem sessão mas não é administrador', async () => {
    sessionUser = { id: 'u1', email: 'comprador@exemplo.mz' };
    profileRow = { id: 'u1', full_name: 'Um Comprador', is_admin: false, status: 'active' };

    await expect(currentAdmin()).resolves.toBeNull();
    expect(redirect).not.toHaveBeenCalled();
  });

  test('devolve o administrador quando é um', async () => {
    sessionUser = { id: 'adm', email: 'admin@banca.co.mz' };
    profileRow = { id: 'adm', full_name: 'Administradora', is_admin: true, status: 'active' };

    await expect(currentAdmin()).resolves.toMatchObject({ id: 'adm' });
  });
});
