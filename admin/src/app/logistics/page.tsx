"use client";

import { useEffect, useState } from "react";
import DeliveryRules from "@/components/DeliveryRules";
import CourierReview from "@/components/CourierReview";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";

type Courier = {
  profile_id: string; kind: string; display_name: string; vehicle: string; max_kg: number; max_items: number;
  province: string; id_photo: string; selfie: string; vehicle_photo: string; license_photo: string | null; rider_vehicle_photo: string | null;
  company_photo: string | null; license_number: string | null; plate: string | null; status: string; rejection_reason: string | null; created_at: string;
};
type Delivery = {
  id: string; status: string; total_kg: number; items: number; province: string | null; pay: number; eta: string | null;
  created_at: string; store_name: string | null; buyer_name: string; delivery_address: string; courier: string | null;
};
type Settings = { base_fee: number; per_kg: number; platform_percent: number };

const STATUS: Record<string, string> = {
  pending: "Em análise", approved: "Aprovado", rejected: "Recusado", suspended: "Suspenso",
  searching: "À procura de estafeta", accepted: "Aceite", picked_up: "Recolhida", in_transit: "Em trânsito",
  delivered: "Entregue", cancelled: "Cancelada",
};
const DOCS = [["id_photo", "BI"], ["selfie", "Rosto"], ["vehicle_photo", "Veículo"], ["rider_vehicle_photo", "Veículo com o entregador"], ["license_photo", "Carta"], ["company_photo", "Empresa"]] as const;
type Claim = {
  alert?: string | null;
  purchase_id: string; photo: string | null; claimed_at: string | null; release_at: string | null; disputed_at: string | null; dispute_reason: string | null;
  total: number; fulfilment: string; buyer_name: string; buyer_phone: string; store_name: string | null;
};
const input = "px-3 py-2 rounded-lg border border-gray-300 text-sm";

export default function LogisticsPage() {
  const [couriers, setCouriers] = useState<Courier[]>([]);
  const [deliveries, setDeliveries] = useState<Delivery[]>([]);
  const [settings, setSettings] = useState<Settings | null>(null);
  const [message, setMessage] = useState("");
  const [claims, setClaims] = useState<Claim[]>([]);

  async function loadLists() {
    const cl = await supabase.rpc("admin_claims");
    setClaims(cl.data ?? []);
    const [c, d] = await Promise.all([
      supabase.from("courier").select("*").order("created_at", { ascending: false }),
      supabase.rpc("admin_deliveries"),
    ]);
    if (c.error || d.error) setMessage((c.error ?? d.error)!.message);
    setCouriers(c.data ?? []);
    setDeliveries(d.data ?? []);
  }

  // not reloaded by live updates, so it never overwrites what is being typed
  async function loadSettings() {
    const { data } = await supabase.from("logistics_settings").select("base_fee, per_kg, platform_percent").maybeSingle();
    setSettings(data);
  }

  useLive(["courier", "delivery_job"], () => { loadLists(); });
  useEffect(() => { loadLists(); loadSettings(); }, []);

  async function review(c: Courier, status: "approved" | "rejected" | "suspended") {
    let reason: string | null = null;
    if (status !== "approved") {
      reason = prompt("Motivo (o estafeta vai ver):");
      if (!reason) return;
    } else if (!confirm(`Aprovar ${c.display_name}?`)) return;
    const { error } = await supabase.rpc("review_courier", { p_id: c.profile_id, p_status: status, p_reason: reason });
    setMessage(error ? error.message : "Guardado.");
    loadLists();
  }

  // the bucket is private: each photo opens through a short-lived link
  async function openDocument(path: string) {
    const tab = window.open("", "_blank");
    const { data, error } = await supabase.storage.from("kyc-documents").createSignedUrl(path, 600);
    if (error || !data) {
      tab?.close();
      return setMessage("Não foi possível abrir o documento.");
    }
    if (tab) tab.location.href = data.signedUrl;
  }

  async function resolve(c: Claim, release: boolean) {
    if (!confirm(release ? "Libertar o pagamento à loja e ao estafeta?" : `Devolver ${Number(c.total).toFixed(2)} MT ao cliente?`)) return;
    const { error } = await supabase.rpc("resolve_claim", { p_purchase: c.purchase_id, p_release: release });
    setMessage(error ? error.message : "Decisão registada.");
    loadLists();
  }

  async function saveSettings() {
    if (!settings) return;
    const { error } = await supabase.rpc("set_logistics_settings", {
      p_base: settings.base_fee, p_per_kg: settings.per_kg, p_percent: settings.platform_percent,
    });
    setMessage(error ? error.message : "Preços de entrega guardados.");
    loadSettings();
  }

  const field = (label: string, key: keyof Settings) => (
    <label className="text-sm text-gray-500">
      {label}
      <input type="number" min={0} value={settings?.[key] ?? ""} className={`${input} block mt-1 w-40`}
        onChange={(e) => setSettings({ ...settings!, [key]: Number(e.target.value) })} />
    </label>
  );

  return (
    <AdminLayout>
      <div className="space-y-6">
        <h1 className="text-2xl font-bold">Logística</h1>
        {message && <p className="rounded-lg bg-blue-50 text-blue-900 p-3 text-sm">{message}</p>}

        {claims.length > 0 && (
          <section className="bg-white rounded-xl border border-amber-300 p-5 space-y-3">
            <h2 className="font-semibold">Encomendas à espera de decisão</h2>
            <p className="text-sm text-gray-500">O dinheiro está retido: nada é libertado sozinho. Fale com o cliente e o estafeta antes de decidir. Só os Super Admins decidem.</p>
            {claims.map((c) => (
              <div key={c.purchase_id} className="border border-gray-200 rounded-lg p-3 space-y-1 text-sm">
                <p><b>{Number(c.total).toFixed(2)} MT</b> · {c.store_name} → {c.buyer_name} ({c.buyer_phone}) · {c.fulfilment === "pickup" ? "Recolha" : "Entrega"}</p>
                {c.alert && <p className="text-amber-700">Alerta: {c.alert}</p>}
                {c.disputed_at && <p className="text-red-700">Contestada: {c.dispute_reason}</p>}
                {c.release_at && !c.disputed_at && <p className="text-gray-500">Liberta sozinha em {new Date(c.release_at).toLocaleString("pt-PT")}</p>}
                <div className="flex flex-wrap gap-2">
                  {c.photo && <button onClick={() => openDocument(c.photo!)} className="underline text-blue-700">Ver prova</button>}
                  <button onClick={() => resolve(c, true)} className="px-3 py-1 rounded-lg bg-green-700 text-white">Libertar pagamento</button>
                  <button onClick={() => resolve(c, false)} className="px-3 py-1 rounded-lg border border-gray-300">Reembolsar cliente</button>
                </div>
              </div>
            ))}
          </section>
        )}

        <section className="bg-white rounded-xl border border-gray-200 p-5 space-y-3">
          <h2 className="font-semibold">Estafetas e empresas</h2>
          {couriers.length === 0 && <p className="text-sm text-gray-500">Ainda não há pedidos.</p>}
          {couriers.map((c) => (
            <div key={c.profile_id} className="border border-gray-200 rounded-lg p-3 space-y-2">
              <p className="text-sm"><b>{c.display_name}</b> · {c.kind} · {STATUS[c.status]}</p>
              <p className="text-xs text-gray-500">{c.vehicle} · até {c.max_kg} kg e {c.max_items} artigos · {c.province}{c.plate ? ` · matrícula ${c.plate}` : ""}{c.license_number ? ` · carta ${c.license_number}` : ""}{c.rejection_reason ? ` · ${c.rejection_reason}` : ""}</p>
              <div className="flex flex-wrap gap-2 text-sm">
                {c.status !== "approved" && <button onClick={() => review(c, "approved")} className="px-3 py-1 rounded-lg bg-green-700 text-white">Aprovar</button>}
                {c.status === "pending" && <button onClick={() => review(c, "rejected")} className="px-3 py-1 rounded-lg border border-gray-300">Recusar</button>}
                {c.status === "approved" && <button onClick={() => review(c, "suspended")} className="px-3 py-1 rounded-lg border border-gray-300">Suspender</button>}
              </div>
              <CourierReview courier={c} open={openDocument} done={loadLists} />
            </div>
          ))}
        </section>

        <section className="bg-white rounded-xl border border-gray-200 p-5 overflow-x-auto">
          <h2 className="font-semibold mb-3">Entregas</h2>
          {deliveries.length === 0 ? <p className="text-sm text-gray-500">Ainda não há entregas.</p> : (
            <table className="w-full text-sm">
              <thead><tr className="text-left text-gray-500"><th>Pedida em</th><th>Loja</th><th>Cliente e morada</th><th>Carga</th><th>Estafeta</th><th>Estado</th><th>Previsão</th><th>Paga ao estafeta</th></tr></thead>
              <tbody>
                {deliveries.map((d) => (
                  <tr key={d.id} className="border-t border-gray-100">
                    <td>{new Date(d.created_at).toLocaleString("pt-PT")}</td>
                    <td>{d.store_name}</td>
                    <td>{d.buyer_name}<br /><span className="text-gray-500">{d.delivery_address}</span></td>
                    <td>{d.total_kg} kg · {d.items}</td>
                    <td>{d.courier ?? "—"}</td>
                    <td>{STATUS[d.status]}</td>
                    <td>{d.eta ? new Date(d.eta).toLocaleString("pt-PT") : "—"}</td>
                    <td>{Number(d.pay).toFixed(2)} MT</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </section>

        <section className="bg-white rounded-xl border border-gray-200 p-5 space-y-3">
          <h2 className="font-semibold">Preços de entrega</h2>
          <p className="text-sm text-gray-500">O cliente paga a taxa base, mais o valor por cada kg acima do primeiro. A plataforma fica com a percentagem; o resto é do estafeta. Só os Super Admins podem mudar.</p>
          <div className="flex flex-wrap gap-4 items-end">
            {field("Taxa base, mínimo 100 (MT)", "base_fee")}
            {field("Por kg extra (MT)", "per_kg")}
            {field("Plataforma (%)", "platform_percent")}
            <button onClick={saveSettings} className="px-4 py-2 rounded-lg bg-blue-700 text-white text-sm">Guardar</button>
          </div>
        </section>

        <DeliveryRules />
      </div>
    </AdminLayout>
  );
}
