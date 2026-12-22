import 'server-only';

import type { KycApplication, KycStatus } from '@/lib/types';
import { supabaseAdmin } from '@/lib/supabase-admin';

const KYC_BUCKET = 'kyc-documents';

/** Minutos, não horas: são documentos de identificação. */
const SIGNED_URL_SECONDS = 300;

type JoinedRow = {
  profile_id: string;
  nif: string | null;
  bi_number: string | null;
  bi_photo_front_url: string | null;
  bi_photo_back_url: string | null;
  selfie_url: string | null;
  establishment_photo_url: string | null;
  payout_method: string;
  payout_phone: string;
  kyc_status: KycStatus;
  kyc_rejection_reason: string | null;
  kyc_submitted_at: string | null;
  kyc_reviewed_at: string | null;
  seller_profile: {
    store_name: string;
    slug: string;
    contact_phone: string | null;
    profile: { full_name: string; phone: string | null; province: string } | null;
  } | null;
};

function toApplication(row: JoinedRow): KycApplication {
  const store = row.seller_profile;
  const owner = store?.profile ?? null;

  return {
    profileId: row.profile_id,
    storeName: store?.store_name ?? '(loja sem nome)',
    slug: store?.slug ?? '',
    ownerName: owner?.full_name ?? '(proprietário desconhecido)',
    ownerPhone: owner?.phone ?? null,
    contactPhone: store?.contact_phone ?? null,
    province: owner?.province ?? '—',
    nif: row.nif,
    biNumber: row.bi_number,
    payoutMethod: row.payout_method,
    payoutPhone: row.payout_phone,
    status: row.kyc_status,
    rejectionReason: row.kyc_rejection_reason,
    submittedAt: row.kyc_submitted_at,
    reviewedAt: row.kyc_reviewed_at,
    documents: {
      biFront: row.bi_photo_front_url,
      biBack: row.bi_photo_back_url,
      selfie: row.selfie_url,
      establishment: row.establishment_photo_url,
    },
  };
}

const SELECT = `
  profile_id, nif, bi_number,
  bi_photo_front_url, bi_photo_back_url, selfie_url, establishment_photo_url,
  payout_method, payout_phone,
  kyc_status, kyc_rejection_reason, kyc_submitted_at, kyc_reviewed_at,
  seller_profile!inner (
    store_name, slug, contact_phone,
    profile!inner ( full_name, phone, province )
  )
`;

/**
 * As candidaturas com um dado estado, mais antiga primeiro — quem espera há
 * mais tempo aparece em cima.
 */
export async function applicationsByStatus(
  status: KycStatus,
): Promise<KycApplication[]> {
  const { data, error } = await supabaseAdmin()
    .from('seller_private')
    .select(SELECT)
    .eq('kyc_status', status)
    .order('kyc_submitted_at', { ascending: true, nullsFirst: false });

  if (error) {
    throw new Error(`Falha a ler as candidaturas: ${error.message}`);
  }

  return (data as unknown as JoinedRow[]).map(toApplication);
}

export async function applicationById(
  profileId: string,
): Promise<KycApplication | null> {
  const { data, error } = await supabaseAdmin()
    .from('seller_private')
    .select(SELECT)
    .eq('profile_id', profileId)
    .maybeSingle();

  if (error) {
    throw new Error(`Falha a ler a candidatura: ${error.message}`);
  }

  return data ? toApplication(data as unknown as JoinedRow) : null;
}

/**
 * Transforma o valor guardado na coluna num URL que o browser consegue abrir.
 *
 * O bucket `kyc-documents` é privado, por isso só funciona com URL assinado,
 * gerado aqui no servidor e válido por poucos minutos.
 *
 * O que as colunas guardam é, por decisão, o caminho do objecto dentro do
 * bucket. Como a app ainda grava valores de demonstração (`mock_path_...`),
 * esta função distingue três casos e di-lo em vez de rebentar:
 *   - um caminho verdadeiro  → devolve o URL assinado;
 *   - um valor `mock_path_*` → assinala que não há ficheiro nenhum;
 *   - um URL completo        → devolve-o como está, para trás-compatibilidade.
 */
export type DocumentLink =
  | { kind: 'signed'; url: string }
  | { kind: 'placeholder'; raw: string }
  | { kind: 'missing' }
  | { kind: 'error'; message: string };

export async function documentLink(
  storedValue: string | null,
): Promise<DocumentLink> {
  if (!storedValue || storedValue.trim() === '') {
    return { kind: 'missing' };
  }

  if (storedValue.startsWith('mock_path')) {
    return { kind: 'placeholder', raw: storedValue };
  }

  if (storedValue.startsWith('http://') || storedValue.startsWith('https://')) {
    return { kind: 'signed', url: storedValue };
  }

  const { data, error } = await supabaseAdmin()
    .storage.from(KYC_BUCKET)
    .createSignedUrl(storedValue, SIGNED_URL_SECONDS);

  if (error || !data) {
    return { kind: 'error', message: error?.message ?? 'URL não gerado' };
  }

  return { kind: 'signed', url: data.signedUrl };
}
