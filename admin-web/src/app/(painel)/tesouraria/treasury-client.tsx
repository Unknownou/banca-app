'use client';

import { unstable_rethrow } from 'next/navigation';
import { useState, useTransition } from 'react';
import type { ActionResult } from '@/lib/types';
import {
  approveCommissionWithdrawal,
  issueCommissionOtp,
  requestCommissionWithdrawal,
  requestRecipientChange,
  issueRecipientChangeOtp,
  approveRecipientChange,
  reconcileCommissionPayout,
} from './actions';

type Withdrawal = {
  id: string;
  amount_cents: number;
  status: string;
  requested_at: string;
  requested_by: string;
  approved_by: string | null;
  expires_at: string;
};
type RecipientRequest = {
  id: string;
  new_receiving_phone: string;
  status: string;
  requested_by: string;
  requested_at: string;
  expires_at: string;
};

const statusLabel: Record<string, string> = {
  awaiting_second_approval: 'À espera do segundo Super Admin',
  approved: 'Aprovado — processamento PaySuite pendente',
  processing: 'Em processamento',
  completed: 'Concluído',
  rejected: 'Rejeitado',
  expired: 'Expirado',
  failed: 'Falhou',
};

export function TreasuryClient({
  withdrawals,
  recipientRequests,
  currentUserId,
  receivingPhone,
  canRequest,
}: {
  withdrawals: Withdrawal[];
  recipientRequests: RecipientRequest[];
  currentUserId: string;
  receivingPhone: string | null;
  canRequest: boolean;
}) {
  const [amount, setAmount] = useState('');
  const [newPhone, setNewPhone] = useState('');
  const [codes, setCodes] = useState<Record<string, string>>({});
  const [recipientCodes, setRecipientCodes] = useState<Record<string, string>>({});
  const [messages, setMessages] = useState<Record<string, string>>({});
  const [pending, startTransition] = useTransition();

  function run(id: string, task: () => Promise<ActionResult>, reload = true) {
    startTransition(async () => {
      try {
        const { error } = await task();
        setMessages((old) => ({ ...old, [id]: error ?? '' }));
        if (!error && reload) window.location.reload();
      } catch (error) {
        unstable_rethrow(error);
        // Sem resposta não se sabe se a operação ficou feita.
        setMessages((old) => ({
          ...old,
          [id]: 'Erro inesperado. Recarregue a página e confirme o estado antes de repetir.',
        }));
      }
    });
  }

  return (
    <div className="space-y-6">
      {canRequest ? (
        <section className="rounded-xl border border-banca-border bg-white p-5">
          <h2 className="font-semibold text-banca-text">Solicitar levantamento</h2>
          <p className="mt-1 text-sm text-banca-muted">
            O pedido exige aprovação do outro Super Admin. Não envia dinheiro nesta fase.
          </p>
          <form
            action={(fd) => run('new', () => requestCommissionWithdrawal(fd))}
            className="mt-4 flex flex-wrap items-end gap-3"
          >
            <label className="grid gap-1 text-sm text-banca-muted">
              Montante (MT)
              <input
                name="amount"
                type="number"
                min="1"
                step="0.01"
                required
                value={amount}
                onChange={(e) => setAmount(e.target.value)}
                className="rounded-lg border border-banca-border px-3 py-2 text-banca-text"
              />
            </label>
            <button
              disabled={pending}
              className="rounded-lg bg-banca-primary px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
            >
              Criar pedido
            </button>
          </form>
          {messages.new ? <p className="mt-3 text-sm text-banca-muted">{messages.new}</p> : null}
        </section>
      ) : null}

      <section className="rounded-xl border border-banca-border bg-white">
        <div className="border-b border-banca-border px-5 py-4">
          <h2 className="font-semibold text-banca-text">Pedidos de levantamento</h2>
          <p className="text-sm text-banca-muted">
            Apenas os dois Super Admins podem consultar esta lista.
          </p>
        </div>
        {withdrawals.length === 0 ? (
          <p className="px-5 py-10 text-center text-sm text-banca-muted">Ainda não existem pedidos.</p>
        ) : (
          <ul className="divide-y divide-banca-border">
            {withdrawals.map((w) => {
              const isRequester = w.requested_by === currentUserId;
              const awaiting =
                w.status === 'awaiting_second_approval' &&
                new Date(w.expires_at).getTime() > Date.now();
              return (
                <li key={w.id} className="space-y-3 px-5 py-4">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <p className="font-semibold text-banca-text">
                        {(w.amount_cents / 100).toLocaleString('pt-MZ', {
                          style: 'currency',
                          currency: 'MZN',
                        })}
                      </p>
                      <p className="text-xs text-banca-muted">
                        {new Date(w.requested_at).toLocaleString('pt-MZ')} · {w.id}
                      </p>
                    </div>
                    <span className="rounded-full bg-slate-100 px-3 py-1 text-xs text-slate-700">
                      {statusLabel[w.status] ?? w.status}
                    </span>
                  </div>
                  {awaiting && !isRequester ? (
                    <div className="flex flex-wrap items-end gap-2">
                      <button
                        type="button"
                        disabled={pending}
                        onClick={() => run(w.id, () => issueCommissionOtp(w.id), false)}
                        className="rounded-lg border border-banca-primary px-3 py-2 text-sm text-banca-primary disabled:opacity-50"
                      >
                        Enviar OTP para o meu telefone
                      </button>
                      <label className="grid gap-1 text-xs text-banca-muted">
                        Código recebido
                        <input
                          value={codes[w.id] ?? ''}
                          maxLength={6}
                          inputMode="numeric"
                          onChange={(e) =>
                            setCodes((old) => ({
                              ...old,
                              [w.id]: e.target.value.replace(/\D/g, ''),
                            }))
                          }
                          className="w-36 rounded-lg border border-banca-border px-3 py-2 text-sm text-banca-text"
                        />
                      </label>
                      <button
                        type="button"
                        disabled={pending || (codes[w.id] ?? '').length !== 6}
                        onClick={() => run(w.id, () => approveCommissionWithdrawal(w.id, codes[w.id]))}
                        className="rounded-lg bg-banca-primary px-3 py-2 text-sm text-white disabled:opacity-50"
                      >
                        Aprovar pedido
                      </button>
                    </div>
                  ) : null}
                  {awaiting && isRequester ? (
                    <p className="text-xs text-banca-muted">
                      Aguarda o outro Super Admin. Não podes aprovar o teu próprio pedido.
                    </p>
                  ) : null}
                  {w.status === 'approved' ? (
                    <p className="text-xs text-amber-700">
                      Aprovado pelos dois Super Admins. Envio PaySuite bloqueado até validação do endpoint e idempotência. Não clique nem repita o pagamento.
                    </p>
                  ) : null}
                  {w.status === 'processing' ? (
                    <button
                      type="button"
                      disabled={pending}
                      onClick={() => run(w.id, () => reconcileCommissionPayout(w.id))}
                      className="rounded-lg border border-banca-primary px-3 py-2 text-sm text-banca-primary disabled:opacity-50"
                    >
                      Consultar estado no PaySuite
                    </button>
                  ) : null}
                  {messages[w.id] ? (
                    <p className="text-sm text-banca-muted">{messages[w.id]}</p>
                  ) : null}
                </li>
              );
            })}
          </ul>
        )}
      </section>

      <section className="space-y-4 rounded-xl border border-banca-border bg-white p-5">
        <div>
          <h2 className="font-semibold text-banca-text">Destinatário das comissões</h2>
          <p className="mt-1 text-sm text-banca-muted">
            Actual: {receivingPhone ?? 'Por configurar'}. Qualquer alteração exige dois Super Admins e OTP.
          </p>
        </div>
        <form
          action={(fd) =>
            run('recipient-new', () =>
              requestRecipientChange(String(fd.get('new_phone') ?? '')),
            )
          }
          className="flex flex-wrap items-end gap-3"
        >
          <label className="grid gap-1 text-sm text-banca-muted">
            Novo número M-Pesa / e-Mola / mKesh
            <input
              name="new_phone"
              type="tel"
              required
              minLength={9}
              maxLength={16}
              value={newPhone}
              onChange={(e) => setNewPhone(e.target.value)}
              placeholder="+258 84 000 0000"
              className="rounded-lg border border-banca-border px-3 py-2 text-banca-text"
            />
          </label>
          <button
            disabled={pending || newPhone.replace(/\D/g, '').length < 9}
            className="rounded-lg bg-banca-primary px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
          >
            Pedir alteração
          </button>
        </form>
        {messages['recipient-new'] ? (
          <p className="text-sm text-banca-muted">{messages['recipient-new']}</p>
        ) : null}

        {recipientRequests.length > 0 ? (
          <div className="space-y-3 border-t border-banca-border pt-4">
            <h3 className="text-sm font-semibold text-banca-text">Pedidos de alteração</h3>
            {recipientRequests.map((r) => {
              const isRequester = r.requested_by === currentUserId;
              const awaiting =
                r.status === 'awaiting_second_approval' &&
                new Date(r.expires_at).getTime() > Date.now();
              return (
                <div key={r.id} className="space-y-2 rounded-lg border border-banca-border p-3">
                  <div className="flex flex-wrap justify-between gap-2 text-sm">
                    <span className="font-medium text-banca-text">{r.new_receiving_phone}</span>
                    <span className="text-banca-muted">
                      {r.status === 'awaiting_second_approval' ? 'Aguarda aprovação' : r.status}
                    </span>
                  </div>
                  {awaiting && !isRequester ? (
                    <div className="flex flex-wrap items-end gap-2">
                      <button
                        type="button"
                        disabled={pending}
                        onClick={() => run(r.id, () => issueRecipientChangeOtp(r.id), false)}
                        className="rounded-lg border border-banca-primary px-3 py-2 text-sm text-banca-primary"
                      >
                        Enviar OTP
                      </button>
                      <label className="grid gap-1 text-xs text-banca-muted">
                        Código recebido
                        <input
                          value={recipientCodes[r.id] ?? ''}
                          maxLength={6}
                          inputMode="numeric"
                          onChange={(e) =>
                            setRecipientCodes((old) => ({
                              ...old,
                              [r.id]: e.target.value.replace(/\D/g, ''),
                            }))
                          }
                          className="w-32 rounded-lg border border-banca-border px-3 py-2 text-sm text-banca-text"
                        />
                      </label>
                      <button
                        type="button"
                        disabled={pending || (recipientCodes[r.id] ?? '').length !== 6}
                        onClick={() =>
                          run(r.id, () => approveRecipientChange(r.id, recipientCodes[r.id]))
                        }
                        className="rounded-lg bg-banca-primary px-3 py-2 text-sm text-white"
                      >
                        Confirmar alteração
                      </button>
                    </div>
                  ) : null}
                  {awaiting && isRequester ? (
                    <p className="text-xs text-banca-muted">
                      O outro Super Admin deve confirmar esta alteração.
                    </p>
                  ) : null}
                  {messages[r.id] ? (
                    <p className="text-sm text-banca-muted">{messages[r.id]}</p>
                  ) : null}
                </div>
              );
            })}
          </div>
        ) : null}
      </section>

      <p className="text-xs text-banca-muted">
        A aprovação dupla autoriza o pedido, mas o envio PaySuite permanece desactivado até reconciliação e testes de pagamento.
      </p>
    </div>
  );
}
