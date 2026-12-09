import { describe, expect, it } from 'vitest';
import { daysLeft, isNoveltyLive, sortNovelties } from '../useProductNovelties';

const AGORA = new Date('2026-12-09T12:00:00Z').getTime();
const DIA = 86_400_000;

describe('novidades de produto', () => {
  it('ativa e dentro do prazo está no ar', () => {
    expect(isNoveltyLive({ is_active: true, expires_at: null }, AGORA)).toBe(true);
    expect(isNoveltyLive({ is_active: true, expires_at: new Date(AGORA + DIA).toISOString() }, AGORA)).toBe(true);
    expect(isNoveltyLive({ is_active: true, expires_at: new Date(AGORA - DIA).toISOString() }, AGORA)).toBe(false);
    expect(isNoveltyLive({ is_active: false, expires_at: null }, AGORA)).toBe(false);
  });
  it('dias restantes com teto em zero e null sem prazo', () => {
    expect(daysLeft({ expires_at: null }, AGORA)).toBeNull();
    expect(daysLeft({ expires_at: new Date(AGORA - DIA).toISOString() }, AGORA)).toBe(0);
    expect(daysLeft({ expires_at: new Date(AGORA + DIA).toISOString() }, AGORA)).toBe(1);
    expect(daysLeft({ expires_at: new Date(AGORA + 3 * DIA).toISOString() }, AGORA)).toBe(3);
  });
  it('ordena destaques primeiro e depois as mais recentes', () => {
    const rows = [
      { id: 'velha', is_highlighted: false, detected_at: '2026-12-01T00:00:00Z' },
      { id: 'nova', is_highlighted: false, detected_at: '2026-12-08T00:00:00Z' },
      { id: 'destaque-velho', is_highlighted: true, detected_at: '2026-11-01T00:00:00Z' },
    ];
    expect(sortNovelties(rows).map((r) => r.id)).toEqual(['destaque-velho', 'nova', 'velha']);
    expect(rows[0].id).toBe('velha');
  });
});
