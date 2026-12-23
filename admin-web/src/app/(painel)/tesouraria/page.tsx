import { redirect } from 'next/navigation';
import { Notice } from '@/components/ui';
import { requireAdmin } from '@/lib/auth';
import { supabaseAdmin } from '@/lib/supabase-admin';
import { TreasuryClient } from './treasury-client';

export const metadata = { title: 'Tesouraria — BANCA Administração' };

export default async function TesourariaPage() {
  const admin = await requireAdmin();
  const db = supabaseAdmin();
  const { data: profile } = await db.from('profile')
    .select('id,protected,admin_role_id')
    .eq('id', admin.id).maybeSingle();
  const { data: role } = profile?.admin_role_id
    ? await db.from('admin_roles').select('name').eq('id', profile.admin_role_id).maybeSingle()
    : { data: null };
  if (!profile || (!profile.protected && role?.name !== 'super_admin')) {
    redirect('/?erro=sem-permissao');
  }

  const [{ data: settings }, { data: withdrawals, error }, { data: recipientRequests }] = await Promise.all([
    db.from('commission_treasury_settings')
      .select('receiving_phone,daily_limit_cents,per_withdrawal_limit_cents')
      .eq('id', true).maybeSingle(),
    db.from('commission_withdrawals')
      .select('id,amount_cents,status,requested_at,requested_by,approved_by,expires_at')
      .order('requested_at', { ascending: false }).limit(50),
    db.from('commission_treasury_setting_requests')
      .select('id,new_receiving_phone,status,requested_by,requested_at,expires_at')
      .order('requested_at', { ascending: false }).limit(20),
  ]);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-banca-text">Tesouraria de Comissões</h1>
        <p className="mt-1 text-sm text-banca-muted">Área privada dos dois Super Admins da BANCA.</p>
      </div>
      <Notice title="Protecção financeira activa">
        Cada levantamento requer dois Super Admins diferentes. O segundo confirma por OTP enviado ao número registado na sua conta. A aprovação não movimenta fundos: o processamento PaySuite continua separado e bloqueado até à reconciliação.
      </Notice>
      <section className="grid gap-3 sm:grid-cols-3">
        <div className="rounded-xl border border-banca-border bg-white p-4">
          <p className="text-xs text-banca-muted">Destinatário configurado</p>
          <p className="mt-1 font-medium text-banca-text">{settings?.receiving_phone ?? 'Por configurar'}</p>
        </div>
        <div className="rounded-xl border border-banca-border bg-white p-4">
          <p className="text-xs text-banca-muted">Limite diário</p>
          <p className="mt-1 font-medium text-banca-text">{((settings?.daily_limit_cents ?? 0) / 100).toLocaleString('pt-MZ')} MT</p>
        </div>
        <div className="rounded-xl border border-banca-border bg-white p-4">
          <p className="text-xs text-banca-muted">Limite por pedido</p>
          <p className="mt-1 font-medium text-banca-text">{((settings?.per_withdrawal_limit_cents ?? 0) / 100).toLocaleString('pt-MZ')} MT</p>
        </div>
      </section>
      {error ? <Notice title="Não foi possível carregar os pedidos">{error.message}</Notice> : (
        <TreasuryClient withdrawals={withdrawals ?? []} recipientRequests={recipientRequests ?? []} currentUserId={admin.id}
          receivingPhone={settings?.receiving_phone ?? null} canRequest={Boolean(settings?.receiving_phone)} />
      )}
    </div>
  );
}
