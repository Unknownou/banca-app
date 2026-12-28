"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import {
  Users, Store, ShoppingCart, Clock, CheckCircle, XCircle,
  Package, Wallet, MessageSquare, Headphones, ShieldAlert, AlertTriangle, TrendingUp,
} from "lucide-react";
import Link from "next/link";

interface Stats {
  totalUsers: number;
  totalSellers: number;
  pendingKyc: number;
  approvedKyc: number;
  rejectedKyc: number;
  totalOrders: number;
  totalProducts: number;
  pendingProducts: number;
  totalRevenue: number;
  totalCommissions: number;
  openComplaints: number;
  openTickets: number;
  criticalAlerts: number;
}

function StatCard({ label, value, icon: Icon, color, href }: { label: string; value: string | number; icon: React.ElementType; color: string; href?: string }) {
  const inner = (
    <div className={`bg-white rounded-xl p-5 border border-[var(--border)] shadow-sm ${href ? "hover:shadow-md transition" : ""}`}>
      <div className="flex items-center justify-between">
        <div>
          <p className="text-xs text-[var(--muted)]">{label}</p>
          <p className="text-2xl font-bold mt-1">{value}</p>
        </div>
        <div className="w-10 h-10 rounded-lg flex items-center justify-center" style={{ backgroundColor: `${color}15` }}>
          <Icon size={20} style={{ color }} />
        </div>
      </div>
    </div>
  );
  return href ? <Link href={href}>{inner}</Link> : inner;
}

export default function DashboardPage() {
  const [stats, setStats] = useState<Stats>({
    totalUsers: 0, totalSellers: 0, pendingKyc: 0, approvedKyc: 0, rejectedKyc: 0, totalOrders: 0,
    totalProducts: 0, pendingProducts: 0, totalRevenue: 0, totalCommissions: 0,
    openComplaints: 0, openTickets: 0, criticalAlerts: 0,
  });
  const [recentKyc, setRecentKyc] = useState<Array<{ id: string; store_name: string; status: string; created_at: string; nuit: string }>>([]);
  const [recentOrders, setRecentOrders] = useState<Array<{ id: string; buyer_name: string; total: number; status: string; created_at: string }>>([]);
  const [loading, setLoading] = useState(true);

  async function fetchStats() {
    const [
      { count: totalUsers },
      { count: totalSellers },
      { count: pendingKyc },
      { count: approvedKyc },
      { count: rejectedKyc },
      { count: totalOrders },
      { count: totalProducts },
      { count: pendingProducts },
      { data: orders },
      { data: kyc },
      { count: openComplaints },
      { count: openTickets },
      { count: criticalAlerts },
      { data: recentOrd },
    ] = await Promise.all([
      supabase.from("profile").select("*", { count: "exact", head: true }),
      supabase.from("profile").select("*", { count: "exact", head: true }).eq("role", "seller"),
      supabase.from("seller_kyc").select("*", { count: "exact", head: true }).eq("status", "pending"),
      supabase.from("seller_kyc").select("*", { count: "exact", head: true }).eq("status", "approved"),
      supabase.from("seller_kyc").select("*", { count: "exact", head: true }).eq("status", "rejected"),
      supabase.from("purchase").select("*", { count: "exact", head: true }),
      supabase.from("product").select("*", { count: "exact", head: true }),
      supabase.from("product").select("*", { count: "exact", head: true }).eq("approval_status", "pending"),
      supabase.from("purchase").select("total, commission").in("status", ["paid", "shipped", "delivered"]),
      supabase.from("seller_kyc").select("id, store_name, status, created_at, nuit").order("created_at", { ascending: false }).limit(5),
      supabase.from("complaints").select("*", { count: "exact", head: true }).in("status", ["open", "investigating"]),
      supabase.from("support_tickets").select("*", { count: "exact", head: true }).in("status", ["open", "in_progress"]),
      supabase.from("security_logs").select("*", { count: "exact", head: true }).eq("severity", "critical"),
      supabase.from("purchase").select("id, buyer_name, total, status, created_at").order("created_at", { ascending: false }).limit(5),
    ]);

    const totalRevenue = (orders || []).reduce((s: number, o: any) => s + (o.total || 0), 0);
    const totalCommissions = (orders || []).reduce((s: number, o: any) => s + (o.commission || 0), 0);

    setStats({
      totalUsers: totalUsers || 0, totalSellers: totalSellers || 0,
      pendingKyc: pendingKyc || 0, approvedKyc: approvedKyc || 0, rejectedKyc: rejectedKyc || 0,
      totalOrders: totalOrders || 0, totalProducts: totalProducts || 0, pendingProducts: pendingProducts || 0,
      totalRevenue, totalCommissions, openComplaints: openComplaints || 0, openTickets: openTickets || 0, criticalAlerts: criticalAlerts || 0,
    });
    setRecentKyc(kyc || []);
    setRecentOrders(recentOrd || []);
    setLoading(false);
  }

  useEffect(() => { fetchStats(); }, []);
  useLive(["seller_kyc", "purchase", "product", "profile"], () => { fetchStats(); });

  const fmt = (n: number) => `${n.toLocaleString("pt-MZ", { minimumFractionDigits: 2 })} MT`;
  const fmtDate = (d: string) => new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short" });

  const statusMap: Record<string, { label: string; cls: string }> = {
    pending: { label: "Pendente", cls: "bg-amber-100 text-amber-700" },
    paid: { label: "Pago", cls: "bg-blue-100 text-blue-700" },
    shipped: { label: "Enviado", cls: "bg-indigo-100 text-indigo-700" },
    delivered: { label: "Entregue", cls: "bg-green-100 text-green-700" },
    cancelled: { label: "Cancelado", cls: "bg-red-100 text-red-700" },
    approved: { label: "Aprovado", cls: "bg-green-100 text-green-700" },
    rejected: { label: "Rejeitado", cls: "bg-red-100 text-red-700" },
  };

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Dashboard</h1>
          <p className="text-[var(--muted)] mt-1">Visão geral da plataforma BANCA</p>
        </div>

        {loading ? (
          <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div>
        ) : (
          <>
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
              <StatCard label="Utilizadores" value={stats.totalUsers} icon={Users} color="#001f3f" href="/users" />
              <StatCard label="Vendedores" value={stats.totalSellers} icon={Store} color="#4b0082" href="/sellers" />
              <StatCard label="Produtos" value={stats.totalProducts} icon={Package} color="#059669" href="/products" />
              <StatCard label="Encomendas" value={stats.totalOrders} icon={ShoppingCart} color="#d97706" href="/orders" />
              <StatCard label="Receita Total" value={fmt(stats.totalRevenue)} icon={TrendingUp} color="#22c55e" href="/finances" />
              <StatCard label="Comissões BANCA" value={fmt(stats.totalCommissions)} icon={Wallet} color="#6366f1" href="/finances" />
              <StatCard label="KYC Pendentes" value={stats.pendingKyc} icon={Clock} color="#f59e0b" href="/sellers" />
              <StatCard label="Produtos Pendentes" value={stats.pendingProducts} icon={Package} color="#8b5cf6" href="/products" />
            </div>

            {(stats.pendingKyc > 0 || stats.openComplaints > 0 || stats.openTickets > 0 || stats.criticalAlerts > 0) && (
              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
                {stats.pendingKyc > 0 && (
                  <Link href="/sellers" className="bg-amber-50 border border-amber-200 rounded-xl p-4 flex items-center gap-3 hover:bg-amber-100 transition">
                    <AlertTriangle className="text-amber-600 shrink-0" size={18} />
                    <p className="text-amber-800 text-sm font-medium">{stats.pendingKyc} KYC pendentes</p>
                  </Link>
                )}
                {stats.openComplaints > 0 && (
                  <Link href="/complaints" className="bg-orange-50 border border-orange-200 rounded-xl p-4 flex items-center gap-3 hover:bg-orange-100 transition">
                    <MessageSquare className="text-orange-600 shrink-0" size={18} />
                    <p className="text-orange-800 text-sm font-medium">{stats.openComplaints} reclamações abertas</p>
                  </Link>
                )}
                {stats.openTickets > 0 && (
                  <Link href="/support" className="bg-blue-50 border border-blue-200 rounded-xl p-4 flex items-center gap-3 hover:bg-blue-100 transition">
                    <Headphones className="text-blue-600 shrink-0" size={18} />
                    <p className="text-blue-800 text-sm font-medium">{stats.openTickets} tickets abertos</p>
                  </Link>
                )}
                {stats.criticalAlerts > 0 && (
                  <Link href="/security" className="bg-red-50 border border-red-200 rounded-xl p-4 flex items-center gap-3 hover:bg-red-100 transition">
                    <ShieldAlert className="text-red-600 shrink-0" size={18} />
                    <p className="text-red-800 text-sm font-medium">{stats.criticalAlerts} alertas críticos</p>
                  </Link>
                )}
              </div>
            )}

            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm">
                <div className="p-5 border-b border-[var(--border)] flex justify-between items-center">
                  <h3 className="font-semibold text-sm">Últimas Submissões KYC</h3>
                  <Link href="/sellers" className="text-xs text-[var(--primary)] font-medium hover:underline">Ver todas →</Link>
                </div>
                <div className="divide-y divide-[var(--border)]">
                  {recentKyc.length === 0 ? (
                    <p className="p-5 text-[var(--muted)] text-sm">Nenhuma submissão KYC.</p>
                  ) : recentKyc.map((kyc) => {
                    const st = statusMap[kyc.status] || statusMap.pending;
                    return (
                      <div key={kyc.id} className="p-4 flex items-center justify-between">
                        <div>
                          <p className="font-medium text-sm">{kyc.store_name}</p>
                          <p className="text-xs text-[var(--muted)]">NUIT: {kyc.nuit} · {fmtDate(kyc.created_at)}</p>
                        </div>
                        <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${st.cls}`}>{st.label}</span>
                      </div>
                    );
                  })}
                </div>
              </div>

              <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm">
                <div className="p-5 border-b border-[var(--border)] flex justify-between items-center">
                  <h3 className="font-semibold text-sm">Últimas Encomendas</h3>
                  <Link href="/orders" className="text-xs text-[var(--primary)] font-medium hover:underline">Ver todas →</Link>
                </div>
                <div className="divide-y divide-[var(--border)]">
                  {recentOrders.length === 0 ? (
                    <p className="p-5 text-[var(--muted)] text-sm">Nenhuma encomenda.</p>
                  ) : recentOrders.map((o) => {
                    const st = statusMap[o.status] || statusMap.pending;
                    return (
                      <div key={o.id} className="p-4 flex items-center justify-between">
                        <div>
                          <p className="font-medium text-sm">{o.buyer_name || "—"}</p>
                          <p className="text-xs text-[var(--muted)]">{fmt(o.total)} · {fmtDate(o.created_at)}</p>
                        </div>
                        <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${st.cls}`}>{st.label}</span>
                      </div>
                    );
                  })}
                </div>
              </div>
            </div>
          </>
        )}
      </div>
    </AdminLayout>
  );
}
