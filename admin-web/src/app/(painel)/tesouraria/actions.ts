'use server';

import { randomUUID } from 'node:crypto';
import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { supabaseSession } from '@/lib/supabase-session';
import { supabaseAnonKey, supabaseUrl } from '@/lib/env';

async function treasuryAction(payload: Record<string, unknown>) {
  await requireAdmin();
  const supabase = await supabaseSession();
  const { data: { session } } = await supabase.auth.getSession();
  if (!session?.access_token) throw new Error('Sessão expirada. Entre novamente.');
  const response = await fetch(`${supabaseUrl()}/functions/v1/commission-treasury`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${session.access_token}`,
      apikey: supabaseAnonKey(),
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(payload),
    cache: 'no-store',
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.error ?? 'Não foi possível concluir a operação.');
  revalidatePath('/tesouraria');
  return result;
}

export async function requestCommissionWithdrawal(formData: FormData) {
  const amount = Number(formData.get('amount'));
  if (!Number.isFinite(amount) || amount <= 0 || !Number.isSafeInteger(Math.round(amount * 100))) {
    throw new Error('Introduza um valor válido em MT.');
  }
  return treasuryAction({
    action: 'request',
    amount_cents: Math.round(amount * 100),
    idempotency_key: randomUUID(),
  });
}

export async function issueCommissionOtp(withdrawalId: string) {
  return treasuryAction({ action: 'issue_otp', withdrawal_id: withdrawalId });
}

export async function approveCommissionWithdrawal(withdrawalId: string, otp: string) {
  return treasuryAction({ action: 'approve', withdrawal_id: withdrawalId, otp });
}
