import { describe, expect, it } from 'vitest';
import { resumoTaxaDeRetorno } from './relationshipKpis';

const AGORA = new Date('2026-12-11T12:00:00.000Z');

describe('resumoTaxaDeRetorno', () => {
  it('calcula a taxa sobre os contatos que já interagiram alguma vez', () => {
    const resumo = resumoTaxaDeRetorno([
      { last_interaction_at: '2026-12-10T09:00:00.000Z' },
      { last_interaction_at: '2026-11-20T09:00:00.000Z' },
      { last_interaction_at: '2026-08-01T09:00:00.000Z' },
      { last_interaction_at: null },
    ], AGORA);

    expect(resumo.comInteracao).toBe(3);
    expect(resumo.interagiram30d).toBe(2);
    expect(resumo.retornoRate).toBe(67);
  });

  it('devolve null quando nenhum contato tem interação registrada', () => {
    const resumo = resumoTaxaDeRetorno([{ last_interaction_at: null }, {}], AGORA);

    expect(resumo.comInteracao).toBe(0);
    expect(resumo.retornoRate).toBeNull();
  });

  it('ignora datas inválidas em vez de contar como retorno', () => {
    const resumo = resumoTaxaDeRetorno([
      { last_interaction_at: 'data-quebrada' },
      { last_interaction_at: '2026-12-01T09:00:00.000Z' },
    ], AGORA);

    expect(resumo.interagiram30d).toBe(1);
    expect(resumo.retornoRate).toBe(50);
  });
});
