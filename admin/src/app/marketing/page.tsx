"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import MarketingForm, { POSITIONS } from "@/components/MarketingForm";
import { Megaphone, Tag, Image, Plus, Trash2, ToggleLeft, ToggleRight } from "lucide-react";

type Coupon = { id: string; code: string; discount_type: string; discount_value: number; min_purchase: number; max_uses: number | null; used_count: number; active: boolean; valid_until: string | null; created_at: string; };
type Banner = { media_type: string; id: string; title: string; image_url: string; link_url: string | null; position: string; active: boolean; sort_order: number; created_at: string; };
type Campaign = { id: string; name: string; description: string | null; type: string | null; status: string; start_date: string | null; end_date: string | null; created_at: string; };

export default function MarketingPage() {
  const [tab, setTab] = useState<"coupons" | "banners" | "campaigns">("coupons");
  const [coupons, setCoupons] = useState<Coupon[]>([]);
  const [banners, setBanners] = useState<Banner[]>([]);
  const [campaigns, setCampaigns] = useState<Campaign[]>([]);
  const [loading, setLoading] = useState(true);
  const [showForm, setShowForm] = useState(false);
  const [form, setForm] = useState<any>({});

  useEffect(() => { loadAll(); }, []);

  async function loadAll() {
    setLoading(true);
    const [c, b, camp] = await Promise.all([
      supabase.from("coupons").select("*").order("created_at", { ascending: false }),
      supabase.from("banners").select("*").order("sort_order"),
      supabase.from("campaigns").select("*").order("created_at", { ascending: false }),
    ]);
    setCoupons(c.data || []);
    setBanners(b.data || []);
    setCampaigns(camp.data || []);
    setLoading(false);
  }

  async function createCoupon() {
    const { data: { session } } = await supabase.auth.getSession();
    const { error } = await supabase.from("coupons").insert({ code: form.code?.toUpperCase(), discount_type: form.discount_type || "percentage", discount_value: parseFloat(form.discount_value) || 0, min_purchase: parseFloat(form.min_purchase) || 0, max_uses: form.max_uses ? parseInt(form.max_uses) : null, valid_until: form.valid_until || null, created_by: session?.user.id });
    // keep the form filled in when the coupon could not be created
    if (error) { alert(`Não foi possível criar o cupão: ${error.message}`); return; }
    setShowForm(false); setForm({}); loadAll();
  }

  // RLS can block an update or delete without an error, so check that a row changed.
  function reloadAfter({ data, error }: { data: unknown[] | null; error: { message: string } | null }) {
    if (error || !data?.length) alert(`Não foi possível guardar: ${error?.message || "sem permissão"}`);
    loadAll();
  }

  async function toggleCoupon(id: string, active: boolean) { reloadAfter(await supabase.from("coupons").update({ active: !active }).eq("id", id).select("id")); }
  async function toggleBanner(id: string, active: boolean) { reloadAfter(await supabase.from("banners").update({ active: !active }).eq("id", id).select("id")); }

  async function deleteCoupon(id: string) { if (!confirm("Eliminar este cupão?")) return; reloadAfter(await supabase.from("coupons").delete().eq("id", id).select("id")); }
  async function deleteBanner(id: string) { if (!confirm("Eliminar este banner?")) return; reloadAfter(await supabase.from("banners").delete().eq("id", id).select("id")); }

  async function setCampaignStatus(id: string, status: string) { reloadAfter(await supabase.from("campaigns").update({ status }).eq("id", id).select("id")); }
  async function deleteCampaign(id: string) { if (!confirm("Eliminar esta campanha?")) return; reloadAfter(await supabase.from("campaigns").delete().eq("id", id).select("id")); }

  const fmtDate = (d: string | null) => d ? new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", year: "numeric" }) : "—";

  const inputCls = "w-full px-3 py-2 border border-[var(--border)] rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-[var(--primary)]";

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div className="flex justify-between items-start">
          <div><h1 className="text-2xl font-bold">Marketing</h1><p className="text-[var(--muted)] mt-1">Cupões, banners e campanhas promocionais</p></div>
          <button onClick={() => { setShowForm(true); setForm({}); }} className="px-4 py-2 bg-[var(--primary)] text-white rounded-lg text-sm font-medium hover:opacity-90 flex items-center gap-2"><Plus size={16} />Novo {tab === "coupons" ? "Cupão" : tab === "banners" ? "Banner" : "Campanha"}</button>
        </div>

        <div className="flex gap-2">
          {(["coupons", "banners", "campaigns"] as const).map((t) => (
            <button key={t} onClick={() => { setTab(t); setShowForm(false); }} className={`px-4 py-2 rounded-lg text-sm font-medium transition ${tab === t ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>
              {t === "coupons" ? "Cupões" : t === "banners" ? "Banners" : "Campanhas"}
            </button>
          ))}
        </div>

        {showForm && (
          <div className="bg-white rounded-xl border border-[var(--border)] p-6 space-y-4">
            <h3 className="font-semibold">Novo {tab === "coupons" ? "Cupão" : tab === "banners" ? "Banner" : "Campanha"}</h3>
            {tab === "coupons" && (<>
              <div className="grid grid-cols-2 gap-4">
                <div><label className="text-xs text-[var(--muted)]">Código</label><input className={inputCls} value={form.code || ""} onChange={(e) => setForm({ ...form, code: e.target.value })} placeholder="BANCA20" /></div>
                <div><label className="text-xs text-[var(--muted)]">Tipo</label><select className={inputCls} value={form.discount_type || "percentage"} onChange={(e) => setForm({ ...form, discount_type: e.target.value })}><option value="percentage">Percentagem</option><option value="fixed">Valor fixo</option></select></div>
                <div><label className="text-xs text-[var(--muted)]">Valor</label><input className={inputCls} type="number" value={form.discount_value || ""} onChange={(e) => setForm({ ...form, discount_value: e.target.value })} /></div>
                <div><label className="text-xs text-[var(--muted)]">Compra mínima (MT)</label><input className={inputCls} type="number" value={form.min_purchase || ""} onChange={(e) => setForm({ ...form, min_purchase: e.target.value })} /></div>
                <div><label className="text-xs text-[var(--muted)]">Máx. utilizações</label><input className={inputCls} type="number" value={form.max_uses || ""} onChange={(e) => setForm({ ...form, max_uses: e.target.value })} /></div>
                <div><label className="text-xs text-[var(--muted)]">Válido até</label><input className={inputCls} type="date" value={form.valid_until || ""} onChange={(e) => setForm({ ...form, valid_until: e.target.value })} /></div>
              </div>
              <button onClick={createCoupon} className="px-6 py-2.5 bg-[var(--primary)] text-white rounded-lg text-sm font-medium hover:opacity-90">Criar Cupão</button>
            </>)}
            {tab !== "coupons" && (
              <MarketingForm key={tab} kind={tab === "banners" ? "banner" : "campaign"} coupons={coupons.filter((c) => c.active).map((c) => c.code)} onDone={() => { setShowForm(false); loadAll(); }} />
            )}
          </div>
        )}

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden">
          {loading ? <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div> : (
            <>
              {tab === "coupons" && (coupons.length === 0 ? <div className="p-16 text-center"><Tag className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhum cupão criado.</p></div> : (
                <table className="w-full"><thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Código</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Desconto</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Utilizações</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Válido até</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acções</th>
                </tr></thead><tbody className="divide-y divide-[var(--border)]">
                  {coupons.map((c) => (
                    <tr key={c.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3"><span className="font-mono font-semibold text-sm bg-gray-100 px-2 py-1 rounded">{c.code}</span></td>
                      <td className="px-6 py-3 text-sm">{c.discount_type === "percentage" ? `${c.discount_value}%` : `${c.discount_value} MT`}</td>
                      <td className="px-6 py-3 text-sm">{c.used_count}{c.max_uses ? `/${c.max_uses}` : ""}</td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(c.valid_until)}</td>
                      <td className="px-6 py-3 flex gap-1">
                        <button onClick={() => toggleCoupon(c.id, c.active)} className={`p-1.5 rounded-lg ${c.active ? "bg-green-50 text-green-600" : "bg-gray-50 text-gray-400"}`}>{c.active ? <ToggleRight size={16} /> : <ToggleLeft size={16} />}</button>
                        <button onClick={() => deleteCoupon(c.id)} className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100"><Trash2 size={16} /></button>
                      </td>
                    </tr>
                  ))}
                </tbody></table>
              ))}

              {tab === "banners" && (banners.length === 0 ? <div className="p-16 text-center"><Image className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhum banner criado.</p></div> : (
                <div className="grid grid-cols-1 md:grid-cols-2 gap-4 p-4">
                  {banners.map((b) => (
                    <div key={b.id} className="border border-[var(--border)] rounded-lg overflow-hidden">
                      {b.media_type === "video" ? <video src={b.image_url} className="w-full h-32 object-cover" muted loop autoPlay playsInline /> : <img src={b.image_url} alt={b.title} className="w-full h-32 object-cover" />}
                      <div className="p-3 flex justify-between items-center">
                        <div><p className="font-medium text-sm">{b.title}</p><p className="text-xs text-[var(--muted)]">{POSITIONS[b.position]?.label ?? b.position}</p></div>
                        <div className="flex gap-1">
                          <button onClick={() => toggleBanner(b.id, b.active)} className={`p-1.5 rounded-lg ${b.active ? "bg-green-50 text-green-600" : "bg-gray-50 text-gray-400"}`}>{b.active ? <ToggleRight size={16} /> : <ToggleLeft size={16} />}</button>
                          <button onClick={() => deleteBanner(b.id)} className="p-1.5 rounded-lg bg-red-50 text-red-600 hover:bg-red-100"><Trash2 size={16} /></button>
                        </div>
                      </div>
                    </div>
                  ))}
                </div>
              ))}

              {tab === "campaigns" && (campaigns.length === 0 ? <div className="p-16 text-center"><Megaphone className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhuma campanha criada.</p></div> : (
                <table className="w-full"><thead><tr className="border-b border-[var(--border)] bg-gray-50">
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Nome</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Tipo</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Estado</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Período</th>
                  <th className="text-left text-xs font-semibold text-[var(--muted)] uppercase px-6 py-3">Acções</th>
                </tr></thead><tbody className="divide-y divide-[var(--border)]">
                  {campaigns.map((c) => (
                    <tr key={c.id} className="hover:bg-gray-50">
                      <td className="px-6 py-3 text-sm font-medium">{c.name}</td>
                      <td className="px-6 py-3 text-sm capitalize">{c.type}</td>
                      <td className="px-6 py-3"><span className={`text-xs font-semibold px-2 py-0.5 rounded-full ${c.status === "active" ? "bg-green-100 text-green-700" : c.status === "paused" ? "bg-amber-100 text-amber-700" : "bg-gray-100 text-gray-700"}`}>{c.status}</span></td>
                      <td className="px-6 py-3 text-sm text-[var(--muted)]">{fmtDate(c.start_date)} — {fmtDate(c.end_date)}</td>
                      <td className="px-6 py-3 text-xs whitespace-nowrap">
                        <button onClick={() => setCampaignStatus(c.id, c.status === "active" ? "paused" : "active")} className="px-2 py-1 rounded-lg bg-blue-50 text-blue-700 font-medium mr-1">{c.status === "active" ? "Pausar" : "Ativar"}</button>
                        <button onClick={() => deleteCampaign(c.id)} className="px-2 py-1 rounded-lg bg-red-50 text-red-700 font-medium">Eliminar</button>
                      </td>
                    </tr>
                  ))}
                </tbody></table>
              ))}
            </>
          )}
        </div>
      </div>
    </AdminLayout>
  );
}
