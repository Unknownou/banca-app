import { Badge, Cell, Empty, Metric, Panel, Table } from '@/components/ui';
import { requireAdmin } from '@/lib/auth';
import { supabaseAdmin } from '@/lib/supabase-admin';
import { MarketingClient } from './marketing-client';
import { deleteCampaign, reviewCoupon, setCampaignStatus, updateCampaign } from './actions';

export const metadata = { title: 'Marketing — BANCA Administração' };

export default async function MarketingPage() {
  await requireAdmin();
  const db = supabaseAdmin();
  const [{ data: campaigns, error: campaignsError }, { data: coupons, error: couponsError }] = await Promise.all([
    db.from('ad_campaigns').select('id,title,image_url,link_url,media_type,placement,priority,status,target_type,starts_at,ends_at,created_at,impressions,clicks').order('created_at',{ascending:false}).limit(100),
    db.from('coupons').select('id,code,discount_type,discount_value,approval_status,active,used_count,max_uses,valid_until,created_at,seller_id').order('created_at',{ascending:false}).limit(100),
  ]);
  if (campaignsError) throw new Error('Falha ao carregar campanhas: '+campaignsError.message);
  if (couponsError) throw new Error('Falha ao carregar cupões: '+couponsError.message);
  const impressions = (campaigns ?? []).reduce((sum,c)=>sum+Number(c.impressions ?? 0),0);
  const clicks = (campaigns ?? []).reduce((sum,c)=>sum+Number(c.clicks ?? 0),0);
  const ctr = impressions ? (clicks/impressions*100).toFixed(1)+'%' : '0%';
  const now = Date.now();
  const isLive = (c: {status:string;starts_at:string|null;ends_at:string|null}) => (c.status==='active' || c.status==='scheduled') && (!c.starts_at || new Date(c.starts_at).getTime()<=now) && (!c.ends_at || new Date(c.ends_at).getTime()>now);
  const active = (campaigns ?? []).filter(isLive).length;

  return <div className="space-y-6">
    <div><h1 className="text-xl font-semibold tracking-tight text-banca-text">Marketing</h1>
      <p className="mt-0.5 text-sm text-banca-muted">Gestão de banners, cupões, campanhas e desempenho publicitário.</p></div>
    <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
      <Metric label="Campanhas activas" value={active}/>
      <Metric label="Impressões registadas" value={impressions.toLocaleString('pt-MZ')}/>
      <Metric label="Cliques registados" value={clicks.toLocaleString('pt-MZ')}/>
      <Metric label="Taxa de clique (CTR)" value={ctr}/>
    </div>
    <MarketingClient/>
    <Panel title={`Campanhas (${campaigns?.length ?? 0})`} description="Banners e anúncios publicados, agendados ou em rascunho.">
      {!campaigns?.length ? <Empty title="Ainda não existem campanhas."/> :
      <Table head={['Campanha','Posição','Impressões','Cliques','CTR','Estado','Período','Acções']}>
        {campaigns.map(c=><tr key={c.id} className="hover:bg-banca-bg">
          <Cell><div className="font-medium">{c.title}</div><div className="text-xs text-banca-hint">{c.media_type==='video'?'Vídeo':'Imagem'}</div></Cell>
          <Cell muted>{({home_banner:'Home',category:'Categoria',checkout:'Checkout',popup:'Popup'} as Record<string,string>)[c.placement] ?? c.placement}</Cell>
          <Cell muted>{Number(c.impressions ?? 0).toLocaleString('pt-MZ')}</Cell>
          <Cell muted>{Number(c.clicks ?? 0).toLocaleString('pt-MZ')}</Cell>
          <Cell muted>{Number(c.impressions ?? 0) ? (Number(c.clicks ?? 0)/Number(c.impressions ?? 0)*100).toFixed(1)+'%' : '0%'}</Cell>
          <Cell><Badge tone={isLive(c)?'success':c.status==='paused'?'warning':'neutral'}>{isLive(c)?'Activa':({draft:'Rascunho',scheduled:'Agendada',active:'Activa',paused:'Pausada',ended:'Terminada'} as Record<string,string>)[c.status] ?? c.status}</Badge></Cell>
          <Cell muted>{c.starts_at?new Date(c.starts_at).toLocaleDateString('pt-MZ'):'Imediato'} – {c.ends_at?new Date(c.ends_at).toLocaleDateString('pt-MZ'):'Sem fim'}</Cell>
          <Cell><div className="flex flex-wrap gap-2">
            <details className="relative"><summary className="cursor-pointer text-xs font-medium text-banca-primary">Editar</summary><form action={updateCampaign} className="absolute right-0 z-10 mt-2 grid w-72 gap-2 rounded-lg border border-banca-border bg-white p-3 shadow-lg"><input type="hidden" name="id" value={c.id}/><label className="text-xs">Título<input name="title" defaultValue={c.title ?? ''} required className="mt-1 w-full rounded border border-banca-border px-2 py-1 text-xs"/></label><label className="text-xs">Link<input name="link_url" type="url" defaultValue={c.link_url ?? ''} className="mt-1 w-full rounded border border-banca-border px-2 py-1 text-xs"/></label><label className="text-xs">Posição<select name="placement" defaultValue={c.placement} className="mt-1 w-full rounded border border-banca-border px-2 py-1 text-xs"><option value="home_banner">Home</option><option value="category">Categoria</option><option value="checkout">Checkout</option><option value="popup">Popup</option></select></label><label className="text-xs">Prioridade<input name="priority" type="number" defaultValue={c.priority ?? 0} className="mt-1 w-full rounded border border-banca-border px-2 py-1 text-xs"/></label><label className="text-xs">Início<input name="starts_at" type="datetime-local" defaultValue={c.starts_at ? new Date(c.starts_at).toISOString().slice(0,16) : ''} className="mt-1 w-full rounded border border-banca-border px-2 py-1 text-xs"/></label><label className="text-xs">Fim<input name="ends_at" type="datetime-local" defaultValue={c.ends_at ? new Date(c.ends_at).toISOString().slice(0,16) : ''} className="mt-1 w-full rounded border border-banca-border px-2 py-1 text-xs"/></label><button className="rounded bg-banca-primary px-2 py-1.5 text-xs font-semibold text-white">Guardar alterações</button></form></details>
            <form action={setCampaignStatus}><input type="hidden" name="id" value={c.id}/><input type="hidden" name="status" value={c.status==='active'?'paused':'active'}/><button className="text-xs font-medium text-banca-primary">{c.status==='active'?'Pausar':'Activar'}</button></form>
            <form action={deleteCampaign}><input type="hidden" name="id" value={c.id}/><button className="text-xs font-medium text-banca-error">Eliminar</button></form>
          </div></Cell>
        </tr>)}
      </Table>}
    </Panel>
    <Panel title={`Cupões (${coupons?.length ?? 0})`} description="Cupões submetidos pelos vendedores e cupões administrados pela BANCA.">
      {!coupons?.length ? <Empty title="Ainda não existem cupões."/> :
      <Table head={['Código','Desconto','Utilizações','Validade','Aprovação','Acções']}>
        {coupons.map(c=><tr key={c.id} className="hover:bg-banca-bg">
          <Cell><span className="font-semibold">{c.code}</span></Cell>
          <Cell muted>{c.discount_type==='percentage'?c.discount_value+'%':c.discount_type==='fixed'?c.discount_value+' MT':'Entrega grátis'}</Cell>
          <Cell muted>{c.used_count ?? 0}{c.max_uses?'/'+c.max_uses:''}</Cell>
          <Cell muted>{c.valid_until?new Date(c.valid_until).toLocaleDateString('pt-MZ'):'Sem limite'}</Cell>
          <Cell><Badge tone={c.approval_status==='approved'?'success':c.approval_status==='rejected'?'error':'warning'}>{c.approval_status==='approved'?'Aprovado':c.approval_status==='rejected'?'Recusado':'Pendente'}</Badge></Cell>
          <Cell><div className="flex flex-wrap gap-2">
            {c.approval_status!=='approved' ? <form action={reviewCoupon}><input type="hidden" name="id" value={c.id}/><input type="hidden" name="decision" value="approved"/><button className="text-xs font-medium text-banca-success">Aprovar</button></form> : null}
            {c.approval_status!=='rejected' ? <form action={reviewCoupon}><input type="hidden" name="id" value={c.id}/><input type="hidden" name="decision" value="rejected"/><button className="text-xs font-medium text-banca-error">Recusar</button></form> : null}
            {c.approval_status==='approved' ? <form action={reviewCoupon}><input type="hidden" name="id" value={c.id}/><input type="hidden" name="decision" value="suspended"/><button className="text-xs font-medium text-banca-muted">Suspender</button></form> : null}
          </div></Cell>
        </tr>)}
      </Table>}
    </Panel>
    <p className="text-xs text-banca-hint">As métricas são actualizadas pelos eventos de visualização e clique da aplicação. Os banners da Home são servidos automaticamente pela integração de anúncios patrocinados.</p>
  </div>;
}
