import { describe, expect, it } from 'vitest';
import {
  SUPPLIER_BLOCK_BELOW,
  SUPPLIER_SCORE_WEIGHTS,
  calculateSupplierScore,
  supplierScoreBand,
  type SupplierScoreInput,
} from '@/domain/supplierScore';

const todos = (v: number): SupplierScoreInput => ({
  pontualidade: v,
  qualidadeTriagem: v,
  preco: v,
  rapidezResposta: v,
  flexibilidade: v,
});

/** DD-137: nota do fornecedor, separada da nota da transportadora. */
describe('calculateSupplierScore', () => {
  it('pesos 30/25/20/15/10 somam 100', () => {
    expect(SUPPLIER_SCORE_WEIGHTS).toEqual({
      pontualidade: 30,
      qualidadeTriagem: 25,
      preco: 20,
      rapidezResposta: 15,
      flexibilidade: 10,
    });
    expect(Object.values(SUPPLIER_SCORE_WEIGHTS).reduce((a, b) => a + b, 0)).toBe(100);
  });

  it('todos 100 → 100 e todos 0 → 0', () => {
    expect(calculateSupplierScore(todos(100)).score).toBe(100);
    expect(calculateSupplierScore(todos(0)).score).toBe(0);
  });

  it('pondera cada componente pelo seu peso', () => {
    const r = calculateSupplierScore({
      pontualidade: 100,
      qualidadeTriagem: 0,
      preco: 0,
      rapidezResposta: 0,
      flexibilidade: 0,
    });
    expect(r.score).toBe(30);
    expect(
      calculateSupplierScore({ pontualidade: 0, qualidadeTriagem: 0, preco: 0, rapidezResposta: 0, flexibilidade: 100 }).score,
    ).toBe(10);
    // 80*.30 + 60*.25 + 90*.20 + 40*.15 + 70*.10 = 24 + 15 + 18 + 6 + 7
    expect(
      calculateSupplierScore({ pontualidade: 80, qualidadeTriagem: 60, preco: 90, rapidezResposta: 40, flexibilidade: 70 }).score,
    ).toBe(70);
  });

  it('bloqueia abaixo de 50: 49,99 bloqueia e 50 não', () => {
    expect(SUPPLIER_BLOCK_BELOW).toBe(50);
    const abaixo = calculateSupplierScore(todos(49.99));
    expect(abaixo.score).toBeCloseTo(49.99, 2);
    expect(abaixo.blocked).toBe(true);
    const limite = calculateSupplierScore(todos(50));
    expect(limite.score).toBe(50);
    expect(limite.blocked).toBe(false);
    expect(calculateSupplierScore(todos(50.01)).blocked).toBe(false);
  });

  it('faixa e bloqueio usam a nota arredondada em 2 casas', () => {
    // 49,996 arredonda para 50,00: mostrado 50, logo não bloqueia
    const r = calculateSupplierScore(todos(49.996));
    expect(r.score).toBe(50);
    expect(r.blocked).toBe(false);
  });

  it('componente ausente → sem nota (nunca zero), sem bloqueio e lista o que falta', () => {
    const r = calculateSupplierScore({ pontualidade: 100, qualidadeTriagem: 100, preco: 100, rapidezResposta: 100 });
    expect(r.score).toBeNull();
    expect(r.band).toBeNull();
    expect(r.blocked).toBe(false);
    expect(r.missing).toEqual(['flexibilidade']);
  });

  it('null, undefined, NaN e fora de 0–100 contam como ausentes', () => {
    const r = calculateSupplierScore({
      pontualidade: null,
      qualidadeTriagem: undefined,
      preco: Number.NaN,
      rapidezResposta: 101,
      flexibilidade: -1,
    });
    expect(r.score).toBeNull();
    expect(r.missing).toEqual(['pontualidade', 'qualidadeTriagem', 'preco', 'rapidezResposta', 'flexibilidade']);
    expect(calculateSupplierScore({}).score).toBeNull();
  });

  it('zero medido é nota válida, diferente de ausente', () => {
    const r = calculateSupplierScore(todos(0));
    expect(r.score).toBe(0);
    expect(r.blocked).toBe(true);
    expect(r.band?.code).toBe('critico');
  });
});

/** Mesmas 5 faixas de supplier_qualification_config (80,01 / 60,01 / 40,01 / 20,01). */
describe('supplierScoreBand', () => {
  it.each([
    [100, 'excelente', 'Excelente'],
    [80.01, 'excelente', 'Excelente'],
    [80, 'bom', 'Bom'],
    [60.01, 'bom', 'Bom'],
    [60, 'regular', 'Regular'],
    [40.01, 'regular', 'Regular'],
    [40, 'insuficiente', 'Insuficiente'],
    [20.01, 'insuficiente', 'Insuficiente'],
    [20, 'critico', 'Crítico'],
    [0, 'critico', 'Crítico'],
  ])('nota %s → %s', (nota, code, label) => {
    expect(supplierScoreBand(nota)).toEqual({ code, label });
  });

  it('o resultado traz a faixa da nota calculada', () => {
    expect(calculateSupplierScore(todos(85)).band?.label).toBe('Excelente');
    expect(calculateSupplierScore(todos(55)).band?.label).toBe('Regular');
  });
});
