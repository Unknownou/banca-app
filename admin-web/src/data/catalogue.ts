import 'server-only';

import { supabaseAdmin } from '@/lib/supabase-admin';

export type ProductRow = {
  id: string;
  name: string;
  price: number;
  stock: number;
  category: string;
  active: boolean;
  photoCount: number;
  createdAt: string;
  storeName: string | null;
};

export async function products(limit = 100): Promise<ProductRow[]> {
  const { data, error } = await supabaseAdmin()
    .from('product')
    .select(
      'id, name, price, stock, category, active, photos, created_at, seller_profile ( store_name )',
    )
    .order('created_at', { ascending: false })
    .limit(limit);

  if (error) {
    throw new Error(`Falha a ler os produtos: ${error.message}`);
  }

  type Row = {
    id: string;
    name: string;
    price: number;
    stock: number;
    category: string;
    active: boolean;
    photos: string[] | null;
    created_at: string;
    seller_profile: { store_name: string } | null;
  };

  return (data as unknown as Row[]).map((r) => ({
    id: r.id,
    name: r.name,
    price: Number(r.price),
    stock: r.stock,
    category: r.category,
    active: r.active,
    photoCount: r.photos?.length ?? 0,
    createdAt: r.created_at,
    storeName: r.seller_profile?.store_name ?? null,
  }));
}
