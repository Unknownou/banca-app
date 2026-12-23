/**
 * Leitura das variáveis de ambiente, com falha cedo e mensagem clara.
 *
 * As que o browser pode ver têm o prefixo NEXT_PUBLIC_. A chave de serviço
 * não tem, e é lida apenas em `supabase-admin.ts`, que é exclusivo do servidor.
 */

function required(name: string, value: string | undefined): string {
  if (!value || value.trim() === '') {
    throw new Error(
      `Falta a variável de ambiente ${name}. Copia .env.example para .env.local e preenche-a.`,
    );
  }
  return value;
}

export const supabaseUrl = () =>
  required('NEXT_PUBLIC_SUPABASE_URL', process.env.NEXT_PUBLIC_SUPABASE_URL);

export const supabaseAnonKey = () =>
  required('NEXT_PUBLIC_SUPABASE_ANON_KEY', process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY);

export const supabaseServiceRoleKey = () =>
  required('SUPABASE_SERVICE_ROLE_KEY', process.env.SUPABASE_SERVICE_ROLE_KEY);
