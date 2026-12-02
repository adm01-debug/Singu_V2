import { describe, expect, it } from 'vitest';
import { colunaDeFechamento, montarPayloadDeFechamento } from './dealClosing';

const aberto = { status: 'aberto', pipeline_stage: 'negociacao' };

describe('Fechamento de negócio', () => {
  it('ganho grava status, estágio de fechamento, 100% e a data de fechamento', () => {
    const antes = Date.now();
    const payload = montarPayloadDeFechamento(aberto, 'won');
    expect(payload.status).toBe('ganho');
    expect(payload.pipeline_stage).toBe('fechamento');
    expect(payload.probabilidade).toBe(100);
    const fechadoEm = Date.parse(String(payload.closed_at));
    expect(fechadoEm).toBeGreaterThanOrEqual(antes);
    expect(fechadoEm).toBeLessThanOrEqual(Date.now());
  });

  it('perda grava 0% e preserva o estágio em que o negócio morreu', () => {
    const payload = montarPayloadDeFechamento(aberto, 'lost');
    expect(payload.status).toBe('perdido');
    expect(payload.probabilidade).toBe(0);
    expect(payload.pipeline_stage).toBe('negociacao');
  });

  it.each(['ganho', 'perdido', 'won', 'lost'])(
    'não reescreve a data de fechamento de um negócio já fechado (status %s)',
    (status) => {
      const payload = montarPayloadDeFechamento({ status, pipeline_stage: 'fechamento' }, 'won');
      expect(payload).not.toHaveProperty('closed_at');
    },
  );

  it.each([
    ['ganho', 'ganho'],
    ['won', 'ganho'],
    ['perdido', 'perdido'],
    ['lost', 'perdido'],
  ])('status %s cai na coluna %s', (status, coluna) => {
    expect(colunaDeFechamento(status)).toBe(coluna);
  });

  it.each(['aberto', 'negociando', 'proposta', 'arquivado', null, undefined])(
    'status %s não é coluna terminal',
    (status) => {
      expect(colunaDeFechamento(status)).toBeNull();
    },
  );
});
