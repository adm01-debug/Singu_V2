import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import DealRooms from '../DealRooms';

const mocks = vi.hoisted(() => ({ flag: vi.fn() }));
vi.mock('@/hooks/useFeatureFlag', () => ({ useFeatureFlag: mocks.flag }));
vi.mock('@/hooks/useDealRooms', () => ({
  useDealRooms: () => ({ data: [], isLoading: false }),
  useCreateDealRoom: () => ({ mutateAsync: vi.fn(), isPending: false }),
}));

const AVISO = /desativado pelo administrador/i;
const tela = () => render(<MemoryRouter><DealRooms /></MemoryRouter>);

describe('Deal Rooms e a feature flag', () => {
  beforeEach(() => mocks.flag.mockReset());

  it('sem a flag cadastrada a área continua visível', () => {
    mocks.flag.mockReturnValue({ enabled: false, flag: null, isLoading: false });
    tela();
    expect(screen.queryByText(AVISO)).not.toBeInTheDocument();
    expect(screen.getByRole('tab', { name: 'Todos' })).toBeInTheDocument();
  });

  it('flag cadastrada e desligada esconde a área', () => {
    mocks.flag.mockReturnValue({ enabled: false, flag: { name: 'deal_rooms' }, isLoading: false });
    tela();
    expect(screen.getByText(AVISO)).toBeInTheDocument();
  });

  it('flag ligada mostra a área', () => {
    mocks.flag.mockReturnValue({ enabled: true, flag: { name: 'deal_rooms' }, isLoading: false });
    tela();
    expect(screen.queryByText(AVISO)).not.toBeInTheDocument();
  });

  it('enquanto confere o papel não afirma que está desativado', () => {
    mocks.flag.mockReturnValue({ enabled: false, flag: { name: 'deal_rooms' }, isLoading: true });
    tela();
    expect(screen.queryByText(AVISO)).not.toBeInTheDocument();
  });
});
