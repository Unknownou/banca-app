'use client';

import { useActionState } from 'react';

import { login, type LoginState } from './actions';

const initial: LoginState = { error: null };

export function LoginForm() {
  const [state, action, pending] = useActionState(login, initial);

  return (
    <form
      action={action}
      className="rounded-xl border border-banca-border bg-white p-6"
    >
      <label
        htmlFor="email"
        className="block text-sm font-medium text-banca-text"
      >
        Email
      </label>
      <input
        id="email"
        name="email"
        type="email"
        autoComplete="username"
        required
        className="mt-1.5 w-full rounded-lg border border-banca-border px-3 py-2 text-sm outline-none focus:border-banca-primary"
      />

      <label
        htmlFor="password"
        className="mt-4 block text-sm font-medium text-banca-text"
      >
        Palavra-passe
      </label>
      <input
        id="password"
        name="password"
        type="password"
        autoComplete="current-password"
        required
        className="mt-1.5 w-full rounded-lg border border-banca-border px-3 py-2 text-sm outline-none focus:border-banca-primary"
      />

      {state.error ? (
        <p className="mt-4 text-sm text-banca-error">{state.error}</p>
      ) : null}

      <button
        type="submit"
        disabled={pending}
        className="mt-6 w-full rounded-lg bg-banca-primary px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-banca-primary-light disabled:opacity-60"
      >
        {pending ? 'A entrar…' : 'Entrar'}
      </button>
    </form>
  );
}
