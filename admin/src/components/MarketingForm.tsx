"use client";

import { useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";
import { Upload } from "lucide-react";

export const POSITIONS: Record<string, { label: string; size: string; ratio: string }> = {
  home: { label: "Home — Topo (carrossel)", size: "16:9 · 1200×675 px", ratio: "16 / 9" },
  home_mid: { label: "Home — Meio (faixa)", size: "16:6 · 1200×450 px", ratio: "16 / 6" },
  category: { label: "Categorias (topo)", size: "16:6 · 1200×450 px", ratio: "16 / 6" },
  checkout: { label: "Carrinho / Checkout", size: "16:4 · 1200×300 px", ratio: "16 / 4" },
  popup: { label: "Pop-up", size: "4:5 · 1080×1350 px", ratio: "4 / 5" },
};

const CATEGORIES: [string, string][] = [
  ["moda", "Moda"], ["eletronicos", "Eletrónicos"], ["computadores", "Computadores"], ["casa", "Casa"], ["beleza", "Beleza"],
  ["saude", "Saúde"], ["alimentacao", "Alimentação"], ["desporto", "Desporto"], ["brinquedos", "Crianças"], ["livros", "Livros"],
  ["automoveis", "Automóveis"], ["construcao", "Construção"], ["agricultura", "Agricultura"], ["animais", "Animais"],
  ["acessorios", "Acessórios"], ["artesanato", "Artesanato"], ["servicos", "Serviços"], ["outros", "Outros"],
];

const TYPES = ["image/jpeg", "image/png", "image/webp", "video/mp4", "video/webm"];
const input = "w-full px-3 py-2 border border-[var(--border)] rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-[var(--primary)]";

function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return <label className="block"><span className="text-xs text-[var(--muted)]">{label}</span>{children}</label>;
}

export default function MarketingForm({ kind, coupons, onDone }: { kind: "banner" | "campaign"; coupons: string[]; onDone: () => void }) {
  const [f, setF] = useState<Record<string, string>>({ position: "home", action_type: "none", type: "discount", status: "active", sort_order: "0" });
  const [file, setFile] = useState<File | null>(null);
  const [preview, setPreview] = useState("");
  const [products, setProducts] = useState<{ id: string; name: string }[]>([]);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const set = (key: string) => (e: { target: { value: string } }) => setF((v) => ({ ...v, [key]: e.target.value }));
  const banner = kind === "banner";
  const position = POSITIONS[f.position];
  const media = preview || f.url || "";
  const video = file ? file.type.startsWith("video/") : /\.(mp4|webm)(\?|$)/i.test(f.url || "");

  useEffect(() => {
    supabase.from("product").select("id,name").eq("active", true).order("name").limit(500).then(({ data }) => setProducts(data || []));
  }, []);
  useEffect(() => () => { if (preview) URL.revokeObjectURL(preview); }, [preview]);

  function pick(picked?: File) {
    if (!picked) return;
    setError("");
    if (!TYPES.includes(picked.type)) return setError("Use JPG, PNG, WEBP, MP4 ou WEBM.");
    const max = picked.type.startsWith("video/") ? 15 : 5;
    if (picked.size > max * 1024 * 1024) return setError(`Ficheiro demasiado grande: máximo ${max} MB.`);
    setFile(picked);
    setPreview(URL.createObjectURL(picked));
  }

  async function save() {
    setError("");
    if (banner && !f.title?.trim()) return setError("Indique o título.");
    if (!banner && !f.name?.trim()) return setError("Indique o nome.");
    if (banner && !file && !f.url?.trim()) return setError("Escolha a mídia do banner.");
    if (f.url && !file && !f.url.startsWith("https://")) return setError("O URL tem de começar por https://");
    if (banner && f.action_type !== "none" && !f.action_value) return setError("Escolha o destino do clique.");
    if (banner && f.action_type === "url" && !f.action_value.startsWith("https://")) return setError("O link tem de começar por https://");
    if (f.start_date && f.end_date && f.end_date < f.start_date) return setError("A data de fim é anterior à de início.");

    setSaving(true);
    try {
      let url = f.url?.trim() || null;
      if (file) {
        const path = `${kind}/${crypto.randomUUID()}.${file.type.split("/")[1]}`;
        const up = await supabase.storage.from("marketing-assets").upload(path, file, { contentType: file.type });
        if (up.error) throw up.error;
        url = supabase.storage.from("marketing-assets").getPublicUrl(path).data.publicUrl;
      }
      const { data: { session } } = await supabase.auth.getSession();
      // whole days in Mozambique time, the end date included
      const start = f.start_date ? `${f.start_date}T00:00:00+02:00` : null;
      const end = f.end_date ? `${f.end_date}T${banner ? "23:59:59" : "00:00:00"}+02:00` : null;
      const common = { position: f.position, media_type: video ? "video" : "image", start_date: start, end_date: end, created_by: session?.user.id };
      const { error: failed } = banner
        ? await supabase.from("banners").insert({
            ...common, title: f.title.trim(), image_url: url, action_type: f.action_type,
            action_value: f.action_type === "none" ? null : f.action_value, sort_order: Number(f.sort_order) || 0,
            category: f.position === "category" ? f.category || null : null,
          })
        : await supabase.from("campaigns").insert({
            ...common, name: f.name.trim(), description: f.description || null, type: f.type, status: f.status,
            media_url: url, coupon_code: f.coupon_code || null,
          });
      if (failed) throw failed;
      onDone();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="grid grid-cols-1 lg:grid-cols-[1fr_260px] gap-6">
      <div className="space-y-4">
        {banner ? (
          <Field label="Título"><input className={input} value={f.title || ""} onChange={set("title")} placeholder="Promoção de Fim de Semana" /></Field>
        ) : (<>
          <div className="grid grid-cols-2 gap-4">
            <Field label="Nome"><input className={input} value={f.name || ""} onChange={set("name")} /></Field>
            <Field label="Tipo"><select className={input} value={f.type} onChange={set("type")}><option value="discount">Desconto</option><option value="featured">Destaque</option><option value="notification">Notificação</option><option value="banner">Banner</option></select></Field>
          </div>
          <Field label="Descrição"><textarea className={input} rows={2} value={f.description || ""} onChange={set("description")} /></Field>
        </>)}

        <label
          onDragOver={(e) => e.preventDefault()}
          onDrop={(e) => { e.preventDefault(); pick(e.dataTransfer.files[0]); }}
          className="block cursor-pointer border-2 border-dashed border-[var(--border)] rounded-xl p-5 text-center text-sm hover:bg-gray-50">
          <Upload className="mx-auto mb-2 text-[var(--muted)]" size={24} />
          <span className="font-medium">{file ? file.name : banner ? "Arraste a foto ou o vídeo, ou clique para escolher" : "Capa da campanha (opcional): arraste ou clique"}</span>
          <span className="block text-xs text-[var(--muted)] mt-1">Recomendado {position.size}. Fotos até 5 MB; vídeos MP4/WEBM de 5 a 15 s, até 15 MB.</span>
          <input type="file" accept={TYPES.join(",")} className="sr-only" onChange={(e) => pick(e.target.files?.[0])} />
        </label>
        <Field label="Ou colar um URL externo (https)"><input className={input} value={f.url || ""} onChange={set("url")} disabled={!!file} /></Field>

        <div className="grid grid-cols-2 gap-4">
          <Field label="Posição na app"><select className={input} value={f.position} onChange={set("position")}>{Object.entries(POSITIONS).map(([v, p]) => <option key={v} value={v}>{p.label}</option>)}</select></Field>
          {banner && f.position === "category" && (
            <Field label="Só nesta categoria"><select className={input} value={f.category || ""} onChange={set("category")}><option value="">Todas</option>{CATEGORIES.map(([v, l]) => <option key={v} value={v}>{l}</option>)}</select></Field>
          )}
          {banner ? (<>
            <Field label="Ao clicar"><select className={input} value={f.action_type} onChange={(e) => setF((v) => ({ ...v, action_type: e.target.value, action_value: "" }))}><option value="none">Não fazer nada</option><option value="product">Abrir um produto</option><option value="category">Abrir uma categoria</option><option value="coupon">Aplicar um cupão</option><option value="url">Link externo</option></select></Field>
            {f.action_type === "product" && <Field label="Produto"><select className={input} value={f.action_value || ""} onChange={set("action_value")}><option value="">Escolher…</option>{products.map((p) => <option key={p.id} value={p.id}>{p.name}</option>)}</select></Field>}
            {f.action_type === "category" && <Field label="Categoria"><select className={input} value={f.action_value || ""} onChange={set("action_value")}><option value="">Escolher…</option>{CATEGORIES.map(([v, l]) => <option key={v} value={v}>{l}</option>)}</select></Field>}
            {f.action_type === "coupon" && <Field label="Cupão"><select className={input} value={f.action_value || ""} onChange={set("action_value")}><option value="">Escolher…</option>{coupons.map((c) => <option key={c} value={c}>{c}</option>)}</select></Field>}
            {f.action_type === "url" && <Field label="Link (https)"><input className={input} value={f.action_value || ""} onChange={set("action_value")} /></Field>}
            <Field label="Ordem (menor aparece primeiro)"><input className={input} type="number" value={f.sort_order} onChange={set("sort_order")} /></Field>
          </>) : (<>
            <Field label="Cupão ligado (opcional)"><select className={input} value={f.coupon_code || ""} onChange={set("coupon_code")}><option value="">Sem cupão</option>{coupons.map((c) => <option key={c} value={c}>{c}</option>)}</select></Field>
            <Field label="Estado"><select className={input} value={f.status} onChange={set("status")}><option value="draft">Rascunho</option><option value="scheduled">Agendada</option><option value="active">Ativa</option><option value="paused">Pausada</option></select></Field>
          </>)}
          <Field label="Data início (opcional)"><input className={input} type="date" value={f.start_date || ""} onChange={set("start_date")} /></Field>
          <Field label="Data fim (opcional)"><input className={input} type="date" value={f.end_date || ""} onChange={set("end_date")} /></Field>
        </div>
        {!banner && <p className="text-xs text-[var(--muted)]">O desconto, o valor mínimo e a loja são definidos no cupão ligado. A campanha só aparece na app se tiver capa.</p>}
        {error && <p role="alert" className="text-sm text-red-600">{error}</p>}
        <button onClick={save} disabled={saving} className="px-6 py-2.5 bg-[var(--primary)] text-white rounded-lg text-sm font-medium hover:opacity-90 disabled:opacity-50">
          {saving ? "A publicar…" : banner ? "Criar Banner" : "Criar Campanha"}
        </button>
      </div>

      <div>
        <p className="text-xs text-[var(--muted)] mb-2">Pré-visualização na app</p>
        <div className="mx-auto w-[240px] h-[460px] rounded-[32px] border-8 border-gray-900 bg-gray-50 overflow-hidden p-2 flex flex-col gap-2">
          <div className="h-6 rounded bg-gray-200" />
          {f.position === "home_mid" && <div className="grid grid-cols-2 gap-2"><div className="h-20 rounded bg-gray-200" /><div className="h-20 rounded bg-gray-200" /></div>}
          <div className="rounded-xl overflow-hidden bg-gray-300 flex-none" style={{ aspectRatio: position.ratio }}>
            {media && (video
              ? <video src={media} className="w-full h-full object-cover" muted loop autoPlay playsInline />
              : <img src={media} alt="" className="w-full h-full object-cover" />)}
          </div>
          <div className="grid grid-cols-2 gap-2">{[0, 1, 2, 3].map((i) => <div key={i} className="h-24 rounded bg-gray-200" />)}</div>
        </div>
      </div>
    </div>
  );
}
