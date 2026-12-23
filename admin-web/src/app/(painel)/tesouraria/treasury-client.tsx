'use client';

import { useState, useTransition } from 'react';
import {
  approveCommissionWithdrawal,
  approveRecipientChange,
  issueCommissionOtp,
  issueRecipientChangeOtp,
  requestCommissionWithdrawal,
  requestRecipientChange,
} from './actions';

type RecipientRequest = {
  id: string;
  new_receiving_phone: string;
  status: string;
  requested_by: string;
  requested_at: string;
  expires_at: string;
};

type Withdrawal = {
  id: string;
  amount_cents: number;
  status: string;
  requested_at: string;
  requested_by: string;
  approved_by: string | null;
  expires_at: string;
};

type TreasuryClientProps = {
  withdrawals: Withdrawal[];
  recipientRequests: RecipientRequest[];
  currentUserId: string;
  receivingPhone: string | null;
  canRequest: boolean;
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
}: TreasuryClientProps) {
  const [amount, setAmount] = useState('');
  const [newPhone, setNewPhone] = useState('');
  const [recipientCodes, setRecipientCodes] = useState<Record<string, string>>({});
  const [codes, setCodes] = useState<Record<string, string>>({});
  const [messages, setMessages] = useState<Record<string, string>>({});
  const [pending, startTransition] = useTransition();

  function run(id: string, task: () => Promise<unknown>, reload = true) {
    startTransition(async () => {
      try {
        await task();
        setMessages((old) => ({ ...old, [id]: 'Operação concluída com sucesso.' }));
        if (reload) window.location.reload();
      } catch (error) {
        setMessages((old) => ({
          ...old,
          [id]: error instanceof Error ? error.message : 'Erro inesperado.',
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
            action={(formData) => run('new', () => requestCommissionWithdrawal(formData))}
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
                onChange={(event) => setAmount(event.target.value)}
                className="rounded-lg border border-banca-border px-3 py-2 text-banca-text"
              />
            </label>
            <button
              disabled={pending}
              className="rounded-lg bg-banca-primary px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
            >
              {pending ? 'A processar…' : 'Criar pedido'}
            </button>
          </form>
          {messages.new ? <p role="status" className="mt-3 text-sm text-banca-muted">{messages.new}</p> : null}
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
          <p className="px-5 py-10 text-center text-sm text-banca-muted">
            Ainda não existem pedidos.
          </p>
        ) : (
          <ul className="divide-y divide-banca-border">
            {withdrawals.map((withdrawal) => {
              const isRequester = withdrawal.requested_by === currentUserId;
              const awaiting =
                withdrawal.status === 'awaiting_second_approval' &&
                new Date(withdrawal.expires_at).getTime() > Date.now();

              return (
                <li key={withdrawal.id} className="space-y-3 px-5 py-4">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <p className="font-semibold text-banca-text">
                        {(withdrawal.amount_cents / 100).toLocaleString('pt-MZ', {
                          style: 'currency',
                          currency: 'MZN',
                        })}
                      </p>
                      <p className="text-xs text-banca-muted">
                        {new Date(withdrawal.requested_at).toLocaleString('pt-MZ')} · {withdrawal.id}
                      </p>
                    </div>
                    <span className="rounded-full bg-slate-100 px-3 py-1 text-xs text-slate-700">
                      {statusLabel[withdrawal.status] ?? withdrawal.status}
                    </span>
                  </div>

                  {awaiting && !isRequester ? (
                    <div className="flex flex-wrap items-end gap-2">
                      <button
                        type="button"
                        disabled={pending}
                        onClick={() => run(withdrawal.id, () => issueCommissionOtp(withdrawal.id), false)}
                        className="rounded-lg border border-banca-primary px-3 py-2 text-sm text-banca-primary disabled:opacity-50"
                      >
                        Enviar OTP para o meu telefone
                      </button>
                      <label className="grid gap-1 text-xs text-banca-muted">
                        Código recebido
                        <input
                          value={codes[withdrawal.id] ?? ''}
                          maxLength={6}
                          inputMode="numeric"
                          autoComplete="one-time-code"
                          onChange={(event) =>
                            setCodes((old) => ({
                              ...old,
                              [withdrawal.id]: event.target.value.replace(/\D/g, ''),
                            }))
                          }
                          className="w-36 rounded-lg border border-banca-border px-3 py-2 text-sm text-banca-text"
                        />
                      </label>
                      <button
                        type="button"
                        disabled={pending || (codes[withdrawal.id] ?? '').length !== 6}
                        onClick={() =>
                          run(withdrawal.id, () =>
                            approveCommissionWithdrawal(withdrawal.id, codes[withdrawal.id]),
                          )
                        }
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
                  {messages[withdrawal.id] ? (
                    <p role="status" className="text-sm text-banca-muted">{messages[withdrawal.id]}</p>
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
          action={(formData) =>
            run('recipient-new', () =>
              requestRecipientChange(String(formData.get('new_phone') ?? '')),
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
              onChange={(event) => setNewPhone(event.target.value)}
              placeholder="+258 84 000 0000"
              className="rounded-lg border border-banca-border px-3 py-2 text-banca-text"
            />
          </label>
          <button
            disabled={pending || newPhone.replace(/\D/g, '').length < 9}
            className="rounded-lg bg-banca-primary px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
          >
            {pending ? 'A processar…' : 'Pedir alteração'}
          </button>
        </form>
        {messages['recipient-new'] ? (
          <p role="status" className="text-sm text-banca-muted">{messages['recipient-new']}</p>
        ) : null}

        {recipientRequests.length > 0 ? (
          <div className="space-y-3 border-t border-banca-border pt-4">
            <h3 className="text-sm font-semibold text-banca-text">Pedidos de alteração</h3>
            {recipientRequests.map((request) => {
              const isRequester = request.requested_by === currentUserId;
              const awaiting =
                request.status === 'awaiting_second_approval' &&
                new Date(request.expires_at).getTime() > Date.now();

              return (
                <div key={request.id} className="space-y-2 rounded-lg border border-banca-border p-3">
                  <div className="flex flex-wrap justify-between gap-2 text-sm">
                    <span className="font-medium text-banca-text">{request.new_receiving_phone}</span>
                    <span className="text-banca-muted">
                      {request.status === 'awaiting_second_approval'
                        ? 'Aguarda aprovação'
                        : request.status}
                    </span>
                  </div>

                  {awaiting && !isRequester ? (
                    <div className="flex flex-wrap items-end gap-2">
                      <button
                        type="button"
                        disabled={pending}
                        onClick={() => run(request.id, () => issueRecipientChangeOtp(request.id), false)}
                        className="rounded-lg border border-banca-primary px-3 py-2 text-sm text-banca-primary disabled:opacity-50"
                      >
                        Enviar OTP
                      </button>
                      <label className="grid gap-1 text-xs text-banca-muted">
                        Código recebido
                        <input
                          value={recipientCodes[request.id] ?? ''}
                          maxLength={6}
                          inputMode="numeric"
                          autoComplete="one-time-code"
                          onChange={(event) =>
                            setRecipientCodes((old) => ({
                              ...old,
                              [request.id]: event.target.value.replace(/\D/g, ''),
                            }))
                          }
                          className="w-32 rounded-lg border border-banca-border px-3 py-2 text-sm text-banca-text"
                        />
                      </label>
                      <button
                        type="button"
                        disabled={pending || (recipientCodes[request.id] ?? '').length !== 6}
                        onClick={() =>
                          run(request.id, () =>
                            approveRecipientChange(request.id, recipientCodes[request.id]),
                          )
                        }
                        className="rounded-lg bg-banca-primary px-3 py-2 text-sm text-white disabled:opacity-50"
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
                  {messages[request.id] ? (
                    <p role="status" className="text-sm text-banca-muted">{messages[request.id]}</p>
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
