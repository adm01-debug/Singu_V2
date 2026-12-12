import { describe, expect, it } from 'vitest';
import { PERFIS_DISC, categoriaNps, perfisDosScores } from '@/types/relacionamento';

describe('Perfil DISC derivado do placar', () => {
  it.each([
    [{ D: 80, I: 40, S: 20, C: 10 }, 'D', 'I', 'DI'],
    [{ D: 10, I: 20, S: 90, C: 55 }, 'S', 'C', 'SC'],
    [{ D: 30, I: 95, S: 30, C: 60 }, 'I', 'C', 'IC'],
    [{ D: 15, I: 15, S: 15, C: 70 }, 'C', 'D', 'CD'],
  ])('para %o devolve primário %s, secundário %s e combinado %s', (placar, primario, secundario, combinado) => {
    const derivado = perfisDosScores(placar);
    expect(derivado.primario).toBe(primario);
    expect(derivado.secundario).toBe(secundario);
    expect(derivado.combinado).toBe(combinado);
  });

  it('resolve empate total na ordem D, I, S, C, sem depender da ordem do objeto', () => {
    const aoContrario = perfisDosScores({ C: 50, S: 50, I: 50, D: 50 });
    expect(aoContrario.primario).toBe('D');
    expect(aoContrario.secundario).toBe('I');
  });

  it('só devolve letras que o CHECK de produção aceita', () => {
    const derivado = perfisDosScores({ D: 1, I: 2, S: 3, C: 4 });
    expect(PERFIS_DISC).toContain(derivado.primario);
    expect(PERFIS_DISC).toContain(derivado.secundario);
  });
});

describe('Categoria do NPS', () => {
  it.each([
    [10, 'promoter'],
    [9, 'promoter'],
    [8, 'passive'],
    [7, 'passive'],
    [6, 'detractor'],
    [0, 'detractor'],
  ])('nota %i é %s', (nota, esperado) => {
    expect(categoriaNps(nota)).toBe(esperado);
  });

  it('sem nota não inventa categoria', () => {
    expect(categoriaNps(null)).toBeNull();
    expect(categoriaNps(Number.NaN)).toBeNull();
  });
});
