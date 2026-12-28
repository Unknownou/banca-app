"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";

type Coupon = {
  id: string; code: string; discount_type: string; discount_value: number; min_purchase: number | null;
  max_discount: number | null; max_uses: number | null; used_count: number; per_user_limit: number;
  valid_until: string | null; active: boolean; approval_status: string; seller_id: string | null;
  platform_share: number; welcome_only: boolean;
};
type Promo = { id: string; promo_price: number; original_price: number; status: string; ends_at: string; product: { name: string } | null };
type Order = { coupon_id: string; discount: number; status: string };

const EMPTY = {
  code: "", discount_type: "percentage", discount_value: "", min_purchase: "0", max_discount: "",
  max_uses: "100", per_user_limit: "1", days: "7", welcome_only: false,
};
const STATUS: Record<string, string> = { pending: "Aguarda aprovação", approved: "Aprovado", rejected: "Recusado", suspended: "Suspenso" };

export default function CouponsPage() {
  const [coupons, setCoupons] = useState<Coupon[]>([]);
  const [promos, setPromos] = useState<Promo[]>([]);
  const [orders, setOrders] = useState<Order[]>([]);
  const [form, setForm] = useState(EMPTY);
  const [error, setError] = useState("");

  async function load() {
    const [c, p, o] = await Promise.all([
      supabase.from("coupons").select("*").order("created_at", { ascending: false }),
      supabase.from("promotions").select("*, product(name)").order("created_at", { ascending: false }).limit(100),
      supabase.from("purchase").select("coupon_id, discount, status").not("coupon_id", "is", null),
    ]);
    setError(c.error?.message || p.error?.message || o.error?.message || "");
    setCoupons((c.data as Coupon[]) || []);
    setPromos((p.data as Promo[]) || []);
    setOrders((o.data as Order[]) || []);
  }
  useLive(["coupons", "promotions"], () => { load(); });
  useEffect(() => { load(); }, []);

  async function audit(action: string, id: string) {
    const { data } = await supabase.auth.getSession();
    await supabase.from("admin_audit_log").insert({ admin_id: data.session?.user.id, action, target_type: "coupon", target_id: id });
  }

  async function update(c: Coupon, values: Partial<Coupon>, action: string) {
    const { data: changed, error } = await supabase.from("coupons").update(values).eq("id", c.id).select("id");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) return setError(error?.message || "Sem permissão para alterar este cupão.");
    await audit(action, c.id);
    load();
  }

  async function create(e: React.FormEvent) {
    e.preventDefault();
    const value = form.discount_type === "free_delivery" ? 0 : Number(form.discount_value);
    if (form.code.trim().length < 3 || !(value >= 0)) return setError("Indique o código e o desconto.");
    const { data, error } = await supabase.from("coupons").insert({
      code: form.code, discount_type: form.discount_type, discount_value: value,
      min_purchase: Number(form.min_purchase) || 0, max_discount: Number(form.max_discount) || null,
      max_uses: Number(form.max_uses) || null, per_user_limit: Number(form.per_user_limit) || 1,
      welcome_only: form.welcome_only,
      valid_until: new Date(Date.now() + (Number(form.days) || 7) * 86400000).toISOString(),
    }).select("id").single();
    if (error) return setError(error.message);
    await audit("coupon_created", data.id);
    setForm(EMPTY);
    load();
  }

  const cost = (id: string) => orders.filter((o) => o.coupon_id === id && o.status !== "cancelled").reduce((s, o) => s + Number(o.discount), 0);
  const input = "w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm";
  const fields: [keyof typeof EMPTY, string][] = [
    ["code", "Código"], ["discount_value", "Desconto (% ou MT)"], ["min_purchase", "Compra mínima (MT)"],
    ["max_discount", "Desconto máximo (MT)"], ["max_uses", "Quantidade"], ["per_user_limit", "Por comprador"], ["days", "Validade (dias)"],
  ];

  return (
    <AdminLayout>
      <div className="space-y-6">
        <h1 className="text-2xl font-bold">Cupões e descontos</h1>
        {error && <p className="text-sm text-red-600">{error}</p>}

        <form onSubmit={create} className="bg-white rounded-xl border border-[var(--border)] p-5 space-y-3">
          <h2 className="font-semibold">Novo cupão da BANCA</h2>
          <div className="grid gap-3 sm:grid-cols-4">
            <label className="text-sm">Tipo
              <select className={input} value={form.discount_type} onChange={(e) => setForm({ ...form, discount_type: e.target.value })}>
                <option value="percentage">Percentagem</option>
                <option value="fixed">Valor fixo</option>
                <option value="free_delivery">Entrega grátis</option>
              </select>
            </label>
            {fields.map(([key, label]) => (
              <label key={key} className="text-sm">{label}
                <input className={input} value={form[key] as string} onChange={(e) => setForm({ ...form, [key]: e.target.value })} />
              </label>
            ))}
          </div>
          <label className="text-sm flex gap-2 items-center">
            <input type="checkbox" checked={form.welcome_only} onChange={(e) => setForm({ ...form, welcome_only: e.target.checked })} />
            Só para a primeira compra
          </label>
          <p className="text-xs text-[var(--muted)]">A plataforma paga o desconto a partir da comissão, até 7% do valor da encomenda (fica sempre com pelo menos 3%).</p>
          <button className="px-4 py-2 rounded-lg bg-[var(--primary)] text-white text-sm font-medium">Criar cupão</button>
        </form>

        <div className="bg-white rounded-xl border border-[var(--border)] overflow-x-auto">
          <table className="w-full text-sm">
            <thead><tr className="bg-gray-50 text-left">{["Código", "Quem paga", "Desconto", "Uso", "Custo dos descontos", "Estado", "Acções"].map((h) => <th key={h} className="px-4 py-3">{h}</th>)}</tr></thead>
            <tbody>
              {coupons.map((c) => (
                <tr key={c.id} className="border-t border-[var(--border)]">
                  <td className="px-4 py-3 font-medium">{c.code}</td>
                  <td className="px-4 py-3">{!c.seller_id ? "BANCA" : c.platform_share > 0 ? `Partilhado (${c.platform_share}% BANCA)` : "Vendedor"}</td>
                  <td className="px-4 py-3">{c.discount_type === "percentage" ? `${c.discount_value}%` : c.discount_type === "fixed" ? `${c.discount_value} MT` : "Entrega grátis"}</td>
                  <td className="px-4 py-3">{c.used_count}{c.max_uses ? ` / ${c.max_uses}` : ""}</td>
                  <td className="px-4 py-3">{cost(c.id).toLocaleString("pt-MZ")} MT</td>
                  <td className="px-4 py-3">{STATUS[c.approval_status]}{!c.active && " (inactivo)"}</td>
                  <td className="px-4 py-3 space-x-2 whitespace-nowrap">
                    {c.approval_status !== "approved" && <button className="text-green-700" onClick={() => update(c, { approval_status: "approved" }, "coupon_approved")}>Aprovar</button>}
                    {c.approval_status === "pending" && <button className="text-red-700" onClick={() => update(c, { approval_status: "rejected" }, "coupon_rejected")}>Recusar</button>}
                    {c.approval_status === "approved" && <button className="text-amber-700" onClick={() => update(c, { approval_status: "suspended" }, "coupon_suspended")}>Suspender</button>}
                    {c.seller_id && <button className="text-blue-700" onClick={() => {
                      const v = Number(prompt("Percentagem do desconto paga pela BANCA (0-100):", String(c.platform_share)));
                      if (v >= 0 && v <= 100) update(c, { platform_share: v }, "coupon_share");
                    }}>Partilhar custo</button>}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {coupons.length === 0 && <p className="p-8 text-center text-[var(--muted)]">Ainda não há cupões.</p>}
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] p-5">
          <h2 className="font-semibold mb-3">Promoções dos vendedores</h2>
          {promos.length === 0 && <p className="text-sm text-[var(--muted)]">Ainda não há promoções.</p>}
          {promos.map((p) => (
            <div key={p.id} className="flex justify-between border-t border-[var(--border)] py-2 text-sm">
              <span>{p.product?.name}: {p.original_price} → {p.promo_price} MT ({p.status})</span>
              {["scheduled", "active"].includes(p.status) && (
                <button className="text-red-700" onClick={async () => {
                  const { error } = await supabase.rpc("stop_promotion", { p_id: p.id });
                  if (error) setError(error.message); else load();
                }}>Suspender</button>
              )}
            </div>
          ))}
        </div>
      </div>
    </AdminLayout>
  );
}
