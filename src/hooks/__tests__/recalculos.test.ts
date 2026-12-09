import { describe, expect, it } from 'vitest';
import {
  BUSCA_MIN_CARACTERES,
  ETAPAS_RELACIONAMENTO,
  MODOS_SCORE,
  ehModoScore,
  etapaEsperada,
  mensagemDeErroRecalculo,
  resumoScore,
  rotuloEtapa,
  termoDeBuscaSeguro,
  validarDiasInativo,
  validarInteiroEntre,
  validarLimiteLote,
  validarMesesPrevisao,
} from '@/hooks/recalculos.regras';

describe('validarInteiroEntre', () => {
  it('aceita os limites', () => {
    expect(validarInteiroEntre('1', 'X', 1, 5)).toBeNull();
    expect(validarInteiroEntre('5', 'X', 1, 5)).toBeNull();
  });
  it('recusa fora do intervalo, decimal, vazio e texto', () => {
    expect(validarInteiroEntre('0', 'X', 1, 5)).toContain('1 a 5');
    expect(validarInteiroEntre('6', 'X', 1, 5)).toContain('1 a 5');
    expect(validarInteiroEntre('2.5', 'X', 1, 5)).toContain('inteiro');
    expect(validarInteiroEntre('  ', 'X', 1, 5)).toContain('inteiro');
    expect(validarInteiroEntre('abc', 'X', 1, 5)).toContain('inteiro');
  });
});

describe('limites das rotinas', () => {
  it('lote: 1 a 5000', () => {
    expect(validarLimiteLote('1000')).toBeNull();
    expect(validarLimiteLote('5000')).toBeNull();
    expect(validarLimiteLote('5001')).not.toBeNull();
    expect(validarLimiteLote('-1')).not.toBeNull();
  });
  it('dias sem interação: 1 a 3650', () => {
    expect(validarDiasInativo('90')).toBeNull();
    expect(validarDiasInativo('0')).not.toBeNull();
    expect(validarDiasInativo('3651')).not.toBeNull();
  });
  it('meses de previsão: 1 a 12', () => {
    expect(validarMesesPrevisao('3')).toBeNull();
    expect(validarMesesPrevisao('12')).toBeNull();
    expect(validarMesesPrevisao('0')).not.toBeNull();
    expect(validarMesesPrevisao('13')).not.toBeNull();
  });
});

describe('modos de score', () => {
  it('reconhece só os três modos e todos têm texto', () => {
    expect(ehModoScore('desatualizados')).toBe(true);
    expect(ehModoScore('mais_antigos')).toBe(true);
    expect(ehModoScore('completo')).toBe(true);
    expect(ehModoScore('todos')).toBe(false);
    for (const m of Object.values(MODOS_SCORE)) {
      expect(m.rotulo.length).toBeGreaterThan(3);
      expect(m.descricao.length).toBeGreaterThan(20);
    }
  });
  it('resume o retorno de cada RPC', () => {
    expect(resumoScore('desatualizados', 12)).toContain('12');
    expect(resumoScore('mais_antigos', { updated: 7, batch_size: 10 })).toContain('7');
    expect(resumoScore('completo', { success: true, companies_processed: 3 })).toContain('3');
    expect(resumoScore('completo', null)).toBe('Recálculo concluído.');
  });
});

describe('etapaEsperada (espelha determine_relationship_stage)', () => {
  it('com compra', () => {
    expect(etapaEsperada(80, true)).toBe('advocate');
    expect(etapaEsperada(79, true)).toBe('loyal_customer');
    expect(etapaEsperada(70, true)).toBe('loyal_customer');
    expect(etapaEsperada(69, true)).toBe('customer');
    expect(etapaEsperada(0, true)).toBe('customer');
    expect(etapaEsperada(null, true)).toBe('customer');
  });
  it('sem compra', () => {
    expect(etapaEsperada(100, false)).toBe('negotiation');
    expect(etapaEsperada(60, false)).toBe('negotiation');
    expect(etapaEsperada(59, false)).toBe('opportunity');
    expect(etapaEsperada(40, false)).toBe('opportunity');
    expect(etapaEsperada(39, false)).toBe('qualified_lead');
    expect(etapaEsperada(20, false)).toBe('qualified_lead');
    expect(etapaEsperada(19, false)).toBe('prospect');
    expect(etapaEsperada(1, false)).toBe('prospect');
  });
  it('sem score ou zerado vira unknown', () => {
    expect(etapaEsperada(0, false)).toBe('unknown');
    expect(etapaEsperada(null, false)).toBe('unknown');
  });
  it('só devolve etapas aceitas pelo CHECK do banco', () => {
    for (const score of [null, 0, 1, 20, 40, 60, 70, 80, 100]) {
      for (const compra of [true, false]) expect(ETAPAS_RELACIONAMENTO).toHaveProperty(etapaEsperada(score, compra));
    }
  });
  it('rotula etapas', () => {
    expect(rotuloEtapa('advocate')).toBe('Promotor');
    expect(rotuloEtapa(null)).toBe('Sem etapa');
    expect(rotuloEtapa('inexistente')).toBe('Sem etapa');
  });
});

describe('termoDeBuscaSeguro', () => {
  it('remove caracteres que quebram o filtro', () => {
    expect(termoDeBuscaSeguro('  João,(Silva)%  ')).toBe('João Silva');
    expect(termoDeBuscaSeguro('a_b"c\'d*e\\f')).toBe('a b c d e f');
  });
  it('limita o tamanho', () => {
    expect(termoDeBuscaSeguro('x'.repeat(200))).toHaveLength(60);
  });
  it('busca exige ao menos 2 caracteres', () => {
    expect(BUSCA_MIN_CARACTERES).toBe(2);
  });
});

describe('mensagemDeErroRecalculo', () => {
  it('permissão negada', () => {
    expect(mensagemDeErroRecalculo({ code: '42501', message: 'x' })).toContain('própria carteira');
    expect(mensagemDeErroRecalculo({ message: 'Unauthorized: company abc does not belong' })).toContain('própria carteira');
    expect(mensagemDeErroRecalculo({ message: 'new row violates row-level security policy' })).toContain('própria carteira');
  });
  it('tempo esgotado e genérico', () => {
    expect(mensagemDeErroRecalculo({ code: '57014' })).toContain('demorou demais');
    expect(mensagemDeErroRecalculo(new Error('boom'))).toContain('Não foi possível');
    expect(mensagemDeErroRecalculo(null)).toContain('Não foi possível');
  });
});
