import { describe, expect, it } from 'vitest';
import {
  CHAVE_POR_CLOSER, CHAVE_POR_EXECUCAO, ehChaveDeTeto, interpretarRespostaTeto, lerTeto,
  montarTetos, textoConfirmacaoTeto, tetoValido, TETO_MAX, TETO_MIN,
} from '@/hooks/rodizioTetos.regras';

describe('tetos do rodízio — leitura', () => {
  it('só aceita as duas chaves conhecidas', () => {
    expect(ehChaveDeTeto(CHAVE_POR_CLOSER)).toBe(true);
    expect(ehChaveDeTeto(CHAVE_POR_EXECUCAO)).toBe(true);
    for (const c of ['RODIZIO_LIBERADO', '', 'toString', '__proto__']) expect(ehChaveDeTeto(c)).toBe(false);
  });

  it('texto inválido cai no padrão da chave, nunca em zero', () => {
    expect(lerTeto(CHAVE_POR_CLOSER, '100')).toBe(100);
    expect(lerTeto(CHAVE_POR_CLOSER, ' 80 ')).toBe(80);
    for (const v of ['0', '-5', 'abc', '']) expect(lerTeto(CHAVE_POR_CLOSER, v)).toBe(100);
    expect(lerTeto(CHAVE_POR_EXECUCAO, null)).toBe(250);
  });

  it('sem linha no banco, a tela mostra o padrão das duas chaves', () => {
    const tetos = montarTetos([]);
    expect(tetos.map(t => [t.chave, t.valor])).toEqual([[CHAVE_POR_CLOSER, 100], [CHAVE_POR_EXECUCAO, 250]]);
  });

  it('linhas do banco sobrepõem o padrão', () => {
    const tetos = montarTetos([
      { chave: CHAVE_POR_CLOSER, valor: '60', updated_at: '2026-12-16T09:00:00Z' },
      { chave: CHAVE_POR_EXECUCAO, valor: '120' },
    ]);
    expect(tetos[0]).toMatchObject({ valor: 60, updatedAt: '2026-12-16T09:00:00Z' });
    expect(tetos[1]).toMatchObject({ valor: 120, updatedAt: null });
  });
});

describe('tetos do rodízio — gravação', () => {
  it('valida a faixa', () => {
    expect(tetoValido(TETO_MIN)).toBe(true);
    expect(tetoValido(TETO_MAX)).toBe(true);
    for (const v of [null, 0, -1, TETO_MAX + 1, 1.5]) expect(tetoValido(v as number | null)).toBe(false);
  });

  it('interpreta sucesso com valor anterior', () => {
    expect(interpretarRespostaTeto({ status: 'success', chave: CHAVE_POR_CLOSER, valor: 80, valor_anterior: '100' }))
      .toEqual({ chave: CHAVE_POR_CLOSER, valor: 80, valorAnterior: 100 });
  });

  it('traduz os erros de regra do banco', () => {
    expect(() => interpretarRespostaTeto({ status: 'error', code: 'SEM_PERMISSAO' })).toThrow('coordenador comercial');
    expect(() => interpretarRespostaTeto({ status: 'error', code: 'VALOR_INVALIDO' })).toThrow('inteiro');
    expect(() => interpretarRespostaTeto({ status: 'error', code: 'CHAVE_AUSENTE' })).toThrow('desconhecido');
    expect(() => interpretarRespostaTeto({ status: 'error', message: 'falhou X' })).toThrow('falhou X');
    expect(() => interpretarRespostaTeto(null)).toThrow('inesperada');
    expect(() => interpretarRespostaTeto({ status: 'success' })).toThrow();
  });

  it('confirmação mostra de quanto para quanto', () => {
    expect(textoConfirmacaoTeto('Teto por closer', 100, 80)).toContain('de 100 para 80');
    expect(textoConfirmacaoTeto('Teto por closer', null, 80)).toContain('sem valor registrado');
  });
});