import { describe, expect, it } from 'vitest';
import { canonicalInterestsPatch } from '../contactCanonicalFields';

describe('canonicalInterestsPatch', () => {
  it('grava interesses só em interests_array', () => {
    expect(canonicalInterestsPatch({ hobbies: ['pesca'], interests: ['vinho'] }))
      .toEqual({ hobbies: ['pesca'], interests_array: ['vinho'] });
  });

  it('não inventa interests_array quando o campo não veio', () => {
    const semInteresses: { family_info: string; interests?: string[] } = { family_info: 'casado' };
    expect(canonicalInterestsPatch(semInteresses)).toEqual({ family_info: 'casado' });
  });
});
