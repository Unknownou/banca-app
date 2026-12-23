'use client';

import { useActionState, useState } from 'react';

import { decidir, type DecisionState } from './actions';

const inicial: DecisionState = {};

/**
 * Aprovar ou rejeitar. Rejeitar exige um motivo escrito, porque é o que o
 * vendedor vê na aplicação — "rejeitado" sem explicação não lhe diz o que
 * corrigir.
 */
export function DecisionForm({ kycId }: { kycId: string }) {
  const [estado, accao, pendente] = useActionState(decidir, inicial);
  const [aRejeitar, setARejeitar] = useState(false);

  if (estado.feito) {
    return (
      <div className="rounded-lg border border-banca-success/30 bg-banca-success/5 px-5 py-4">
        <p className="text-sm font-medium text-banca-success">{estado.feito}</p>
      </div>
    );
  }

  return (
    <form action={accao} className="space-y-4">
      <input type="hidden" name="kycId" value={kycId} />

      {estado.erro ? (
        <p
          role="alert"
          className="rounded-lg border border-banca-error/30 bg-banca-error/5 px-4 py-3 text-sm text-banca-error"
        >
          {estado.erro}
        </p>
      ) : null}

      {aRejeitar ? (
        <div className="space-y-2">
          <label
            htmlFor="motivo"
            className="block text-sm font-medium text-banca-text"
          >
            Motivo da rejeição
          </label>
          <textarea
            id="motivo"
            name="motivo"
            rows={3}
            required
            placeholder="Ex.: a fotografia do BI está ilegível. Volte a submeter com o documento bem visível."
            className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm text-banca-text outline-none focus:border-banca-primary"
          />
          <p className="text-xs text-banca-hint">
            O vendedor lê este texto na aplicação.
          </p>
        </div>
      ) : null}

      <div className="flex flex-wrap gap-3">
        {aRejeitar ? (
          <>
            <button
              type="submit"
              name="accao"
              value="rejected"
              disabled={pendente}
              className="rounded-lg bg-banca-error px-4 py-2 text-sm font-medium text-white disabled:opacity-60"
            >
              {pendente ? 'A rejeitar…' : 'Confirmar rejeição'}
            </button>
            <button
              type="button"
              onClick={() => setARejeitar(false)}
              disabled={pendente}
              className="rounded-lg border border-banca-border px-4 py-2 text-sm font-medium text-banca-text disabled:opacity-60"
            >
              Cancelar
            </button>
          </>
        ) : (
          <>
            <button
              type="submit"
              name="accao"
              value="approved"
              disabled={pendente}
              className="rounded-lg bg-banca-success px-4 py-2 text-sm font-medium text-white disabled:opacity-60"
            >
              {pendente ? 'A aprovar…' : 'Aprovar candidatura'}
            </button>
            <button
              type="button"
              onClick={() => setARejeitar(true)}
              disabled={pendente}
              className="rounded-lg border border-banca-error/40 px-4 py-2 text-sm font-medium text-banca-error disabled:opacity-60"
            >
              Rejeitar…
            </button>
          </>
        )}
      </div>
    </form>
  );
}
