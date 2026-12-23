'use client';

import { useState } from 'react';
import { replySupportTicket, reviewSellerAdRequest, setSupportTicketStatus } from './actions';

type Ticket = {
  id:string; user_id:string; subject:string; description:string; category:string|null;
  status:string|null; priority:string|null; created_at:string|null; assigned_admin_id:string|null;
  user_name:string; phone:string|null;
};
type Message = {id:string;ticket_id:string;sender_id:string;message:string;is_admin:boolean|null;created_at:string};
type AdRequest = {
  id:string;seller_id:string;ticket_id:string|null;ad_type:string;product_id:string|null;
  goal:string|null;notes:string|null;status:string;quoted_price:number|null;quoted_days:number|null;
  quote_note:string|null;rejection_reason:string|null;created_at:string;product_name:string|null;
  seller_name:string;phone:string|null;
};

const statusLabel:Record<string,string>={open:'Aberto',in_progress:'Em atendimento',waiting_user:'Aguarda vendedor',resolved:'Resolvido',closed:'Fechado'};
const adStatus:Record<string,string>={pending:'Pendente',reviewing:'Em análise',quoted:'Proposta enviada',awaiting_payment:'Aguarda pagamento',paid:'Pago',published:'Publicado',rejected:'Recusado',cancelled:'Cancelado'};

export function SupportClient({tickets,messages,ads}:{tickets:Ticket[];messages:Message[];ads:AdRequest[]}) {
  const [tab,setTab]=useState<'tickets'|'ads'>('tickets');
  const [filter,setFilter]=useState('all');
  const [error,setError]=useState<string|null>(null);
  const filtered=tickets.filter(t=>filter==='all'||t.status===filter);
  const grouped=new Map<string,Message[]>();
  for(const m of messages){const list=grouped.get(m.ticket_id)??[];list.push(m);grouped.set(m.ticket_id,list);}
  const ticketById=new Map(tickets.map(t=>[t.id,t]));
  const adTickets=new Set(ads.map(a=>a.ticket_id).filter(Boolean));
  const supportOnly=filtered.filter(t=>!adTickets.has(t.id));
  const formatDate=(v:string|null)=>v?new Date(v).toLocaleString('pt-MZ'):'—';
  return <div className="space-y-5">
    <div className="flex flex-wrap gap-2">
      <button onClick={()=>setTab('tickets')} className={`rounded-lg px-4 py-2 text-sm font-medium ${tab==='tickets'?'bg-banca-primary text-white':'border border-banca-border'}`}>Pedidos de suporte ({tickets.length})</button>
      <button onClick={()=>setTab('ads')} className={`rounded-lg px-4 py-2 text-sm font-medium ${tab==='ads'?'bg-banca-primary text-white':'border border-banca-border'}`}>Publicidade ({ads.length})</button>
    </div>
    {error?<p role="alert" className="rounded-lg bg-red-50 p-3 text-sm text-banca-error">{error}</p>:null}
    {tab==='tickets'?<>
      <div className="flex flex-wrap items-center gap-2">
        <label className="text-sm text-banca-muted">Estado</label>
        <select value={filter} onChange={e=>setFilter(e.target.value)} className="rounded-lg border border-banca-border px-3 py-2 text-sm">
          <option value="all">Todos</option><option value="open">Abertos</option><option value="in_progress">Em atendimento</option><option value="waiting_user">Aguardam vendedor</option><option value="resolved">Resolvidos</option><option value="closed">Fechados</option>
        </select>
      </div>
      {supportOnly.length===0?<p className="rounded-xl border border-banca-border bg-white p-8 text-center text-sm text-banca-muted">Não existem pedidos de suporte nesta lista.</p>:supportOnly.map(t=><details key={t.id} className="rounded-xl border border-banca-border bg-white">
        <summary className="flex cursor-pointer flex-wrap items-center gap-3 p-4">
          <div className="min-w-0 flex-1"><p className="font-semibold text-banca-text">{t.subject}</p><p className="mt-1 text-xs text-banca-muted">{t.user_name} · {t.phone??'Sem telefone'} · {formatDate(t.created_at)}</p></div>
          <span className="rounded-full bg-banca-surface-blue px-2.5 py-1 text-xs font-medium text-banca-primary">{statusLabel[t.status??'open']??t.status}</span>
        </summary>
        <div className="space-y-4 border-t border-banca-border p-4">
          <div className="rounded-lg bg-banca-bg p-3 text-sm whitespace-pre-wrap">{t.description}</div>
          <div className="space-y-2">
            {(grouped.get(t.id)??[]).map(m=><div key={m.id} className={`max-w-2xl rounded-lg p-3 text-sm ${m.is_admin?'ml-auto bg-banca-surface-blue':'bg-banca-bg'}`}><p className="mb-1 text-xs font-semibold">{m.is_admin?'Administração':'Vendedor'} · {formatDate(m.created_at)}</p>{m.message}</div>)}
          </div>
          <form action={async form=>{setError(null);try{await replySupportTicket(form);}catch(e){setError(e instanceof Error?e.message:'Falha ao responder.');}}} className="grid gap-2">
            <input type="hidden" name="ticket_id" value={t.id}/>
            <textarea name="message" required minLength={2} maxLength={5000} rows={3} placeholder="Escreva uma resposta ao utilizador..." className="w-full rounded-lg border border-banca-border p-3 text-sm"/>
            <button className="w-fit rounded-lg bg-banca-primary px-4 py-2 text-sm font-semibold text-white">Enviar resposta</button>
          </form>
          <form action={async form=>{setError(null);try{await setSupportTicketStatus(form);}catch(e){setError(e instanceof Error?e.message:'Falha ao alterar estado.');}}} className="flex flex-wrap items-center gap-2">
            <input type="hidden" name="ticket_id" value={t.id}/>
            <select name="status" defaultValue={t.status??'open'} className="rounded-lg border border-banca-border px-3 py-2 text-sm">
              <option value="open">Aberto</option><option value="in_progress">Em atendimento</option><option value="waiting_user">Aguarda vendedor</option><option value="resolved">Resolvido</option><option value="closed">Fechado</option>
            </select>
            <button className="rounded-lg border border-banca-border px-3 py-2 text-sm">Actualizar estado</button>
          </form>
        </div>
      </details>)}
    </>:<>
      {ads.length===0?<p className="rounded-xl border border-banca-border bg-white p-8 text-center text-sm text-banca-muted">Ainda não existem pedidos de anúncios patrocinados.</p>:ads.map(a=>{
        const ticket=a.ticket_id?ticketById.get(a.ticket_id):undefined;
        return <section key={a.id} className="space-y-3 rounded-xl border border-banca-border bg-white p-4">
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div><h3 className="font-semibold">{a.ad_type==='product'?'Produto em destaque':a.ad_type==='store'?'Loja em destaque':'Banner publicitário'}{a.product_name?' — '+a.product_name:''}</h3><p className="mt-1 text-xs text-banca-muted">{a.seller_name} · {a.phone??'Sem telefone'} · {formatDate(a.created_at)}</p></div>
            <span className="rounded-full bg-banca-surface-blue px-2.5 py-1 text-xs text-banca-primary">{adStatus[a.status]??a.status}</span>
          </div>
          <div className="rounded-lg bg-banca-bg p-3 text-sm"><p className="font-medium">Objectivo</p><p className="mt-1 whitespace-pre-wrap">{a.goal??'—'}</p>{a.notes?<><p className="mt-2 font-medium">Notas</p><p className="whitespace-pre-wrap">{a.notes}</p></>:null}</div>
          {ticket?<details className="rounded-lg border border-banca-border p-3"><summary className="cursor-pointer text-sm font-medium">Ver conversa de suporte associada</summary><div className="mt-3 space-y-2">{(grouped.get(ticket.id)??[]).map(m=><div key={m.id} className="rounded bg-banca-bg p-2 text-sm"><b>{m.is_admin?'Administração':'Vendedor'}:</b> {m.message}</div>)}</div></details>:null}
          <form action={async form=>{setError(null);try{await reviewSellerAdRequest(form);}catch(e){setError(e instanceof Error?e.message:'Falha ao rever anúncio.');}}} className="grid gap-3 rounded-lg border border-banca-border p-3 md:grid-cols-4">
            <input type="hidden" name="request_id" value={a.id}/>
            <label className="text-xs">Decisão<select name="status" defaultValue={a.status==='pending'?'reviewing':a.status} className="mt-1 w-full rounded border border-banca-border p-2 text-sm"><option value="reviewing">Em análise</option><option value="awaiting_payment">Enviar proposta de preço</option><option value="rejected">Recusar</option></select></label>
            <label className="text-xs">Preço (MT)<input name="quoted_price" type="number" min="1" step="0.01" defaultValue={a.quoted_price??''} className="mt-1 w-full rounded border border-banca-border p-2 text-sm"/></label>
            <label className="text-xs">Duração (dias)<input name="quoted_days" type="number" min="1" max="365" defaultValue={a.quoted_days??7} className="mt-1 w-full rounded border border-banca-border p-2 text-sm"/></label>
            <label className="text-xs">Nota / motivo<input name="quote_note" defaultValue={a.quote_note??a.rejection_reason??''} className="mt-1 w-full rounded border border-banca-border p-2 text-sm"/></label>
            <button className="w-fit rounded-lg bg-banca-primary px-4 py-2 text-sm font-semibold text-white md:col-span-4">Guardar decisão e notificar vendedor</button>
          </form>
        </section>;
      })}
    </>}
  </div>;
}
