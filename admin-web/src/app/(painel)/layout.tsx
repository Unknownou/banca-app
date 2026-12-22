import { requireAdmin } from '@/lib/auth';
import { supabaseAdmin } from '@/lib/supabase-admin';

import { logout } from '../entrar/actions';
import { Nav } from './nav';

/**
 * Tudo o que está por baixo deste layout passa por `requireAdmin()`.
 * Cada página volta a chamá-lo: a autorização não se herda de um layout.
 */
export default async function PainelLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const admin = await requireAdmin();

  const { count } = await supabaseAdmin()
    .from('seller_private')
    .select('*', { count: 'exact', head: true })
    .eq('kyc_status', 'pending');

  return (
    <div className="min-h-screen">
      <header className="border-b border-banca-border bg-white">
        <div className="mx-auto flex max-w-7xl items-center gap-6 px-6 py-3">
          <p className="text-lg font-bold tracking-tight text-banca-dark">
            BANCA
          </p>

          <Nav pendingCount={count ?? 0} />

          <div className="ml-auto flex items-center gap-4">
            <div className="text-right">
              <p className="text-sm font-medium text-banca-text">
                {admin.fullName}
              </p>
              <p className="text-xs text-banca-hint">{admin.email}</p>
            </div>
            <form action={logout}>
              <button
                type="submit"
                className="rounded-lg border border-banca-border px-3 py-1.5 text-sm text-banca-muted transition hover:text-banca-error"
              >
                Sair
              </button>
            </form>
          </div>
        </div>
      </header>

      <main className="mx-auto max-w-7xl px-6 py-6">{children}</main>
    </div>
  );
}
