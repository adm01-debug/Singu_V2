import { describe, expect, it } from 'vitest';
import { validateNoteContent, sortNotes, type ContactNote } from '../useContactNotes';
import { validateSummary } from '../useInteractionSummaries';
import { validatePnlSession } from '../useNeuroPnlSessions';
import { computeRoiMetrics, validateRoi } from '../useMarketingRoi';
import { accuracyRate, validateNlpFeedback } from '../useNlpFeedback';
import { alreadyAssigned } from '../useTerritoryAssignments';
import { normalizeCity, validateCity } from '../useCityWhitelist';
import { daysLeft, isNoveltyLive, sortNovelties } from '../useProductNovelties';
import { canTransition } from '../useNurturingEnrollments';

describe('contact_notes', () => {
  it('valida tamanho', () => {
    expect(validateNoteContent(' a ')).not.toBeNull();
    expect(validateNoteContent('ok')).toBeNull();
    expect(validateNoteContent('x'.repeat(5001))).not.toBeNull();
  });
  it('fixadas primeiro, depois mais recentes', () => {
    const n = (id: string, p: boolean, d: string) => ({ id, is_pinned: p, created_at: d }) as ContactNote;
    expect(sortNotes([n('a', false, '2026-01-02'), n('b', true, '2026-01-01'), n('c', false, '2026-01-03')]).map((x) => x.id)).toEqual(['b', 'c', 'a']);
  });
});

describe('interaction_summaries / neuro_pnl', () => {
  it('resumo exige 10+ caracteres e até 10 aprendizados', () => {
    const base = { summary: 'curto', takeaways: [], next_steps: '', negotiation_stage_summary: '' };
    expect(validateSummary(base)).not.toBeNull();
    expect(validateSummary({ ...base, summary: 'resumo suficientemente longo' })).toBeNull();
    expect(validateSummary({ ...base, summary: 'resumo suficientemente longo', takeaways: Array(11).fill('x') })).not.toBeNull();
  });
  it('PNL exige técnica e estados emocionais em par', () => {
    const base = { technique_used: 'Ancoragem', results_summary: '', emotional_state_before: '', emotional_state_after: '', next_steps: '', anchors: [] };
    expect(validatePnlSession(base)).toBeNull();
    expect(validatePnlSession({ ...base, technique_used: '' })).not.toBeNull();
    expect(validatePnlSession({ ...base, emotional_state_before: 'Ansiedade' })).not.toBeNull();
  });
});

describe('marketing_roi_data', () => {
  const ok = { channel: 'Meta Ads', investment: 1000, period_start: '2026-01-01', period_end: '2026-01-31', leads_generated: 50, customers_acquired: 5, revenue_generated: 3000 };
  it('calcula ROI, CAC, CPL e conversão', () => {
    expect(computeRoiMetrics(ok as never)).toEqual({ roi: 200, cac: 200, cpl: 20, conversion: 10 });
  });
  it('sem investimento/clientes devolve null em vez de dividir por zero', () => {
    const m = computeRoiMetrics({ investment: 0, leads_generated: 0, customers_acquired: 0, revenue_generated: 10 } as never);
    expect(m).toEqual({ roi: null, cac: null, cpl: null, conversion: null });
  });
  it('valida período, negativos e clientes > leads', () => {
    expect(validateRoi(ok)).toBeNull();
    expect(validateRoi({ ...ok, period_end: '2025-12-31' })).not.toBeNull();
    expect(validateRoi({ ...ok, investment: -1 })).not.toBeNull();
    expect(validateRoi({ ...ok, customers_acquired: 51 })).not.toBeNull();
  });
});

describe('nlp_feedback', () => {
  it('detecção errada exige valor correto', () => {
    const base = { analysis_type: 'vak', is_correct: false, adjusted_value: '', feedback_notes: '', original_detection: {} };
    expect(validateNlpFeedback(base)).not.toBeNull();
    expect(validateNlpFeedback({ ...base, adjusted_value: 'Auditivo' })).toBeNull();
    expect(validateNlpFeedback({ ...base, is_correct: true })).toBeNull();
  });
  it('taxa de acerto ignora não avaliadas', () => {
    expect(accuracyRate([])).toBeNull();
    expect(accuracyRate([{ is_correct: true }, { is_correct: false }, { is_correct: null }, { is_correct: true }])).toBeCloseTo(66.67, 1);
  });
});

describe('territory_assignments / city_whitelist', () => {
  it('impede responsável duplicado', () => {
    expect(alreadyAssigned([{ user_id: 'u1' }], 'u1')).toBe(true);
    expect(alreadyAssigned([{ user_id: 'u1' }], 'u2')).toBe(false);
  });
  it('cidade ignora acento e caixa na duplicidade', () => {
    expect(normalizeCity(' São Paulo ')).toBe('sao paulo');
    const existing = [{ country_code: 'BR', city_name: 'São Paulo' }];
    expect(validateCity({ country_code: 'br', city_name: 'sao paulo', region: '' }, existing)).not.toBeNull();
    expect(validateCity({ country_code: 'BR', city_name: 'Campinas', region: '' }, existing)).toBeNull();
    expect(validateCity({ country_code: 'BRA', city_name: 'Campinas', region: '' }, existing)).not.toBeNull();
  });
});

describe('product_novelties', () => {
  const now = new Date('2026-12-09T12:00:00Z').getTime();
  it('vigência depende de ativa e não expirada', () => {
    expect(isNoveltyLive({ is_active: true, expires_at: null }, now)).toBe(true);
    expect(isNoveltyLive({ is_active: false, expires_at: null }, now)).toBe(false);
    expect(isNoveltyLive({ is_active: true, expires_at: '2026-12-01T00:00:00Z' }, now)).toBe(false);
    expect(daysLeft({ expires_at: '2026-12-12T12:00:00Z' }, now)).toBe(3);
    expect(daysLeft({ expires_at: null }, now)).toBeNull();
  });
  it('destaques primeiro', () => {
    const r = sortNovelties([{ is_highlighted: false, detected_at: '2026-12-02' }, { is_highlighted: true, detected_at: '2026-12-01' }]);
    expect(r[0].is_highlighted).toBe(true);
  });
});

describe('nurturing_enrollments', () => {
  it('estados finais não voltam; pausada pode retomar', () => {
    expect(canTransition('active', 'paused')).toBe(true);
    expect(canTransition('paused', 'active')).toBe(true);
    expect(canTransition('completed', 'active')).toBe(false);
    expect(canTransition('cancelled', 'active')).toBe(false);
  });
});
