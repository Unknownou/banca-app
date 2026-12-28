'use server';

import { randomUUID } from 'node:crypto';
import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { supabaseSession } from '@/lib/supabase-session';
import { supabaseAnonKey, supabaseUrl } from '@/lib/env';
import type { ActionResult } from '@/lib/types';

async function treasuryAction(payload: Record<string, unknown>): Promise<ActionResult> {
  await requireAdmin();
  const supabase = await supabaseSession();
  const { data: { session } } = await supabase.auth.getSession();
  if (!session?.access_token) return { error: 'Sessão expirada. Entre novamente.' };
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
  if (!response.ok) return { error: String(result.error ?? 'Não foi possível concluir a operação.') };
  revalidatePath('/tesouraria');
  return {};
}

export async function requestCommissionWithdrawal(formData: FormData) {
  const amount = Number(formData.get('amount'));
  if (!Number.isFinite(amount) || amount <= 0 || !Number.isSafeInteger(Math.round(amount * 100))) {
    return { error: 'Introduza um valor válido em MT.' };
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

export async function requestRecipientChange(newPhone: string) {
  return treasuryAction({ action: 'request_recipient_change', new_phone: newPhone });
}

export async function issueRecipientChangeOtp(requestId: string) {
  return treasuryAction({ action: 'issue_recipient_otp', request_id: requestId });
}

export async function approveRecipientChange(requestId: string, otp: string) {
  return treasuryAction({ action: 'approve_recipient_change', request_id: requestId, otp });
}

export async function processCommissionPayout(withdrawalId: string) {
  return treasuryAction({ action: 'process_payout', withdrawal_id: withdrawalId });
}

export async function reconcileCommissionPayout(withdrawalId: string) {
  return treasuryAction({ action: 'reconcile_payout', withdrawal_id: withdrawalId });
}
