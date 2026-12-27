import React from 'react';
import { fireEvent, render, screen } from '@testing-library/react';
import { HelmetProvider } from 'react-helmet-async';
import { describe, expect, it, vi } from 'vitest';
import Deduplicacao from '../Deduplicacao';

const pairs = Array.from({ length: 250 }, (_, i) => ({
  a: { id: `a-${i}`, name: `Contato ${i}` }, b: { id: `b-${i}`, name: `Contato ${i}` }, score: 1, reasons: ['Nome similar (100%)'],
}));

vi.mock('@/hooks/useDedupEngine', () => ({
  useDedupEngine: () => ({ pairs, isLoading: false, isFetching: false, totalScanned: 500, refetch: vi.fn(), error: null }),
}));
vi.mock('@/hooks/useMergeRecords', () => ({ useMergeRecords: () => ({ mutateAsync: vi.fn(), isPending: false }) }));
// O controle deslizante mede a própria largura; o jsdom não tem ResizeObserver.
vi.stubGlobal('ResizeObserver', class { observe() {} unobserve() {} disconnect() {} });

describe('Deduplicação', () => {
  it('desenha os pares de 100 em 100 sem esconder o total', () => {
    render(<HelmetProvider><Deduplicacao /></HelmetProvider>);

    expect(screen.getByText('Pares detectados (250)')).toBeInTheDocument();
    expect(screen.getAllByRole('button', { name: 'Mesclar' })).toHaveLength(100);
    fireEvent.click(screen.getByRole('button', { name: 'Mostrar mais (100 de 250)' }));
    expect(screen.getAllByRole('button', { name: 'Mesclar' })).toHaveLength(200);
  });
});
