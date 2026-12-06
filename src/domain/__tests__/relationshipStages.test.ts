import { describe, it, expect } from 'vitest';
import {
  CLOSING_STAGE_WEIGHTS,
  closingScoreWeight,
  isConvertedStage,
  isOpportunityStage,
} from '../relationshipStages';

// Espelha o CHECK contacts_relationship_stage_check em producao.
const ESTAGIOS_DO_BANCO = [
  'unknown',
  'prospect',
  'qualified_lead',
  'opportunity',
  'negotiation',
  'customer',
  'loyal_customer',
  'advocate',
  'at_risk',
  'lost',
];

describe('relationshipStages', () => {
  it('tem peso para todos os estagios aceitos pelo banco e nenhum extra', () => {
    expect(Object.keys(CLOSING_STAGE_WEIGHTS).sort()).toEqual([...ESTAGIOS_DO_BANCO].sort());
  });

  it('nao atribui o mesmo peso a prospect e a cliente', () => {
    expect(closingScoreWeight('prospect')).toBeLessThan(closingScoreWeight('customer'));
  });

  it('cresce ao longo do funil', () => {
    const pesos = ['unknown', 'prospect', 'qualified_lead', 'opportunity', 'negotiation', 'customer'].map(
      closingScoreWeight,
    );
    for (let i = 1; i < pesos.length; i += 1) {
      expect(pesos[i]).toBeGreaterThan(pesos[i - 1]);
    }
  });

  it('cai no peso de unknown para estagio nulo ou desconhecido', () => {
    expect(closingScoreWeight(null)).toBe(CLOSING_STAGE_WEIGHTS.unknown);
    expect(closingScoreWeight('proposal')).toBe(CLOSING_STAGE_WEIGHTS.unknown);
  });

  it('conta como convertido apenas cliente, cliente fiel e promotor', () => {
    expect(ESTAGIOS_DO_BANCO.filter(isConvertedStage)).toEqual([
      'customer',
      'loyal_customer',
      'advocate',
    ]);
  });

  it('nao reconhece os rotulos antigos em portugues', () => {
    expect(isConvertedStage('fechado')).toBe(false);
    expect(isConvertedStage('cliente')).toBe(false);
  });
});

describe('isOpportunityStage', () => {
  it('conta oportunidade, negociacao e os convertidos', () => {
    for (const estagio of ['opportunity', 'negotiation', 'customer', 'loyal_customer', 'advocate']) {
      expect(isOpportunityStage(estagio)).toBe(true);
    }
  });

  it('nao conta topo de funil, risco nem perdido', () => {
    for (const estagio of ['unknown', 'prospect', 'qualified_lead', 'at_risk', 'lost']) {
      expect(isOpportunityStage(estagio)).toBe(false);
    }
  });

  it('nao conta os estagios inexistentes que o painel DISC usava', () => {
    // Nenhum contato em producao tem esses valores: o painel marcava
    // 0 oportunidades e 0 conversoes para todos os perfis.
    for (const estagio of ['negociando', 'proposta', 'fechado', 'cliente']) {
      expect(isOpportunityStage(estagio)).toBe(false);
      expect(isConvertedStage(estagio)).toBe(false);
    }
  });

  it('trata null e undefined como fora do funil', () => {
    expect(isOpportunityStage(null)).toBe(false);
    expect(isOpportunityStage(undefined)).toBe(false);
  });
});
