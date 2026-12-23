import { describe, expect, it } from 'vitest';

import { LOTE_IDS, partir, toApplication } from '@/data/applications';

const linha = {
  id: 'kyc-1',
  user_id: 'u-1',
  nuit: '123456789',
  bi_number: '110100123456B',
  bi_photo_front_url: 'kyc/u-1/frente.jpg',
  bi_photo_back_url: null,
  selfie_url: 'mock_path_selfie',
  establishment_photo_url: null,
  store_name: 'Banca do Zé',
  store_category: 'Alimentação',
  status: 'pending' as const,
  rejection_reason: null,
  reviewed_by: null,
  reviewed_at: null,
  created_at: '2026-12-20T10:00:00Z',
};

const pessoas = new Map([
  ['u-1', { full_name: 'Anderson Gil', phone: '841234567', province: 'Maputo' }],
]);

describe('toApplication', () => {
  it('usa o id da candidatura, que é o que a Edge Function recebe', () => {
    // Não o id do utilizador: `admin-review-kyc` espera `kyc_id`.
    expect(toApplication(linha, pessoas, new Map()).id).toBe('kyc-1');
  });

  it('junta o proprietário vindo da segunda consulta', () => {
    const app = toApplication(linha, pessoas, new Map());
    expect(app.ownerName).toBe('Anderson Gil');
    expect(app.ownerPhone).toBe('841234567');
    expect(app.province).toBe('Maputo');
  });

  it('não inventa um proprietário quando o perfil não existe', () => {
    const app = toApplication(linha, new Map(), new Map());
    expect(app.ownerName).toBe('(proprietário sem perfil)');
    expect(app.ownerPhone).toBeNull();
    expect(app.province).toBe('—');
  });

  it('deixa o endereço vazio enquanto a loja não existe', () => {
    // A loja só é criada na aprovação, por isso uma candidatura por rever não
    // tem slug nenhum.
    expect(toApplication(linha, pessoas, new Map()).slug).toBeNull();
  });

  it('mostra o endereço assim que a loja existe', () => {
    const lojas = new Map([['u-1', 'banca-do-ze']]);
    expect(toApplication(linha, pessoas, lojas).slug).toBe('banca-do-ze');
  });

  it('usa created_at como data de submissão', () => {
    // `seller_kyc` não tem coluna de submissão própria.
    expect(toApplication(linha, pessoas, new Map()).submittedAt).toBe(
      '2026-12-20T10:00:00Z',
    );
  });

  it('passa os documentos como estão, sem decidir se são válidos', () => {
    const app = toApplication(linha, pessoas, new Map());
    expect(app.documents).toEqual({
      biFront: 'kyc/u-1/frente.jpg',
      biBack: null,
      selfie: 'mock_path_selfie',
      establishment: null,
    });
  });

  it('não nomeia o revisor quando não há nenhum', () => {
    expect(toApplication(linha, pessoas, new Map()).reviewedByName).toBeNull();
  });

  it('nomeia quem decidiu, quando esse perfil é conhecido', () => {
    const revista = { ...linha, reviewed_by: 'adm-1', status: 'approved' as const };
    const revisores = new Map([['adm-1', 'Administradora']]);
    const app = toApplication(revista, pessoas, new Map(), revisores);
    expect(app.reviewedByName).toBe('Administradora');
  });

  it('não rebenta quando o administrador que decidiu já não tem perfil', () => {
    const revista = { ...linha, reviewed_by: 'adm-apagado' };
    const app = toApplication(revista, pessoas, new Map(), new Map());
    expect(app.reviewedBy).toBe('adm-apagado');
    expect(app.reviewedByName).toBeNull();
  });
});

describe('partir', () => {
  it('parte em blocos pela ordem original', () => {
    expect(partir([1, 2, 3, 4, 5], 2)).toEqual([[1, 2], [3, 4], [5]]);
  });

  it('uma lista vazia não dá blocos', () => {
    expect(partir([], 100)).toEqual([]);
  });

  it('nenhum bloco passa do tamanho', () => {
    const ids = Array.from({ length: 1234 }, (_, i) => `id-${i}`);
    const blocos = partir(ids, LOTE_IDS);
    expect(blocos.every((b) => b.length <= LOTE_IDS)).toBe(true);
    expect(blocos.flat()).toEqual(ids);
  });

  it('um lote de ids cabe num URL razoável', () => {
    // 36 caracteres do uuid + vírgula, mais o que o postgrest-js acrescenta.
    const lote = Array.from({ length: LOTE_IDS }, () => 'a'.repeat(36));
    expect(encodeURIComponent(lote.join(',')).length).toBeLessThan(6000);
  });
});
