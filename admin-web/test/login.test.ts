import { beforeEach, describe, expect, test, vi } from 'vitest';

/**
 * Testes da entrada no portal.
 *
 * O que aqui se trava: alguém autenticar-se com sucesso no Supabase e ficar
 * com sessão iniciada num portal a que não tem acesso, e a mensagem de erro
 * revelar a um estranho que acertou na palavra-passe.
 */

class RedirectError extends Error {
  constructor(public readonly to: string) {
    super(`redirect:${to}`);
  }
}

vi.mock('next/navigation', () => ({
  redirect: (to: string) => {
    throw new RedirectError(to);
  },
}));

let signInResult: {
  data: { user: { id: string } | null };
  error: { message: string } | null;
} = { data: { user: null }, error: null };

let profileRow: { is_admin: boolean } | null = null;

const signOut = vi.fn(async () => ({ error: null }));
const signInWithPassword = vi.fn(async () => signInResult);

vi.mock('@/lib/supabase-session', () => ({
  supabaseSession: async () => ({
    auth: { signInWithPassword, signOut },
  }),
}));

vi.mock('@/lib/supabase-admin', () => ({
  supabaseAdmin: () => ({
    from: () => ({
      select: () => ({
        eq: () => ({ maybeSingle: async () => ({ data: profileRow, error: null }) }),
      }),
    }),
  }),
}));

const { login } = await import('@/app/entrar/actions');

const MESSAGE = 'Credenciais inválidas ou conta sem acesso ao portal.';

function form(email: string, password: string): FormData {
  const data = new FormData();
  data.set('email', email);
  data.set('password', password);
  return data;
}

beforeEach(() => {
  signOut.mockClear();
  signInWithPassword.mockClear();
  signInResult = { data: { user: null }, error: null };
  profileRow = null;
});

describe('login', () => {
  test('exige email e palavra-passe antes de tentar autenticar', async () => {
    const state = await login({ error: null }, form('', ''));

    expect(state.error).toMatch(/preenche/i);
    expect(signInWithPassword).not.toHaveBeenCalled();
  });

  test('credenciais erradas não entram', async () => {
    signInResult = { data: { user: null }, error: { message: 'Invalid login' } };

    const state = await login({ error: null }, form('alguem@exemplo.mz', 'errada'));

    expect(state.error).toBe(MESSAGE);
  });

  test('quem não é administrador fica sem sessão, mesmo acertando na palavra-passe', async () => {
    signInResult = { data: { user: { id: 'u1' } }, error: null };
    profileRow = { is_admin: false };

    const state = await login({ error: null }, form('comprador@exemplo.mz', 'certa'));

    expect(state.error).toBe(MESSAGE);
    // O ponto do teste: a sessão é terminada. Sem isto, um comprador ficava
    // autenticado e o middleware deixava-o circular até cada página o barrar.
    expect(signOut).toHaveBeenCalledTimes(1);
  });

  test('sem perfil na base de dados, também fica sem sessão', async () => {
    signInResult = { data: { user: { id: 'u1' } }, error: null };
    profileRow = null;

    const state = await login({ error: null }, form('orfao@exemplo.mz', 'certa'));

    expect(state.error).toBe(MESSAGE);
    expect(signOut).toHaveBeenCalledTimes(1);
  });

  test('a mensagem não distingue palavra-passe errada de falta de permissão', async () => {
    signInResult = { data: { user: null }, error: { message: 'Invalid login' } };
    const errada = await login({ error: null }, form('a@exemplo.mz', 'x'));

    signInResult = { data: { user: { id: 'u1' } }, error: null };
    profileRow = { is_admin: false };
    const semPermissao = await login({ error: null }, form('a@exemplo.mz', 'certa'));

    expect(errada.error).toBe(semPermissao.error);
  });

  test('um administrador entra', async () => {
    signInResult = { data: { user: { id: 'adm' } }, error: null };
    profileRow = { is_admin: true };

    await expect(
      login({ error: null }, form('admin@banca.co.mz', 'certa')),
    ).rejects.toThrow('redirect:/');
    expect(signOut).not.toHaveBeenCalled();
  });
});
