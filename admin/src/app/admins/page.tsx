"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { UserCog, Shield, Plus, Edit, Trash2 } from "lucide-react";

type Admin = {
  id: string;
  full_name: string;
  phone: string;
  is_admin: boolean;
  admin_role_id: string | null;
  created_at: string;
  protected: boolean;
};

type Role = {
  id: string;
  name: string;
  description: string;
  permissions: string[];
};

const roleLabels: Record<string, string> = {
  super_admin: "Super Admin",
  account_manager: "Gestor de Contas",
  commercial_manager: "Gestor Comercial",
  financial: "Financeiro",
  support: "Suporte",
  moderator: "Moderador",
  auditor: "Auditor",
};

const permissionLabels: Record<string, string> = {
  all: "Acesso total",
  users: "Utilizadores",
  sellers: "Vendedores",
  kyc: "KYC",
  products: "Produtos",
  categories: "Categorias",
  marketing: "Marketing",
  finances: "Finanças",
  withdrawals: "Levantamentos",
  commissions: "Comissões",
  support: "Suporte",
  complaints: "Reclamações",
  reviews: "Avaliações",
  audit_read: "Auditoria (leitura)",
};

export default function AdminsPage() {
  const [admins, setAdmins] = useState<Admin[]>([]);
  const [roles, setRoles] = useState<Role[]>([]);
  const [loading, setLoading] = useState(true);
  const [tab, setTab] = useState<"admins" | "roles">("admins");
  const [showForm, setShowForm] = useState(false);
  const [form, setForm] = useState<any>({});

  useEffect(() => { load(); }, []);

  async function load() {
    setLoading(true);
    const [aRes, rRes] = await Promise.all([
      supabase.from("profile").select("*").eq("is_admin", true).order("created_at"),
      supabase.from("admin_roles").select("*").order("name"),
    ]);
    setAdmins(aRes.data || []);
    setRoles(rRes.data || []);
    setLoading(false);
  }

  async function assignRole(userId: string, roleId: string | null) {
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("profile").update({ admin_role_id: roleId }).eq("id", userId).select("id");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) { alert(`Não foi possível atribuir o papel: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: "assign_role", target_type: "user", target_id: userId, details: { role_id: roleId } });
    load();
  }

  async function addAdmin() {
    if (!form.phone) return;
    const fakeEmail = `banca.${form.phone}@banca.app`;
    const { data: profile } = await supabase.from("profile").select("id").eq("phone", form.phone).single();
    if (!profile) { alert("Utilizador não encontrado. Deve criar conta primeiro."); return; }
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("profile").update({ is_admin: true, admin_role_id: form.role_id || null }).eq("id", profile.id).select("id");
    if (error || !changed?.length) { alert(`Não foi possível adicionar o admin: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: "add_admin", target_type: "user", target_id: profile.id, details: { phone: form.phone } });
    setShowForm(false); setForm({}); load();
  }

  async function removeAdmin(id: string) {
    if (!confirm("Remover privilégios de administrador?")) return;
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("profile").update({ is_admin: false, admin_role_id: null }).eq("id", id).select("id");
    if (error || !changed?.length) { alert(`Não foi possível remover o admin: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: "remove_admin", target_type: "user", target_id: id, details: {} });
    load();
  }

  const getRoleName = (roleId: string | null) => {
    if (!roleId) return "Sem papel";
    const r = roles.find((r) => r.id === roleId);
    return r ? (roleLabels[r.name] || r.name) : "—";
  };

  const inputCls = "w-full px-3 py-2 border border-[var(--border)] rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-[var(--primary)]";

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div className="flex justify-between items-start">
          <div><h1 className="text-2xl font-bold">Administradores</h1><p className="text-[var(--muted)] mt-1">Gestão de administradores e papéis</p></div>
          {tab === "admins" && <button onClick={() => { setShowForm(true); setForm({}); }} className="px-4 py-2 bg-[var(--primary)] text-white rounded-lg text-sm font-medium hover:opacity-90 flex items-center gap-2"><Plus size={16} />Adicionar Admin</button>}
        </div>

        <div className="flex gap-2">
          {(["admins", "roles"] as const).map((t) => (
            <button key={t} onClick={() => setTab(t)} className={`px-4 py-2 rounded-lg text-sm font-medium transition ${tab === t ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>
              {t === "admins" ? "Administradores" : "Papéis e Permissões"}
            </button>
          ))}
        </div>

        {showForm && tab === "admins" && (
          <div className="bg-white rounded-xl border border-[var(--border)] p-6 space-y-4">
            <h3 className="font-semibold">Adicionar Administrador</h3>
            <div className="grid grid-cols-2 gap-4">
              <div><label className="text-xs text-[var(--muted)]">Número de telefone</label><input className={inputCls} value={form.phone || ""} onChange={(e) => setForm({ ...form, phone: e.target.value })} placeholder="84XXXXXXX" /></div>
              <div><label className="text-xs text-[var(--muted)]">Papel</label><select className={inputCls} value={form.role_id || ""} onChange={(e) => setForm({ ...form, role_id: e.target.value })}><option value="">Sem papel</option>{roles.map((r) => <option key={r.id} value={r.id}>{roleLabels[r.name] || r.name}</option>)}</select></div>
            </div>
            <div className="flex gap-2">
              <button onClick={addAdmin} className="px-6 py-2.5 bg-[var(--primary)] text-white rounded-lg text-sm font-medium hover:opacity-90">Adicionar</button>
              <button onClick={() => setShowForm(false)} className="px-6 py-2.5 bg-gray-100 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-200">Cancelar</button>
            </div>
          </div>
        )}

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : (
            <>
              {tab === "admins" && (admins.length === 0 ? <div className="p-16 text-center"><UserCog className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Sem administradores.</p></div> : (
                <table className="w-full"><thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Nome</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Telefone</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Papel</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acções</th>
                </tr></thead><tbody className="divide-y divide-[var(--border)]">
                  {admins.map((a) => (
                    <tr key={a.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm font-medium">{a.full_name || "—"}</td>
                      <td className="px-6 py-3 text-sm">{a.phone}</td>
                      <td className="px-6 py-3">
                        {a.protected ? <span className="text-xs font-semibold">{getRoleName(a.admin_role_id)}</span> : (
                        <select value={a.admin_role_id || ""} onChange={(e) => assignRole(a.id, e.target.value || null)} className="text-xs border border-[var(--border)] rounded-lg px-2 py-1">
                          <option value="">Sem papel</option>
                          {roles.map((r) => <option key={r.id} value={r.id}>{roleLabels[r.name] || r.name}</option>)}
                        </select>
                        )}
                      </td>
                      <td className="px-6 py-3">{a.protected ? <span className="text-xs text-[var(--muted)]">Protegido</span> : <button onClick={() => removeAdmin(a.id)} className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100" title="Remover admin"><Trash2 size={16} /></button>}</td>
                    </tr>
                  ))}
                </tbody></table>
              ))}

              {tab === "roles" && (
                <div className="divide-y divide-[var(--border)]">
                  {roles.map((r) => (
                    <div key={r.id} className="p-5">
                      <div className="flex items-center gap-3 mb-2">
                        <Shield size={18} className="text-[var(--primary)]" />
                        <div>
                          <p className="font-semibold text-sm">{roleLabels[r.name] || r.name}</p>
                          <p className="text-xs text-[var(--muted)]">{r.description}</p>
                        </div>
                      </div>
                      <div className="flex flex-wrap gap-1.5 ml-8">
                        {(r.permissions as string[]).map((p) => (
                          <span key={p} className="text-[10px] bg-blue-50 text-blue-600 px-2 py-0.5 rounded-full">{permissionLabels[p] || p}</span>
                        ))}
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </>
          )}
        </div>
      </div>
    </AdminLayout>
  );
}
