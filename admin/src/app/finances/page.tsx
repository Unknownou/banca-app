"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import { Wallet, ArrowUpRight, ArrowDownLeft, Clock, CheckCircle, XCircle, TrendingUp, AlertTriangle, ShieldCheck, ShieldAlert } from "lucide-react";

type WalletTx = {
  id: string;
  wallet_id: string;
  type: string;
  amount_cents: number;
  fee_cents: number;
  net_amount_cents: number;
  status: string;
  phone: string;
  operator: string;
  description: string;
  paysuite_ref: string | null;
  paysuite_payment_id: string | null;
  failure_reason: string | null;
  completed_at: string | null;
  created_at: string;
};

type Payout = {
  id: string;
  purchase_id: string;
  seller_id: string;
  amount: number;
  method: string;
  phone: string;
  status: string;
  failure_reason: string | null;
  created_at: string;
};

type WebhookEvent = {
  id: string;
  event: string;
  payment_id: string | null;
  reference: string | null;
  status: string | null;
  amount: number | null;
  processed: boolean;
  process_error: string | null;
  created_at: string;
};

export default function FinancesPage() {
  const [tab, setTab] = useState<"overview" | "transactions" | "payouts" | "paysuite">("overview");
  const [transactions, setTransactions] = useState<WalletTx[]>([]);
  const [payouts, setPayouts] = useState<Payout[]>([]);
  const [events, setEvents] = useState<WebhookEvent[]>([]);
  const [stats, setStats] = useState({ totalRevenue: 0, totalCommissions: 0, pendingPayouts: 0, totalPayouts: 0 });
  const [loading, setLoading] = useState(true);
  const [txFilter, setTxFilter] = useState("all");
  const [busyId, setBusyId] = useState<string | null>(null);

  useLive(["wallet_transactions", "payout"], () => { loadAll(); });
  useEffect(() => { loadAll(); }, []);

  async function loadAll() {
    setLoading(true);
    const [txRes, payRes, ordRes, evRes] = await Promise.all([
      supabase.from("wallet_transactions").select("*").order("created_at", { ascending: false }).limit(200),
      supabase.from("payout").select("*").order("created_at", { ascending: false }).limit(200),
      supabase.from("purchase").select("total, commission, status").in("status", ["paid", "shipped", "delivered"]),
      supabase.from("paysuite_webhook_events").select("*").order("created_at", { ascending: false }).limit(100),
    ]);
    setTransactions(txRes.data || []);
    setPayouts(payRes.data || []);
    setEvents(evRes.data || []);
    const orders = ordRes.data || [];
    const totalRevenue = orders.reduce((s: number, o: any) => s + (o.total || 0), 0);
    const totalCommissions = orders.reduce((s: number, o: any) => s + (o.commission || 0), 0);
    const paidPayouts = (payRes.data || []).filter((p: Payout) => p.status === "paid");
    const pendingPayouts = (payRes.data || []).filter((p: Payout) => p.status === "pending");
    setStats({
      totalRevenue,
      totalCommissions,
      totalPayouts: paidPayouts.reduce((s: number, p: Payout) => s + (p.amount || 0), 0),
      pendingPayouts: pendingPayouts.reduce((s: number, p: Payout) => s + (p.amount || 0), 0),
    });
    setLoading(false);
  }

  async function handlePayout(id: string, action: "paid" | "failed") {
    const { data: { session } } = await supabase.auth.getSession();
    const updates: any = { status: action };
    if (action === "failed") {
      const reason = prompt("Razão da rejeição:");
      if (!reason) return;
      updates.failure_reason = reason;
    }
    const { data: changed, error } = await supabase.from("payout").update(updates).eq("id", id).select("id");
    if (error || !changed?.length) { alert(`Não foi possível actualizar o levantamento: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: `payout_${action}`, target_type: "payout", target_id: id, details: updates });
    loadAll();
  }

  // Settling moves a real balance, so it goes through an Edge Function that
  // re-checks the caller is an admin — never straight from the browser.
  async function settleTransaction(tx: WalletTx, decision: "confirm" | "reject") {
    const verb = decision === "confirm" ? "confirmar" : "rejeitar";
    const amount = decision === "confirm" && tx.type === "deposit"
      ? fmtCents(tx.net_amount_cents)
      : fmtCents(tx.amount_cents);
    if (!confirm(`Tem a certeza que quer ${verb} esta transacção de ${amount}?`)) return;

    let note = "";
    if (decision === "reject") {
      note = prompt("Motivo da rejeição:") || "";
      if (!note) return;
    }

    setBusyId(tx.id);
    try {
      const { data, error } = await supabase.functions.invoke("admin-settle-transaction", {
        body: { transaction_id: tx.id, decision, note },
      });
      if (error || !data?.success) {
        alert(`Falhou: ${data?.error || error?.message || "erro desconhecido"}`);
      } else {
        await loadAll();
      }
    } finally {
      setBusyId(null);
    }
  }

  const fmt = (n: number) => `${(n || 0).toLocaleString("pt-MZ", { minimumFractionDigits: 2 })} MT`;
  const fmtCents = (n: number) => fmt((n || 0) / 100);
  const fmtDate = (d: string) => new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" });

  const filteredTx = transactions.filter((t) => txFilter === "all" || t.type === txFilter);
  const heldEvents = events.filter((e) => !e.processed && e.process_error);
  const pendingDeposits = transactions.filter((t) => t.type === "deposit" && t.status === "pending");

  const statCards = [
    { label: "Receita Total", value: fmt(stats.totalRevenue), icon: TrendingUp, color: "bg-green-50 text-green-600" },
    { label: "Comissões BANCA", value: fmt(stats.totalCommissions), icon: Wallet, color: "bg-blue-50 text-blue-600" },
    { label: "Pagamentos Pendentes", value: fmt(stats.pendingPayouts), icon: Clock, color: "bg-amber-50 text-amber-600" },
    { label: "Total Pago", value: fmt(stats.totalPayouts), icon: CheckCircle, color: "bg-purple-50 text-purple-600" },
  ];

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Finanças</h1>
          <p className="text-[var(--muted)] mt-1">Pagamentos, comissões e movimentos financeiros</p>
        </div>

        {!loading && heldEvents.length > 0 && (
          <div className="bg-amber-50 border border-amber-200 rounded-xl p-4 flex items-start gap-3">
            <AlertTriangle className="text-amber-600 shrink-0 mt-0.5" size={20} />
            <div className="text-sm">
              <p className="font-semibold text-amber-900">{heldEvents.length} evento(s) Paysuite retido(s)</p>
              <p className="text-amber-800 mt-0.5">
                Não foi possível verificar a assinatura destes eventos, por isso nenhum saldo foi creditado.
                Configure <code className="bg-amber-100 px-1 rounded">PAYSUITE_WEBHOOK_SECRET</code> no Supabase,
                ou confirme os depósitos manualmente no separador Paysuite.
              </p>
            </div>
          </div>
        )}

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          {statCards.map((c) => (
            <div key={c.label} className="bg-white rounded-xl border border-[var(--border)] p-5">
              <div className="flex items-center gap-3">
                <div className={`w-10 h-10 rounded-lg flex items-center justify-center ${c.color}`}><c.icon size={20} /></div>
                <div><p className="text-xs text-[var(--muted)]">{c.label}</p><p className="text-lg font-bold">{loading ? "..." : c.value}</p></div>
              </div>
            </div>
          ))}
        </div>

        <div className="flex gap-2 flex-wrap">
          {(["overview", "transactions", "payouts", "paysuite"] as const).map((t) => (
            <button key={t} onClick={() => setTab(t)} className={`px-4 py-2 rounded-lg text-sm font-medium transition ${tab === t ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>
              {t === "overview" ? "Visão Geral" : t === "transactions" ? "Transacções" : t === "payouts" ? "Levantamentos" : "Paysuite"}
              {t === "paysuite" && heldEvents.length > 0 && (
                <span className="ml-2 bg-amber-500 text-white text-xs px-1.5 py-0.5 rounded-full">{heldEvents.length}</span>
              )}
            </button>
          ))}
        </div>

        {tab === "overview" && (
          <div className="bg-white rounded-xl border border-[var(--border)] p-6">
            <h3 className="font-semibold mb-4">Resumo Financeiro</h3>
            <div className="space-y-3 text-sm">
              <div className="flex justify-between py-2 border-b border-[var(--border)]"><span className="text-[var(--muted)]">Comissão por venda</span><span className="font-medium">10% da venda e 2% da entrega (a PaySuite cobra 3% no depósito)</span></div>
              <div className="flex justify-between py-2 border-b border-[var(--border)]"><span className="text-[var(--muted)]">Taxa depósito (Paysuite)</span><span className="font-medium">3%</span></div>
              <div className="flex justify-between py-2 border-b border-[var(--border)]"><span className="text-[var(--muted)]">Taxa levantamento</span><span className="font-medium">0%</span></div>
              <div className="flex justify-between py-2 border-b border-[var(--border)]"><span className="text-[var(--muted)]">Levantamento mínimo</span><span className="font-medium">100 MT</span></div>
              <div className="flex justify-between py-2 border-b border-[var(--border)]"><span className="text-[var(--muted)]">Limite diário levantamento</span><span className="font-medium">50.000 MT</span></div>
              <div className="flex justify-between py-2"><span className="text-[var(--muted)]">Depósitos à espera de confirmação</span><span className="font-medium">{loading ? "..." : pendingDeposits.length}</span></div>
            </div>
          </div>
        )}

        {tab === "transactions" && (
          <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
            <div className="p-4 border-b border-[var(--border)] flex gap-2 flex-wrap">
              {["all", "deposit", "withdrawal", "sale", "commission"].map((f) => (
                <button key={f} onClick={() => setTxFilter(f)} className={`px-3 py-1 rounded-lg text-xs font-medium transition ${txFilter === f ? "bg-[var(--primary)] text-white" : "bg-gray-100 text-[var(--muted)] hover:bg-gray-200"}`}>
                  {f === "all" ? "Todos" : f === "deposit" ? "Depósitos" : f === "withdrawal" ? "Levantamentos" : f === "sale" ? "Vendas" : "Comissões"}
                </button>
              ))}
            </div>
            {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : filteredTx.length === 0 ? (
              <div className="p-16 text-center"><Wallet className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhuma transacção encontrada.</p></div>
            ) : (
              <div className="overflow-x-auto">
              <table className="w-full">
                <thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Tipo</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Valor</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Taxa</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Líquido</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Referência</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Estado</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Data</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acções</th>
                </tr></thead>
                <tbody className="divide-y divide-[var(--border)]">
                  {filteredTx.map((t) => (
                    <tr key={t.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm">
                        <div className="flex items-center gap-2">
                          {t.type === "deposit" ? <ArrowDownLeft size={14} className="text-green-600" /> : <ArrowUpRight size={14} className="text-red-600" />}
                          <span className="capitalize">{t.type}</span>
                        </div>
                        {t.operator && <span className="text-xs text-[var(--muted)] uppercase">{t.operator}</span>}
                      </td>
                      <td className="px-6 py-3 text-sm font-medium">{fmtCents(t.amount_cents)}</td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtCents(t.fee_cents)}</td>
                      <td className="px-6 py-3 text-sm font-medium">{fmtCents(t.net_amount_cents)}</td>
                      <td className="px-6 py-3 text-xs font-mono text-[var(--muted)]">
                        {t.paysuite_ref || "—"}
                        {t.failure_reason && <p className="text-red-600 font-sans mt-0.5">{t.failure_reason}</p>}
                      </td>
                      <td className="px-6 py-3"><span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${t.status === "completed" ? "bg-green-100 text-green-700" : t.status === "failed" ? "bg-red-100 text-red-700" : "bg-amber-100 text-amber-700"}`}>{t.status}</span></td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(t.created_at)}</td>
                      <td className="px-6 py-3">
                        {t.status === "pending" && (
                          <div className="flex gap-1">
                            <button disabled={busyId === t.id} onClick={() => settleTransaction(t, "confirm")} className="p-1.5 rounded-lg bg-green-50 text-green-600 hover:bg-green-100 disabled:opacity-40" title="Confirmar manualmente"><CheckCircle size={16} /></button>
                            <button disabled={busyId === t.id} onClick={() => settleTransaction(t, "reject")} className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100 disabled:opacity-40" title="Rejeitar"><XCircle size={16} /></button>
                          </div>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
              </div>
            )}
          </div>
        )}

        {tab === "payouts" && (
          <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
            {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : payouts.length === 0 ? (
              <div className="p-16 text-center"><Wallet className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhum pagamento encontrado.</p></div>
            ) : (
              <table className="w-full">
                <thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Vendedor</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Valor</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Método</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Estado</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Data</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acções</th>
                </tr></thead>
                <tbody className="divide-y divide-[var(--border)]">
                  {payouts.map((p) => (
                    <tr key={p.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm">{p.phone || "—"}</td>
                      <td className="px-6 py-3 text-sm font-medium">{fmt(p.amount)}</td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{p.method || "mpesa"}</td>
                      <td className="px-6 py-3"><span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${p.status === "paid" ? "bg-green-100 text-green-700" : p.status === "failed" ? "bg-red-100 text-red-700" : "bg-amber-100 text-amber-700"}`}>{p.status}</span></td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(p.created_at)}</td>
                      <td className="px-6 py-3">
                        {p.status === "pending" && (
                          <div className="flex gap-1">
                            <button onClick={() => handlePayout(p.id, "paid")} className="p-1.5 rounded-lg bg-green-50 text-green-600 hover:bg-green-100" title="Aprovar"><CheckCircle size={16} /></button>
                            <button onClick={() => handlePayout(p.id, "failed")} className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100" title="Rejeitar"><XCircle size={16} /></button>
                          </div>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </div>
        )}

        {tab === "paysuite" && (
          <div className="space-y-4">
            <div className="bg-white rounded-xl border border-[var(--border)] p-6">
              <h3 className="font-semibold mb-1">Integração Paysuite</h3>
              <p className="text-sm text-[var(--muted)] mb-4">Eventos recebidos no webhook. Um evento só credita saldo depois de a assinatura ser verificada.</p>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 text-sm">
                <div className="rounded-lg bg-gray-50 p-3">
                  <p className="text-xs text-[var(--muted)]">Eventos recebidos</p>
                  <p className="text-lg font-bold">{loading ? "..." : events.length}</p>
                </div>
                <div className="rounded-lg bg-green-50 p-3">
                  <p className="text-xs text-green-700">Processados</p>
                  <p className="text-lg font-bold text-green-700">{loading ? "..." : events.filter((e) => e.processed).length}</p>
                </div>
                <div className="rounded-lg bg-amber-50 p-3">
                  <p className="text-xs text-amber-700">Retidos / com erro</p>
                  <p className="text-lg font-bold text-amber-700">{loading ? "..." : heldEvents.length}</p>
                </div>
              </div>
            </div>

            <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
              {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : events.length === 0 ? (
                <div className="p-16 text-center"><Wallet className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Ainda não foi recebido nenhum evento do Paysuite.</p></div>
              ) : (
                <div className="overflow-x-auto">
                <table className="w-full">
                  <thead><tr className="border-b border-[var(--border)] bg-gray-50">
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Evento</th>
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Referência</th>
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Valor</th>
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Processado</th>
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Data</th>
                  </tr></thead>
                  <tbody className="divide-y divide-[var(--border)]">
                    {events.map((e) => (
                      <tr key={e.id} className="hover:bg-gray-50">
                        <td className="px-6 py-3 text-sm font-medium">{e.event}</td>
                        <td className="px-6 py-3 text-xs font-mono text-[var(--muted)]">{e.reference || e.payment_id || "—"}</td>
                        <td className="px-6 py-3 text-sm">{e.amount != null ? fmt(e.amount) : "—"}</td>
                        <td className="px-6 py-3">
                          {e.processed ? (
                            <span className="inline-flex items-center gap-1 text-xs font-semibold text-green-700"><ShieldCheck size={14} /> sim</span>
                          ) : (
                            <div>
                              <span className="inline-flex items-center gap-1 text-xs font-semibold text-amber-700"><ShieldAlert size={14} /> não</span>
                              {e.process_error && <p className="text-xs text-[var(--muted)] mt-0.5 max-w-xs">{e.process_error}</p>}
                            </div>
                          )}
                        </td>
                        <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(e.created_at)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
                </div>
              )}
            </div>
          </div>
        )}
      </div>
    </AdminLayout>
  );
}
