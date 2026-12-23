import 'server-only';

import { redirect } from 'next/navigation';

import { supabaseAdmin } from './supabase-admin';
import { supabaseSession } from './supabase-session';

export type AdminUser = {
  id: string;
  email: string;
  fullName: string;
};

/**
 * O único portão do portal.
 *
 * Verifica duas coisas, por esta ordem:
 *   1. que há sessão válida, confirmada no servidor de autenticação;
 *   2. que o `profile.is_admin` desse utilizador é `true`.
 *
 * Nenhuma página e nenhuma rota pode falar com `supabaseAdmin()` sem passar
 * primeiro por aqui. O middleware trata do encaminhamento; a autorização é
 * esta função — um utilizador pode ter sessão e não ser administrador.
 *
 * Usa `getUser()` e não `getSession()`: o segundo lê o cookie sem o validar,
 * e um cookie pode ser forjado.
 */
export async function requireAdmin(): Promise<AdminUser> {
  const supabase = await supabaseSession();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect('/entrar');
  }

  const { data: profile, error } = await supabaseAdmin()
    .from('profile')
    .select('id, full_name, is_admin, status')
    .eq('id', user.id)
    .maybeSingle();

  if (error) {
    throw new Error(`Não foi possível verificar as permissões: ${error.message}`);
  }

  if (!profile || profile.is_admin !== true || profile.status !== 'active') {
    redirect('/entrar?erro=sem-permissao');
  }

  return {
    id: user.id,
    email: user.email ?? '',
    fullName: (profile.full_name as string | null) ?? 'Administrador',
  };
}

/**
 * Como `requireAdmin`, mas devolve null em vez de encaminhar. Para quando é
 * preciso decidir sem sair da página — por exemplo, na própria página de
 * entrada, para reencaminhar quem já está autenticado.
 */
export async function currentAdmin(): Promise<AdminUser | null> {
  const supabase = await supabaseSession();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) return null;

  const { data: profile } = await supabaseAdmin()
    .from('profile')
    .select('id, full_name, is_admin, status')
    .eq('id', user.id)
    .maybeSingle();

  if (!profile || profile.is_admin !== true || profile.status !== 'active') return null;

  return {
    id: user.id,
    email: user.email ?? '',
    fullName: (profile.full_name as string | null) ?? 'Administrador',
  };
}
