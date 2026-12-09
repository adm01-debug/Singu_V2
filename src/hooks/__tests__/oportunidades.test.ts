import { describe, expect, it } from 'vitest';
import {
  ErroDeRegra,
  avancoLeadExigeConfirmacao,
  ehDataCivilValida,
  extrairErroDoResultado,
  hojeCivil,
  mensagemErroRpc,
  montarArgsCriarOportunidade,
  montarArgsPerdaCompetitiva,
  parseValorBR,
  proximosStatusPermitidos,
  statusExigeConfirmacao,
  transicaoPermitida,
  validarAvancoLead,
  validarCompra,
  validarMudancaStatus,
  validarNovaOportunidade,
  validarPerdaCompetitiva,
  validarReativacao,
  type EntradaNovaOportunidade,
  type EntradaPerdaCompetitiva,
} from '@/hooks/oportunidadesRegras';

const HOJE = '2026-12-09';

const baseOportunidade: EntradaNovaOportunidade = {
  companyId: 'c1',
  tipo: 'cross_sell',
  titulo: 'Kit de brindes',
  valorEstimado: 1500,
  descricao: '',
  prioridade: 'medium',
  atribuirAMim: false,
  vencimento: '',
};

const basePerda: EntradaPerdaCompetitiva = {
  dealId: 'd1',
  competitorId: '',
  competitorNome: 'Concorrente X',
  motivo: 'Preço',
  diferencaPreco: 200,
  notas: '',
};

describe('datas e valores', () => {
  it('hojeCivil usa o fuso local', () => {
    expect(hojeCivil(new Date(2026, 0, 5, 23, 59))).toBe('2026-01-05');
  });
  it('ehDataCivilValida rejeita datas inexistentes', () => {
    expect(ehDataCivilValida('2026-02-28')).toBe(true);
    expect(ehDataCivilValida('2026-02-30')).toBe(false);
    expect(ehDataCivilValida('09/12/2026')).toBe(false);
  });
  it('parseValorBR entende formatos brasileiro e simples', () => {
    expect(parseValorBR('1.500,50')).toBe(1500.5);
    expect(parseValorBR('R$ 2.000')).toBe(2000);
    expect(parseValorBR('1500.5')).toBe(1500.5);
    expect(parseValorBR('')).toBeNaN();
    expect(parseValorBR('abc')).toBeNaN();
  });
});

describe('validarNovaOportunidade', () => {
  it('aceita entrada válida', () => {
    expect(validarNovaOportunidade(baseOportunidade, HOJE)).toEqual([]);
  });
  it('aceita valor zero e prazo de hoje (limites)', () => {
    expect(validarNovaOportunidade({ ...baseOportunidade, valorEstimado: 0, vencimento: HOJE }, HOJE)).toEqual([]);
  });
  it('rejeita valor negativo, NaN e acima do limite', () => {
    expect(validarNovaOportunidade({ ...baseOportunidade, valorEstimado: -1 }, HOJE)).not.toEqual([]);
    expect(validarNovaOportunidade({ ...baseOportunidade, valorEstimado: Number.NaN }, HOJE)).not.toEqual([]);
    expect(validarNovaOportunidade({ ...baseOportunidade, valorEstimado: 1e13 }, HOJE)).not.toEqual([]);
  });
  it('rejeita título curto/longo, empresa e tipo ausentes', () => {
    expect(validarNovaOportunidade({ ...baseOportunidade, titulo: '  a ' }, HOJE)).not.toEqual([]);
    expect(validarNovaOportunidade({ ...baseOportunidade, titulo: 'x'.repeat(201) }, HOJE)).not.toEqual([]);
    expect(validarNovaOportunidade({ ...baseOportunidade, companyId: '' }, HOJE)).not.toEqual([]);
    expect(validarNovaOportunidade({ ...baseOportunidade, tipo: 'qualquer' }, HOJE)).not.toEqual([]);
  });
  it('rejeita prioridade fora do CHECK do banco', () => {
    expect(validarNovaOportunidade({ ...baseOportunidade, prioridade: 'critical' }, HOJE)).not.toEqual([]);
  });
  it('rejeita prazo no passado ou inválido', () => {
    expect(validarNovaOportunidade({ ...baseOportunidade, vencimento: '2026-12-08' }, HOJE)).not.toEqual([]);
    expect(validarNovaOportunidade({ ...baseOportunidade, vencimento: '2026-13-01' }, HOJE)).not.toEqual([]);
  });
  it('montarArgs limpa textos e só atribui com userId', () => {
    const args = montarArgsCriarOportunidade(
      { ...baseOportunidade, titulo: '  Kit  ', descricao: '  ', atribuirAMim: true, vencimento: '2026-12-20' },
      'u1',
      HOJE,
    );
    expect(args).toMatchObject({ p_title: 'Kit', p_assigned_to: 'u1', p_due_date: '2026-12-20' });
    expect(args.p_description).toBeUndefined();
    expect(() => montarArgsCriarOportunidade({ ...baseOportunidade, atribuirAMim: true }, null, HOJE)).toThrow(
      ErroDeRegra,
    );
    expect(() => montarArgsCriarOportunidade({ ...baseOportunidade, titulo: '' }, 'u1', HOJE)).toThrow(ErroDeRegra);
  });
});

describe('status da oportunidade', () => {
  it('won e lost são finais', () => {
    expect(proximosStatusPermitidos('won')).toEqual([]);
    expect(proximosStatusPermitidos('lost')).toEqual([]);
    expect(proximosStatusPermitidos(null)).toEqual([]);
    expect(proximosStatusPermitidos('invalido')).toEqual([]);
  });
  it('só ganha a partir de proposta ou negociação', () => {
    expect(transicaoPermitida('identified', 'won')).toBe(false);
    expect(transicaoPermitida('qualified', 'won')).toBe(false);
    expect(transicaoPermitida('proposal', 'won')).toBe(true);
    expect(transicaoPermitida('negotiation', 'won')).toBe(true);
  });
  it('em espera volta para etapas abertas, não para ganha', () => {
    expect(transicaoPermitida('on_hold', 'qualified')).toBe(true);
    expect(transicaoPermitida('on_hold', 'won')).toBe(false);
  });
  it('não aceita status fora do CHECK', () => {
    expect(transicaoPermitida('identified', 'closed')).toBe(false);
  });
  it('perda exige motivo e fechamento exige confirmação', () => {
    expect(validarMudancaStatus('proposal', 'lost', '')).not.toEqual([]);
    expect(validarMudancaStatus('proposal', 'lost', 'sem verba')).toEqual([]);
    expect(validarMudancaStatus('proposal', 'negotiation', '')).toEqual([]);
    expect(validarMudancaStatus('proposal', 'negotiation', 'x'.repeat(2001))).not.toEqual([]);
    expect(statusExigeConfirmacao('won')).toBe(true);
    expect(statusExigeConfirmacao('lost')).toBe(true);
    expect(statusExigeConfirmacao('on_hold')).toBe(false);
  });
});

describe('perda competitiva', () => {
  it('aceita concorrente por nome ou por cadastro', () => {
    expect(validarPerdaCompetitiva(basePerda)).toEqual([]);
    expect(validarPerdaCompetitiva({ ...basePerda, competitorNome: '', competitorId: 'k1' })).toEqual([]);
  });
  it('exige negócio, concorrente e motivo', () => {
    expect(validarPerdaCompetitiva({ ...basePerda, dealId: '' })).not.toEqual([]);
    expect(validarPerdaCompetitiva({ ...basePerda, competitorNome: ' ' })).not.toEqual([]);
    expect(validarPerdaCompetitiva({ ...basePerda, motivo: 'ab' })).not.toEqual([]);
  });
  it('aceita diferença negativa e zero, rejeita NaN e fora da faixa', () => {
    expect(validarPerdaCompetitiva({ ...basePerda, diferencaPreco: -50 })).toEqual([]);
    expect(validarPerdaCompetitiva({ ...basePerda, diferencaPreco: 0 })).toEqual([]);
    expect(validarPerdaCompetitiva({ ...basePerda, diferencaPreco: Number.NaN })).not.toEqual([]);
    expect(validarPerdaCompetitiva({ ...basePerda, diferencaPreco: 1e13 })).not.toEqual([]);
  });
  it('com concorrente cadastrado, ignora o nome digitado', () => {
    const args = montarArgsPerdaCompetitiva({ ...basePerda, competitorId: 'k1' }, 'u1');
    expect(args.p_competitor_id).toBe('k1');
    expect(args.p_competitor_name).toBeUndefined();
    expect(args.p_user_id).toBe('u1');
    expect(() => montarArgsPerdaCompetitiva(basePerda, undefined)).toThrow(ErroDeRegra);
  });
});

describe('lead, reativação e compra', () => {
  it('avanço de lead valida a lista do banco e repetição', () => {
    expect(validarAvancoLead('novo', 'contatado')).toEqual([]);
    expect(validarAvancoLead('novo', 'novo')).not.toEqual([]);
    expect(validarAvancoLead('novo', 'ganho')).not.toEqual([]);
    expect(validarAvancoLead('reativado', 'cliente')).toEqual([]);
  });
  it('cliente e perdido pedem confirmação', () => {
    expect(avancoLeadExigeConfirmacao('cliente')).toBe(true);
    expect(avancoLeadExigeConfirmacao('perdido')).toBe(true);
    expect(avancoLeadExigeConfirmacao('contatado')).toBe(false);
  });
  it('reativação exige nota e bloqueia repetição', () => {
    expect(validarReativacao('perdido', 'voltou a comprar')).toEqual([]);
    expect(validarReativacao('perdido', '   ')).not.toEqual([]);
    expect(validarReativacao('perdido', 'abcd')).not.toEqual([]);
    expect(validarReativacao('reativado', 'voltou a comprar')).not.toEqual([]);
    expect(validarReativacao('perdido', 'x'.repeat(1001))).not.toEqual([]);
  });
  it('compra exige valor positivo e ticket positivo quando informado', () => {
    expect(validarCompra({ valor: 100, ticket: null })).toEqual([]);
    expect(validarCompra({ valor: 0.01, ticket: 50 })).toEqual([]);
    expect(validarCompra({ valor: 0, ticket: null })).not.toEqual([]);
    expect(validarCompra({ valor: -5, ticket: null })).not.toEqual([]);
    expect(validarCompra({ valor: Number.NaN, ticket: null })).not.toEqual([]);
    expect(validarCompra({ valor: 100, ticket: 0 })).not.toEqual([]);
    expect(validarCompra({ valor: 100, ticket: -1 })).not.toEqual([]);
    expect(validarCompra({ valor: 1e13, ticket: null })).not.toEqual([]);
  });
});

describe('resultado e erros de RPC', () => {
  it('extrairErroDoResultado lê { success:false, error }', () => {
    expect(extrairErroDoResultado({ success: false, error: 'Deal não encontrado' })).toBe('Deal não encontrado');
    expect(extrairErroDoResultado({ success: false })).toBe('A operação foi recusada.');
    expect(extrairErroDoResultado({ success: true })).toBeNull();
    expect(extrairErroDoResultado(null)).toBeNull();
    expect(extrairErroDoResultado(true)).toBeNull();
  });
  it('mensagemErroRpc traduz permissão e preserva ErroDeRegra', () => {
    expect(mensagemErroRpc(new ErroDeRegra('Valor inválido'))).toBe('Valor inválido');
    expect(mensagemErroRpc({ message: 'Unauthorized: company x does not belong' })).toMatch(/permissão/);
    expect(mensagemErroRpc(new Error('boom'))).toMatch(/Tente novamente/);
  });
});
