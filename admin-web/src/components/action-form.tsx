'use client';

import { unstable_rethrow } from 'next/navigation';
import { useState, useTransition } from 'react';

import type { ActionResult } from '@/lib/types';

/**
 * Um formulário que mostra o erro devolvido pela Server Action.
 *
 * Usa `onSubmit` e não `action`: o React limpa o formulário depois de uma
 * `action`, e o administrador perdia o que escreveu quando algo falhava.
 */
export function ActionForm({
  action,
  resetOnSuccess = false,
  className,
  children,
}: {
  action: (form: FormData) => Promise<ActionResult>;
  resetOnSuccess?: boolean;
  className?: string;
  children: React.ReactNode;
}) {
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  function submit(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (pending) return;
    const form = event.currentTarget;
    const data = new FormData(form);
    setError(null);
    startTransition(async () => {
      try {
        const result = await action(data);
        if (result.error) setError(result.error);
        else if (resetOnSuccess) form.reset();
      } catch (reason) {
        unstable_rethrow(reason);
        setError('Erro inesperado. Recarregue a página e confirme o estado antes de repetir.');
      }
    });
  }

  return (
    <form onSubmit={submit} className={className} aria-busy={pending}>
      {children}
      {error ? (
        <p role="alert" className="col-span-full w-full text-xs text-banca-error">
          {error}
        </p>
      ) : null}
    </form>
  );
}
