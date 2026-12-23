"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import Link from "next/link";
import {
  Clock,
  CheckCircle,
  XCircle,
  Eye,
  Filter,
} from "lucide-react";

type KycEntry = {
  id: string;
  user_id: string;
  nuit: string;
  bi_number: string;
  store_name: string;
  store_category: string;
  status: string;
  rejection_reason: string | null;
  created_at: string;
  reviewed_at: string | null;
};

export default function SellersPage() {
  const [kycList, setKycList] = useState<KycEntry[]>([]);
  const [filter, setFilter] = useState<string>("all");
  const [loading, setLoading] = useState(true);

  useLive(["seller_kyc"], () => { fetchKyc(); });
  useEffect(() => {
    fetchKyc();
  }, [filter]);

  async function fetchKyc() {
    setLoading(true);
    let query = supabase
      .from("seller_kyc")
      .select("*")
      .order("created_at", { ascending: false });

    if (filter !== "all") {
      query = query.eq("status", filter);
    }

    const { data } = await query;
    setKycList(data || []);
    setLoading(false);
  }

  const statusConfig: Record<string, { label: string; color: string; bg: string; icon: React.ElementType }> = {
    pending: { label: "Pendente", color: "text-amber-700", bg: "bg-amber-100", icon: Clock },
    approved: { label: "Aprovado", color: "text-green-700", bg: "bg-green-100", icon: CheckCircle },
    rejected: { label: "Rejeitado", color: "text-red-700", bg: "bg-red-100", icon: XCircle },
  };

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold">Vendedores & KYC</h1>
            <p className="text-[var(--muted)] mt-1">
              Gerir verificações de vendedores
            </p>
          </div>
        </div>

        <div className="flex gap-2">
          {[
            { value: "all", label: "Todos" },
            { value: "pending", label: "Pendentes" },
            { value: "approved", label: "Aprovados" },
            { value: "rejected", label: "Rejeitados" },
          ].map((f) => (
            <button
              key={f.value}
              onClick={() => setFilter(f.value)}
              className={`px-4 py-2 rounded-lg text-sm font-medium transition ${
                filter === f.value
                  ? "bg-[var(--primary)] text-white"
                  : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"
              }`}
            >
              {f.label}
            </button>
          ))}
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? (
            <div className="flex justify-center py-16">
              <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
            </div>
          ) : kycList.length === 0 ? (
            <p className="p-8 text-center text-[var(--muted)]">
              Nenhuma submissão encontrada.
            </p>
          ) : (
            <table className="w-full">
              <thead>
                <tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Loja
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    NUIT
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    BI
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Categoria
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Data
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Estado
                  </th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase tracking-wide px-6 py-3">
                    Acções
                  </th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[var(--border)]">
                {kycList.map((kyc) => {
                  const sc = statusConfig[kyc.status] || statusConfig.pending;
                  const Icon = sc.icon;
                  return (
                    <tr key={kyc.id} className="hover:bg-gray-50 transition">
                      <td className="px-6 py-4">
                        <p className="font-medium text-sm">{kyc.store_name}</p>
                      </td>
                      <td className="px-6 py-4 text-sm text-[var(--muted)]">
                        {kyc.nuit}
                      </td>
                      <td className="px-6 py-4 text-sm text-[var(--muted)]">
                        {kyc.bi_number}
                      </td>
                      <td className="px-6 py-4 text-sm text-[var(--muted)]">
                        {kyc.store_category}
                      </td>
                      <td className="px-6 py-4 text-sm text-[var(--muted)]">
                        {new Date(kyc.created_at).toLocaleDateString("pt-MZ")}
                      </td>
                      <td className="px-6 py-4">
                        <span
                          className={`inline-flex items-center gap-1 text-xs font-semibold px-3 py-1 rounded-full ${sc.bg} ${sc.color}`}
                        >
                          <Icon size={12} />
                          {sc.label}
                        </span>
                      </td>
                      <td className="px-6 py-4">
                        <Link
                          href={`/sellers/${kyc.id}`}
                          className="inline-flex items-center gap-1 text-sm text-[var(--primary)] hover:underline font-medium"
                        >
                          <Eye size={14} />
                          Ver detalhes
                        </Link>
                      </td>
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
