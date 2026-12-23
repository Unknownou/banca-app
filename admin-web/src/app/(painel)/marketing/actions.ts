'use server';

import { randomUUID } from 'node:crypto';
import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { supabaseAdmin } from '@/lib/supabase-admin';

const BUCKET = 'marketing-assets';
const MAX_BYTES = 50 * 1024 * 1024;
const MIME = new Set(['image/jpeg','image/png','image/webp','image/avif','video/mp4','video/webm','video/quicktime']);

function value(form: FormData, key: string) { return String(form.get(key) ?? '').trim(); }

export async function createCampaign(form: FormData) {
  const admin = await requireAdmin();
  const title = value(form,'title');
  const link = value(form,'link_url');
  const placement = value(form,'placement');
  const targetType = value(form,'target_type') || 'all';
  const targetValue = value(form,'target_value');
  const startsAt = value(form,'starts_at');
  const endsAt = value(form,'ends_at');
  const priority = Number(value(form,'priority') || 0);
  const file = form.get('media');
  if (title.length < 3) throw new Error('O título deve ter pelo menos 3 caracteres.');
  if (!(file instanceof File) || file.size === 0) throw new Error('Seleccione uma imagem ou vídeo.');
  if (file.size > MAX_BYTES || !MIME.has(file.type)) throw new Error('Ficheiro inválido. Use JPG, PNG, WEBP, AVIF, MP4, WEBM ou MOV até 50 MB.');
  if (!['home_banner','category','checkout','popup'].includes(placement)) throw new Error('Posição inválida.');
  if (!['all','category','product','seller'].includes(targetType)) throw new Error('Público-alvo inválido.');
  if (targetType !== 'all' && !targetValue) throw new Error('Indique o identificador do público-alvo.');
  const start = startsAt ? new Date(startsAt) : new Date();
  const end = endsAt ? new Date(endsAt) : null;
  if (Number.isNaN(start.getTime()) || (end && (Number.isNaN(end.getTime()) || end <= start))) throw new Error('O período da campanha é inválido.');
  const ext = file.name.split('.').pop()?.toLowerCase().replace(/[^a-z0-9]/g,'') || (file.type.startsWith('video/')?'mp4':'jpg');
  const path = `${admin.id}/${randomUUID()}.${ext}`;
  const db = supabaseAdmin();
  const bytes = Buffer.from(await file.arrayBuffer());
  const { error: uploadError } = await db.storage.from(BUCKET).upload(path, bytes, { contentType:file.type, upsert:false, cacheControl:'31536000' });
  if (uploadError) throw new Error('Falha no upload: '+uploadError.message);
  const { data: publicUrl } = db.storage.from(BUCKET).getPublicUrl(path);
  const status = start > new Date() ? 'scheduled' : 'active';
  const { error } = await db.from('ad_campaigns').insert({
    seller_id:admin.id, created_by:admin.id, ad_type:'banner', title,
    image_url:publicUrl.publicUrl, media_type:file.type.startsWith('video/')?'video':'image',
    link_url:link || null, placement, priority:Number.isFinite(priority)?Math.max(-1000,Math.min(1000,Math.trunc(priority))):0,
    target_type:targetType, target_value:targetType==='all'?null:targetValue,
    starts_at:start.toISOString(), ends_at:end?.toISOString() ?? null, status,
  });
  if (error) {
    await db.storage.from(BUCKET).remove([path]);
    throw new Error('Falha ao criar campanha: '+error.message);
  }
  revalidatePath('/marketing');
}

export async function setCampaignStatus(form: FormData) {
  await requireAdmin();
  const id = value(form,'id');
  const status = value(form,'status');
  if (!id || !['active','paused','draft','ended'].includes(status)) throw new Error('Operação inválida.');
  const { error } = await supabaseAdmin().from('ad_campaigns').update({status}).eq('id',id);
  if (error) throw new Error('Falha ao actualizar campanha: '+error.message);
  revalidatePath('/marketing');
}

export async function deleteCampaign(form: FormData) {
  await requireAdmin();
  const id = value(form,'id');
  if (!id) throw new Error('Campanha inválida.');
  const db = supabaseAdmin();
  const { data: campaign, error: readError } = await db.from('ad_campaigns').select('image_url').eq('id',id).single();
  if (readError) throw new Error(readError.message);
  const { error } = await db.from('ad_campaigns').delete().eq('id',id);
  if (error) throw new Error('Falha ao eliminar campanha: '+error.message);
  const marker = `/storage/v1/object/public/${BUCKET}/`;
  const path = (campaign.image_url as string).split(marker)[1];
  if (path) await db.storage.from(BUCKET).remove([decodeURIComponent(path)]);
  revalidatePath('/marketing');
}

export async function reviewCoupon(form: FormData) {
  await requireAdmin();
  const id = value(form,'id');
  const decision = value(form,'decision');
  if (!id || !['approved','rejected','suspended'].includes(decision)) throw new Error('Decisão inválida.');
  const { error } = await supabaseAdmin().from('coupons')
    .update({approval_status:decision,active:decision==='approved'})
    .eq('id',id);
  if (error) throw new Error('Falha ao rever cupão: '+error.message);
  revalidatePath('/marketing');
}

export async function createAdminCoupon(form: FormData) {
  const admin = await requireAdmin();
  const code = value(form,'code').toUpperCase().replace(/\s+/g,'');
  const type = value(form,'discount_type');
  const amount = Number(value(form,'discount_value'));
  const minimum = Number(value(form,'min_purchase') || 0);
  const maxUses = Number(value(form,'max_uses') || 0);
  const validUntil = value(form,'valid_until');
  if (code.length < 3 || !['percentage','fixed','free_delivery'].includes(type)) throw new Error('Código ou tipo de desconto inválido.');
  if (type !== 'free_delivery' && (!Number.isFinite(amount) || amount <= 0 || (type==='percentage' && amount>100))) throw new Error('Valor de desconto inválido.');
  const { error } = await supabaseAdmin().from('coupons').insert({
    seller_id:admin.id, code, discount_type:type, discount_value:type==='free_delivery'?0:amount,
    min_purchase:Math.max(0,minimum), max_uses:maxUses>0?Math.trunc(maxUses):null,
    valid_until:validUntil?new Date(validUntil).toISOString():null,
    approval_status:'approved', active:true,
  });
  if (error) throw new Error('Falha ao criar cupão: '+error.message);
  revalidatePath('/marketing');
}
