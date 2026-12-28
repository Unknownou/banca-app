"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import OrderContacts from "@/components/OrderContacts";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import { Search, ShoppingCart, Eye, XCircle, Truck, Clock, AlertTriangle } from "lucide-react";

type Order = {
  id: string;
  buyer_name: string;
  buyer_phone: string;
  delivery_address: string;
  items_subtotal: number;
  delivery_fee: number;
  total: number;
  commission: number;
  seller_net: number;
  status: string;
  created_at: string;
  paid_at: string | null;
  shipped_at: string | null;
  delivered_at: string | null;
  cancelled_at: string | null;
  seller_id: string;
};

const statusMap: Record<string, { label: string; cls: string }> = {
  pending: { label: "Pendente", cls: "bg-amber-100 text-amber-700" },
  paid: { label: "Pago", cls: "bg-blue-100 text-blue-700" },
  shipped: { label: "Enviado", cls: "bg-indigo-100 text-indigo-700" },
  delivered: { label: "Entregue", cls: "bg-green-100 text-green-700" },
  cancelled: { label: "Cancelado", cls: "bg-red-100 text-red-700" },
  refunded: { label: "Reembolsado", cls: "bg-gray-100 text-gray-700" },
};

export default function OrdersPage() {
  const [orders, setOrders] = useState<Order[]>([]);
  const [search, setSearch] = useState("");
  const [filter, setFilter] = useState("all");
  const [loading, setLoading] = useState(true);
  const [selected, setSelected] = useState<Order | null>(null);

  useLive(["purchase"], () => { fetchOrders(); });
  useEffect(() => { fetchOrders(); }, [filter]);

  async function fetchOrders() {
    setLoading(true);
    let query = supabase.from("purchase").select("*").order("created_at", { ascending: false });
    if (filter !== "all") query = query.eq("status", filter);
    const { data } = await query;
    setOrders(data || []);
    setLoading(false);
  }

  async function cancelOrder(id: string) {
    const reason = prompt("Razão do cancelamento:");
    if (!reason) return;
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("purchase").update({ status: "cancelled", cancelled_at: new Date().toISOString() }).eq("id", id).select("id");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) { alert(`Não foi possível cancelar: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: "order_cancelled", target_type: "purchase", target_id: id, details: { reason } });
    setSelected(null);
    fetchOrders();
  }

  const filtered = orders.filter((o) => o.buyer_name?.toLowerCase().includes(search.toLowerCase()) || o.buyer_phone?.includes(search) || o.id?.includes(search));

  const fmt = (n: number) => `${(n || 0).toFixed(2)} MT`;
  const fmtDate = (d: string | null) => d ? new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" }) : "—";

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Encomendas</h1>
          <p className="text-[var(--muted)] mt-1">Gestão de todas as encomendas da plataforma</p>
        </div>

        <div className="flex flex-wrap gap-3 items-center">
          <div className="relative flex-1 max-w-md">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 text-[var(--muted)]" size={18} />
            <input type="text" value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Pesquisar por nome, telefone ou ID..." className="w-full pl-10 pr-4 py-2.5 border border-[var(--border)] rounded-lg bg-white focus:outline-none focus:ring-2 focus:ring-[var(--primary)] text-sm" />
          </div>
          <div className="flex gap-2 flex-wrap">
            {[{ v: "all", l: "Todos" }, { v: "pending", l: "Pendentes" }, { v: "paid", l: "Pagos" }, { v: "shipped", l: "Enviados" }, { v: "delivered", l: "Entregues" }, { v: "cancelled", l: "Cancelados" }].map((f) => (
              <button key={f.v} onClick={() => setFilter(f.v)} className={`px-3 py-1.5 rounded-lg text-xs font-medium transition ${filter === f.v ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>{f.l}</button>
            ))}
          </div>
        </div>

        {selected && (
          <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4" onClick={() => setSelected(null)}>
            <div className="bg-white rounded-2xl max-w-lg w-full p-6 space-y-4 max-h-[90vh] overflow-y-auto" onClick={(e) => e.stopPropagation()}>
              <div className="flex justify-between items-start">
                <h2 className="text-lg font-bold">Detalhes da Encomenda</h2>
                <button onClick={() => setSelected(null)} className="text-[var(--muted)] hover:text-black"><XCircle size={20} /></button>
              </div>
              <div className="grid grid-cols-2 gap-3 text-sm">
                <div><p className="text-[var(--muted)]">Comprador</p><p className="font-medium">{selected.buyer_name}</p></div>
                <div><p className="text-[var(--muted)]">Telefone</p><p className="font-medium">{selected.buyer_phone}</p></div>
                <div><p className="text-[var(--muted)]">Subtotal</p><p className="font-medium">{fmt(selected.items_subtotal)}</p></div>
                <div><p className="text-[var(--muted)]">Taxa Entrega</p><p className="font-medium">{fmt(selected.delivery_fee)}</p></div>
                <div><p className="text-[var(--muted)]">Total</p><p className="font-semibold text-[var(--primary)]">{fmt(selected.total)}</p></div>
                <div><p className="text-[var(--muted)]">Comissão</p><p className="font-medium">{fmt(selected.commission)}</p></div>
                <div><p className="text-[var(--muted)]">Líquido Vendedor</p><p className="font-medium">{fmt(selected.seller_net)}</p></div>
                <div><p className="text-[var(--muted)]">Estado</p>{(() => { const s = statusMap[selected.status] || statusMap.pending; return <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${s.cls}`}>{s.label}</span>; })()}</div>
                <div><p className="text-[var(--muted)]">Endereço</p><p className="font-medium">{selected.delivery_address || "—"}</p></div>
                <div><p className="text-[var(--muted)]">Criada</p><p className="font-medium">{fmtDate(selected.created_at)}</p></div>
                {selected.paid_at && <div><p className="text-[var(--muted)]">Pago em</p><p className="font-medium">{fmtDate(selected.paid_at)}</p></div>}
                {selected.shipped_at && <div><p className="text-[var(--muted)]">Enviado em</p><p className="font-medium">{fmtDate(selected.shipped_at)}</p></div>}
                {selected.delivered_at && <div><p className="text-[var(--muted)]">Entregue em</p><p className="font-medium">{fmtDate(selected.delivered_at)}</p></div>}
              </div>
              <OrderContacts key={selected.id} orderId={selected.id} />
              {selected.status !== "cancelled" && selected.status !== "delivered" && (
                <button onClick={() => cancelOrder(selected.id)} className="w-full py-2.5 bg-red-600 text-white rounded-lg text-sm font-medium hover:bg-red-700 transition">Cancelar Encomenda</button>
              )}
            </div>
          </div>
        )}

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? (
            <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div>
          ) : filtered.length === 0 ? (
            <div className="p-16 text-center"><ShoppingCart className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhuma encomenda encontrada.</p></div>
          ) : (
            <table className="w-full">
              <thead><tr className="border-b border-[var(--border)] bg-gray-50">
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Comprador</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Total</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Estado</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Data</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Acções</th>
              </tr></thead>
              <tbody className="divide-y divide-[var(--border)]">
                {filtered.map((o) => {
                  const st = statusMap[o.status] || statusMap.pending;
                  return (
                    <tr key={o.id} className="hover:bg-gray-50 transition">
                      <td className="px-6 py-4"><p className="font-medium text-sm">{o.buyer_name || "—"}</p><p className="text-xs text-[var(--muted)]">{o.buyer_phone}</p></td>
                      <td className="px-6 py-4 text-sm font-medium">{fmt(o.total)}</td>
                      <td className="px-6 py-4"><span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${st.cls}`}>{st.label}</span></td>
                      <td className="px-6 py-4 text-sm text-[var(--muted)]">{fmtDate(o.created_at)}</td>
                      <td className="px-6 py-4"><button onClick={() => setSelected(o)} className="p-1.5 rounded-lg bg-blue-50 text-blue-600 hover:bg-blue-100 transition" title="Ver detalhes"><Eye size={16} /></button></td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          )}
        </div>
      </div>
    </AdminLayout>
  );
}
