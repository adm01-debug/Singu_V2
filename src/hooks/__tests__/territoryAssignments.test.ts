import { describe, expect, it } from 'vitest';
import { alreadyAssigned } from '../useTerritoryAssignments';

describe('atribuições de território', () => {
  it('detecta vendedor já atribuído', () => {
    expect(alreadyAssigned([{ user_id: 'u1' }, { user_id: 'u2' }], 'u2')).toBe(true);
    expect(alreadyAssigned([{ user_id: 'u1' }], 'u3')).toBe(false);
    expect(alreadyAssigned([], 'u1')).toBe(false);
  });
});
