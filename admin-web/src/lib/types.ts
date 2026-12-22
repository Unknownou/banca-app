/**
 * Os tipos que o portal lê, tal como as tabelas existem na base de dados.
 *
 * Atenção: os nomes são no singular (`profile`, `product`, `purchase`), que é
 * o que está mesmo em produção. A migração 001 do repositório descreve tabelas
 * no plural que não existem.
 */

export type KycStatus = 'none' | 'pending' | 'approved' | 'rejected';

export type PurchaseStatus =
  | 'pending_payment'
  | 'payment_failed'
  | 'paid'
  | 'shipped'
  | 'delivered'
  | 'cancelled';

export type Profile = {
  id: string;
  full_name: string;
  phone: string | null;
  role: 'buyer' | 'seller';
  is_admin: boolean;
  province: string;
  created_at: string;
};

export type SellerProfile = {
  profile_id: string;
  store_name: string;
  slug: string;
  verified: boolean;
  contact_phone: string | null;
  delivery_fee: number;
  created_at: string;
};

/** Dados sensíveis do vendedor. Nunca sai daqui para um componente de cliente. */
export type SellerPrivate = {
  profile_id: string;
  nif: string | null;
  bi_number: string | null;
  bi_photo_front_url: string | null;
  bi_photo_back_url: string | null;
  selfie_url: string | null;
  establishment_photo_url: string | null;
  payout_method: 'mpesa' | 'emola' | 'mkesh';
  payout_phone: string;
  kyc_status: KycStatus;
  kyc_rejection_reason: string | null;
  kyc_submitted_at: string | null;
  kyc_reviewed_at: string | null;
};

/** Uma candidatura na fila, já com a loja e o proprietário juntos. */
export type KycApplication = {
  profileId: string;
  storeName: string;
  slug: string;
  ownerName: string;
  ownerPhone: string | null;
  contactPhone: string | null;
  province: string;
  nif: string | null;
  biNumber: string | null;
  payoutMethod: string;
  payoutPhone: string;
  status: KycStatus;
  rejectionReason: string | null;
  submittedAt: string | null;
  reviewedAt: string | null;
  documents: {
    biFront: string | null;
    biBack: string | null;
    selfie: string | null;
    establishment: string | null;
  };
};
