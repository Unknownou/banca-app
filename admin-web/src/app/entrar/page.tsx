import { redirect } from 'next/navigation';

import { currentAdmin } from '@/lib/auth';

import { LoginForm } from './login-form';

export const metadata = { title: 'Entrar — BANCA Administração' };

export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ erro?: string }>;
}) {
  if (await currentAdmin()) {
    redirect('/');
  }

  const { erro } = await searchParams;
  const notice =
    erro === 'sem-permissao'
      ? 'Essa conta não tem acesso ao portal de administração.'
      : null;

  return (
    <main className="flex min-h-screen items-center justify-center px-4">
      <div className="w-full max-w-sm">
        <div className="mb-8 text-center">
          <p className="text-2xl font-bold tracking-tight text-banca-dark">
            BANCA
          </p>
          <p className="mt-1 text-sm text-banca-muted">
            Portal de administração
          </p>
        </div>

        {notice ? (
          <p className="mb-4 rounded-lg bg-red-50 px-4 py-3 text-sm text-banca-error">
            {notice}
          </p>
        ) : null}

        <LoginForm />

        <p className="mt-6 text-center text-xs text-banca-hint">
          Acesso restrito à equipa de operação. Não há registo neste portal.
        </p>
      </div>
    </main>
  );
}
