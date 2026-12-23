"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import {
  Users,
  Store,
  ShoppingCart,
  Clock,
  CheckCircle,
  XCircle,
  TrendingUp,
  AlertTriangle,
} from "lucide-react";

interface Stats {
  totalUsers: number;
  totalSellers: number;
  pendingKyc: number;
  approvedKyc: number;
  rejectedKyc: number;
  totalOrders: number;
}

function StatCard({
  label,
  value,
  icon: Icon,
  color,
  onClick,
}: {
  label: string;
  value: number;
  icon: React.ElementType;
  color: string;
  onClick?: () => void;
}) {
  return (
    <div
      className={`bg-white rounded-xl p-6 border border-[var(--border)] shadow-sm ${onClick ? "cursor-pointer hover:shadow-md transition" : ""}`}
      onClick={onClick}
    >
      <div className="flex items-center justify-between">
        <div>
          <p className="text-sm text-[var(--muted)]">{label}</p>
          <p className="text-3xl font-bold mt-1">{value}</p>
        </div>
        <div
          className="w-12 h-12 rounded-xl flex items-center justify-center"
          style={{ backgroundColor: `${color}15` }}
        >
          <Icon size={24} style={{ color }} />
        </div>
      </div>
    </div>
  );
}

export default function DashboardPage() {
  const [stats, setStats] = useState<Stats>({
    totalUsers: 0,
    totalSellers: 0,
    pendingKyc: 0,
    approvedKyc: 0,
    rejectedKyc: 0,
    totalOrders: 0,
  });
  const [recentKyc, setRecentKyc] = useState<
    Array<{
      id: string;
      store_name: string;
      status: string;
      created_at: string;
      nuit: string;
    }>
  >([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function fetchStats() {
      const [
        { count: totalUsers },
        { count: totalSellers },
        { count: pendingKyc },
        { count: approvedKyc },
        { count: rejectedKyc },
        { count: totalOrders },
        { data: kyc },
      ] = await Promise.all([
        supabase
          .from("profile")
          .select("*", { count: "exact", head: true }),
        supabase
          .from("profile")
          .select("*", { count: "exact", head: true })
          .eq("role", "seller"),
        supabase
          .from("seller_kyc")
          .select("*", { count: "exact", head: true })
          .eq("status", "pending"),
        supabase
          .from("seller_kyc")
          .select("*", { count: "exact", head: true })
          .eq("status", "approved"),
        supabase
          .from("seller_kyc")
          .select("*", { count: "exact", head: true })
          .eq("status", "rejected"),
        supabase
          .from("purchase")
          .select("*", { count: "exact", head: true }),
        supabase
          .from("seller_kyc")
          .select("id, store_name, status, created_at, nuit")
          .order("created_at", { ascending: false })
          .limit(5),
      ]);

      setStats({
        totalUsers: totalUsers || 0,
        totalSellers: totalSellers || 0,
        pendingKyc: pendingKyc || 0,
        approvedKyc: approvedKyc || 0,
        rejectedKyc: rejectedKyc || 0,
        totalOrders: totalOrders || 0,
      });
      setRecentKyc(kyc || []);
      setLoading(false);
    }
    fetchStats();
  }, []);

  return (
    <AdminLayout>
      <div className="space-y-8">
        <div>
          <h1 className="text-2xl font-bold">Dashboard</h1>
          <p className="text-[var(--muted)] mt-1">
            Visão geral da plataforma BANCA
          </p>
        </div>

        {loading ? (
          <div className="flex justify-center py-16">
            <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
          </div>
        ) : (
          <>
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
              <StatCard
                label="Total de Utilizadores"
                value={stats.totalUsers}
                icon={Users}
                color="#001f3f"
              />
              <StatCard
                label="Vendedores Activos"
                value={stats.totalSellers}
                icon={Store}
                color="#4b0082"
              />
              <StatCard
                label="Encomendas"
                value={stats.totalOrders}
                icon={ShoppingCart}
                color="#facc15"
              />
              <StatCard
                label="KYC Pendentes"
                value={stats.pendingKyc}
                icon={Clock}
                color="#f59e0b"
              />
              <StatCard
                label="KYC Aprovados"
                value={stats.approvedKyc}
                icon={CheckCircle}
                color="#22c55e"
              />
              <StatCard
                label="KYC Rejeitados"
                value={stats.rejectedKyc}
                icon={XCircle}
                color="#ef4444"
              />
            </div>

            {stats.pendingKyc > 0 && (
              <div className="bg-amber-50 border border-amber-200 rounded-xl p-4 flex items-center gap-3">
                <AlertTriangle className="text-amber-600" size={20} />
                <p className="text-amber-800 text-sm font-medium">
                  Existem {stats.pendingKyc} verificações KYC pendentes a
                  aguardar revisão.
                </p>
                <a
                  href="/sellers"
                  className="ml-auto text-sm font-semibold text-amber-700 hover:underline"
                >
                  Rever agora →
                </a>
              </div>
            )}

            <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm">
              <div className="p-6 border-b border-[var(--border)]">
                <h3 className="font-semibold">Últimas Submissões KYC</h3>
              </div>
              <div className="divide-y divide-[var(--border)]">
                {recentKyc.length === 0 ? (
                  <p className="p-6 text-[var(--muted)] text-sm">
                    Nenhuma submissão KYC encontrada.
                  </p>
                ) : (
                  recentKyc.map((kyc) => (
                    <div
                      key={kyc.id}
                      className="p-4 flex items-center justify-between"
                    >
                      <div>
                        <p className="font-medium text-sm">
                          {kyc.store_name}
                        </p>
                        <p className="text-xs text-[var(--muted)]">
                          NUIT: {kyc.nuit} ·{" "}
                          {new Date(kyc.created_at).toLocaleDateString("pt-MZ")}
                        </p>
                      </div>
                      <span
                        className={`text-xs font-semibold px-3 py-1 rounded-full ${
                          kyc.status === "pending"
                            ? "bg-amber-100 text-amber-700"
                            : kyc.status === "approved"
                              ? "bg-green-100 text-green-700"
                              : "bg-red-100 text-red-700"
                        }`}
                      >
                        {kyc.status === "pending"
                          ? "Pendente"
                          : kyc.status === "approved"
                            ? "Aprovado"
                            : "Rejeitado"}
                      </span>
                    </div>
                  ))
                )}
              </div>
            </div>
          </>
        )}
      </div>
    </AdminLayout>
  );
}
