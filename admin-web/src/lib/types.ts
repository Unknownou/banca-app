/**
 * Os tipos que o portal lê, tal como as tabelas existem na base de dados.
 *
 * Atenção: os nomes são no singular (`profile`, `product`, `purchase`), que é
 * o que está mesmo em produção. A migração 001 do repositório descreve tabelas
 * no plural que não existem.
 */

/**
 * O que uma Server Action devolve. Um erro que o administrador deve ler vai em
 * `error` e não em `throw`: em produção o Next apaga a mensagem das excepções.
 */
export type ActionResult = { error?: string };

/** Os valores do tipo `kyc_status` em `seller_kyc`. */
export type KycStatus = 'pending' | 'approved' | 'rejected';

/**
 * `seller_private.kyc_status` é uma coluna de texto e aceita também 'none'.
 * É a tabela antiga: o KYC passou para `seller_kyc`, e o portal já não a lê.
 */
export type LegacyKycStatus = KycStatus | 'none';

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
  kyc_status: LegacyKycStatus;
  kyc_rejection_reason: string | null;
  kyc_submitted_at: string | null;
  kyc_reviewed_at: string | null;
};

/**
 * Uma candidatura, tal como `seller_kyc` a guarda, já com o proprietário
 * junto.
 *
 * O proprietário vem de uma segunda consulta e não de um join: a chave
 * estrangeira de `seller_kyc.user_id` aponta para `auth.users`, não para
 * `public.profile`, por isso o PostgREST recusa a relação (PGRST200).
 */
export type KycApplication = {
  /** `seller_kyc.id` — é este o identificador que a Edge Function recebe. */
  id: string;
  userId: string;
  storeName: string;
  storeCategory: string;
  /** Só existe depois de aprovada: a loja é criada na aprovação. */
  slug: string | null;
  ownerName: string;
  ownerPhone: string | null;
  province: string;
  nuit: string;
  biNumber: string;
  status: KycStatus;
  rejectionReason: string | null;
  reviewedBy: string | null;
  /** Nome de quem decidiu, quando esse administrador ainda tem perfil. */
  reviewedByName: string | null;
  submittedAt: string;
  reviewedAt: string | null;
  documents: {
    biFront: string | null;
    biBack: string | null;
    selfie: string | null;
    establishment: string | null;
  };
};
