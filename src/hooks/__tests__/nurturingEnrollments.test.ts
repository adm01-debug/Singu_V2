import { describe, expect, it } from 'vitest';
import { ENROLLMENT_STATUS_LABEL, canTransition } from '../useNurturingEnrollments';

describe('inscrições em nutrição', () => {
  it('ativa pausa, cancela ou conclui', () => {
    expect(canTransition('active', 'paused')).toBe(true);
    expect(canTransition('active', 'cancelled')).toBe(true);
    expect(canTransition('active', 'completed')).toBe(true);
    expect(canTransition('active', 'failed')).toBe(false);
  });
  it('pausada volta a ativa ou cancela; não conclui direto', () => {
    expect(canTransition('paused', 'active')).toBe(true);
    expect(canTransition('paused', 'cancelled')).toBe(true);
    expect(canTransition('paused', 'completed')).toBe(false);
  });
  it('estados finais não voltam', () => {
    expect(canTransition('completed', 'active')).toBe(false);
    expect(canTransition('cancelled', 'active')).toBe(false);
    expect(canTransition('failed', 'active')).toBe(true);
    expect(canTransition('desconhecido', 'active')).toBe(false);
  });
  it('rótulos em português', () => {
    expect(ENROLLMENT_STATUS_LABEL.active).toBe('Ativa');
    expect(ENROLLMENT_STATUS_LABEL.failed).toBe('Com falha');
  });
});
