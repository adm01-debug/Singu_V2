import { describe, expect, it } from 'vitest';
import { takeawaysOf, validateSummary } from '../useInteractionSummaries';
import type { InteractionSummary, SummaryInput } from '../useInteractionSummaries';

const base: SummaryInput = { summary: 'Cliente pediu proposta revisada', takeaways: [], next_steps: '', negotiation_stage_summary: '' };

describe('resumos de interação', () => {
  it('resumo entre 10 e 4000 caracteres', () => {
    expect(validateSummary({ ...base, summary: ' curto ' })).toMatch(/ao menos 10/);
    expect(validateSummary({ ...base, summary: 'x'.repeat(4001) })).toMatch(/máximo 4000/);
    expect(validateSummary(base)).toBeNull();
  });
  it('no máximo 10 aprendizados preenchidos', () => {
    const onze = Array.from({ length: 11 }, (_, i) => `t${i}`);
    expect(validateSummary({ ...base, takeaways: onze })).toMatch(/no máximo 10/);
    expect(validateSummary({ ...base, takeaways: [...onze.slice(1), ' ', ''] })).toBeNull();
  });
  it('takeawaysOf ignora o que não é texto', () => {
    const row = { key_takeaways: ['a', 1, null, 'b'] } as unknown as InteractionSummary;
    expect(takeawaysOf(row)).toEqual(['a', 'b']);
    expect(takeawaysOf({ key_takeaways: null } as unknown as InteractionSummary)).toEqual([]);
  });
});
