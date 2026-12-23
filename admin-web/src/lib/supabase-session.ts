import 'server-only';

import { createServerClient } from '@supabase/ssr';
import { cookies } from 'next/headers';

import { supabaseAnonKey, supabaseUrl } from './env';

/**
 * Cliente ligado à sessão do administrador, com a chave pública.
 *
 * Serve apenas para saber QUEM está autenticado. Não lê dados da plataforma —
 * para isso existe `supabaseAdmin()`, depois de `requireAdmin()` autorizar.
 */
export async function supabaseSession() {
  const cookieStore = await cookies();

  return createServerClient(supabaseUrl(), supabaseAnonKey(), {
    cookies: {
      getAll: () => cookieStore.getAll(),
      setAll: (toSet) => {
        try {
          for (const { name, value, options } of toSet) {
            cookieStore.set(name, value, options);
          }
        } catch {
          // Chamado a partir de um Server Component: a escrita de cookies é
          // feita pelo middleware, que actualiza a sessão em cada pedido.
        }
      },
    },
  });
}
