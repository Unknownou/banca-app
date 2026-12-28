"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import { Search, MessageSquare, Eye, CheckCircle, XCircle, AlertTriangle } from "lucide-react";

type Complaint = {
  id: string;
  reporter_id: string;
  target_type: string;
  target_id: string;
  category: string;
  description: string;
  evidence_urls: string[] | null;
  status: string;
  priority: string;
  resolution: string | null;
  created_at: string;
};

const statusMap: Record<string, { label: string; cls: string }> = {
  open: { label: "Aberta", cls: "bg-amber-100 text-amber-700" },
  investigating: { label: "Em investigação", cls: "bg-blue-100 text-blue-700" },
  resolved: { label: "Resolvida", cls: "bg-green-100 text-green-700" },
  dismissed: { label: "Rejeitada", cls: "bg-gray-100 text-gray-700" },
  appealed: { label: "Em recurso", cls: "bg-purple-100 text-purple-700" },
};

const categoryMap: Record<string, string> = { fraud: "Fraude", quality: "Qualidade", delivery: "Entrega", behavior: "Comportamento", fake_review: "Avaliação falsa", other: "Outro" };
const priorityMap: Record<string, { label: string; cls: string }> = {
  low: { label: "Baixa", cls: "text-gray-500" },
  normal: { label: "Normal", cls: "text-blue-500" },
  high: { label: "Alta", cls: "text-orange-500" },
  urgent: { label: "Urgente", cls: "text-red-600 font-bold" },
};

export default function ComplaintsPage() {
  const [complaints, setComplaints] = useState<Complaint[]>([]);
  const [filter, setFilter] = useState("all");
  const [loading, setLoading] = useState(true);
  const [selected, setSelected] = useState<Complaint | null>(null);

  useLive(["complaints"], () => { fetch_(); });
  useEffect(() => { fetch_(); }, [filter]);

  async function fetch_() {
    setLoading(true);
    let q = supabase.from("complaints").select("*").order("created_at", { ascending: false });
    if (filter !== "all") q = q.eq("status", filter);
    const { data } = await q;
    setComplaints(data || []);
    setLoading(false);
  }

  async function resolve(id: string, status: "resolved" | "dismissed") {
    const resolution = prompt(status === "resolved" ? "Descrição da resolução:" : "Razão da rejeição:");
    if (!resolution) return;
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("complaints").update({ status, resolution, resolved_by: session?.user.id, resolved_at: new Date().toISOString() }).eq("id", id).select("id");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) { alert(`Não foi possível actualizar a reclamação: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: `complaint_${status}`, target_type: "complaint", target_id: id, details: { resolution } });
    setSelected(null);
    fetch_();
  }

  async function investigate(id: string) {
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("complaints").update({ status: "investigating", assigned_admin_id: session?.user.id }).eq("id", id).select("id");
    if (error || !changed?.length) { alert(`Não foi possível actualizar a reclamação: ${error?.message || "sem permissão"}`); return; }
    fetch_();
  }

  const fmtDate = (d: string) => new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", year: "numeric" });

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Reclamações e Disputas</h1>
          <p className="text-[var(--muted)] mt-1">Gestão de queixas, denúncias e disputas</p>
        </div>
        <div className="flex gap-2 flex-wrap">
          {[{ v: "all", l: "Todas" }, { v: "open", l: "Abertas" }, { v: "investigating", l: "Em investigação" }, { v: "resolved", l: "Resolvidas" }, { v: "dismissed", l: "Rejeitadas" }].map((f) => (
            <button key={f.v} onClick={() => setFilter(f.v)} className={`px-3 py-1.5 rounded-lg text-xs font-medium transition ${filter === f.v ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>{f.l}</button>
          ))}
        </div>

        {selected && (
          <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4" onClick={() => setSelected(null)}>
            <div className="bg-white rounded-2xl max-w-lg w-full p-6 space-y-4" onClick={(e) => e.stopPropagation()}>
              <h2 className="text-lg font-bold">Detalhes da Reclamação</h2>
              <div className="space-y-3 text-sm">
                <div><span className="text-[var(--muted)]">Tipo alvo:</span> <span className="font-medium capitalize">{selected.target_type}</span></div>
                <div><span className="text-[var(--muted)]">Categoria:</span> <span className="font-medium">{categoryMap[selected.category]}</span></div>
                <div><span className="text-[var(--muted)]">Prioridade:</span> <span className={priorityMap[selected.priority]?.cls}>{priorityMap[selected.priority]?.label}</span></div>
                <div><span className="text-[var(--muted)]">Descrição:</span><p className="mt-1 bg-gray-50 p-3 rounded-lg">{selected.description}</p></div>
                {selected.evidence_urls && selected.evidence_urls.length > 0 && <div><span className="text-[var(--muted)]">Evidências:</span><div className="flex gap-2 mt-1">{selected.evidence_urls.map((u, i) => <a key={i} href={u} target="_blank" className="text-blue-600 underline text-xs">Ficheiro {i + 1}</a>)}</div></div>}
                {selected.resolution && <div><span className="text-[var(--muted)]">Resolução:</span><p className="mt-1 bg-green-50 p-3 rounded-lg">{selected.resolution}</p></div>}
              </div>
              {selected.status === "open" && (
                <div className="flex gap-2">
                  <button onClick={() => investigate(selected.id)} className="flex-1 py-2.5 bg-blue-600 text-white rounded-lg text-sm font-medium hover:bg-blue-700">Investigar</button>
                  <button onClick={() => resolve(selected.id, "dismissed")} className="flex-1 py-2.5 bg-gray-200 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-300">Rejeitar</button>
                </div>
              )}
              {selected.status === "investigating" && (
                <div className="flex gap-2">
                  <button onClick={() => resolve(selected.id, "resolved")} className="flex-1 py-2.5 bg-green-600 text-white rounded-lg text-sm font-medium hover:bg-green-700">Resolver</button>
                  <button onClick={() => resolve(selected.id, "dismissed")} className="flex-1 py-2.5 bg-gray-200 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-300">Rejeitar</button>
                </div>
              )}
              <button onClick={() => setSelected(null)} className="w-full py-2 text-[var(--muted)] text-sm">Fechar</button>
            </div>
          </div>
        )}

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? (
            <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div>
          ) : complaints.length === 0 ? (
            <div className="p-16 text-center"><MessageSquare className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhuma reclamação encontrada.</p></div>
          ) : (
            <table className="w-full">
              <thead><tr className="border-b border-[var(--border)] bg-gray-50">
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Alvo</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Categoria</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Prioridade</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Estado</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Data</th>
                <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acções</th>
              </tr></thead>
              <tbody className="divide-y divide-[var(--border)]">
                {complaints.map((c) => {
                  const st = statusMap[c.status] || statusMap.open;
                  return (
                    <tr key={c.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm capitalize">{c.target_type}</td>
                      <td className="px-6 py-3 text-sm">{categoryMap[c.category] || c.category}</td>
                      <td className="px-6 py-3 text-sm"><span className={priorityMap[c.priority]?.cls}>{priorityMap[c.priority]?.label}</span></td>
                      <td className="px-6 py-3"><span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${st.cls}`}>{st.label}</span></td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(c.created_at)}</td>
                      <td className="px-6 py-3"><button onClick={() => setSelected(c)} className="p-1.5 rounded-lg bg-blue-50 text-blue-600 hover:bg-blue-100"><Eye size={16} /></button></td>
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
