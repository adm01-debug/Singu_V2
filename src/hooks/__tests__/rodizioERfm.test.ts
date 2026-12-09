import { describe, expect, it } from 'vitest';
import { interpretarRespostaLiberado, lerLiberado, textoConfirmacaoLiberado } from '@/hooks/rodizioLiberado.regras';
import { ehPeriodoRfm, PERIODOS_RFM, resumoConsolidacaoRfm } from '@/hooks/recalculos.regras';

describe('chave geral do rodízio', () => {
  it('só o texto "true" liga', () => {
    expect(lerLiberado('true')).toBe(true);
    expect(lerLiberado(' TRUE ')).toBe(true);
    for (const v of ['false', '', '1', 'sim', null, undefined]) expect(lerLiberado(v)).toBe(false);
  });
  it('interpreta sucesso com e sem trava', () => {
    expect(interpretarRespostaLiberado({ status: 'success', liberado: true, trava_atual: 'sem compras' })).toEqual({ liberado: true, trava: 'sem compras' });
    expect(interpretarRespostaLiberado({ status: 'success', liberado: false, trava_atual: null })).toEqual({ liberado: false, trava: null });
  });
  it('traduz os erros de regra do banco', () => {
    expect(() => interpretarRespostaLiberado({ status: 'error', code: 'SEM_PERMISSAO' })).toThrow('administrador ou gestor');
    expect(() => interpretarRespostaLiberado({ status: 'error', code: 'PARAMETRO_INVALIDO' })).toThrow('inválido');
    expect(() => interpretarRespostaLiberado({ status: 'error', message: 'falhou X' })).toThrow('falhou X');
    expect(() => interpretarRespostaLiberado(null)).toThrow('inesperada');
    expect(() => interpretarRespostaLiberado({ status: 'success' })).toThrow();
  });
  it('texto de confirmação diferencia ligar e desligar', () => {
    expect(textoConfirmacaoLiberado(true)).toContain('Ligar');
    expect(textoConfirmacaoLiberado(false)).toContain('Desligar');
  });
});

describe('consolidado RFM', () => {
  it('aceita só os 4 períodos do banco', () => {
    for (const p of Object.keys(PERIODOS_RFM)) expect(ehPeriodoRfm(p)).toBe(true);
    for (const p of ['yearly', '', 'toString', '__proto__']) expect(ehPeriodoRfm(p)).toBe(false);
  });
  it('resumo: zero análises orienta, número positivo confirma, tipo estranho é genérico', () => {
    expect(resumoConsolidacaoRfm(0, 'monthly')).toContain('Nenhuma análise');
    expect(resumoConsolidacaoRfm(1, 'weekly')).toContain('esta semana');
    expect(resumoConsolidacaoRfm(null, 'daily')).toBe('Consolidação concluída.');
  });
});
