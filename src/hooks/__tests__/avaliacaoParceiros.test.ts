import { describe, expect, it } from 'vitest';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import {
  MOTIVO_MIN_CARACTERES,
  REFERENCIA_MAX_CARACTERES,
  avaliadorPodeAvaliar,
  avaliadorPodeDecidir,
  calcularNotaGeral,
  lerRespostaRpc,
  validarAvaliacao,
  validarHomologacao,
  validarNota,
  validarSuspensao,
  type AvaliadorUsuario,
} from '@/hooks/avaliacaoParceirosRegras';

const fornecedorOk = { preco: 4, prazo: 5, qualidade: 3, entrega: 4 };
const transportadoraOk = { pontualidade: 5, conservacao: 4, preco_frete: 3, rastreamento: 2, cobertura: 1 };
const MOTIVO_OK = 'Entregas atrasadas três vezes seguidas';

const usuario = (departamento: string | null, ativo = true): AvaliadorUsuario => ({
  id: 7,
  name: 'Teste',
  departamento,
  is_active: ativo,
});

describe('validarNota', () => {
  it('aceita inteiros de 1 a 5', () => {
    for (const nota of [1, 2, 3, 4, 5]) expect(validarNota(nota, 'Preço')).toBe(nota);
  });

  it.each([0, 6, -1, 2.5, Number.NaN])('rejeita %s', (nota) => {
    expect(() => validarNota(nota, 'Preço')).toThrow(ErroDeRegra);
  });

  it('rejeita nota não preenchida', () => {
    expect(() => validarNota(null, 'Preço')).toThrow('Informe a nota de Preço.');
    expect(() => validarNota(undefined, 'Preço')).toThrow(ErroDeRegra);
  });
});

describe('calcularNotaGeral', () => {
  it('faz a média com 2 casas como a RPC', () => {
    expect(calcularNotaGeral([4, 5, 3, 4])).toBe(4);
    expect(calcularNotaGeral([5, 4, 3, 2, 1])).toBe(3);
    expect(calcularNotaGeral([5, 5, 4])).toBeCloseTo(4.67, 2);
  });

  it('devolve 0 sem notas', () => {
    expect(calcularNotaGeral([])).toBe(0);
  });
});

describe('validarAvaliacao', () => {
  it('valida fornecedor (4 critérios) e calcula a nota geral', () => {
    const r = validarAvaliacao('fornecedor', { notas: fornecedorOk, referencia: '  NF 123 ', comentario: '' });
    expect(r.notaGeral).toBe(4);
    expect(r.referencia).toBe('NF 123');
    expect(r.comentario).toBeUndefined();
  });

  it('valida transportadora (5 critérios)', () => {
    expect(validarAvaliacao('transportadora', { notas: transportadoraOk, referencia: '', comentario: 'ok' }).notaGeral).toBe(3);
  });

  it('exige todos os critérios do tipo', () => {
    const faltando = { preco: 4, prazo: 5, qualidade: 3 };
    expect(() => validarAvaliacao('fornecedor', { notas: faltando, referencia: '', comentario: '' })).toThrow('Informe a nota de Entrega.');
    expect(() => validarAvaliacao('transportadora', { notas: fornecedorOk, referencia: '', comentario: '' })).toThrow(ErroDeRegra);
  });

  it('rejeita nota fora do intervalo', () => {
    expect(() => validarAvaliacao('fornecedor', { notas: { ...fornecedorOk, preco: 6 }, referencia: '', comentario: '' })).toThrow(ErroDeRegra);
  });

  it('limita o tamanho da referência (regra que o banco não valida)', () => {
    const limite = 'a'.repeat(REFERENCIA_MAX_CARACTERES);
    expect(validarAvaliacao('fornecedor', { notas: fornecedorOk, referencia: limite, comentario: '' }).referencia).toBe(limite);
    expect(() => validarAvaliacao('fornecedor', { notas: fornecedorOk, referencia: `${limite}a`, comentario: '' })).toThrow(ErroDeRegra);
  });
});

describe('validarSuspensao', () => {
  it('exige motivo, sem aceitar só espaços', () => {
    expect(() => validarSuspensao('')).toThrow('A suspensão exige motivo.');
    expect(() => validarSuspensao('      ')).toThrow(ErroDeRegra);
  });

  it('exige tamanho mínimo e remove espaços das pontas', () => {
    expect(() => validarSuspensao('a'.repeat(MOTIVO_MIN_CARACTERES - 1))).toThrow(ErroDeRegra);
    expect(validarSuspensao(`  ${'a'.repeat(MOTIVO_MIN_CARACTERES)}  `)).toBe('a'.repeat(MOTIVO_MIN_CARACTERES));
  });

  it('rejeita motivo acima do limite', () => {
    expect(() => validarSuspensao('a'.repeat(1001))).toThrow(ErroDeRegra);
  });
});

describe('validarHomologacao', () => {
  it('rejeita status inválido, inclusive suspenso (tem fluxo próprio)', () => {
    expect(() => validarHomologacao({ status: '', observacoes: '', motivoReprovacao: '' })).toThrow(ErroDeRegra);
    expect(() => validarHomologacao({ status: 'suspenso', observacoes: MOTIVO_OK, motivoReprovacao: MOTIVO_OK })).toThrow(ErroDeRegra);
    expect(() => validarHomologacao({ status: 'vencido', observacoes: '', motivoReprovacao: '' })).toThrow(ErroDeRegra);
  });

  it('reprovação exige motivo', () => {
    expect(() => validarHomologacao({ status: 'reprovado', observacoes: MOTIVO_OK, motivoReprovacao: '   ' })).toThrow('A reprovação exige motivo.');
    expect(validarHomologacao({ status: 'reprovado', observacoes: '', motivoReprovacao: ` ${MOTIVO_OK} ` })).toEqual({
      status: 'reprovado',
      motivoReprovacao: MOTIVO_OK,
    });
  });

  it('homologação exige justificativa', () => {
    expect(() => validarHomologacao({ status: 'homologado', observacoes: '', motivoReprovacao: '' })).toThrow('A homologação exige motivo.');
    expect(validarHomologacao({ status: 'homologado', observacoes: MOTIVO_OK, motivoReprovacao: '' }).observacoes).toBe(MOTIVO_OK);
  });

  it('pendente e em análise aceitam observação vazia', () => {
    expect(validarHomologacao({ status: 'pendente', observacoes: '', motivoReprovacao: '' })).toEqual({ status: 'pendente', observacoes: undefined });
    expect(validarHomologacao({ status: 'em_analise', observacoes: ' vistoria agendada ', motivoReprovacao: '' }).observacoes).toBe('vistoria agendada');
  });
});

describe('permissões do avaliador', () => {
  it('avaliar exige usuário ativo', () => {
    expect(avaliadorPodeAvaliar(usuario('Vendas'))).toBe(true);
    expect(avaliadorPodeAvaliar(usuario('Vendas', false))).toBe(false);
    expect(avaliadorPodeAvaliar(null)).toBe(false);
  });

  it('fornecedor é decidido por Compras e transportadora por Logística', () => {
    expect(avaliadorPodeDecidir('fornecedor', usuario('Compras'))).toBe(true);
    expect(avaliadorPodeDecidir('fornecedor', usuario('Logística'))).toBe(false);
    expect(avaliadorPodeDecidir('transportadora', usuario('Logística'))).toBe(true);
    expect(avaliadorPodeDecidir('transportadora', usuario('Compras'))).toBe(false);
  });

  it('usuário inativo, sem departamento ou ausente não decide', () => {
    expect(avaliadorPodeDecidir('fornecedor', usuario('Compras', false))).toBe(false);
    expect(avaliadorPodeDecidir('fornecedor', usuario(null))).toBe(false);
    expect(avaliadorPodeDecidir('transportadora', undefined)).toBe(false);
  });
});

describe('lerRespostaRpc', () => {
  it('devolve a resposta de sucesso', () => {
    const r = lerRespostaRpc({ success: true, score_consolidado: 4.2, classificacao: 'Bom', warning: null });
    expect(r.score_consolidado).toBeCloseTo(4.2, 1);
  });

  it('converte success=false em ErroDeRegra com a mensagem do banco', () => {
    expect(() => lerRespostaRpc({ success: false, error: 'Avaliador não encontrado ou inativo' })).toThrow('Avaliador não encontrado ou inativo');
    expect(() => lerRespostaRpc({ success: false })).toThrow(ErroDeRegra);
  });

  it('rejeita resposta fora do formato', () => {
    expect(() => lerRespostaRpc(null)).toThrow(ErroDeRegra);
    expect(() => lerRespostaRpc({ ok: true })).toThrow(ErroDeRegra);
  });
});
