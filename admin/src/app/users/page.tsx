"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import { Search, User, Store, Shield } from "lucide-react";

type Profile = {
  id: string;
  full_name: string;
  phone: string;
  public_id: string | null;
  role: string;
  province: string;
  is_admin: boolean;
  status: string | null;
  protected: boolean | null;
  created_at: string;
};

export default function UsersPage() {
  const [users, setUsers] = useState<Profile[]>([]);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);
  const [message, setMessage] = useState("");

  async function act(u: Profile, action: "suspend" | "ban" | "reactivate" | "delete", label: string) {
    const reason = prompt(`${label} ${u.full_name} (${u.phone}). Motivo:`);
    if (!reason) return;
    if (action === "delete" && !confirm(`Eliminar ${u.full_name}? Não pode ser desfeito.`)) return;
    const { data, error } = await supabase.rpc("admin_account_action", { p_user: u.id, p_action: action, p_reason: reason });
    setMessage(error ? error.message : data);
    fetchUsers();
  }

  useLive(["profile"], () => { fetchUsers(); });
  useEffect(() => {
    fetchUsers();
  }, []);

  async function fetchUsers() {
    const { data } = await supabase
      .from("profile")
      .select("*")
      .order("created_at", { ascending: false });
    setUsers(data || []);
    setLoading(false);
  }

  const filtered = users.filter(
    (u) =>
      u.full_name?.toLowerCase().includes(search.toLowerCase()) ||
      u.phone?.includes(search) ||
      u.public_id?.toLowerCase().includes(search.toLowerCase())
  );

  const roleIcon = (role: string, isAdmin: boolean) => {
    if (isAdmin) return <Shield size={14} className="text-purple-600" />;
    if (role === "seller") return <Store size={14} className="text-blue-600" />;
    return <User size={14} className="text-gray-600" />;
  };

  const roleLabel = (role: string, isAdmin: boolean) => {
    if (isAdmin) return "Admin";
    if (role === "seller") return "Vendedor";
    return "Comprador";
  };

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Utilizadores</h1>
          <p className="text-[var(--muted)] mt-1">
            Gerir todos os utilizadores da plataforma
          </p>
        </div>

        {message && <p className="rounded-lg bg-blue-50 text-blue-900 p-3 text-sm">{message}</p>}

        <div className="relative max-w-md">
          <Search
            className="absolute left-3 top-1/2 -translate-y-1/2 text-[var(--muted)]"
            size={18}
          />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Pesquisar por nome ou telefone..."
            className="w-full pl-10 pr-4 py-2.5 border border-[var(--border)] rounded-lg bg-white focus:outline-none focus:ring-2 focus:ring-[var(--primary)] text-sm"
          />
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? (
            <div className="flex justify-center py-16">
              <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
            </div>
          ) : (
            <table className="w-full">
              <thead>
                <tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Nome
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Telefone
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Tipo
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Província
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Registado em
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Estado</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">Acções</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[var(--border)]">
                {filtered.map((u) => (
                  <tr key={u.id} className="hover:bg-gray-50 transition">
                    <td className="px-6 py-4">
                      <p className="font-medium text-sm">{u.full_name}</p>
                    </td>
                    <td className="px-6 py-4 text-sm text-[var(--muted)]">
                      {u.phone}
                      <span className="block text-[11px] text-[var(--muted)]">{u.public_id}</span>
                    </td>
                    <td className="px-6 py-4">
                      <span className="inline-flex items-center gap-1.5 text-xs font-medium">
                        {roleIcon(u.role, u.is_admin)}
                        {roleLabel(u.role, u.is_admin)}
                      </span>
                    </td>
                    <td className="px-6 py-4 text-sm text-[var(--muted)]">
                      {u.province || "—"}
                    </td>
                    <td className="px-6 py-4 text-sm text-[var(--muted)]">
                      {new Date(u.created_at).toLocaleDateString("pt-MZ")}
                    </td>
                    <td className="px-6 py-4 text-sm">
                      {u.status === "suspended" ? "Suspensa" : u.status === "banned" ? "Banida" : u.status === "blocked" ? "Bloqueada" : "Activa"}
                    </td>
                    <td className="px-6 py-4 text-sm">
                      {u.protected ? (
                        <span className="text-[var(--muted)]">Protegida</span>
                      ) : (
                        <div className="flex gap-2">
                          {(u.status ?? "active") === "active" ? (
                            <>
                              <button onClick={() => act(u, "suspend", "Suspender")} className="text-amber-700 underline">Suspender</button>
                              <button onClick={() => act(u, "ban", "Banir")} className="text-red-700 underline">Banir</button>
                            </>
                          ) : (
                            <button onClick={() => act(u, "reactivate", "Reactivar")} className="text-green-700 underline">Reactivar</button>
                          )}
                          <button onClick={() => act(u, "delete", "Eliminar")} className="text-red-700 underline">Eliminar</button>
                        </div>
                      )}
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
