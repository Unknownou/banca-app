"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";

type Summary = { wallets_total_cents: number; commissions_accumulated_cents: number; commission_monthly: { month: string; commission_cents: number }[] };
type Treasury = { available_cents: number; reserved_cents: number; withdrawn_cents: number };
type Settings = { receiving_phone: string | null; daily_limit_cents: number; per_withdrawal_limit_cents: number };
type Withdrawal = { id: string; amount_cents: number; destination_phone: string; status: string; requested_by: string; requested_at: string; expires_at: string; failure_reason: string | null };
type Change = { id: string; new_receiving_phone: string; status: string; requested_by: string; requested_at: string; expires_at: string };
type Movement = { id: string; source_app: string; source_operation: string; source_reference: string; gross_cents: number; commission_cents: number; status: string; created_at: string };
type Audit = { id: string; action: string; actor_id: string | null; created_at: string };

const money = (cents: number | null | undefined) =>
  `${((cents ?? 0) / 100).toLocaleString("pt-PT", { minimumFractionDigits: 2 })} MT`;
const when = (d: string) => new Date(d).toLocaleString("pt-PT");

const STATUS: Record<string, string> = {
  awaiting_second_approval: "Aguarda o segundo Super Admin",
  approved: "Aprovado, por enviar",
  processing: "Em processamento",
  completed: "Concluído",
  rejected: "Rejeitado",
  expired: "Expirado",
  failed: "Falhou",
};

// an open request past its deadline is shown as expired even before the server marks it
const statusOf = (r: { status: string; expires_at: string }) =>
  r.status === "awaiting_second_approval" && new Date(r.expires_at).getTime() <= Date.now() ? "expired" : r.status;

async function call(body: Record<string, unknown>): Promise<string | null> {
  const { data, error } = await supabase.functions.invoke("commission-treasury", { body });
  if (error) {
    // the function explains refusals in the response body
    const detail = await (error as { context?: Response }).context?.json?.().catch(() => null);
    return detail?.error ?? error.message;
  }
  return data?.error ?? null;
}

export default function TreasuryPage() {
  const [me, setMe] = useState("");
  const [summary, setSummary] = useState<Summary | null>(null);
  const [treasury, setTreasury] = useState<Treasury | null>(null);
  const [settings, setSettings] = useState<Settings | null>(null);
  const [withdrawals, setWithdrawals] = useState<Withdrawal[]>([]);
  const [changes, setChanges] = useState<Change[]>([]);
  const [movements, setMovements] = useState<Movement[]>([]);
  const [audit, setAudit] = useState<Audit[]>([]);
  const [amount, setAmount] = useState("");
  const [phone, setPhone] = useState("");
  const [codes, setCodes] = useState<Record<string, string>>({});
  const [message, setMessage] = useState("");
  const [busy, setBusy] = useState(false);

  async function load() {
    const { data: { user } } = await supabase.auth.getUser();
    setMe(user?.id ?? "");
    const staff = await supabase.rpc("banca_finance_staff_summary");
    if (staff.error) setMessage(staff.error.message);
    setSummary(staff.data);
    // refused for anyone who is not a super admin, which hides the treasury
    const t = await supabase.rpc("banca_treasury_super_admin_summary");
    setTreasury(t.error ? null : t.data);
    if (t.error) return;
    const [s, w, c, m, a] = await Promise.all([
      supabase.from("commission_treasury_settings").select("receiving_phone, daily_limit_cents, per_withdrawal_limit_cents").maybeSingle(),
      supabase.from("commission_withdrawals").select("id, amount_cents, destination_phone, status, requested_by, requested_at, expires_at, failure_reason").order("requested_at", { ascending: false }).limit(20),
      supabase.from("commission_treasury_setting_requests").select("id, new_receiving_phone, status, requested_by, requested_at, expires_at").order("requested_at", { ascending: false }).limit(5),
      supabase.from("commission_ledger").select("id, source_app, source_operation, source_reference, gross_cents, commission_cents, status, created_at").order("created_at", { ascending: false }).limit(50),
      supabase.from("commission_treasury_audit").select("id, action, actor_id, created_at").order("created_at", { ascending: false }).limit(30),
    ]);
    setSettings(s.data);
    setWithdrawals(w.data ?? []);
    setChanges(c.data ?? []);
    setMovements(m.data ?? []);
    setAudit(a.data ?? []);
  }

  useLive(["commission_withdrawals", "commission_ledger"], () => { load(); });
  useEffect(() => { load(); }, []);

  async function run(body: Record<string, unknown>, done: string) {
    setBusy(true);
    setMessage("");
    const error = await call(body);
    setMessage(error ?? done);
    await load();
    setBusy(false);
    return !error;
  }

  async function requestWithdrawal() {
    const cents = Math.round(Number(amount.replace(",", ".")) * 100);
    if (!cents || cents <= 0) return setMessage("Indique um valor válido.");
    if (!confirm(`Pedir o levantamento de ${money(cents)} para ${settings?.receiving_phone}?`)) return;
    if (await run({ action: "request", amount_cents: cents, idempotency_key: crypto.randomUUID() }, "Pedido criado. O outro Super Admin tem de o aprovar.")) setAmount("");
  }

  const approvalBox = (id: string, requestedBy: string, kind: "withdrawal" | "recipient") => {
    if (requestedBy === me) return <p className="text-sm text-gray-500">Só o outro Super Admin pode aprovar.</p>;
    const key = kind === "withdrawal" ? "withdrawal_id" : "request_id";
    return (
      <div className="flex flex-wrap items-center gap-2">
        <button disabled={busy} onClick={() => run({ action: kind === "withdrawal" ? "issue_otp" : "issue_recipient_otp", [key]: id }, "Código enviado por SMS para o seu número.")} className="px-3 py-2 rounded-lg border border-gray-300 text-sm">Enviar código</button>
        <input value={codes[id] ?? ""} onChange={(e) => setCodes({ ...codes, [id]: e.target.value.replace(/\D/g, "").slice(0, 6) })} placeholder="Código de 6 dígitos" inputMode="numeric" className="px-3 py-2 rounded-lg border border-gray-300 text-sm w-44" />
        <button disabled={busy || (codes[id] ?? "").length !== 6} onClick={() => run({ action: kind === "withdrawal" ? "approve" : "approve_recipient_change", [key]: id, otp: codes[id] }, "Aprovado pelos dois Super Admins.")} className="px-3 py-2 rounded-lg bg-blue-700 text-white text-sm disabled:opacity-50">Aprovar</button>
      </div>
    );
  };

  const card = (label: string, value: string, note: string) => (
    <div className="bg-white rounded-xl border border-gray-200 p-5">
      <p className="text-sm text-gray-500">{label}</p>
      <p className="text-2xl font-bold mt-1">{value}</p>
      <p className="text-xs text-gray-400 mt-1">{note}</p>
    </div>
  );

  return (
    <AdminLayout>
      <div className="space-y-6">
        <h1 className="text-2xl font-bold">Tesouraria</h1>
        {message && <p className="rounded-lg bg-blue-50 text-blue-900 p-3 text-sm">{message}</p>}

        <div className="grid gap-4 sm:grid-cols-2">
          {card("Total em todas as carteiras", summary ? money(summary.wallets_total_cents) : "— MT", "Visível aos funcionários activos")}
          {card("Comissões acumuladas", summary ? money(summary.commissions_accumulated_cents) : "— MT", "Visível aos funcionários activos")}
        </div>

        {!treasury ? (
          <p className="text-sm text-gray-500">O saldo, os movimentos e os levantamentos da carteira de comissões são exclusivos dos dois Super Admins.</p>
        ) : (
          <>
            <div className="grid gap-4 sm:grid-cols-3">
              {card("Disponível na carteira de comissões", money(treasury.available_cents), "Só Super Admins")}
              {card("Reservado em pedidos abertos", money(treasury.reserved_cents), "Não pode ser gasto duas vezes")}
              {card("Levantado", money(treasury.withdrawn_cents), "Confirmado pela PaySuite")}
            </div>

            <p className="rounded-lg bg-amber-50 text-amber-900 p-3 text-sm">
              Depois da aprovação do segundo Super Admin o dinheiro é enviado pela PaySuite para o número de recebimento. Mínimo 100 MT.
            </p>

            <section className="bg-white rounded-xl border border-gray-200 p-5 space-y-3">
              <h2 className="font-semibold">Pedir levantamento</h2>
              {settings?.receiving_phone ? (
                <>
                  <p className="text-sm text-gray-500">Recebe em {settings.receiving_phone}. Máximo {money(settings.per_withdrawal_limit_cents)} por pedido e {money(settings.daily_limit_cents)} por dia.</p>
                  <div className="flex gap-2">
                    <input value={amount} onChange={(e) => setAmount(e.target.value)} placeholder="Valor em MT" inputMode="decimal" className="px-3 py-2 rounded-lg border border-gray-300 text-sm" />
                    <button disabled={busy} onClick={requestWithdrawal} className="px-4 py-2 rounded-lg bg-blue-700 text-white text-sm">Pedir</button>
                  </div>
                </>
              ) : (
                <p className="text-sm text-gray-500">Defina primeiro o número de recebimento, em baixo.</p>
              )}
            </section>

            <section className="bg-white rounded-xl border border-gray-200 p-5 space-y-3">
              <h2 className="font-semibold">Levantamentos e autorizações</h2>
              {withdrawals.length === 0 && <p className="text-sm text-gray-500">Sem pedidos.</p>}
              {withdrawals.map((w) => (
                <div key={w.id} className="border border-gray-200 rounded-lg p-3 space-y-2">
                  <p className="text-sm"><b>{money(w.amount_cents)}</b> para {w.destination_phone} · {STATUS[statusOf(w)] ?? w.status}</p>
                  <p className="text-xs text-gray-400">{when(w.requested_at)} · {w.requested_by === me ? "pedido por si" : "pedido pelo outro Super Admin"}{w.failure_reason ? ` · ${w.failure_reason}` : ""}</p>
                  {statusOf(w) === "awaiting_second_approval" && approvalBox(w.id, w.requested_by, "withdrawal")}
                  {w.status === "approved" && <button disabled={busy} onClick={() => run({ action: "process_payout", withdrawal_id: w.id }, "Enviado à PaySuite.")} className="px-3 py-2 rounded-lg bg-blue-700 text-white text-sm">Enviar pela PaySuite</button>}
                  {w.status === "processing" && <button disabled={busy} onClick={() => run({ action: "reconcile_payout", withdrawal_id: w.id }, "Estado actualizado.")} className="px-3 py-2 rounded-lg border border-gray-300 text-sm">Confirmar estado na PaySuite</button>}
                </div>
              ))}
            </section>

            <section className="bg-white rounded-xl border border-gray-200 p-5 space-y-3">
              <h2 className="font-semibold">Número de recebimento</h2>
              <p className="text-sm text-gray-500">Actual: {settings?.receiving_phone ?? "não definido"}. A alteração precisa dos dois Super Admins.</p>
              <div className="flex gap-2">
                <input value={phone} onChange={(e) => setPhone(e.target.value)} placeholder="84 000 0000" inputMode="tel" className="px-3 py-2 rounded-lg border border-gray-300 text-sm" />
                <button disabled={busy || !phone} onClick={async () => { if (await run({ action: "request_recipient_change", new_phone: phone }, "Alteração pedida. O outro Super Admin tem de a aprovar.")) setPhone(""); }} className="px-4 py-2 rounded-lg border border-gray-300 text-sm">Pedir alteração</button>
              </div>
              {changes.filter((c) => statusOf(c) === "awaiting_second_approval").map((c) => (
                <div key={c.id} className="border border-gray-200 rounded-lg p-3 space-y-2">
                  <p className="text-sm">Novo número: <b>{c.new_receiving_phone}</b></p>
                  {approvalBox(c.id, c.requested_by, "recipient")}
                </div>
              ))}
            </section>

            <section className="bg-white rounded-xl border border-gray-200 p-5 overflow-x-auto">
              <h2 className="font-semibold mb-3">Movimentos de comissão</h2>
              {movements.length === 0 ? <p className="text-sm text-gray-500">Ainda não há comissões.</p> : (
                <table className="w-full text-sm">
                  <thead><tr className="text-left text-gray-500"><th>Data</th><th>Aplicação</th><th>Operação</th><th>Valor bruto</th><th>Comissão</th><th>Estado</th><th>Referência</th></tr></thead>
                  <tbody>
                    {movements.map((m) => (
                      <tr key={m.id} className="border-t border-gray-100"><td>{when(m.created_at)}</td><td>{m.source_app}</td><td>{m.source_operation}</td><td>{money(m.gross_cents)}</td><td>{money(m.commission_cents)}</td><td>{m.status}</td><td className="font-mono text-xs">{m.source_reference}</td></tr>
                    ))}
                  </tbody>
                </table>
              )}
            </section>

            <section className="bg-white rounded-xl border border-gray-200 p-5">
              <h2 className="font-semibold mb-3">Auditoria</h2>
              {audit.length === 0 && <p className="text-sm text-gray-500">Sem registos.</p>}
              {audit.map((a) => (
                <p key={a.id} className="text-sm border-t border-gray-100 py-1">{when(a.created_at)} · {a.action} · {a.actor_id === me ? "você" : a.actor_id ? "outro utilizador" : "sistema"}</p>
              ))}
            </section>
          </>
        )}
      </div>
    </AdminLayout>
  );
}
