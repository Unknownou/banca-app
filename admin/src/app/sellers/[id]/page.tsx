"use client";

import { Suspense, useEffect, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import {
  ArrowLeft,
  CheckCircle,
  XCircle,
  FileText,
  User,
  Store,
  Camera,
  CreditCard,
} from "lucide-react";

type KycDetail = {
  id: string;
  user_id: string;
  nuit: string;
  bi_number: string;
  bi_photo_front_url: string | null;
  bi_photo_back_url: string | null;
  selfie_url: string | null;
  establishment_photo_url: string | null;
  store_name: string;
  store_category: string;
  status: string;
  rejection_reason: string | null;
  reviewed_by: string | null;
  reviewed_at: string | null;
  created_at: string;
};

export default function KycDetailPageWrapper() {
  return (
    <Suspense
      fallback={
        <AdminLayout>
          <div className="flex justify-center py-16">
            <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
          </div>
        </AdminLayout>
      }
    >
      <KycDetailPage />
    </Suspense>
  );
}

function KycDetailPage() {
  const params = useParams();
  const router = useRouter();
  const [kyc, setKyc] = useState<KycDetail | null>(null);
  const [loading, setLoading] = useState(true);
  const [actionLoading, setActionLoading] = useState(false);
  const [showRejectModal, setShowRejectModal] = useState(false);
  const [rejectionReason, setRejectionReason] = useState("");
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");

  useLive(["seller_kyc"], () => { fetchKyc(); });
  useEffect(() => {
    fetchKyc();
  }, [params.id]);

  async function fetchKyc() {
    const { data } = await supabase
      .from("seller_kyc")
      .select("*")
      .eq("id", params.id)
      .single();

    // the bucket is private: show each document through a short-lived link
    if (data) {
      const fields = ["bi_photo_front_url", "bi_photo_back_url", "selfie_url", "establishment_photo_url"] as const;
      for (const field of fields) {
        const path = data[field];
        if (!path) continue;
        const { data: signed } = await supabase.storage.from("kyc-documents").createSignedUrl(path, 600);
        data[field] = signed?.signedUrl ?? null;
      }
    }
    setKyc(data);
    setLoading(false);
  }

  async function handleAction(action: "approved" | "rejected") {
    if (action === "rejected" && !rejectionReason.trim()) {
      setError("Deve indicar o motivo da rejeição");
      return;
    }

    setActionLoading(true);
    setError("");

    try {
      const {
        data: { session },
      } = await supabase.auth.getSession();

      const res = await fetch(
        `${process.env.NEXT_PUBLIC_SUPABASE_URL}/functions/v1/admin-review-kyc`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            Authorization: `Bearer ${session?.access_token}`,
          },
          body: JSON.stringify({
            kyc_id: kyc?.id,
            action,
            rejection_reason:
              action === "rejected" ? rejectionReason.trim() : undefined,
          }),
        }
      );

      const result = await res.json();

      if (!res.ok) {
        throw new Error(result.error || "Erro ao processar");
      }

      setSuccess(
        action === "approved"
          ? "Vendedor aprovado com sucesso!"
          : "KYC rejeitado. O vendedor será notificado."
      );
      setShowRejectModal(false);
      await fetchKyc();
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : "Erro desconhecido");
    } finally {
      setActionLoading(false);
    }
  }

  if (loading) {
    return (
      <AdminLayout>
        <div className="flex justify-center py-16">
          <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
        </div>
      </AdminLayout>
    );
  }

  if (!kyc) {
    return (
      <AdminLayout>
        <p className="text-[var(--muted)]">KYC não encontrado.</p>
      </AdminLayout>
    );
  }

  return (
    <AdminLayout>
      <div className="max-w-4xl space-y-6">
        <button
          onClick={() => router.push("/sellers")}
          className="flex items-center gap-2 text-[var(--muted)] hover:text-[var(--foreground)] transition text-sm"
        >
          <ArrowLeft size={16} />
          Voltar à lista
        </button>

        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold">{kyc.store_name}</h1>
            <p className="text-[var(--muted)] mt-1">
              Submetido em{" "}
              {new Date(kyc.created_at).toLocaleDateString("pt-MZ", {
                day: "numeric",
                month: "long",
                year: "numeric",
              })}
            </p>
          </div>
          <span
            className={`text-sm font-semibold px-4 py-2 rounded-full ${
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

        {error && (
          <div className="p-4 bg-red-50 border border-red-200 rounded-lg text-red-700 text-sm">
            {error}
          </div>
        )}
        {success && (
          <div className="p-4 bg-green-50 border border-green-200 rounded-lg text-green-700 text-sm">
            {success}
          </div>
        )}

        {kyc.status === "rejected" && kyc.rejection_reason && (
          <div className="p-4 bg-red-50 border border-red-200 rounded-lg">
            <p className="text-sm font-semibold text-red-700 mb-1">
              Motivo da rejeição
            </p>
            <p className="text-sm text-red-600">{kyc.rejection_reason}</p>
          </div>
        )}

        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div className="bg-white rounded-xl border border-[var(--border)] p-6 space-y-4">
            <div className="flex items-center gap-2 text-[var(--primary)] font-semibold">
              <User size={18} />
              Dados Pessoais
            </div>
            <div className="space-y-3">
              <InfoRow label="NUIT" value={kyc.nuit} />
              <InfoRow label="Nº do BI" value={kyc.bi_number} />
              <InfoRow label="ID do Utilizador" value={kyc.user_id} />
            </div>
          </div>

          <div className="bg-white rounded-xl border border-[var(--border)] p-6 space-y-4">
            <div className="flex items-center gap-2 text-[var(--accent)] font-semibold">
              <Store size={18} />
              Dados da Loja
            </div>
            <div className="space-y-3">
              <InfoRow label="Nome da Loja" value={kyc.store_name} />
              <InfoRow label="Categoria" value={kyc.store_category} />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] p-6 space-y-4">
          <div className="flex items-center gap-2 text-[var(--primary)] font-semibold">
            <Camera size={18} />
            Documentos Submetidos
          </div>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
            <DocPreview label="BI (Frente)" url={kyc.bi_photo_front_url} />
            <DocPreview label="BI (Verso)" url={kyc.bi_photo_back_url} />
            <DocPreview label="Selfie" url={kyc.selfie_url} />
            <DocPreview
              label="Estabelecimento"
              url={kyc.establishment_photo_url}
            />
          </div>
        </div>

        {kyc.status === "pending" && (
          <div className="flex gap-4">
            <button
              onClick={() => handleAction("approved")}
              disabled={actionLoading}
              className="flex-1 flex items-center justify-center gap-2 py-3 bg-green-600 text-white rounded-xl font-semibold hover:bg-green-700 transition disabled:opacity-50"
            >
              <CheckCircle size={18} />
              Aprovar Vendedor
            </button>
            <button
              onClick={() => setShowRejectModal(true)}
              disabled={actionLoading}
              className="flex-1 flex items-center justify-center gap-2 py-3 bg-red-600 text-white rounded-xl font-semibold hover:bg-red-700 transition disabled:opacity-50"
            >
              <XCircle size={18} />
              Rejeitar
            </button>
          </div>
        )}

        {showRejectModal && (
          <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50">
            <div className="bg-white rounded-2xl p-6 max-w-md w-full mx-4 space-y-4">
              <h3 className="text-lg font-bold">Rejeitar KYC</h3>
              <p className="text-sm text-[var(--muted)]">
                Indique o motivo da rejeição. O vendedor poderá corrigir e
                reenviar os documentos.
              </p>
              <textarea
                value={rejectionReason}
                onChange={(e) => setRejectionReason(e.target.value)}
                placeholder="Ex: Foto do BI ilegível, NUIT inválido..."
                className="w-full px-4 py-3 border border-[var(--border)] rounded-lg focus:outline-none focus:ring-2 focus:ring-red-500 h-32 resize-none"
              />
              <div className="flex gap-3">
                <button
                  onClick={() => setShowRejectModal(false)}
                  className="flex-1 py-2 border border-[var(--border)] rounded-lg text-sm font-medium hover:bg-gray-50"
                >
                  Cancelar
                </button>
                <button
                  onClick={() => handleAction("rejected")}
                  disabled={actionLoading}
                  className="flex-1 py-2 bg-red-600 text-white rounded-lg text-sm font-semibold hover:bg-red-700 disabled:opacity-50"
                >
                  {actionLoading ? "A processar..." : "Confirmar Rejeição"}
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
    </AdminLayout>
  );
}

function InfoRow({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <p className="text-xs text-[var(--muted)]">{label}</p>
      <p className="text-sm font-medium">{value}</p>
    </div>
  );
}

function DocPreview({ label, url }: { label: string; url: string | null }) {
  return (
    <div className="space-y-2">
      <p className="text-xs text-[var(--muted)] font-medium">{label}</p>
      {url && !url.startsWith("mock_") ? (
        <div className="aspect-square bg-gray-100 rounded-lg overflow-hidden border border-[var(--border)]">
          <img
            src={url}
            alt={label}
            className="w-full h-full object-cover"
          />
        </div>
      ) : (
        <div className="aspect-square bg-gray-100 rounded-lg flex items-center justify-center border border-[var(--border)]">
          <div className="text-center">
            <FileText className="mx-auto text-[var(--muted)]" size={24} />
            <p className="text-xs text-[var(--muted)] mt-1">
              {url ? "Mock" : "Sem foto"}
            </p>
          </div>
        </div>
      )}
    </div>
  );
}
