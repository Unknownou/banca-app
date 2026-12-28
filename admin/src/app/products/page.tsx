"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import { Search, Package, CheckCircle, XCircle, Ban, Star } from "lucide-react";

type Product = {
  id: string;
  name: string;
  price: number;
  stock: number;
  category: string;
  active: boolean;
  approval_status: string;
  featured: boolean;
  reported_count: number;
  seller_id: string;
  created_at: string;
  photos: string[];
};

export default function ProductsPage() {
  const [products, setProducts] = useState<Product[]>([]);
  const [search, setSearch] = useState("");
  const [filter, setFilter] = useState("all");
  const [loading, setLoading] = useState(true);
  const [actionLoading, setActionLoading] = useState<string | null>(null);

  useLive(["product"], () => { fetchProducts(); });
  useEffect(() => { fetchProducts(); }, [filter]);

  async function fetchProducts() {
    setLoading(true);
    let query = supabase.from("product").select("*").order("created_at", { ascending: false });
    if (filter === "pending") query = query.eq("approval_status", "pending");
    else if (filter === "approved") query = query.eq("approval_status", "approved");
    else if (filter === "rejected") query = query.eq("approval_status", "rejected");
    else if (filter === "suspended") query = query.eq("approval_status", "suspended");
    else if (filter === "featured") query = query.eq("featured", true);
    else if (filter === "reported") query = query.gt("reported_count", 0);
    const { data } = await query;
    setProducts(data || []);
    setLoading(false);
  }

  async function handleApproval(id: string, status: string) {
    setActionLoading(id);
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("product").update({ approval_status: status, approved_by: session?.user.id }).eq("id", id).select("id");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) alert(`Não foi possível actualizar o produto: ${error?.message || "sem permissão"}`);
    else await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: `product_${status}`, target_type: "product", target_id: id, details: { status } });
    setActionLoading(null);
    fetchProducts();
  }

  async function toggleFeatured(id: string, current: boolean) {
    const { data: changed, error } = await supabase.from("product").update({ featured: !current }).eq("id", id).select("id");
    if (error || !changed?.length) alert(`Não foi possível alterar o destaque: ${error?.message || "sem permissão"}`);
    fetchProducts();
  }

  const filtered = products.filter((p) => p.name?.toLowerCase().includes(search.toLowerCase()) || p.category?.toLowerCase().includes(search.toLowerCase()));

  const statusBadge = (s: string) => {
    const map: Record<string, { label: string; cls: string }> = {
      pending: { label: "Pendente", cls: "bg-amber-100 text-amber-700" },
      approved: { label: "Aprovado", cls: "bg-green-100 text-green-700" },
      rejected: { label: "Rejeitado", cls: "bg-red-100 text-red-700" },
      suspended: { label: "Suspenso", cls: "bg-gray-100 text-gray-700" },
    };
    const cfg = map[s] || map.pending;
    return <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${cfg.cls}`}>{cfg.label}</span>;
  };

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Produtos</h1>
          <p className="text-[var(--muted)] mt-1">Moderação e gestão de produtos da plataforma</p>
        </div>
        <div className="flex flex-wrap gap-3 items-center">
          <div className="relative flex-1 max-w-md">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 text-[var(--muted)]" size={18} />
            <input type="text" value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Pesquisar produtos..." className="w-full pl-10 pr-4 py-2.5 border border-[var(--border)] rounded-lg bg-white focus:outline-none focus:ring-2 focus:ring-[var(--primary)] text-sm" />
          </div>
          <div className="flex gap-2 flex-wrap">
            {[{ v: "all", l: "Todos" }, { v: "pending", l: "Pendentes" }, { v: "approved", l: "Aprovados" }, { v: "rejected", l: "Rejeitados" }, { v: "featured", l: "Destaques" }, { v: "reported", l: "Reportados" }].map((f) => (
              <button key={f.v} onClick={() => setFilter(f.v)} className={`px-3 py-1.5 rounded-lg text-xs font-medium transition ${filter === f.v ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>{f.l}</button>
            ))}
          </div>
        </div>
        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? (
            <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div>
          ) : filtered.length === 0 ? (
            <div className="p-16 text-center"><Package className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhum produto encontrado.</p></div>
          ) : (
            <table className="w-full">
              <thead><tr className="border-b border-[var(--border)] bg-gray-50">
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Produto</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Preço</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Stock</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Categoria</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Estado</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Acções</th>
              </tr></thead>
              <tbody className="divide-y divide-[var(--border)]">
                {filtered.map((p) => (
                  <tr key={p.id} className="hover:bg-gray-50 transition">
                    <td className="px-6 py-4">
                      <div className="flex items-center gap-3">
                        {p.photos?.[0] ? <img src={p.photos[0]} alt="" className="w-10 h-10 rounded-lg object-cover" /> : <div className="w-10 h-10 rounded-lg bg-gray-100 flex items-center justify-center"><Package size={16} className="text-[var(--muted)]" /></div>}
                        <div><p className="font-medium text-sm">{p.name}</p>{p.featured && <span className="text-xs text-yellow-600">★ Destaque</span>}</div>
                      </div>
                    </td>
                    <td className="px-6 py-4 text-sm">{p.price?.toFixed(2)} MT</td>
                    <td className="px-6 py-4 text-sm"><span className={p.stock < 5 ? "text-red-600 font-semibold" : ""}>{p.stock}</span></td>
                    <td className="px-6 py-4 text-sm text-[var(--muted)]">{p.category || "—"}</td>
                    <td className="px-6 py-4">{statusBadge(p.approval_status)}</td>
                    <td className="px-6 py-4">
                      <div className="flex gap-1">
                        {p.approval_status === "pending" && (<>
                          <button onClick={() => handleApproval(p.id, "approved")} disabled={actionLoading === p.id} className="p-1.5 rounded-lg bg-green-50 text-green-600 hover:bg-green-100 transition" title="Aprovar"><CheckCircle size={16} /></button>
                          <button onClick={() => handleApproval(p.id, "rejected")} disabled={actionLoading === p.id} className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100 transition" title="Rejeitar"><XCircle size={16} /></button>
                        </>)}
                        {p.approval_status === "approved" && <button onClick={() => handleApproval(p.id, "suspended")} className="p-1.5 rounded-lg bg-gray-50 text-gray-600 hover:bg-gray-100 transition" title="Suspender"><Ban size={16} /></button>}
                        <button onClick={() => toggleFeatured(p.id, p.featured)} className={`p-1.5 rounded-lg transition ${p.featured ? "bg-yellow-50 text-yellow-600" : "bg-gray-50 text-gray-400 hover:bg-gray-100"}`} title={p.featured ? "Remover destaque" : "Destacar"}><Star size={16} /></button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>
    </AdminLayout>
  );
}
