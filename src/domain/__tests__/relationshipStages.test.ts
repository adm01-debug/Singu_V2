import { describe, it, expect } from 'vitest';
import {
  CLOSING_STAGE_WEIGHTS,
  closingScoreWeight,
  isConvertedStage,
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
