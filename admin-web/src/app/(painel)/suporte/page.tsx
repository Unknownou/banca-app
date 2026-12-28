import { requireAdmin } from '@/lib/auth';
import { fetchAll, PAGE_SIZE } from '@/lib/fetch-all';
import { supabaseAdmin } from '@/lib/supabase-admin';
import { SupportClient } from './support-client';

export const metadata = { title: 'Suporte — BANCA Administração' };

export default async function SupportPage() {
  await requireAdmin();
  const db = supabaseAdmin();
  const [{data:tickets,error:ticketError},{data:ads,error:adsError}] = await Promise.all([
    db.from('support_tickets').select('id,user_id,subject,description,category,status,priority,created_at,assigned_admin_id').order('created_at',{ascending:false}).limit(200),
    db.from('ad_requests').select('id,seller_id,ticket_id,ad_type,product_id,goal,notes,status,quoted_price,quoted_days,quote_note,rejection_reason,created_at').order('created_at',{ascending:false}).limit(200),
  ]);
  if(ticketError) throw new Error('Falha ao carregar pedidos de suporte: '+ticketError.message);
  if(adsError) throw new Error('Falha ao carregar pedidos de publicidade: '+adsError.message);
  const ticketRows=tickets??[];
  const adRows=ads??[];
  const userIds=[...new Set([...ticketRows.map(t=>t.user_id),...adRows.map(a=>a.seller_id)].filter(Boolean))];
  const productIds=[...new Set(adRows.map(a=>a.product_id).filter(Boolean))];
  const [{data:profiles,error:profileError},{data:products,error:productError},{data:messages,error:messageError}] = await Promise.all([
    userIds.length?db.from('profile').select('id,full_name,phone').in('id',userIds):Promise.resolve({data:[],error:null}),
    productIds.length?db.from('product').select('id,name').in('id',productIds):Promise.resolve({data:[],error:null}),
    ticketRows.length?fetchAll(loaded=>db.from('ticket_messages').select('id,ticket_id,sender_id,message,is_admin,created_at').in('ticket_id',ticketRows.map(t=>t.id)).order('created_at',{ascending:true}).order('id',{ascending:true}).range(loaded,loaded+PAGE_SIZE-1)):Promise.resolve({data:[],error:null}),
  ]);
  if(profileError) throw new Error('Falha ao carregar utilizadores: '+profileError.message);
  if(productError) throw new Error('Falha ao carregar produtos: '+productError.message);
  if(messageError) throw new Error('Falha ao carregar mensagens: '+messageError.message);
  const profileMap=new Map((profiles??[]).map(p=>[p.id,p]));
  const productMap=new Map((products??[]).map(p=>[p.id,p]));
  const enrichedTickets=ticketRows.map(t=>({
    ...t,user_name:profileMap.get(t.user_id)?.full_name??'Utilizador BANCA',
    phone:profileMap.get(t.user_id)?.phone??null,
  }));
  const enrichedAds=adRows.map(a=>({
    ...a,product_name:a.product_id?productMap.get(a.product_id)?.name??null:null,
    seller_name:profileMap.get(a.seller_id)?.full_name??'Vendedor BANCA',
    phone:profileMap.get(a.seller_id)?.phone??null,
  }));
  const openCount=ticketRows.filter(t=>!['resolved','closed'].includes(t.status??'')).length;
  const pendingAds=adRows.filter(a=>['pending','reviewing'].includes(a.status)).length;
  return <div className="space-y-5">
    <div><h1 className="text-xl font-semibold tracking-tight text-banca-text">Suporte e pedidos</h1>
      <p className="mt-1 text-sm text-banca-muted">Caixa de entrada centralizada para mensagens de compradores, vendedores e solicitações de publicidade.</p></div>
    <div className="grid gap-3 sm:grid-cols-3">
      <div className="rounded-xl border border-banca-border bg-white p-4"><p className="text-sm text-banca-muted">Pedidos de suporte</p><p className="mt-1 text-2xl font-bold">{ticketRows.length}</p></div>
      <div className="rounded-xl border border-banca-border bg-white p-4"><p className="text-sm text-banca-muted">Aguardam atendimento</p><p className="mt-1 text-2xl font-bold">{openCount}</p></div>
      <div className="rounded-xl border border-banca-border bg-white p-4"><p className="text-sm text-banca-muted">Publicidade por rever</p><p className="mt-1 text-2xl font-bold">{pendingAds}</p></div>
    </div>
    <SupportClient tickets={enrichedTickets} messages={messages??[]} ads={enrichedAds}/>
  </div>;
}
