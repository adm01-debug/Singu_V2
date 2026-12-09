import { describe, expect, it } from 'vitest';
import { NLP_ANALYSIS_TYPES, accuracyRate, validateNlpFeedback } from '../useNlpFeedback';
import type { NlpFeedback, NlpFeedbackInput } from '../useNlpFeedback';

const base: NlpFeedbackInput = {
  analysis_type: 'vak', is_correct: true, adjusted_value: '', feedback_notes: '', original_detection: {} as never,
};

describe('feedback da IA (NLP)', () => {
  it('tipo de análise obrigatório', () => {
    expect(validateNlpFeedback({ ...base, analysis_type: '' })).toMatch(/tipo de análise/);
    expect(validateNlpFeedback(base)).toBeNull();
  });
  it('detecção errada exige o valor correto', () => {
    expect(validateNlpFeedback({ ...base, is_correct: false })).toMatch(/valor correto/);
    expect(validateNlpFeedback({ ...base, is_correct: false, adjusted_value: 'visual' })).toBeNull();
  });
  it('tipos de análise catalogados', () => {
    expect(NLP_ANALYSIS_TYPES.map((t) => t.value)).toEqual(['vak', 'metaprograms', 'disc', 'sentiment', 'rapport']);
  });
  it('accuracyRate considera só avaliações preenchidas', () => {
    expect(accuracyRate([])).toBeNull();
    expect(accuracyRate([{ is_correct: null }, { is_correct: null }])).toBeNull();
    expect(accuracyRate([{ is_correct: true }, { is_correct: true }, { is_correct: false }, { is_correct: null }])).toBeCloseTo(66.66, 1);
    expect(accuracyRate([{ is_correct: true }, { is_correct: false }] as Pick<NlpFeedback, 'is_correct'>[])).toBe(50);
  });
});
