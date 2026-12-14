import { fireEvent, render, screen } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { ScoreProntidaoCard } from '../ScoreProntidaoCard';
import { computeProntidaoScore } from '@/domain/leadScoring';

vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'user-1' } }),
}));

const CHAVE = 'singu-whyscore-open-v1';
const data = computeProntidaoScore({ profile: {}, intelligence: {} });

describe('ScoreProntidaoCard — preferência do WhyScoreDrawer', () => {
  beforeEach(() => { window.sessionStorage.clear(); });
  afterEach(() => { vi.clearAllMocks(); window.sessionStorage.clear(); });

  it('reabre o drawer automaticamente quando a preferência está gravada', () => {
    window.sessionStorage.setItem(CHAVE, '1');
    render(<ScoreProntidaoCard data={data} contactId="c-1" />);
    expect(screen.getByRole('dialog')).toBeInTheDocument();
  });

  it('não abre o drawer quando não há preferência gravada', () => {
    render(<ScoreProntidaoCard data={data} contactId="c-1" />);
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  it('grava a preferência ao abrir e apaga ao fechar', () => {
    render(<ScoreProntidaoCard data={data} contactId="c-1" />);
    fireEvent.click(screen.getByRole('button', { name: /por que esse score/i }));
    expect(window.sessionStorage.getItem(CHAVE)).toBe('1');
    fireEvent.click(screen.getByRole('button', { name: 'Close' }));
    expect(window.sessionStorage.getItem(CHAVE)).toBeNull();
  });
});
