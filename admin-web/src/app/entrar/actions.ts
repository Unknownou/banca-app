'use server';

import { redirect } from 'next/navigation';

import { supabaseAdmin } from '@/lib/supabase-admin';
import { supabaseSession } from '@/lib/supabase-session';

export type LoginState = { error: string | null };

/**
 * Entrada por email e palavra-passe.
 *
 * Autentica e, logo a seguir, verifica `is_admin`. Quem não for administrador
 * tem a sessão terminada imediatamente: não fica com sessão iniciada num
 * portal a que não pode aceder.
 *
 * A mensagem de erro é deliberadamente a mesma para credenciais erradas e para
 * conta sem permissão — não vale a pena dizer a um estranho que acertou na
 * palavra-passe mas não é administrador.
 */
export async function login(
  _previous: LoginState,
  formData: FormData,
): Promise<LoginState> {
  const email = String(formData.get('email') ?? '').trim();
  const password = String(formData.get('password') ?? '');

  if (!email || !password) {
    return { error: 'Preenche o email e a palavra-passe.' };
  }

  const supabase = await supabaseSession();
  const { data, error } = await supabase.auth.signInWithPassword({
    email,
    password,
  });

  if (error || !data.user) {
    return { error: 'Credenciais inválidas ou conta sem acesso ao portal.' };
  }

  const { data: profile } = await supabaseAdmin()
    .from('profile')
    .select('is_admin')
    .eq('id', data.user.id)
    .maybeSingle();

  if (!profile || profile.is_admin !== true) {
    await supabase.auth.signOut();
    return { error: 'Credenciais inválidas ou conta sem acesso ao portal.' };
  }

  redirect('/');
}

export async function logout(): Promise<void> {
  const supabase = await supabaseSession();
  await supabase.auth.signOut();
  redirect('/entrar');
}
