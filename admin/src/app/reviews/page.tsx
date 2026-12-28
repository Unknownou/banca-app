"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import { Star, Eye, EyeOff, Trash2, AlertTriangle } from "lucide-react";

type Review = {
  id: string;
  user_id: string;
  target_type: string;
  target_id: string;
  rating: number;
  comment: string | null;
  status: string;
  removal_reason: string | null;
  reported: boolean;
  created_at: string;
};

export default function ReviewsPage() {
  const [reviews, setReviews] = useState<Review[]>([]);
  const [filter, setFilter] = useState("all");
  const [loading, setLoading] = useState(true);

  useLive(["reviews"], () => { fetch_(); });
  useEffect(() => { fetch_(); }, [filter]);

  async function fetch_() {
    setLoading(true);
    let q = supabase.from("reviews").select("*").order("created_at", { ascending: false });
    if (filter === "reported") q = q.eq("reported", true);
    else if (filter === "hidden") q = q.eq("status", "hidden");
    else if (filter === "removed") q = q.eq("status", "removed");
    const { data } = await q;
    setReviews(data || []);
    setLoading(false);
  }

  async function moderate(id: string, status: string) {
    let reason: string | null = null;
    if (status === "removed") {
      reason = prompt("Justificação da remoção:");
      if (!reason) return;
    }
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("reviews").update({ status, removal_reason: reason, removed_by: status === "removed" ? session?.user.id : null }).eq("id", id).select("id");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) { alert(`Não foi possível moderar a avaliação: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: `review_${status}`, target_type: "review", target_id: id, details: { reason } });
    fetch_();
  }

  const fmtDate = (d: string) => new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", year: "numeric" });

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Avaliações e Denúncias</h1>
          <p className="text-[var(--muted)] mt-1">Moderação de avaliações de produtos e vendedores</p>
        </div>
        <div className="flex gap-2 flex-wrap">
          {[{ v: "all", l: "Todas" }, { v: "reported", l: "Reportadas" }, { v: "hidden", l: "Ocultas" }, { v: "removed", l: "Removidas" }].map((f) => (
            <button key={f.v} onClick={() => setFilter(f.v)} className={`px-3 py-1.5 rounded-lg text-xs font-medium transition ${filter === f.v ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>{f.l}</button>
          ))}
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? (
            <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div>
          ) : reviews.length === 0 ? (
            <div className="p-16 text-center"><Star className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhuma avaliação encontrada.</p></div>
          ) : (
            <div className="divide-y divide-[var(--border)]">
              {reviews.map((r) => (
                <div key={r.id} className="p-5 hover:bg-gray-50 transition">
                  <div className="flex items-start justify-between">
                    <div className="flex-1">
                      <div className="flex items-center gap-2 mb-1">
                        <div className="flex">{[1, 2, 3, 4, 5].map((s) => <Star key={s} size={14} className={s <= r.rating ? "text-yellow-400 fill-yellow-400" : "text-gray-200"} />)}</div>
                        <span className="text-xs text-[var(--muted)] capitalize">{r.target_type}</span>
                        {r.reported && <span className="text-xs bg-red-100 text-red-600 px-2 py-0.5 rounded-full flex items-center gap-1"><AlertTriangle size={10} />Reportada</span>}
                        {r.status === "hidden" && <span className="text-xs bg-gray-100 text-gray-600 px-2 py-0.5 rounded-full">Oculta</span>}
                        {r.status === "removed" && <span className="text-xs bg-red-100 text-red-600 px-2 py-0.5 rounded-full">Removida</span>}
                      </div>
                      <p className="text-sm">{r.comment || <span className="text-[var(--muted)] italic">Sem comentário</span>}</p>
                      {r.removal_reason && <p className="text-xs text-red-500 mt-1">Razão: {r.removal_reason}</p>}
                      <p className="text-xs text-[var(--muted)] mt-1">{fmtDate(r.created_at)}</p>
                    </div>
                    <div className="flex gap-1 ml-4">
                      {r.status === "active" && (
                        <>
                          <button onClick={() => moderate(r.id, "hidden")} className="p-1.5 rounded-lg bg-gray-50 text-gray-600 hover:bg-gray-100" title="Ocultar"><EyeOff size={16} /></button>
                          <button onClick={() => moderate(r.id, "removed")} className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100" title="Remover"><Trash2 size={16} /></button>
                        </>
                      )}
                      {r.status === "hidden" && <button onClick={() => moderate(r.id, "active")} className="p-1.5 rounded-lg bg-green-50 text-green-600 hover:bg-green-100" title="Restaurar"><Eye size={16} /></button>}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </AdminLayout>
  );
}
