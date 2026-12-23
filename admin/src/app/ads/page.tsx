"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import {
  Megaphone, Inbox, BarChart3, History, CheckCircle, XCircle, Pause, Play,
  Ban, Clock, Eye, MousePointerClick, Plus, AlertTriangle, Tag, Store, Image as ImageIcon,
} from "lucide-react";

type AdRequest = {
  id: string;
  seller_id: string;
  ticket_id: string | null;
  ad_type: "product" | "store" | "banner";
  product_id: string | null;
  goal: string | null;
  notes: string | null;
  status: string;
  quoted_price: number | null;
  quoted_days: number | null;
  quote_note: string | null;
  rejection_reason: string | null;
  created_at: string;
  profile?: { full_name: string | null; phone: string | null } | null;
  product?: { name: string } | null;
};

type AdCampaign = {
  id: string;
  request_id: string | null;
  seller_id: string;
  ad_type: "product" | "store" | "banner";
  product_id: string | null;
  title: string | null;
  image_url: string | null;
  link_url: string | null;
  placement: string;
  priority: number;
  price: number;
  payment_confirmed: boolean;
  payment_reference: string | null;
  starts_at: string | null;
  ends_at: string | null;
  status: string;
  suspended_reason: string | null;
  impressions: number;
  clicks: number;
  created_at: string;
  profile?: { full_name: string | null } | null;
  product?: { name: string } | null;
};

const AD_TYPE_LABEL: Record<string, string> = {
  product: "Produto em destaque",
  store: "Loja em destaque",
  banner: "Banner publicitário",
};

const PLACEMENT_LABEL: Record<string, string> = {
  home_banner: "Página inicial",
  search: "Resultados de pesquisa",
  category: "Categorias",
  store_list: "Lista de lojas",
};

const REQUEST_STATUS: Record<string, { label: string; cls: string }> = {
  pending: { label: "Novo pedido", cls: "bg-blue-100 text-blue-700" },
  reviewing: { label: "Em análise", cls: "bg-amber-100 text-amber-700" },
  quoted: { label: "Preço enviado", cls: "bg-purple-100 text-purple-700" },
  awaiting_payment: { label: "Aguarda pagamento", cls: "bg-amber-100 text-amber-700" },
  paid: { label: "Pago", cls: "bg-green-100 text-green-700" },
  published: { label: "Publicado", cls: "bg-green-100 text-green-700" },
  rejected: { label: "Recusado", cls: "bg-red-100 text-red-700" },
  cancelled: { label: "Cancelado", cls: "bg-gray-100 text-gray-600" },
};

const CAMPAIGN_STATUS: Record<string, { label: string; cls: string }> = {
  draft: { label: "Rascunho", cls: "bg-gray-100 text-gray-600" },
  scheduled: { label: "Agendada", cls: "bg-blue-100 text-blue-700" },
  active: { label: "Activa", cls: "bg-green-100 text-green-700" },
  paused: { label: "Suspensa", cls: "bg-amber-100 text-amber-700" },
  ended: { label: "Terminada", cls: "bg-gray-100 text-gray-600" },
  cancelled: { label: "Cancelada", cls: "bg-red-100 text-red-700" },
};

export default function AdsPage() {
  const [tab, setTab] = useState<"requests" | "campaigns" | "stats">("requests");
  const [requests, setRequests] = useState<AdRequest[]>([]);
  const [campaigns, setCampaigns] = useState<AdCampaign[]>([]);
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [createFor, setCreateFor] = useState<AdRequest | null>(null);

  useLive(["ad_requests", "ad_campaigns"], () => { loadAll(); });
  useEffect(() => { loadAll(); }, []);

  async function loadAll() {
    setLoading(true);
    const [reqRes, campRes] = await Promise.all([
      supabase
        .from("ad_requests")
        .select("*, profile:seller_id(full_name, phone), product:product_id(name)")
        .order("created_at", { ascending: false })
        .limit(200),
      supabase
        .from("ad_campaigns")
        .select("*, profile:seller_id(full_name), product:product_id(name)")
        .order("created_at", { ascending: false })
        .limit(200),
    ]);
    setRequests((reqRes.data as AdRequest[]) || []);
    setCampaigns((campRes.data as AdCampaign[]) || []);
    setLoading(false);
  }

  async function audit(action: string, targetId: string, details: unknown) {
    const { data: { session } } = await supabase.auth.getSession();
    await supabase.from("admin_audit_log").insert({
      admin_id: session?.user.id,
      action,
      target_type: "ad",
      target_id: targetId,
      details,
    });
  }

  async function setRequestStatus(req: AdRequest, status: string) {
    setBusyId(req.id);
    try {
      const updates: Record<string, unknown> = { status };
      if (status === "rejected") {
        const reason = prompt("Motivo da recusa (o vendedor vê isto):");
        if (!reason) return;
        updates.rejection_reason = reason;
      }
      const { data: { session } } = await supabase.auth.getSession();
      updates.reviewed_by = session?.user.id;
      updates.reviewed_at = new Date().toISOString();

      const { error } = await supabase.from("ad_requests").update(updates).eq("id", req.id);
      if (error) { alert(`Falhou: ${error.message}`); return; }
      await audit(`ad_request_${status}`, req.id, updates);
      await loadAll();
    } finally {
      setBusyId(null);
    }
  }

  async function quoteRequest(req: AdRequest) {
    const priceStr = prompt("Preço em MT:", req.quoted_price?.toString() ?? "");
    if (!priceStr) return;
    const price = Number(priceStr);
    if (!Number.isFinite(price) || price <= 0) { alert("Preço inválido."); return; }

    const daysStr = prompt("Duração em dias:", req.quoted_days?.toString() ?? "7");
    if (!daysStr) return;
    const days = Number(daysStr);
    if (!Number.isInteger(days) || days <= 0) { alert("Duração inválida."); return; }

    const note = prompt("Nota para o vendedor (posicionamento, condições):") || "";

    setBusyId(req.id);
    try {
      const { data: { session } } = await supabase.auth.getSession();
      const updates = {
        status: "awaiting_payment",
        quoted_price: price,
        quoted_days: days,
        quote_note: note,
        reviewed_by: session?.user.id,
        reviewed_at: new Date().toISOString(),
      };
      const { error } = await supabase.from("ad_requests").update(updates).eq("id", req.id);
      if (error) { alert(`Falhou: ${error.message}`); return; }
      await audit("ad_request_quoted", req.id, updates);

      // Tell the seller through the support thread the request came from.
      if (req.ticket_id) {
        await supabase.from("ticket_messages").insert({
          ticket_id: req.ticket_id,
          sender_id: session?.user.id,
          is_admin: true,
          message:
            `Proposta para o seu pedido de destaque (${AD_TYPE_LABEL[req.ad_type]}): ` +
            `${price.toLocaleString("pt-MZ")} MT por ${days} dia(s).` +
            (note ? ` ${note}` : "") +
            " O anúncio é publicado após confirmarmos o pagamento.",
        });
      }
      await loadAll();
    } finally {
      setBusyId(null);
    }
  }

  // Payment confirmation is what unlocks publication, so it is its own step.
  async function confirmPayment(c: AdCampaign) {
    const reference = prompt("Referência do pagamento recebido:");
    if (!reference) return;
    if (!confirm(`Confirmar que recebeu ${c.price.toLocaleString("pt-MZ")} MT desta campanha?`)) return;

    setBusyId(c.id);
    try {
      const { data: { session } } = await supabase.auth.getSession();
      const updates = {
        payment_confirmed: true,
        payment_confirmed_by: session?.user.id,
        payment_confirmed_at: new Date().toISOString(),
        payment_reference: reference,
      };
      const { error } = await supabase.from("ad_campaigns").update(updates).eq("id", c.id);
      if (error) { alert(`Falhou: ${error.message}`); return; }
      await audit("ad_payment_confirmed", c.id, { ...updates, price: c.price });
      if (c.request_id) {
        await supabase.from("ad_requests").update({ status: "paid" }).eq("id", c.request_id);
      }
      await loadAll();
    } finally {
      setBusyId(null);
    }
  }

  async function setCampaignStatus(c: AdCampaign, status: string) {
    if (!c.payment_confirmed && (status === "active" || status === "scheduled")) {
      alert("Não é possível publicar sem confirmar o pagamento primeiro.");
      return;
    }
    const updates: Record<string, unknown> = { status };
    if (status === "paused") {
      const reason = prompt("Motivo da suspensão:");
      if (!reason) return;
      updates.suspended_reason = reason;
    }
    if (status === "active") {
      updates.suspended_reason = null;
      if (!c.starts_at) updates.starts_at = new Date().toISOString();
    }

    setBusyId(c.id);
    try {
      const { error } = await supabase.from("ad_campaigns").update(updates).eq("id", c.id);
      if (error) { alert(`Falhou: ${error.message}`); return; }
      await audit(`ad_campaign_${status}`, c.id, updates);
      if (status === "active" && c.request_id) {
        await supabase.from("ad_requests").update({ status: "published" }).eq("id", c.request_id);
      }
      await loadAll();
    } finally {
      setBusyId(null);
    }
  }

  const fmt = (n: number | null) =>
    n == null ? "—" : `${n.toLocaleString("pt-MZ", { minimumFractionDigits: 2 })} MT`;
  const fmtDate = (d: string | null) =>
    d ? new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", year: "numeric" }) : "—";

  const openRequests = requests.filter(
    (r) => !["published", "rejected", "cancelled"].includes(r.status),
  );
  const liveCampaigns = campaigns.filter((c) => c.status === "active");
  const awaitingPayment = campaigns.filter((c) => !c.payment_confirmed && c.status === "draft");
  const revenue = campaigns
    .filter((c) => c.payment_confirmed)
    .reduce((s, c) => s + (c.price || 0), 0);

  const totalImpressions = campaigns.reduce((s, c) => s + (c.impressions || 0), 0);
  const totalClicks = campaigns.reduce((s, c) => s + (c.clicks || 0), 0);
  const ctr = totalImpressions > 0 ? (totalClicks / totalImpressions) * 100 : 0;

  const statCards = [
    { label: "Pedidos em aberto", value: String(openRequests.length), icon: Inbox, color: "bg-blue-50 text-blue-600" },
    { label: "Campanhas activas", value: String(liveCampaigns.length), icon: Megaphone, color: "bg-green-50 text-green-600" },
    { label: "Aguardam pagamento", value: String(awaitingPayment.length), icon: Clock, color: "bg-amber-50 text-amber-600" },
    { label: "Receita publicidade", value: fmt(revenue), icon: Tag, color: "bg-purple-50 text-purple-600" },
  ];

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Publicidade e Anúncios</h1>
          <p className="text-[var(--muted)] mt-1">
            Pedidos de destaque, campanhas patrocinadas e desempenho
          </p>
        </div>

        {!loading && awaitingPayment.length > 0 && (
          <div className="bg-amber-50 border border-amber-200 rounded-xl p-4 flex items-start gap-3">
            <AlertTriangle className="text-amber-600 shrink-0 mt-0.5" size={20} />
            <div className="text-sm">
              <p className="font-semibold text-amber-900">
                {awaitingPayment.length} campanha(s) à espera de confirmação de pagamento
              </p>
              <p className="text-amber-800 mt-0.5">
                Nenhuma pode ser publicada enquanto o pagamento não for confirmado.
              </p>
            </div>
          </div>
        )}

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          {statCards.map((c) => (
            <div key={c.label} className="bg-white rounded-xl border border-[var(--border)] p-5">
              <div className="flex items-center gap-3">
                <div className={`w-10 h-10 rounded-lg flex items-center justify-center ${c.color}`}>
                  <c.icon size={20} />
                </div>
                <div>
                  <p className="text-xs text-[var(--muted)]">{c.label}</p>
                  <p className="text-lg font-bold">{loading ? "..." : c.value}</p>
                </div>
              </div>
            </div>
          ))}
        </div>

        <div className="flex gap-2 flex-wrap">
          {([
            ["requests", "Pedidos recebidos", openRequests.length],
            ["campaigns", "Campanhas", liveCampaigns.length],
            ["stats", "Estatísticas", 0],
          ] as const).map(([key, label, badge]) => (
            <button
              key={key}
              onClick={() => setTab(key)}
              className={`px-4 py-2 rounded-lg text-sm font-medium transition ${
                tab === key
                  ? "bg-[var(--primary)] text-white"
                  : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"
              }`}
            >
              {label}
              {badge > 0 && (
                <span className="ml-2 bg-[var(--yellow)] text-[var(--primary)] text-xs px-1.5 py-0.5 rounded-full font-bold">
                  {badge}
                </span>
              )}
            </button>
          ))}
        </div>

        {tab === "requests" && (
          <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
            {loading ? (
              <div className="flex justify-center py-16">
                <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
              </div>
            ) : requests.length === 0 ? (
              <div className="p-16 text-center">
                <Inbox className="mx-auto text-[var(--muted)]" size={48} />
                <p className="mt-4 text-[var(--muted)]">Nenhum pedido de destaque recebido.</p>
                <p className="mt-1 text-sm text-[var(--muted)]">
                  Os vendedores pedem através do suporte, na aplicação.
                </p>
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="border-b border-[var(--border)] bg-gray-50">
                      {["Vendedor", "Tipo", "Objectivo", "Proposta", "Estado", "Data", "Acções"].map((h) => (
                        <th key={h} className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-5 py-3">{h}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[var(--border)]">
                    {requests.map((r) => {
                      const st = REQUEST_STATUS[r.status] ?? { label: r.status, cls: "bg-gray-100 text-gray-600" };
                      return (
                        <tr key={r.id} className="hover:bg-gray-50 align-top">
                          <td className="px-5 py-3 text-sm">
                            <p className="font-medium">{r.profile?.full_name || "—"}</p>
                            <p className="text-xs text-[var(--muted)]">{r.profile?.phone || ""}</p>
                          </td>
                          <td className="px-5 py-3 text-sm">
                            <p>{AD_TYPE_LABEL[r.ad_type]}</p>
                            {r.product?.name && (
                              <p className="text-xs text-[var(--muted)]">{r.product.name}</p>
                            )}
                          </td>
                          <td className="px-5 py-3 text-sm max-w-xs">
                            <p className="text-[var(--muted)]">{r.goal || "—"}</p>
                            {r.notes && <p className="text-xs text-[var(--muted)] mt-0.5">{r.notes}</p>}
                          </td>
                          <td className="px-5 py-3 text-sm">
                            {r.quoted_price != null ? (
                              <>
                                <p className="font-medium">{fmt(r.quoted_price)}</p>
                                <p className="text-xs text-[var(--muted)]">{r.quoted_days} dia(s)</p>
                              </>
                            ) : "—"}
                          </td>
                          <td className="px-5 py-3">
                            <span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${st.cls}`}>{st.label}</span>
                            {r.rejection_reason && (
                              <p className="text-xs text-red-600 mt-1 max-w-[12rem]">{r.rejection_reason}</p>
                            )}
                          </td>
                          <td className="px-5 py-3 text-sm text-[var(--muted)]">{fmtDate(r.created_at)}</td>
                          <td className="px-5 py-3">
                            <div className="flex gap-1 flex-wrap">
                              {r.status === "pending" && (
                                <button disabled={busyId === r.id} onClick={() => setRequestStatus(r, "reviewing")}
                                  className="px-2 py-1 rounded-lg bg-blue-50 text-blue-700 text-xs font-medium hover:bg-blue-100 disabled:opacity-40">
                                  Analisar
                                </button>
                              )}
                              {["pending", "reviewing", "quoted", "awaiting_payment"].includes(r.status) && (
                                <button disabled={busyId === r.id} onClick={() => quoteRequest(r)}
                                  className="px-2 py-1 rounded-lg bg-purple-50 text-purple-700 text-xs font-medium hover:bg-purple-100 disabled:opacity-40">
                                  Definir preço
                                </button>
                              )}
                              {["awaiting_payment", "paid"].includes(r.status) && (
                                <button disabled={busyId === r.id} onClick={() => setCreateFor(r)}
                                  className="px-2 py-1 rounded-lg bg-green-50 text-green-700 text-xs font-medium hover:bg-green-100 disabled:opacity-40 inline-flex items-center gap-1">
                                  <Plus size={12} /> Criar campanha
                                </button>
                              )}
                              {!["rejected", "cancelled", "published"].includes(r.status) && (
                                <button disabled={busyId === r.id} onClick={() => setRequestStatus(r, "rejected")}
                                  className="px-2 py-1 rounded-lg bg-red-50 text-red-700 text-xs font-medium hover:bg-red-100 disabled:opacity-40">
                                  Recusar
                                </button>
                              )}
                            </div>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        )}

        {tab === "campaigns" && (
          <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
            {loading ? (
              <div className="flex justify-center py-16">
                <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
              </div>
            ) : campaigns.length === 0 ? (
              <div className="p-16 text-center">
                <Megaphone className="mx-auto text-[var(--muted)]" size={48} />
                <p className="mt-4 text-[var(--muted)]">Nenhuma campanha criada.</p>
                <p className="mt-1 text-sm text-[var(--muted)]">
                  Crie uma a partir de um pedido no separador Pedidos recebidos.
                </p>
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="border-b border-[var(--border)] bg-gray-50">
                      {["Campanha", "Vendedor", "Posição", "Preço", "Pagamento", "Período", "Estado", "Desempenho", "Acções"].map((h) => (
                        <th key={h} className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-5 py-3">{h}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[var(--border)]">
                    {campaigns.map((c) => {
                      const st = CAMPAIGN_STATUS[c.status] ?? { label: c.status, cls: "bg-gray-100 text-gray-600" };
                      const TypeIcon = c.ad_type === "banner" ? ImageIcon : c.ad_type === "store" ? Store : Tag;
                      return (
                        <tr key={c.id} className="hover:bg-gray-50 align-top">
                          <td className="px-5 py-3 text-sm">
                            <div className="flex items-center gap-2">
                              <TypeIcon size={14} className="text-[var(--muted)]" />
                              <p className="font-medium">{c.title || c.product?.name || AD_TYPE_LABEL[c.ad_type]}</p>
                            </div>
                            <p className="text-xs text-[var(--muted)]">{AD_TYPE_LABEL[c.ad_type]}</p>
                          </td>
                          <td className="px-5 py-3 text-sm">{c.profile?.full_name || "—"}</td>
                          <td className="px-5 py-3 text-sm text-[var(--muted)]">
                            {PLACEMENT_LABEL[c.placement] ?? c.placement}
                          </td>
                          <td className="px-5 py-3 text-sm font-medium">{fmt(c.price)}</td>
                          <td className="px-5 py-3">
                            {c.payment_confirmed ? (
                              <span className="inline-flex items-center gap-1 text-xs font-semibold text-green-700">
                                <CheckCircle size={14} /> Confirmado
                              </span>
                            ) : (
                              <button disabled={busyId === c.id} onClick={() => confirmPayment(c)}
                                className="px-2 py-1 rounded-lg bg-amber-50 text-amber-700 text-xs font-medium hover:bg-amber-100 disabled:opacity-40">
                                Confirmar pagamento
                              </button>
                            )}
                          </td>
                          <td className="px-5 py-3 text-xs text-[var(--muted)]">
                            {fmtDate(c.starts_at)}<br />até {fmtDate(c.ends_at)}
                          </td>
                          <td className="px-5 py-3">
                            <span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${st.cls}`}>{st.label}</span>
                            {c.suspended_reason && (
                              <p className="text-xs text-amber-700 mt-1 max-w-[10rem]">{c.suspended_reason}</p>
                            )}
                          </td>
                          <td className="px-5 py-3 text-xs text-[var(--muted)]">
                            <span className="inline-flex items-center gap-1"><Eye size={12} /> {c.impressions}</span>
                            <br />
                            <span className="inline-flex items-center gap-1"><MousePointerClick size={12} /> {c.clicks}</span>
                          </td>
                          <td className="px-5 py-3">
                            <div className="flex gap-1 flex-wrap">
                              {c.payment_confirmed && ["draft", "paused"].includes(c.status) && (
                                <button disabled={busyId === c.id} onClick={() => setCampaignStatus(c, "active")}
                                  title="Publicar" className="p-1.5 rounded-lg bg-green-50 text-green-600 hover:bg-green-100 disabled:opacity-40">
                                  <Play size={14} />
                                </button>
                              )}
                              {c.payment_confirmed && c.status === "draft" && c.starts_at && (
                                <button disabled={busyId === c.id} onClick={() => setCampaignStatus(c, "scheduled")}
                                  title="Agendar" className="p-1.5 rounded-lg bg-blue-50 text-blue-600 hover:bg-blue-100 disabled:opacity-40">
                                  <Clock size={14} />
                                </button>
                              )}
                              {c.status === "active" && (
                                <button disabled={busyId === c.id} onClick={() => setCampaignStatus(c, "paused")}
                                  title="Suspender" className="p-1.5 rounded-lg bg-amber-50 text-amber-600 hover:bg-amber-100 disabled:opacity-40">
                                  <Pause size={14} />
                                </button>
                              )}
                              {!["ended", "cancelled"].includes(c.status) && (
                                <button disabled={busyId === c.id} onClick={() => setCampaignStatus(c, "cancelled")}
                                  title="Cancelar" className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100 disabled:opacity-40">
                                  <Ban size={14} />
                                </button>
                              )}
                            </div>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        )}

        {tab === "stats" && (
          <div className="space-y-4">
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <div className="bg-white rounded-xl border border-[var(--border)] p-5">
                <p className="text-xs text-[var(--muted)]">Visualizações totais</p>
                <p className="text-2xl font-bold mt-1">{loading ? "..." : totalImpressions.toLocaleString("pt-MZ")}</p>
              </div>
              <div className="bg-white rounded-xl border border-[var(--border)] p-5">
                <p className="text-xs text-[var(--muted)]">Cliques totais</p>
                <p className="text-2xl font-bold mt-1">{loading ? "..." : totalClicks.toLocaleString("pt-MZ")}</p>
              </div>
              <div className="bg-white rounded-xl border border-[var(--border)] p-5">
                <p className="text-xs text-[var(--muted)]">Taxa de cliques</p>
                <p className="text-2xl font-bold mt-1">{loading ? "..." : `${ctr.toFixed(2)}%`}</p>
              </div>
            </div>

            <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
              <div className="p-4 border-b border-[var(--border)] flex items-center gap-2">
                <History size={16} className="text-[var(--muted)]" />
                <h3 className="font-semibold text-sm">Histórico de campanhas</h3>
              </div>
              {loading ? (
                <div className="flex justify-center py-16">
                  <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
                </div>
              ) : campaigns.length === 0 ? (
                <div className="p-16 text-center">
                  <BarChart3 className="mx-auto text-[var(--muted)]" size={48} />
                  <p className="mt-4 text-[var(--muted)]">Ainda não há dados de desempenho.</p>
                </div>
              ) : (
                <table className="w-full">
                  <thead>
                    <tr className="border-b border-[var(--border)] bg-gray-50">
                      {["Campanha", "Período", "Investido", "Visualizações", "Cliques", "CTR", "Estado"].map((h) => (
                        <th key={h} className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-5 py-3">{h}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[var(--border)]">
                    {campaigns.map((c) => {
                      const st = CAMPAIGN_STATUS[c.status] ?? { label: c.status, cls: "bg-gray-100 text-gray-600" };
                      const rowCtr = c.impressions > 0 ? (c.clicks / c.impressions) * 100 : 0;
                      return (
                        <tr key={c.id} className="hover:bg-gray-50">
                          <td className="px-5 py-3 text-sm font-medium">
                            {c.title || c.product?.name || AD_TYPE_LABEL[c.ad_type]}
                          </td>
                          <td className="px-5 py-3 text-xs text-[var(--muted)]">
                            {fmtDate(c.starts_at)} — {fmtDate(c.ends_at)}
                          </td>
                          <td className="px-5 py-3 text-sm">{c.payment_confirmed ? fmt(c.price) : "—"}</td>
                          <td className="px-5 py-3 text-sm">{c.impressions.toLocaleString("pt-MZ")}</td>
                          <td className="px-5 py-3 text-sm">{c.clicks.toLocaleString("pt-MZ")}</td>
                          <td className="px-5 py-3 text-sm">{rowCtr.toFixed(2)}%</td>
                          <td className="px-5 py-3">
                            <span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${st.cls}`}>{st.label}</span>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              )}
            </div>
          </div>
        )}

        {createFor && (
          <CreateCampaignDialog
            request={createFor}
            onClose={() => setCreateFor(null)}
            onCreated={async () => { setCreateFor(null); await loadAll(); }}
          />
        )}
      </div>
    </AdminLayout>
  );
}

function CreateCampaignDialog({
  request, onClose, onCreated,
}: {
  request: AdRequest;
  onClose: () => void;
  onCreated: () => void;
}) {
  const defaultPlacement =
    request.ad_type === "banner" ? "home_banner" : request.ad_type === "store" ? "store_list" : "search";

  const [placement, setPlacement] = useState(defaultPlacement);
  const [price, setPrice] = useState(request.quoted_price?.toString() ?? "");
  const [days, setDays] = useState(request.quoted_days?.toString() ?? "7");
  const [startsAt, setStartsAt] = useState(new Date().toISOString().slice(0, 10));
  const [title, setTitle] = useState("");
  const [imageUrl, setImageUrl] = useState("");
  const [linkUrl, setLinkUrl] = useState("");
  const [priority, setPriority] = useState("0");
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function submit() {
    setError(null);
    const priceNum = Number(price);
    const daysNum = Number(days);
    if (!Number.isFinite(priceNum) || priceNum <= 0) { setError("Preço inválido."); return; }
    if (!Number.isInteger(daysNum) || daysNum <= 0 || daysNum > 365) {
      setError("A duração deve ser um número inteiro entre 1 e 365 dias.");
      return;
    }
    // Validate database CHECK requirements before attempting the INSERT.
    if (request.ad_type === "product" && !request.product_id) {
      setError("Este pedido é de um produto, mas não tem produto associado. Peça ao vendedor para submeter novamente o pedido com um produto válido.");
      return;
    }
    if (request.ad_type === "banner" && !imageUrl.trim()) {
      setError("Um banner precisa de uma imagem.");
      return;
    }
    if (!Object.prototype.hasOwnProperty.call(PLACEMENT_LABEL, placement)) {
      setError("A posição seleccionada não é válida.");
      return;
    }

    const start = new Date(`${startsAt}T00:00:00`);
    if (Number.isNaN(start.getTime())) {
      setError("A data de início não é válida.");
      return;
    }
    const end = new Date(start);
    end.setDate(end.getDate() + daysNum);
    if (!(end.getTime() > start.getTime())) {
      setError("A data de fim deve ser posterior à data de início.");
      return;
    }

    setSaving(true);
    try {
      const { data: { session } } = await supabase.auth.getSession();
      // Created as a draft on purpose: publication waits for payment.
      const { data, error: insErr } = await supabase
        .from("ad_campaigns")
        .insert({
          request_id: request.id,
          seller_id: request.seller_id,
          ad_type: request.ad_type,
          product_id: request.product_id,
          title: title.trim() || null,
          image_url: imageUrl.trim() || null,
          link_url: linkUrl.trim() || null,
          placement,
          priority: Number(priority) || 0,
          price: priceNum,
          starts_at: start.toISOString(),
          ends_at: end.toISOString(),
          status: "draft",
          created_by: session?.user.id,
        })
        .select("id")
        .single();

      if (insErr) {
        const message = insErr.message ?? "Erro desconhecido ao criar campanha.";
        const errorContext = [insErr.message, insErr.details, insErr.hint, insErr.code]
          .filter(Boolean)
          .join(" ");
        const constraintHints: Array<[string, string]> = [
          ["ad_campaigns_product_required", "A campanha de produto exige um produto associado ao pedido."],
          ["ad_campaigns_banner_needs_image", "A campanha do tipo banner exige uma imagem."],
          ["ad_campaigns_dates_ordered", "A data final tem de ser posterior à data inicial."],
          ["ad_campaigns_placement_check", "A posição seleccionada não é permitida."],
          ["ad_campaigns_live_requires_payment", "A campanha só pode ser agendada ou activada depois da confirmação do pagamento."],
        ];
        const hint = constraintHints.find(([constraint]) => errorContext.includes(constraint));
        setError(
          hint
            ? hint[1] + " (constraint: " + hint[0] + ")"
            : "Não foi possível criar a campanha: " + message,
        );
        return;
      }

      await supabase.from("admin_audit_log").insert({
        admin_id: session?.user.id,
        action: "ad_campaign_created",
        target_type: "ad",
        target_id: data!.id,
        details: { request_id: request.id, price: priceNum, days: daysNum, placement },
      });

      onCreated();
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="fixed inset-0 bg-black/40 flex items-center justify-center p-4 z-50">
      <div className="bg-white rounded-xl max-w-lg w-full max-h-[90vh] overflow-y-auto">
        <div className="p-5 border-b border-[var(--border)]">
          <h3 className="font-bold text-lg">Criar campanha</h3>
          <p className="text-sm text-[var(--muted)] mt-0.5">
            {AD_TYPE_LABEL[request.ad_type]}
            {request.product?.name ? ` — ${request.product.name}` : ""}
          </p>
        </div>

        <div className="p-5 space-y-4">
          <div className="bg-blue-50 border border-blue-200 rounded-lg p-3 text-sm text-blue-900">
            A campanha é criada como rascunho. Só pode ser publicada depois de confirmar o pagamento.
          </div>

          <label className="block">
            <span className="text-sm font-medium">Posição</span>
            <select value={placement} onChange={(e) => setPlacement(e.target.value)}
              className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm">
              {Object.entries(PLACEMENT_LABEL).map(([v, l]) => (
                <option key={v} value={v}>{l}</option>
              ))}
            </select>
          </label>

          <div className="grid grid-cols-2 gap-3">
            <label className="block">
              <span className="text-sm font-medium">Preço (MT)</span>
              <input value={price} onChange={(e) => setPrice(e.target.value)} inputMode="decimal"
                className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm" />
            </label>
            <label className="block">
              <span className="text-sm font-medium">Duração (dias)</span>
              <input value={days} onChange={(e) => setDays(e.target.value)} inputMode="numeric"
                className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm" />
            </label>
          </div>

          <div className="grid grid-cols-2 gap-3">
            <label className="block">
              <span className="text-sm font-medium">Início</span>
              <input type="date" value={startsAt} onChange={(e) => setStartsAt(e.target.value)}
                className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm" />
            </label>
            <label className="block">
              <span className="text-sm font-medium">Prioridade</span>
              <input value={priority} onChange={(e) => setPriority(e.target.value)} inputMode="numeric"
                className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm" />
            </label>
          </div>

          <label className="block">
            <span className="text-sm font-medium">
              Título {request.ad_type !== "banner" && <span className="text-[var(--muted)]">(opcional)</span>}
            </span>
            <input value={title} onChange={(e) => setTitle(e.target.value)}
              className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm" />
          </label>

          {request.ad_type === "banner" && (
            <>
              <label className="block">
                <span className="text-sm font-medium">Imagem do banner (URL)</span>
                <input value={imageUrl} onChange={(e) => setImageUrl(e.target.value)}
                  placeholder="https://..."
                  className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm" />
              </label>
              <label className="block">
                <span className="text-sm font-medium">Link de destino (opcional)</span>
                <input value={linkUrl} onChange={(e) => setLinkUrl(e.target.value)}
                  placeholder="https://..."
                  className="mt-1 w-full border border-[var(--border)] rounded-lg px-3 py-2 text-sm" />
              </label>
            </>
          )}

          {error && (
            <div className="bg-red-50 border border-red-200 rounded-lg p-3 text-sm text-red-700 flex items-start gap-2">
              <XCircle size={16} className="shrink-0 mt-0.5" />
              <span>{error}</span>
            </div>
          )}
        </div>

        <div className="p-5 border-t border-[var(--border)] flex gap-2 justify-end">
          <button onClick={onClose} disabled={saving}
            className="px-4 py-2 rounded-lg border border-[var(--border)] text-sm font-medium hover:bg-gray-50 disabled:opacity-40">
            Cancelar
          </button>
          <button onClick={submit} disabled={saving}
            className="px-4 py-2 rounded-lg bg-[var(--primary)] text-white text-sm font-medium hover:opacity-90 disabled:opacity-40">
            {saving ? "A criar..." : "Criar rascunho"}
          </button>
        </div>
      </div>
    </div>
  );
}
