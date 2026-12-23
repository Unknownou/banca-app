"use client";

import { useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";

type Rules = { base_km: number; per_km: number; night_factor: number; peak_factor: number; hot_temp: number; hot_factor: number };
type Zone = { id: string; name: string; factor: number; temp_c: number | null };

const FIELDS: [keyof Rules, string, number][] = [
  ["base_km", "Km incluídos na base", 0.5],
  ["per_km", "Por km extra (MT)", 1],
  ["night_factor", "Noite 20h–6h (×)", 0.05],
  ["peak_factor", "Hora de ponta 7–9h e 16–19h (×)", 0.05],
  ["hot_temp", "Calor a partir de (°C)", 1],
  ["hot_factor", "Calor (×)", 0.05],
];

/** How distance, hour, weather and zone change the delivery price. */
export default function DeliveryRules() {
  const [rules, setRules] = useState<Rules | null>(null);
  const [zones, setZones] = useState<Zone[]>([]);
  const [message, setMessage] = useState("");
  const [emergency, setEmergency] = useState("");

  async function load() {
    const [r, z] = await Promise.all([
      supabase.from("logistics_settings").select("base_km, per_km, night_factor, peak_factor, hot_temp, hot_factor").maybeSingle(),
      supabase.from("delivery_zone").select("id, name, factor, temp_c").order("name"),
    ]);
    setRules(r.data);
    setZones(z.data ?? []);
    const phone = await supabase.rpc("emergency_phone");
    setEmergency((phone.data as string | null) ?? "");
  }
  useEffect(() => { load(); }, []);

  async function save() {
    if (!rules) return;
    const { error } = await supabase.rpc("set_delivery_rules", {
      p_base_km: rules.base_km, p_per_km: rules.per_km, p_night: rules.night_factor,
      p_peak: rules.peak_factor, p_hot_temp: rules.hot_temp, p_hot: rules.hot_factor,
    });
    setMessage(error ? error.message : "Regras guardadas.");
    load();
  }

  async function saveEmergency() {
    const { error } = await supabase.rpc("set_emergency_phone", { p_phone: emergency });
    setMessage(error ? "Só Super Admins; use 3 a 15 dígitos." : emergency ? "Número de emergência guardado." : "Botão de emergência desligado.");
  }

  async function saveZone(zone: Zone, factor: number) {
    if (factor === zone.factor) return;
    const { data, error } = await supabase.from("delivery_zone").update({ factor }).eq("id", zone.id).select("id");
    setMessage(error ? "O multiplicador tem de estar entre 1 e 3." : data?.length ? `Zona ${zone.name} guardada.` : "Só os Super Admins podem mudar.");
    load();
  }

  const input = "border border-gray-300 rounded-lg px-2 py-1 text-sm";
  return (
    <section className="bg-white rounded-xl border border-gray-200 p-5 space-y-3">
      <h2 className="font-semibold">Preço automático</h2>
      <p className="text-sm text-gray-500">
        Calculado pela distância entre a loja e o cliente, pela hora, pela temperatura da zona e pela própria zona. Nunca fica abaixo da taxa base (mínimo 100 MT) e sobe no máximo para o dobro pelos multiplicadores.
      </p>
      <div className="flex flex-wrap gap-4 items-end">
        {rules && FIELDS.map(([key, label, step]) => (
          <label key={key} className="text-sm text-gray-500">
            {label}
            <input type="number" step={step} min={0} value={rules[key]} className={`${input} block mt-1 w-32`}
              onChange={(e) => setRules({ ...rules, [key]: Number(e.target.value) })} />
          </label>
        ))}
        <button onClick={save} className="px-4 py-2 rounded-lg bg-blue-700 text-white text-sm">Guardar</button>
      </div>
      <h3 className="font-medium text-sm pt-2">Zonas (multiplicador; 1 = sem acréscimo)</h3>
      <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
        {zones.map((z) => (
          <label key={`${z.id}-${z.factor}`} className="text-sm text-gray-500">
            {z.name} {z.temp_c != null && <span className="text-xs">({z.temp_c} °C)</span>}
            <input type="number" min={1} max={3} step={0.05} defaultValue={z.factor} className={`${input} block mt-1 w-24`}
              onBlur={(e) => saveZone(z, Number(e.target.value))} />
          </label>
        ))}
      </div>
      <h3 className="font-medium text-sm pt-2">Emergência de estafetas</h3>
      <p className="text-sm text-gray-500">O botão só aparece aos estafetas se houver aqui um número atendido por alguém. Vazio desliga-o.</p>
      <div className="flex gap-2 items-end">
        <input aria-label="Número de emergência" value={emergency} onChange={(e) => setEmergency(e.target.value)} placeholder="+2588XXXXXXXX" className={`${input} w-48`} />
        <button onClick={saveEmergency} className="px-4 py-2 rounded-lg bg-blue-700 text-white text-sm">Guardar número</button>
      </div>
      <p className="text-xs text-gray-400">Temperatura: Open-Meteo, actualizada de 30 em 30 minutos.</p>
      {message && <p role="status" className="text-sm text-blue-800">{message}</p>}
    </section>
  );
}
