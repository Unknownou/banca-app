"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { ClipboardList, Search, Filter, Settings } from "lucide-react";

type AuditLog = {
  id: string;
  admin_id: string;
  action: string;
  target_type: string;
  target_id: string;
  details: any;
  created_at: string;
};

type PlatformSetting = {
  key: string;
  value: any;
  description: string | null;
  updated_at: string;
};

const actionLabels: Record<string, string> = {
  kyc_approved: "KYC aprovado",
  kyc_rejected: "KYC rejeitado",
  product_approved: "Produto aprovado",
  product_rejected: "Produto rejeitado",
  product_suspended: "Produto suspenso",
  order_cancelled: "Encomenda cancelada",
  payout_paid: "Pagamento aprovado",
  payout_failed: "Pagamento rejeitado",
  complaint_resolved: "Reclamação resolvida",
  complaint_dismissed: "Reclamação rejeitada",
  review_hidden: "Avaliação oculta",
  review_removed: "Avaliação removida",
  review_active: "Avaliação restaurada",
  ticket_resolved: "Ticket resolvido",
  ticket_in_progress: "Ticket em progresso",
  user_suspend: "Utilizador suspenso",
  user_ban: "Utilizador banido",
  user_block: "Utilizador bloqueado",
  user_reactivate: "Utilizador reactivado",
  assign_role: "Papel atribuído",
  add_admin: "Admin adicionado",
  remove_admin: "Admin removido",
  setting_updated: "Configuração alterada",
};

export default function AuditPage() {
  const [logs, setLogs] = useState<AuditLog[]>([]);
  const [settings, setSettings] = useState<PlatformSetting[]>([]);
  const [admins, setAdmins] = useState<Record<string, string>>({});
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [tab, setTab] = useState<"logs" | "settings">("logs");
  const [actionFilter, setActionFilter] = useState("all");
  const [editSetting, setEditSetting] = useState<PlatformSetting | null>(null);
  const [editValue, setEditValue] = useState("");

  useEffect(() => { load(); }, []);

  async function load() {
    setLoading(true);
    const [logRes, settRes, admRes] = await Promise.all([
      supabase.from("admin_audit_log").select("*").order("created_at", { ascending: false }).limit(500),
      supabase.from("platform_settings").select("*").order("key"),
      supabase.from("profile").select("id, full_name, phone").eq("is_admin", true),
    ]);
    setLogs(logRes.data || []);
    setSettings(settRes.data || []);
    const map: Record<string, string> = {};
    (admRes.data || []).forEach((a: any) => { map[a.id] = a.full_name || a.phone; });
    setAdmins(map);
    setLoading(false);
  }

  async function saveSetting() {
    if (!editSetting) return;
    let parsed: any;
    try { parsed = JSON.parse(editValue); } catch { parsed = editValue; }
    const { data: { session } } = await supabase.auth.getSession();
    const oldValue = editSetting.value;
    const { data: changed, error } = await supabase.from("platform_settings").update({ value: parsed, updated_by: session?.user.id, updated_at: new Date().toISOString() }).eq("key", editSetting.key).select("key");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) { alert(`Não foi possível guardar a configuração: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: "setting_updated", target_type: "setting", target_id: editSetting.key, details: { key: editSetting.key, old_value: oldValue, new_value: parsed } });
    setEditSetting(null);
    load();
  }

  const fmtDate = (d: string) => new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" });

  const uniqueActions = Array.from(new Set(logs.map((l) => l.action)));
  const filteredLogs = logs.filter((l) => {
    const matchSearch = !search || (actionLabels[l.action] || l.action).toLowerCase().includes(search.toLowerCase()) || admins[l.admin_id]?.toLowerCase().includes(search.toLowerCase()) || l.target_id?.includes(search);
    const matchAction = actionFilter === "all" || l.action === actionFilter;
    return matchSearch && matchAction;
  });

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Auditoria e Configurações</h1>
          <p className="text-[var(--muted)] mt-1">Histórico de acções administrativas e configurações da plataforma</p>
        </div>

        <div className="flex gap-2">
          {(["logs", "settings"] as const).map((t) => (
            <button key={t} onClick={() => setTab(t)} className={`px-4 py-2 rounded-lg text-sm font-medium transition ${tab === t ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>
              {t === "logs" ? "Registos de Auditoria" : "Configurações"}
            </button>
          ))}
        </div>

        {tab === "logs" && (
          <>
            <div className="flex flex-wrap gap-3 items-center">
              <div className="relative flex-1 max-w-md">
                <Search className="absolute left-3 top-1/2 -translate-y-1/2 text-[var(--muted)]" size={18} />
                <input type="text" value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Pesquisar por acção, admin ou ID..." className="w-full pl-10 pr-4 py-2.5 border border-[var(--border)] rounded-lg bg-white focus:outline-none focus:ring-2 focus:ring-[var(--primary)] text-sm" />
              </div>
              <select value={actionFilter} onChange={(e) => setActionFilter(e.target.value)} className="px-3 py-2.5 border border-[var(--border)] rounded-lg text-sm bg-white">
                <option value="all">Todas as acções</option>
                {uniqueActions.map((a) => <option key={a} value={a}>{actionLabels[a] || a}</option>)}
              </select>
            </div>

            <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
              {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : filteredLogs.length === 0 ? (
                <div className="p-16 text-center"><ClipboardList className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Sem registos de auditoria.</p></div>
              ) : (
                <table className="w-full"><thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Data</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Admin</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acção</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Alvo</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Detalhes</th>
                </tr></thead><tbody className="divide-y divide-[var(--border)]">
                  {filteredLogs.map((l) => (
                    <tr key={l.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(l.created_at)}</td>
                      <td className="px-6 py-3 text-sm font-medium">{admins[l.admin_id] || l.admin_id?.slice(0, 8)}</td>
                      <td className="px-6 py-3"><span className="text-xs bg-blue-50 text-blue-600 px-2.5 py-1 rounded-full font-medium">{actionLabels[l.action] || l.action}</span></td>
                      <td className="px-6 py-3 text-sm"><span className="text-[var(--muted)]">{l.target_type}:</span> <span className="font-mono text-xs">{l.target_id?.slice(0, 8)}</span></td>
                      <td className="px-6 py-3 text-xs text-[var(--muted)] max-w-[200px] truncate">{l.details ? JSON.stringify(l.details) : "—"}</td>
                    </tr>
                  ))}
                </tbody></table>
              )}
            </div>
          </>
        )}

        {tab === "settings" && (
          <>
            {editSetting && (
              <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4" onClick={() => setEditSetting(null)}>
                <div className="bg-white rounded-2xl max-w-md w-full p-6 space-y-4" onClick={(e) => e.stopPropagation()}>
                  <h3 className="font-semibold">Editar Configuração</h3>
                  <div>
                    <p className="text-sm font-medium font-mono">{editSetting.key}</p>
                    <p className="text-xs text-[var(--muted)] mt-0.5">{editSetting.description}</p>
                  </div>
                  <input type="text" value={editValue} onChange={(e) => setEditValue(e.target.value)} className="w-full px-3 py-2.5 border border-[var(--border)] rounded-lg text-sm font-mono focus:outline-none focus:ring-2 focus:ring-[var(--primary)]" />
                  <div className="flex gap-2">
                    <button onClick={saveSetting} className="flex-1 py-2.5 bg-[var(--primary)] text-white rounded-lg text-sm font-medium hover:opacity-90">Guardar</button>
                    <button onClick={() => setEditSetting(null)} className="flex-1 py-2.5 bg-gray-100 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-200">Cancelar</button>
                  </div>
                </div>
              </div>
            )}

            <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
              {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : (
                <div className="divide-y divide-[var(--border)]">
                  {settings.map((s) => (
                    <div key={s.key} className="p-5 flex justify-between items-center hover:bg-gray-50">
                      <div>
                        <div className="flex items-center gap-2">
                          <Settings size={14} className="text-[var(--muted)]" />
                          <p className="font-mono text-sm font-medium">{s.key}</p>
                        </div>
                        <p className="text-xs text-[var(--muted)] mt-0.5">{s.description}</p>
                        <p className="text-sm font-mono mt-1 bg-gray-50 px-2 py-1 rounded inline-block">{JSON.stringify(s.value)}</p>
                      </div>
                      <button onClick={() => { setEditSetting(s); setEditValue(JSON.stringify(s.value)); }} className="p-2 rounded-lg bg-blue-50 text-blue-600 hover:bg-blue-100 shrink-0"><Settings size={16} /></button>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </>
        )}
      </div>
    </AdminLayout>
  );
}
