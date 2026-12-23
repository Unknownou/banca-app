import { describe, expect, it } from 'vitest';

// O ficheiro verdadeiro da Edge Function implantada, não uma cópia.
import {
  slugBase,
  slugCandidato,
  candidatosSlug,
} from '../../supabase/functions/admin-review-kyc/slug';

/** As regras reais da coluna `seller_profile.slug`, verificadas na base. */
const REGEX = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const aceite = (s: string) => REGEX.test(s) && s.length >= 3 && s.length <= 40;

describe('slugBase', () => {
  it('transliteria os acentos em vez de os trocar por hífenes', () => {
    expect(slugBase('Banca do Zé')).toBe('banca-do-ze');
    expect(slugBase('Açúcar & Cia')).toBe('acucar-cia');
    expect(slugBase('Électrónicos Maputo')).toBe('electronicos-maputo');
  });

  it('junta espaços seguidos num único hífen', () => {
    expect(slugBase('LOJA   MUITO    ESPAÇADA')).toBe('loja-muito-espacada');
  });

  it('não deixa hífenes nas pontas', () => {
    expect(slugBase('  espaços à volta  ')).toBe('espacos-a-volta');
    expect(slugBase('---')).toBe('loja');
  });

  it('chega aos 3 caracteres quando o nome é curto de mais', () => {
    // "ze" sozinho seria recusado pelo CHECK.
    expect(slugBase('Zé')).toBe('ze-loja');
    expect(slugBase('a')).toBe('a-loja');
  });

  it('cai em "loja" quando não sobra nenhum caractere utilizável', () => {
    expect(slugBase('東京')).toBe('loja');
    expect(slugBase('')).toBe('loja');
  });

  it('corta nos 40 caracteres sem deixar o hífen na ponta', () => {
    const longo = slugBase(
      'Mercearia São João da Matola Bairro Central Numero 42 Moçambique',
    );
    expect(longo).toHaveLength(40);
    expect(longo.endsWith('-')).toBe(false);
  });

  it('devolve sempre algo que a tabela aceita', () => {
    const nomes = [
      'Banca do Zé', 'Zé', 'Açúcar & Cia', 'LOJA   ESPAÇADA', '東京', '123',
      'a', '', '---', 'Çç', 'Padaria-do-Bairro', '  à volta  ', '!!!???',
      'Mercearia São João da Matola Bairro Central Numero 42 Moçambique',
    ];
    for (const nome of nomes) {
      expect(aceite(slugBase(nome)), `nome: ${JSON.stringify(nome)}`).toBe(true);
    }
  });
});

describe('slugCandidato', () => {
  it('o primeiro candidato é o próprio slug, sem sufixo', () => {
    expect(slugCandidato('banca-do-ze', 1)).toBe('banca-do-ze');
    expect(slugCandidato('banca-do-ze', 0)).toBe('banca-do-ze');
  });

  it('acrescenta o número a partir do segundo', () => {
    expect(slugCandidato('banca-do-ze', 2)).toBe('banca-do-ze-2');
    expect(slugCandidato('banca-do-ze', 10)).toBe('banca-do-ze-10');
  });

  it('encurta a base para o sufixo caber nos 40', () => {
    const base = slugBase(
      'Mercearia São João da Matola Bairro Central Numero 42 Moçambique',
    );
    for (const n of [2, 10, 25]) {
      const c = slugCandidato(base, n);
      expect(c).toHaveLength(40);
      expect(c.endsWith(`-${n}`)).toBe(true);
      expect(aceite(c)).toBe(true);
    }
  });

  it('todos os candidatos de 1 a 25 são aceites pela tabela', () => {
    const bases = ['Zé', 'Banca do Zé', '東京', 'Mercearia São João da Matola Bairro Central Numero 42'];
    for (const nome of bases) {
      const base = slugBase(nome);
      for (let n = 1; n <= 25; n++) {
        expect(aceite(slugCandidato(base, n)), `${nome} n=${n}`).toBe(true);
      }
    }
  });
});

describe('candidatosSlug', () => {
  it('dá 25 candidatos, todos distintos', () => {
    const lista = candidatosSlug('Banca do Zé');
    expect(lista).toHaveLength(25);
    expect(new Set(lista).size).toBe(25);
  });

  it('o primeiro é o slug sem sufixo', () => {
    expect(candidatosSlug('Banca do Zé')[0]).toBe('banca-do-ze');
  });

  it('todos respeitam o CHECK da coluna, mesmo com nomes extremos', () => {
    const CHECK = /^[a-z0-9]+(-[a-z0-9]+)*$/;
    for (const nome of ['Zé', 'A', '', '   ', '🙂🙂🙂', 'x'.repeat(200), 'Mercearia — Nova & Filhos, Lda.']) {
      for (const slug of candidatosSlug(nome)) {
        expect(slug, `"${nome}" -> "${slug}"`).toMatch(CHECK);
        expect(slug.length).toBeGreaterThanOrEqual(3);
        expect(slug.length).toBeLessThanOrEqual(40);
      }
    }
  });
});
