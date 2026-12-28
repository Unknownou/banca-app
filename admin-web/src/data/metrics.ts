import 'server-only';

import { fetchAll, PAGE_SIZE } from '@/lib/fetch-all';
import { supabaseAdmin } from '@/lib/supabase-admin';

export type PlatformMetrics = {
  buyers: number;
  sellers: number;
  verifiedSellers: number;
  pendingApplications: number;
  products: number;
  activeProducts: number;
  purchases: number;
  paidPurchases: number;
  revenue: number;
  commission: number;
  walletsTotal: number;
  commissionsAccumulated: number;
};

const SETTLED = ['paid', 'shipped', 'delivered'];

type SettledRow = { id: string; total: number | null; commission: number | null };

export async function platformMetrics(adminId: string): Promise<PlatformMetrics> {
  const db = supabaseAdmin();
  const head = { count: 'exact' as const, head: true };

  const [
    buyers, sellers, verifiedSellers, pendingApplications, products,
    activeProducts, purchases, paidPurchases, settled, financeSummary,
  ] = await Promise.all([
    db.from('profile').select('*', head).eq('role', 'buyer'),
    db.from('seller_profile').select('*', head),
    db.from('seller_profile').select('*', head).eq('verified', true),
    db.from('seller_kyc').select('*', head).eq('status', 'pending'),
    db.from('product').select('*', head),
    db.from('product').select('*', head).eq('active', true),
    db.from('purchase').select('*', head),
    db.from('purchase').select('*', head).in('status', SETTLED),
    // Por cursor no `id`, para uma encomenda nova a meio da leitura não
    // empurrar as páginas e fazer somar outra duas vezes.
    fetchAll<SettledRow>((_, last) => {
      let query = db.from('purchase').select('id, total, commission')
        .in('status', SETTLED).order('id').limit(PAGE_SIZE);
      if (last) query = query.gt('id', last.id);
      return query;
    }),
    db.rpc('banca_finance_staff_summary_for_admin', { p_staff_id: adminId }),
  ]);

  const failed = [
    buyers, sellers, verifiedSellers, pendingApplications, products,
    activeProducts, purchases, paidPurchases, settled, financeSummary,
  ].find((r) => r.error);
  if (failed?.error) {
    throw new Error(`Falha a ler as métricas da plataforma: ${failed.error.message}`);
  }

  const rows = settled.data;
  const finance = (financeSummary.data ?? {}) as {
    wallets_total_cents?: number;
    commissions_accumulated_cents?: number;
  };
  const walletsTotalCents = Number(finance.wallets_total_cents ?? 0);
  const commissionsTotalCents = Number(finance.commissions_accumulated_cents ?? 0);

  return {
    buyers: buyers.count ?? 0,
    sellers: sellers.count ?? 0,
    verifiedSellers: verifiedSellers.count ?? 0,
    pendingApplications: pendingApplications.count ?? 0,
    products: products.count ?? 0,
    activeProducts: activeProducts.count ?? 0,
    purchases: purchases.count ?? 0,
    paidPurchases: paidPurchases.count ?? 0,
    revenue: rows.reduce((sum, r) => sum + Number(r.total ?? 0), 0),
    commission: rows.reduce((sum, r) => sum + Number(r.commission ?? 0), 0),
    walletsTotal: walletsTotalCents / 100,
    commissionsAccumulated: commissionsTotalCents / 100,
  };
}
