'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { createClient } from '@supabase/supabase-js';
import { ActionForm } from '@/components/action-form';
import { createAdminCoupon, createCampaignUpload, discardCampaignUpload, publishCampaign } from './actions';

export function MarketingClient() {
  const router = useRouter();
  const [tab,setTab] = useState<'banners'|'coupons'>('banners');
  const [preview,setPreview] = useState<string|null>(null);
  const [mediaType,setMediaType] = useState<'image'|'video'|null>(null);
  const [uploading,setUploading] = useState(false);
  const [error,setError] = useState<string|null>(null);

  async function submitCampaign(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (uploading) return;
    setUploading(true);
    setError(null);
    const form = event.currentTarget;
    const data = new FormData(form);
    const file = data.get('media');
    let uploadedPath: string | null = null;
    try {
      if (!(file instanceof File) || file.size === 0) throw new Error('Seleccione uma imagem ou vídeo.');
      const upload = await createCampaignUpload({fileName:file.name,fileType:file.type,fileSize:file.size});
      if (upload.error !== undefined) throw new Error(upload.error);
      uploadedPath = upload.path;
      const supabase = createClient(upload.supabaseUrl, upload.anonKey);
      const { error: uploadError } = await supabase.storage
        .from('marketing-assets')
        .uploadToSignedUrl(upload.path,upload.token,file,{contentType:file.type,upsert:false});
      if (uploadError) throw new Error('Falha ao enviar o ficheiro: '+uploadError.message);
      const published = await publishCampaign({
        title:String(data.get('title') ?? ''),
        linkUrl:String(data.get('link_url') ?? ''),
        placement:String(data.get('placement') ?? 'home_banner'),
        priority:Number(data.get('priority') ?? 0),
        startsAt:data.get('starts_at') ? new Date(String(data.get('starts_at'))).toISOString() : '',
        endsAt:data.get('ends_at') ? new Date(String(data.get('ends_at'))).toISOString() : '',
        path:upload.path,
        mediaType:file.type.startsWith('video/')?'video':'image',
      });
      if (published.error) throw new Error(published.error);
      form.reset();
      setPreview(null);
      setMediaType(null);
      router.refresh();
    } catch (e) {
      if (uploadedPath) { try { await discardCampaignUpload(uploadedPath); } catch { /* limpeza best-effort */ } }
      setError(e instanceof Error ? e.message : 'Não foi possível criar a campanha.');
    } finally {
      setUploading(false);
    }
  }

  return <section className="rounded-xl border border-banca-border bg-white">
    <div className="flex flex-wrap items-center justify-between gap-3 border-b border-banca-border px-5 py-4">
      <div><h2 className="font-semibold text-banca-text">Centro de Marketing</h2><p className="text-sm text-banca-muted">Crie anúncios e códigos promocionais para os compradores.</p></div>
      <div className="flex gap-2"><button type="button" onClick={()=>setTab('banners')} className={`rounded-lg px-3 py-2 text-sm ${tab==='banners'?'bg-banca-surface-blue text-banca-primary':'border border-banca-border'}`}>Banners e campanhas</button><button type="button" onClick={()=>setTab('coupons')} className={`rounded-lg px-3 py-2 text-sm ${tab==='coupons'?'bg-banca-surface-blue text-banca-primary':'border border-banca-border'}`}>Novo cupão</button></div>
    </div>
    {tab==='banners' ? <form onSubmit={submitCampaign} className="grid gap-5 p-5 lg:grid-cols-[1.1fr_.9fr]">
      <div className="space-y-4">
        <div><label className="mb-1 block text-sm font-medium">Título da campanha</label><input name="title" required minLength={3} maxLength={120} placeholder="Ex.: Promoção especial desta semana" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
        <div><label className="mb-1 block text-sm font-medium">Imagem ou vídeo</label><input name="media" type="file" accept="image/jpeg,image/png,image/webp,image/avif,video/mp4,video/webm,video/quicktime" required className="block w-full rounded-lg border border-banca-border p-2 text-sm" onChange={e=>{const f=e.target.files?.[0];if(!f){setPreview(null);setMediaType(null);return;}setPreview(URL.createObjectURL(f));setMediaType(f.type.startsWith('video/')?'video':'image');}}/><p className="mt-1 text-xs text-banca-hint">JPG, PNG, WEBP, AVIF, MP4, WEBM ou MOV. Máximo 50 MB. Upload directo e seguro para o Supabase Storage.</p></div>
        <div><label className="mb-1 block text-sm font-medium">Link de destino (opcional)</label><input name="link_url" type="url" placeholder="https://..." className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
        <div className="grid gap-3 sm:grid-cols-2">
          <div><label className="mb-1 block text-sm font-medium">Posição</label><select name="placement" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"><option value="home_banner">Home</option><option value="category">Categoria</option><option value="checkout">Checkout</option><option value="popup">Popup</option></select></div>
          <div><label className="mb-1 block text-sm font-medium">Prioridade</label><input name="priority" type="number" defaultValue="0" min="-1000" max="1000" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
        </div>
        <input type="hidden" name="target_type" value="all"/>
        <p className="text-xs text-banca-hint">Esta campanha será apresentada a todos os compradores. A segmentação por categoria, produto ou vendedor será activada nas respectivas áreas da aplicação.</p>
        <div className="grid gap-3 sm:grid-cols-2">
          <div><label className="mb-1 block text-sm font-medium">Início</label><input name="starts_at" type="datetime-local" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
          <div><label className="mb-1 block text-sm font-medium">Fim (opcional)</label><input name="ends_at" type="datetime-local" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
        </div>
        {error ? <p role="alert" className="text-sm text-banca-error">{error}</p> : null}
        <button type="submit" disabled={uploading} className="rounded-lg bg-banca-primary px-4 py-2.5 text-sm font-semibold text-white hover:bg-banca-primary-light disabled:cursor-not-allowed disabled:opacity-60">{uploading?'A enviar e publicar…':'Criar e publicar campanha'}</button>
      </div>
      <div className="space-y-2"><p className="text-sm font-medium">Pré-visualização</p><div className="flex min-h-56 items-center justify-center overflow-hidden rounded-xl border border-dashed border-banca-border bg-banca-bg">
        {!preview ? <p className="px-6 text-center text-sm text-banca-hint">A pré-visualização do ficheiro seleccionado aparece aqui.</p> : mediaType==='video' ? <video src={preview} controls muted className="max-h-80 w-full object-contain"/> : <img src={preview} alt="Pré-visualização do banner" className="max-h-80 w-full object-contain"/>}
      </div><p className="text-xs text-banca-hint">Os banners da Home aparecem automaticamente na aplicação quando estão activos e dentro do período configurado.</p></div>
    </form> : <ActionForm action={createAdminCoupon} resetOnSuccess className="grid gap-4 p-5 md:grid-cols-2">
      <div><label className="mb-1 block text-sm font-medium">Código promocional</label><input name="code" required minLength={3} maxLength={32} placeholder="BANCA10" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
      <div><label className="mb-1 block text-sm font-medium">Tipo de desconto</label><select name="discount_type" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"><option value="percentage">Percentagem</option><option value="fixed">Valor fixo (MT)</option><option value="free_delivery">Entrega grátis</option></select></div>
      <div><label className="mb-1 block text-sm font-medium">Valor do desconto</label><input name="discount_value" type="number" min="0" step="0.01" defaultValue="10" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
      <div><label className="mb-1 block text-sm font-medium">Compra mínima (MT)</label><input name="min_purchase" type="number" min="0" step="0.01" defaultValue="0" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
      <div><label className="mb-1 block text-sm font-medium">Limite de utilizações</label><input name="max_uses" type="number" min="0" placeholder="0 = ilimitado" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
      <div><label className="mb-1 block text-sm font-medium">Validade (opcional)</label><input name="valid_until" type="datetime-local" className="w-full rounded-lg border border-banca-border px-3 py-2 text-sm"/></div>
      <div className="md:col-span-2"><button type="submit" className="rounded-lg bg-banca-primary px-4 py-2.5 text-sm font-semibold text-white hover:bg-banca-primary-light">Criar cupão activo</button></div>
    </ActionForm>}
    <div className="border-t border-banca-border px-5 py-3 text-xs text-banca-hint">Acesso exclusivo à equipa de administração. O upload usa um token temporário de um único ficheiro; a chave de serviço nunca chega ao browser.</div>
  </section>;
}
