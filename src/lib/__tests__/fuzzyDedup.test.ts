import levenshtein from 'fast-levenshtein';
import { describe, expect, it } from 'vitest';
import { detectDuplicates, similarity, type DedupRecord } from '../fuzzyDedup';
import { similarPairs } from '../similarityJoin';

/** Gerador determinístico (mulberry32) para os casos sorteados. */
function sorteio(seed: number) {
  let state = seed;
  return (max: number) => {
    state = (state + 0x6d2b79f5) | 0;
    let t = Math.imul(state ^ (state >>> 15), 1 | state);
    t ^= t + Math.imul(t ^ (t >>> 7), 61 | t);
    return (((t ^ (t >>> 14)) >>> 0) / 4294967296 * max) | 0;
  };
}

/** Textos curtos e longos com pequenas alterações: muitos pares perto do limiar. */
function textos(quantidade: number): string[] {
  const rand = sorteio(7);
  const letras = 'abcde ';
  const bases = Array.from({ length: 40 }, () => Array.from({ length: 1 + rand(28) }, () => letras[rand(6)]).join(''));
  return Array.from({ length: quantidade }, () => {
    let texto = bases[rand(bases.length)];
    for (let edit = rand(7); edit > 0; edit--) {
      const at = rand(texto.length + 1);
      const tipo = rand(3);
      texto = texto.slice(0, at) + (tipo === 0 ? '' : letras[rand(6)]) + texto.slice(at + (tipo === 1 ? 0 : 1));
    }
    return texto;
  });
}

describe('similarPairs', () => {
  it.each([0.75, 0.8, 0.85, 0.9, 1])('acha exatamente os pares da comparação todos contra todos (%s)', minimo => {
    const values = textos(500);
    const esperado: string[] = [];
    values.forEach((a, i) => values.slice(i + 1).forEach((b, offset) => {
      if (a && b && levenshtein.get(a, b) <= Math.floor((1 - minimo) * Math.max(a.length, b.length) + 1e-9)) {
        esperado.push(`${i}-${i + 1 + offset}`);
      }
    }));

    const achado: string[] = [];
    similarPairs(values, minimo, (i, j) => achado.push(i < j ? `${i}-${j}` : `${j}-${i}`));

    expect(esperado.length).toBeGreaterThan(0);
    expect(achado.sort()).toEqual(esperado.sort());
  });
});

describe('detectDuplicates', () => {
  it('encontra nome e email parecidos sem nenhum identificador em comum', () => {
    const pares = detectDuplicates([
      { id: '1', name: 'Mariana Albuquerque' },
      { id: '2', name: 'Mariana Albuquerqe' },
      { id: '3', email: 'financeiro@industria-alfa.com.br' },
      { id: '4', email: 'financeiro@industria-alfa.com.bt' },
      { id: '5', name: 'Outra Pessoa' },
    ], { threshold: 0.85 });

    expect(pares.map(p => [p.a.id, p.b.id])).toEqual([['3', '4'], ['1', '2']]);
    expect(pares[1].score).toBe(similarity('mariana albuquerque', 'mariana albuquerqe'));
  });

  it('não trata "Sem nome" como indício de duplicidade', () => {
    expect(detectDuplicates([{ id: '1', name: 'Sem nome' }, { id: '2', name: 'Sem Nome' }])).toEqual([]);
  });

  it('com a mesma nota, lista primeiro o par com identificador em comum', () => {
    const pares = detectDuplicates([
      { id: '1', name: 'Lucas' },
      { id: '2', name: 'Lucas' },
      { id: '3', name: 'Carla', phone: '11988887777' },
      { id: '4', name: 'Pedro', phone: '11988887777' },
    ]);

    expect(pares.map(p => p.reasons[0])).toEqual(['Telefone idêntico', 'Nome similar (100%)']);
  });

  it('varre 30 mil registros sem comparar todos contra todos', () => {
    const rand = sorteio(11);
    const palavra = () => Array.from({ length: 4 + rand(6) }, () => 'abcdefghijlmnoprstuv'[rand(20)]).join('');
    const records: DedupRecord[] = Array.from({ length: 30000 }, (_, i) => ({
      id: String(i), name: `${palavra()} ${palavra()}`, phone: `119${String(10000000 + i)}`,
    }));
    records[29999] = { ...records[29999], phone: records[0].phone };

    const pares = detectDuplicates(records, { threshold: 0.85 });

    expect(pares.some(p => p.a.id === '0' && p.b.id === '29999')).toBe(true);
  }, 60000);
});
