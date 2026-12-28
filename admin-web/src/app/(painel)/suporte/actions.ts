'use server';

import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { supabaseAdmin } from '@/lib/supabase-admin';
import type { ActionResult } from '@/lib/types';

export async function replySupportTicket(form: FormData): Promise<ActionResult> {
  const admin = await requireAdmin();
  const ticketId = String(form.get('ticket_id') ?? '').trim();
  const message = String(form.get('message') ?? '').trim();
  if (!ticketId || message.length < 2 || message.length > 5000) {
    return { error: 'Mensagem inválida.' };
  }
  const db = supabaseAdmin();
  const { data: ticket, error: ticketError } = await db.from('support_tickets')
    .select('id,user_id,status').eq('id',ticketId).maybeSingle();
  if (ticketError || !ticket) return { error: 'Pedido de suporte não encontrado.' };
  const { error } = await db.from('ticket_messages').insert({
    ticket_id: ticketId, sender_id: admin.id, message, is_admin: true,
  });
  if (error) return { error: 'Não foi possível enviar a resposta: '+error.message };
  if (ticket.status === 'open' || ticket.status === 'waiting_user') {
    const { error: updateError } = await db.from('support_tickets')
      .update({status:'in_progress',assigned_admin_id:admin.id}).eq('id',ticketId);
    if (updateError) {
      // A mensagem já foi gravada: mostrá-la, para não ser enviada outra vez.
      revalidatePath('/suporte');
      return { error: 'Resposta enviada, mas não foi possível actualizar o estado: '+updateError.message };
    }
  }
  revalidatePath('/suporte');
  return {};
}

export async function setSupportTicketStatus(form: FormData): Promise<ActionResult> {
  const admin = await requireAdmin();
  const id = String(form.get('ticket_id') ?? '').trim();
  const status = String(form.get('status') ?? '').trim();
  if (!id || !['open','in_progress','waiting_user','resolved','closed'].includes(status)) {
    return { error: 'Estado inválido.' };
  }
  const { error } = await supabaseAdmin().from('support_tickets').update({
    status, assigned_admin_id:admin.id,
    resolved_at:['resolved','closed'].includes(status)?new Date().toISOString():null,
  }).eq('id',id);
  if (error) return { error: 'Não foi possível actualizar o pedido: '+error.message };
  revalidatePath('/suporte');
  return {};
}

export async function reviewSellerAdRequest(form: FormData): Promise<ActionResult> {
  const admin = await requireAdmin();
  const id = String(form.get('request_id') ?? '').trim();
  const status = String(form.get('status') ?? '').trim();
  const priceRaw = String(form.get('quoted_price') ?? '').trim();
  const daysRaw = String(form.get('quoted_days') ?? '').trim();
  const note = String(form.get('quote_note') ?? '').trim();
  if (!id || !['reviewing','quoted','awaiting_payment','rejected'].includes(status)) {
    return { error: 'Decisão de publicidade inválida.' };
  }
  const patch: Record<string, unknown> = {
    status, reviewed_by:admin.id, reviewed_at:new Date().toISOString(),
    quote_note:note || null,
    rejection_reason:status==='rejected'?(note || 'Pedido não aprovado.'):null,
  };
  if (status==='quoted' || status==='awaiting_payment') {
    const price=Number(priceRaw), days=Number(daysRaw);
    if (!Number.isFinite(price) || price<=0 || !Number.isInteger(days) || days<1 || days>365) {
      return { error: 'Indique um preço válido e uma duração entre 1 e 365 dias.' };
    }
    patch.quoted_price=price; patch.quoted_days=days;
    patch.status='awaiting_payment';
  }
  const { error } = await supabaseAdmin().from('ad_requests').update(patch).eq('id',id);
  if (error) return { error: 'Não foi possível rever o pedido de publicidade: '+error.message };
  revalidatePath('/suporte');
  revalidatePath('/marketing');
  return {};
}
