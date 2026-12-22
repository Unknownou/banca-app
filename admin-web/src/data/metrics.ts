import 'server-only';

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
};

/** Encomendas que já foram pagas. Uma encomenda por pagar não é receita. */
const SETTLED = ['paid', 'shipped', 'delivered'];

/**
 * Os números do painel, lidos da base de dados.
 *
 * Nenhum é inventado: onde não há dados, aparece zero — que é a verdade, não
 * um erro. As contagens pedem só o total (`head: true`) e não trazem linhas.
 */
export async function platformMetrics(): Promise<PlatformMetrics> {
  const db = supabaseAdmin();
  const head = { count: 'exact' as const, head: true };

  const [
    buyers,
    sellers,
    verifiedSellers,
    pendingApplications,
    products,
    activeProducts,
    purchases,
    paidPurchases,
    settled,
  ] = await Promise.all([
    db.from('profile').select('*', head).eq('role', 'buyer'),
    db.from('seller_profile').select('*', head),
    db.from('seller_profile').select('*', head).eq('verified', true),
    db.from('seller_private').select('*', head).eq('kyc_status', 'pending'),
    db.from('product').select('*', head),
    db.from('product').select('*', head).eq('active', true),
    db.from('purchase').select('*', head),
    db.from('purchase').select('*', head).in('status', SETTLED),
    db.from('purchase').select('total, commission').in('status', SETTLED),
  ]);

  const failed = [
    buyers,
    sellers,
    verifiedSellers,
    pendingApplications,
    products,
    activeProducts,
    purchases,
    paidPurchases,
    settled,
  ].find((r) => r.error);

  if (failed?.error) {
    throw new Error(`Falha a ler as métricas da plataforma: ${failed.error.message}`);
  }

  const rows = (settled.data ?? []) as Array<{
    total: number | null;
    commission: number | null;
  }>;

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
  };
}
