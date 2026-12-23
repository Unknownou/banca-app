import 'server-only';

import type { PurchaseStatus } from '@/lib/types';
import { supabaseAdmin } from '@/lib/supabase-admin';

export type OrderRow = {
  id: string;
  buyerName: string;
  buyerPhone: string;
  storeName: string | null;
  total: number;
  commission: number;
  sellerNet: number;
  status: PurchaseStatus;
  refundStatus: string | null;
  createdAt: string;
  paidAt: string | null;
};

export async function orders(limit = 100): Promise<OrderRow[]> {
  const { data, error } = await supabaseAdmin()
    .from('purchase')
    .select(
      'id, buyer_name, buyer_phone, total, commission, seller_net, status, refund_status, created_at, paid_at, seller_profile ( store_name )',
    )
    .order('created_at', { ascending: false })
    .limit(limit);

  if (error) {
    throw new Error(`Falha a ler as encomendas: ${error.message}`);
  }

  type Row = {
    id: string;
    buyer_name: string;
    buyer_phone: string;
    total: number;
    commission: number;
    seller_net: number;
    status: PurchaseStatus;
    refund_status: string | null;
    created_at: string;
    paid_at: string | null;
    seller_profile: { store_name: string } | null;
  };

  return (data as unknown as Row[]).map((r) => ({
    id: r.id,
    buyerName: r.buyer_name,
    buyerPhone: r.buyer_phone,
    storeName: r.seller_profile?.store_name ?? null,
    total: Number(r.total),
    commission: Number(r.commission),
    sellerNet: Number(r.seller_net),
    status: r.status,
    refundStatus: r.refund_status,
    createdAt: r.created_at,
    paidAt: r.paid_at,
  }));
}
