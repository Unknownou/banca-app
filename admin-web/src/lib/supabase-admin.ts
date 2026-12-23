import 'server-only';

import { createClient, type SupabaseClient } from '@supabase/supabase-js';

import { supabaseServiceRoleKey, supabaseUrl } from './env';

/**
 * Cliente com a chave de serviço, que IGNORA o RLS.
 *
 * É assim que o portal lê a plataforma: nenhuma das políticas RLS da base de
 * dados contempla administradores, por isso um administrador autenticado com a
 * chave pública veria apenas o próprio perfil.
 *
 * O import de `server-only` no topo faz com que qualquer tentativa de importar
 * este módulo a partir de um componente de cliente falhe na compilação, em vez
 * de expor a chave em produção.
 *
 * NUNCA devolver este cliente, nem a chave, a partir de um componente de
 * cliente, de um Server Action que retorne dados crus, ou de uma rota pública.
 * Toda a chamada que o usa passa primeiro por `requireAdmin()`.
 */
let cached: SupabaseClient | null = null;

export function supabaseAdmin(): SupabaseClient {
  if (cached) return cached;

  cached = createClient(supabaseUrl(), supabaseServiceRoleKey(), {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });

  return cached;
}
