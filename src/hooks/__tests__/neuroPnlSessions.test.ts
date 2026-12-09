import { describe, expect, it } from 'vitest';
import { PNL_TECHNIQUES, anchorsOf, validatePnlSession } from '../useNeuroPnlSessions';
import type { NeuroPnlSession, PnlSessionInput } from '../useNeuroPnlSessions';

const base: PnlSessionInput = {
  technique_used: 'Ancoragem', results_summary: '', emotional_state_before: '', emotional_state_after: '', next_steps: '', anchors: [],
};

describe('sessões de PNL', () => {
  it('técnica obrigatória', () => {
    expect(validatePnlSession({ ...base, technique_used: ' ' })).toMatch(/técnica/);
    expect(validatePnlSession(base)).toBeNull();
  });
  it('estado emocional antes e depois são informados juntos', () => {
    expect(validatePnlSession({ ...base, emotional_state_before: 'ansioso' })).toMatch(/antes e depois/);
    expect(validatePnlSession({ ...base, emotional_state_after: 'tranquilo' })).toMatch(/antes e depois/);
    expect(validatePnlSession({ ...base, emotional_state_before: 'ansioso', emotional_state_after: 'tranquilo' })).toBeNull();
  });
  it('técnicas catalogadas', () => {
    expect(PNL_TECHNIQUES).toContain('Rapport (espelhamento)');
    expect(PNL_TECHNIQUES.length).toBe(6);
  });
  it('anchorsOf filtra apenas texto', () => {
    expect(anchorsOf({ anchors_installed: ['x', 2, 'y'] } as unknown as NeuroPnlSession)).toEqual(['x', 'y']);
    expect(anchorsOf({ anchors_installed: null } as unknown as NeuroPnlSession)).toEqual([]);
  });
});
