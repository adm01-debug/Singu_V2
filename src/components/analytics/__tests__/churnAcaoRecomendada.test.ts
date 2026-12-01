import { describe, it, expect } from 'vitest';
import { PLANO_POR_RISCO } from '../churn/planoPorRisco';

/**
 * REV-035: o botao da acao recomendada grava em public.tasks via a RPC
 * create_task. Um valor fora das CHECK constraints da tabela nao falha no
 * typecheck nem no lint — falha so em producao, na hora do clique.
 *
 * Valores lidos do banco de producao (pgxfvjmuubtbowutlide) em 01/12/2026:
 *   tasks_priority_check:  low | medium | high | urgent
 *   tasks_task_type_check: todo | call | email | meeting | follow_up | proposal | other
 */
const PRIORIDADES_ACEITAS = ['low', 'medium', 'high', 'urgent'];
const TIPOS_ACEITOS = ['todo', 'call', 'email', 'meeting', 'follow_up', 'proposal', 'other'];

describe('PLANO_POR_RISCO (REV-035)', () => {
  it('cobre os quatro niveis de risco que useChurnPrediction produz', () => {
    expect(Object.keys(PLANO_POR_RISCO).sort()).toEqual(['critical', 'high', 'low', 'medium']);
  });

  it('usa somente prioridades e tipos que as CHECK constraints de tasks aceitam', () => {
    for (const [nivel, plano] of Object.entries(PLANO_POR_RISCO)) {
      expect(PRIORIDADES_ACEITAS, `prioridade invalida em ${nivel}`).toContain(plano.priority);
      expect(TIPOS_ACEITOS, `task_type invalido em ${nivel}`).toContain(plano.task_type);
    }
  });

  it('da prazo mais curto para risco maior', () => {
    expect(PLANO_POR_RISCO.critical.dias).toBeLessThan(PLANO_POR_RISCO.high.dias);
    expect(PLANO_POR_RISCO.high.dias).toBeLessThan(PLANO_POR_RISCO.medium.dias);
    expect(PLANO_POR_RISCO.medium.dias).toBeLessThan(PLANO_POR_RISCO.low.dias);
    expect(PLANO_POR_RISCO.critical.dias).toBeGreaterThanOrEqual(0);
  });
});
