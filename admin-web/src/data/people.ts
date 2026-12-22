import 'server-only';

import { supabaseAdmin } from '@/lib/supabase-admin';

export type PersonRow = {
  id: string;
  fullName: string;
  phone: string | null;
  role: 'buyer' | 'seller';
  isAdmin: boolean;
  province: string;
  createdAt: string;
  storeName: string | null;
  storeVerified: boolean | null;
};

export async function people(limit = 100): Promise<PersonRow[]> {
  const { data, error } = await supabaseAdmin()
    .from('profile')
    .select(
      'id, full_name, phone, role, is_admin, province, created_at, seller_profile ( store_name, verified )',
    )
    .order('created_at', { ascending: false })
    .limit(limit);

  if (error) {
    throw new Error(`Falha a ler os utilizadores: ${error.message}`);
  }

  type Row = {
    id: string;
    full_name: string;
    phone: string | null;
    role: 'buyer' | 'seller';
    is_admin: boolean;
    province: string;
    created_at: string;
    seller_profile: { store_name: string; verified: boolean } | null;
  };

  return (data as unknown as Row[]).map((r) => ({
    id: r.id,
    fullName: r.full_name,
    phone: r.phone,
    role: r.role,
    isAdmin: r.is_admin,
    province: r.province,
    createdAt: r.created_at,
    storeName: r.seller_profile?.store_name ?? null,
    storeVerified: r.seller_profile?.verified ?? null,
  }));
}
