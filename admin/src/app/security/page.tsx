"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { ShieldAlert, AlertTriangle, Eye, Ban, UserX, RefreshCw } from "lucide-react";

type SecurityLog = {
  id: string;
  user_id: string | null;
  event_type: string;
  ip_address: string | null;
  user_agent: string | null;
  details: any;
  severity: string;
  created_at: string;
};

type UserAction = {
  id: string;
  user_id: string;
  admin_id: string;
  action: string;
  reason: string;
  expires_at: string | null;
  appeal_text: string | null;
  appeal_status: string | null;
  created_at: string;
};

const severityMap: Record<string, { label: string; cls: string }> = {
  info: { label: "Info", cls: "bg-blue-100 text-blue-700" },
  warning: { label: "Aviso", cls: "bg-amber-100 text-amber-700" },
  critical: { label: "Crítico", cls: "bg-red-100 text-red-700" },
};

const eventLabels: Record<string, string> = {
  login: "Login", login_failed: "Login falhado", password_change: "Mudança de senha", suspicious_activity: "Actividade suspeita", multiple_accounts: "Contas múltiplas", fraud_attempt: "Tentativa de fraude", session_blocked: "Sessão bloqueada",
};

const actionLabels: Record<string, string> = {
  suspend: "Suspender", ban: "Banir", block: "Bloquear", reactivate: "Reactivar", warn: "Aviso", request_docs: "Pedir documentos", re_kyc: "Re-KYC", mark_suspicious: "Marcar suspeito",
};

export default function SecurityPage() {
  const [tab, setTab] = useState<"logs" | "actions" | "users">("logs");
  const [logs, setLogs] = useState<SecurityLog[]>([]);
  const [actions, setActions] = useState<UserAction[]>([]);
  const [users, setUsers] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [sevFilter, setSevFilter] = useState("all");

  useEffect(() => { loadAll(); }, []);

  async function loadAll() {
    setLoading(true);
    const [logRes, actRes, usrRes] = await Promise.all([
      supabase.from("security_logs").select("*").order("created_at", { ascending: false }).limit(200),
      supabase.from("user_actions").select("*").order("created_at", { ascending: false }).limit(200),
      supabase.from("profile").select("*").in("status", ["suspended", "banned", "blocked"]),
    ]);
    setLogs(logRes.data || []);
    setActions(actRes.data || []);
    setUsers(usrRes.data || []);
    setLoading(false);
  }

  async function applyAction(userId: string, action: string) {
    const reason = prompt(`Razão para ${actionLabels[action]?.toLowerCase() || action}:`);
    if (!reason) return;
    const { data: { session } } = await supabase.auth.getSession();
    const status = ({ suspend: "suspended", ban: "banned", block: "blocked", reactivate: "active" } as Record<string, string>)[action];
    if (status) {
      const { data: changed, error } = await supabase.from("profile").update({ status }).eq("id", userId).select("id");
      if (error || !changed?.length) { alert(`Não foi possível alterar a conta: ${error?.message || "sem permissão"}`); return; }
    }
    const { error: recordError } = await supabase.from("user_actions").insert({ user_id: userId, admin_id: session?.user.id, action, reason });
    if (recordError) {
      alert(`Não foi possível registar a acção: ${recordError.message}`);
      // without a status change nothing happened, so there is nothing to audit
      if (!status) return;
    }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: `user_${action}`, target_type: "user", target_id: userId, details: { reason } });
    loadAll();
  }

  const fmtDate = (d: string) => new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" });
  const filteredLogs = sevFilter === "all" ? logs : logs.filter((l) => l.severity === sevFilter);

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Segurança e Fraude</h1>
          <p className="text-[var(--muted)] mt-1">Monitoramento de segurança, contas suspeitas e acções administrativas</p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
          <div className="bg-white rounded-xl border border-[var(--border)] p-5 flex items-center gap-3">
            <div className="w-10 h-10 rounded-lg bg-red-50 text-red-600 flex items-center justify-center"><AlertTriangle size={20} /></div>
            <div><p className="text-xs text-[var(--muted)]">Alertas críticos</p><p className="text-lg font-bold">{logs.filter((l) => l.severity === "critical").length}</p></div>
          </div>
          <div className="bg-white rounded-xl border border-[var(--border)] p-5 flex items-center gap-3">
            <div className="w-10 h-10 rounded-lg bg-amber-50 text-amber-600 flex items-center justify-center"><ShieldAlert size={20} /></div>
            <div><p className="text-xs text-[var(--muted)]">Contas restritas</p><p className="text-lg font-bold">{users.length}</p></div>
          </div>
          <div className="bg-white rounded-xl border border-[var(--border)] p-5 flex items-center gap-3">
            <div className="w-10 h-10 rounded-lg bg-blue-50 text-blue-600 flex items-center justify-center"><Eye size={20} /></div>
            <div><p className="text-xs text-[var(--muted)]">Acções recentes</p><p className="text-lg font-bold">{actions.length}</p></div>
          </div>
        </div>

        <div className="flex gap-2">
          {(["logs", "actions", "users"] as const).map((t) => (
            <button key={t} onClick={() => setTab(t)} className={`px-4 py-2 rounded-lg text-sm font-medium transition ${tab === t ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>
              {t === "logs" ? "Logs de Segurança" : t === "actions" ? "Acções" : "Contas Restritas"}
            </button>
          ))}
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : (
            <>
              {tab === "logs" && (<>
                <div className="p-4 border-b border-[var(--border)] flex gap-2">
                  {["all", "info", "warning", "critical"].map((s) => (
                    <button key={s} onClick={() => setSevFilter(s)} className={`px-3 py-1 rounded-lg text-xs font-medium transition ${sevFilter === s ? "bg-[var(--primary)] text-white" : "bg-gray-100 text-[var(--muted)]"}`}>{s === "all" ? "Todos" : severityMap[s]?.label}</button>
                  ))}
                </div>
                {filteredLogs.length === 0 ? <div className="p-16 text-center"><ShieldAlert className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Sem registos de segurança.</p></div> : (
                  <table className="w-full"><thead><tr className="border-b border-[var(--border)] bg-gray-50">
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Evento</th>
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Severidade</th>
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">IP</th>
                    <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Data</th>
                  </tr></thead><tbody className="divide-y divide-[var(--border)]">
                    {filteredLogs.map((l) => { const sev = severityMap[l.severity] || severityMap.info; return (
                      <tr key={l.id} className="hover:bg-gray-50">
                        <td className="px-6 py-3 text-sm">{eventLabels[l.event_type] || l.event_type}</td>
                        <td className="px-6 py-3"><span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${sev.cls}`}>{sev.label}</span></td>
                        <td className="px-6 py-3 text-sm text-[var(--muted)] font-mono">{l.ip_address || "—"}</td>
                        <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(l.created_at)}</td>
                      </tr>
                    ); })}
                  </tbody></table>
                )}
              </>)}

              {tab === "actions" && (actions.length === 0 ? <div className="p-16 text-center"><ShieldAlert className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Sem acções registadas.</p></div> : (
                <table className="w-full"><thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acção</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Razão</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Recurso</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Data</th>
                </tr></thead><tbody className="divide-y divide-[var(--border)]">
                  {actions.map((a) => (
                    <tr key={a.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm font-medium">{actionLabels[a.action] || a.action}</td>
                      <td className="px-6 py-3 text-sm">{a.reason}</td>
                      <td className="px-6 py-3 text-sm">{a.appeal_status ? <span className={`text-xs px-2 py-0.5 rounded-full ${a.appeal_status === "accepted" ? "bg-green-100 text-green-700" : a.appeal_status === "rejected" ? "bg-red-100 text-red-700" : "bg-amber-100 text-amber-700"}`}>{a.appeal_status}</span> : "—"}</td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(a.created_at)}</td>
                    </tr>
                  ))}
                </tbody></table>
              ))}

              {tab === "users" && (users.length === 0 ? <div className="p-16 text-center"><UserX className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Sem contas restritas.</p></div> : (
                <table className="w-full"><thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Utilizador</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Telefone</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Estado</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acções</th>
                </tr></thead><tbody className="divide-y divide-[var(--border)]">
                  {users.map((u) => (
                    <tr key={u.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm font-medium">{u.full_name || "—"}</td>
                      <td className="px-6 py-3 text-sm">{u.phone}</td>
                      <td className="px-6 py-3"><span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${u.status === "suspended" ? "bg-amber-100 text-amber-700" : u.status === "banned" ? "bg-red-100 text-red-700" : "bg-gray-100 text-gray-700"}`}>{u.status}</span></td>
                      <td className="px-6 py-3"><button onClick={() => applyAction(u.id, "reactivate")} className="p-1.5 rounded-lg bg-green-50 text-green-600 hover:bg-green-100" title="Reactivar"><RefreshCw size={16} /></button></td>
                    </tr>
                  ))}
                </tbody></table>
              ))}
            </>
          )}
        </div>
      </div>
    </AdminLayout>
  );
}
