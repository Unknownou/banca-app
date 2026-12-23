'use server';

import { randomUUID } from 'node:crypto';
import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { supabaseAdmin } from '@/lib/supabase-admin';

const BUCKET = 'marketing-assets';
const MAX_BYTES = 50 * 1024 * 1024;
const MIME = new Set(['image/jpeg','image/png','image/webp','image/avif','video/mp4','video/webm','video/quicktime']);

function validPlacement(value: string) {
  return ['home_banner','category','checkout','popup'].includes(value);
}

export async function createCampaignUpload(input: {
  fileName: string;
  fileType: string;
  fileSize: number;
}) {
  const admin = await requireAdmin();
  if (!MIME.has(input.fileType) || input.fileSize <= 0 || input.fileSize > MAX_BYTES) {
    throw new Error('Ficheiro inválido. Use JPG, PNG, WEBP, AVIF, MP4, WEBM ou MOV até 50 MB.');
  }
  const ext = input.fileName.split('.').pop()?.toLowerCase().replace(/[^a-z0-9]/g,'') || (input.fileType.startsWith('video/')?'mp4':'jpg');
  const path = `${admin.id}/${randomUUID()}.${ext}`;
  const { data, error } = await supabaseAdmin().storage.from(BUCKET).createSignedUploadUrl(path);
  if (error || !data) throw new Error('Não foi possível preparar o upload: '+(error?.message ?? 'erro desconhecido'));
  return { path: data.path, token: data.token };
}

export async function discardCampaignUpload(path: string) {
  const admin = await requireAdmin();
  if (!path.startsWith(`${admin.id}/`) || path.includes('..')) return;
  await supabaseAdmin().storage.from(BUCKET).remove([path]);
}

export async function publishCampaign(input: {
  title: string;
  linkUrl: string;
  placement: string;
  priority: number;
  startsAt: string;
  endsAt: string;
  path: string;
  mediaType: 'image'|'video';
}) {
  const admin = await requireAdmin();
  const title = input.title.trim();
  if (title.length < 3 || title.length > 120) throw new Error('O título deve ter entre 3 e 120 caracteres.');
  if (!validPlacement(input.placement)) throw new Error('Posição inválida.');
  if (!input.path.startsWith(`${admin.id}/`) || input.path.includes('..')) throw new Error('Ficheiro de campanha inválido.');
  const link = input.linkUrl.trim();
  if (link) {
    let url: URL;
    try { url = new URL(link); } catch { throw new Error('O link de destino não é válido.'); }
    if (!['http:','https:'].includes(url.protocol)) throw new Error('O link deve começar por http:// ou https://.');
  }
  const start = input.startsAt ? new Date(input.startsAt) : new Date();
  const end = input.endsAt ? new Date(input.endsAt) : null;
  if (Number.isNaN(start.getTime()) || (end && (Number.isNaN(end.getTime()) || end <= start))) throw new Error('O período da campanha é inválido.');
  const db = supabaseAdmin();
  const { data: publicUrl } = db.storage.from(BUCKET).getPublicUrl(input.path);
  const status = start > new Date() ? 'scheduled' : 'active';
  const { error } = await db.from('ad_campaigns').insert({
    seller_id:admin.id, created_by:admin.id, ad_type:'banner', title,
    image_url:publicUrl.publicUrl, media_type:input.mediaType,
    link_url:link || null, placement:input.placement,
    priority:Number.isFinite(input.priority)?Math.max(-1000,Math.min(1000,Math.trunc(input.priority))):0,
    target_type:'all', target_value:null,
    starts_at:start.toISOString(), ends_at:end?.toISOString() ?? null, status,
  });
  if (error) {
    await db.storage.from(BUCKET).remove([input.path]);
    throw new Error('Falha ao criar campanha: '+error.message);
  }
  revalidatePath('/marketing');
}

export async function updateCampaign(form: FormData) {
  await requireAdmin();
  const id = String(form.get('id') ?? '').trim();
  const title = String(form.get('title') ?? '').trim();
  const link = String(form.get('link_url') ?? '').trim();
  const placement = String(form.get('placement') ?? '').trim();
  const priority = Number(form.get('priority') ?? 0);
  const startsAt = String(form.get('starts_at') ?? '').trim();
  const endsAt = String(form.get('ends_at') ?? '').trim();
  if (!id || title.length < 3 || title.length > 120 || !validPlacement(placement)) throw new Error('Dados da campanha inválidos.');
  if (link) {
    let url: URL;
    try { url = new URL(link); } catch { throw new Error('O link de destino não é válido.'); }
    if (!['http:','https:'].includes(url.protocol)) throw new Error('O link deve começar por http:// ou https://.');
  }
  const start = startsAt ? new Date(startsAt) : null;
  const end = endsAt ? new Date(endsAt) : null;
  if ((start && Number.isNaN(start.getTime())) || (end && (Number.isNaN(end.getTime()) || (start && end <= start)))) throw new Error('O período da campanha é inválido.');
  const { error } = await supabaseAdmin().from('ad_campaigns').update({
    title, link_url:link || null, placement,
    priority:Number.isFinite(priority)?Math.max(-1000,Math.min(1000,Math.trunc(priority))):0,
    starts_at:start?.toISOString() ?? null, ends_at:end?.toISOString() ?? null,
  }).eq('id',id);
  if (error) throw new Error('Falha ao editar campanha: '+error.message);
  revalidatePath('/marketing');
}

export async function setCampaignStatus(form: FormData) {
  await requireAdmin();
  const id = String(form.get('id') ?? '').trim();
  const status = String(form.get('status') ?? '').trim();
  if (!id || !['active','paused','draft','ended'].includes(status)) throw new Error('Operação inválida.');
  const { error } = await supabaseAdmin().from('ad_campaigns').update({status}).eq('id',id);
  if (error) throw new Error('Falha ao actualizar campanha: '+error.message);
  revalidatePath('/marketing');
}

export async function deleteCampaign(form: FormData) {
  await requireAdmin();
  const id = String(form.get('id') ?? '').trim();
  if (!id) throw new Error('Campanha inválida.');
  const db = supabaseAdmin();
  const { data: campaign, error: readError } = await db.from('ad_campaigns').select('image_url').eq('id',id).single();
  if (readError) throw new Error(readError.message);
  const { error } = await db.from('ad_campaigns').delete().eq('id',id);
  if (error) throw new Error('Falha ao eliminar campanha: '+error.message);
  const marker = `/storage/v1/object/public/${BUCKET}/`;
  const path = String(campaign.image_url ?? '').split(marker)[1];
  if (path) await db.storage.from(BUCKET).remove([decodeURIComponent(path)]);
  revalidatePath('/marketing');
}

export async function reviewCoupon(form: FormData) {
  await requireAdmin();
  const id = String(form.get('id') ?? '').trim();
  const decision = String(form.get('decision') ?? '').trim();
  if (!id || !['approved','rejected','suspended'].includes(decision)) throw new Error('Decisão inválida.');
  const { error } = await supabaseAdmin().from('coupons')
    .update({approval_status:decision,active:decision==='approved'})
    .eq('id',id);
  if (error) throw new Error('Falha ao rever cupão: '+error.message);
  revalidatePath('/marketing');
}

export async function createAdminCoupon(form: FormData) {
  const admin = await requireAdmin();
  const code = String(form.get('code') ?? '').trim().toUpperCase().replace(/\\s+/g,'');
  const type = String(form.get('discount_type') ?? '');
  const amount = Number(form.get('discount_value'));
  const minimum = Number(form.get('min_purchase') || 0);
  const maxUses = Number(form.get('max_uses') || 0);
  const validUntil = String(form.get('valid_until') ?? '').trim();
  if (code.length < 3 || code.length > 32 || !['percentage','fixed','free_delivery'].includes(type)) throw new Error('Código ou tipo de desconto inválido.');
  if (type !== 'free_delivery' && (!Number.isFinite(amount) || amount <= 0 || (type==='percentage' && amount>100))) throw new Error('Valor de desconto inválido.');
  if (!Number.isFinite(minimum) || minimum < 0 || !Number.isFinite(maxUses) || maxUses < 0) throw new Error('Compra mínima ou limite inválido.');
  const expiry = validUntil ? new Date(validUntil) : null;
  if (expiry && Number.isNaN(expiry.getTime())) throw new Error('Data de validade inválida.');
  const { error } = await supabaseAdmin().from('coupons').insert({
    seller_id:admin.id, created_by:admin.id, code, discount_type:type, discount_value:type==='free_delivery'?0:amount,
    min_purchase:minimum, max_uses:maxUses>0?Math.trunc(maxUses):null,
    valid_until:expiry?.toISOString() ?? null,
    approval_status:'approved', active:true,
  });
  if (error) throw new Error('Falha ao criar cupão: '+error.message);
  revalidatePath('/marketing');
}
