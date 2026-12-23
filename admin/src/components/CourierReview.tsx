"use client";

import { useCallback, useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";

const DOCS: [string, string, string][] = [
  ["bi", "id_photo", "BI"],
  ["selfie", "selfie", "Rosto"],
  ["license", "license_photo", "Carta de condução"],
  ["vehicle", "vehicle_photo", "Veículo"],
  ["rider", "rider_vehicle_photo", "Veículo com o entregador"],
  ["company", "company_photo", "Empresa"],
  ["booklet", "booklet_photo", "Livrete"],
  ["insurance", "insurance_photo", "Seguro"],
];
const STATE: Record<string, string> = { approved: "aprovado", requested: "pedido de novo", sent: "reenviado, por rever" };

type Change = { id: string; vehicle: string; plate: string | null; model: string | null; color: string | null; photo: string };
// the row comes with every courier column
type Row = Record<string, unknown> & { profile_id: string };

/** Documents, vehicle change and reputation of one courier. */
export default function CourierReview({ courier, open, done }: { courier: object; open: (path: string) => void; done: () => void }) {
  const c = courier as Row;
  const [change, setChange] = useState<Change | null>(null);
  const [rating, setRating] = useState<{ rating: number; comment: string | null; reported: string | null }[]>([]);
  const [message, setMessage] = useState("");
  const review = (c.doc_review ?? {}) as Record<string, string>;

  const load = useCallback(async () => {
    const [ch, r] = await Promise.all([
      supabase.from("courier_change").select("*").eq("courier_id", c.profile_id).eq("status", "pending").maybeSingle(),
      supabase.from("courier_review").select("rating, comment, reported").eq("courier_id", c.profile_id),
    ]);
    setChange(ch.data);
    setRating(r.data ?? []);
  }, [c.profile_id]);
  useEffect(() => { load(); }, [load]);

  async function document(doc: string, ok: boolean) {
    let expires: string | null = null;
    if (ok && (doc === "bi" || doc === "license" || doc === "insurance")) {
      const answer = prompt("Validade do documento (AAAA-MM-DD). Deixe vazio se não souber:");
      if (answer === null) return;
      if (answer && !/^\d{4}-\d{2}-\d{2}$/.test(answer)) return setMessage("Data inválida: use AAAA-MM-DD.");
      expires = answer || null;
    }
    const { error } = await supabase.rpc("review_courier_document", { p_courier: c.profile_id, p_doc: doc, p_ok: ok, p_expires: expires });
    setMessage(error ? error.message : ok ? "Documento aprovado." : "Pedido enviado ao estafeta.");
    done();
  }

  async function vehicle(approve: boolean) {
    const reason = approve ? null : prompt("Motivo da recusa:");
    if (!approve && !reason) return;
    const { error } = await supabase.rpc("review_vehicle_change", { p_id: change!.id, p_approve: approve, p_reason: reason });
    setMessage(error ? error.message : "Decisão registada.");
    load();
    done();
  }

  const average = rating.length ? (rating.reduce((s, r) => s + r.rating, 0) / rating.length).toFixed(1) : "—";
  return (
    <div className="space-y-2 text-sm">
      <p className="text-gray-500">
        {String(c.code ?? "")} · {c.online ? "🟢 Online" : "Offline"} · {average} ★ ({rating.length})
      </p>
      {DOCS.filter(([, column]) => c[column]).map(([doc, column, label]) => (
        <div key={doc} className="flex flex-wrap items-center gap-2">
          <button onClick={() => open(c[column] as string)} className="underline text-blue-700">{label}</button>
          {review[doc] && <span className="text-gray-500">({STATE[review[doc]] ?? review[doc]})</span>}
          <button onClick={() => document(doc, true)} className="px-2 rounded bg-green-50 text-green-700">Aprovar</button>
          <button onClick={() => document(doc, false)} className="px-2 rounded bg-amber-50 text-amber-700">Pedir de novo</button>
        </div>
      ))}
      {change && (
        <div className="rounded-lg border border-amber-300 p-2 space-y-1">
          <p>Pede mudança de veículo: <b>{change.vehicle}</b> {change.plate} {change.model} {change.color}</p>
          <button onClick={() => open(change.photo)} className="underline text-blue-700 mr-2">Ver fotografia</button>
          <button onClick={() => vehicle(true)} className="px-2 rounded bg-green-700 text-white mr-2">Aprovar</button>
          <button onClick={() => vehicle(false)} className="px-2 rounded border border-gray-300">Recusar</button>
        </div>
      )}
      {rating.filter((r) => r.reported).map((r, i) => (
        <p key={i} className="text-red-700">Avaliação contestada ({r.rating} ★ “{r.comment}”): {r.reported}</p>
      ))}
      {message && <p role="status" className="text-blue-800">{message}</p>}
    </div>
  );
}
