import React from 'react';
import { act, renderHook } from '@testing-library/react';
import { MemoryRouter, useLocation } from 'react-router-dom';
import { describe, expect, it } from 'vitest';
import { useFicha360Filters } from '../useFicha360Filters';

function renderFiltros(rota: string) {
  const wrapper = ({ children }: { children: React.ReactNode }) => (
    <MemoryRouter initialEntries={[rota]}>{children}</MemoryRouter>
  );
  const view = renderHook(
    () => ({ filtros: useFicha360Filters(), url: useLocation().search }),
    { wrapper },
  );
  return view;
}

describe('useFicha360Filters', () => {
  it('usa o período padrão de 90 dias quando a URL não traz filtros', () => {
    const { result } = renderFiltros('/contatos/1/ficha-360');
    expect(result.current.filtros.days).toBe(90);
    expect(result.current.filtros.channels).toEqual([]);
    expect(result.current.filtros.tags).toEqual([]);
    expect(result.current.filtros.q).toBe('');
    expect(result.current.filtros.activeCount).toBe(0);
  });

  it('descarta da URL período e canais fora da whitelist', () => {
    const { result } = renderFiltros('/contatos/1/ficha-360?periodo=999&canais=whatsapp,telepatia');
    expect(result.current.filtros.days).toBe(90);
    expect(result.current.filtros.channels).toEqual(['whatsapp']);
    expect(result.current.filtros.activeCount).toBe(1);
  });

  it('lê período e canais válidos da URL', () => {
    const { result } = renderFiltros('/contatos/1/ficha-360?periodo=7&canais=email,WhatsApp');
    expect(result.current.filtros.days).toBe(7);
    expect(result.current.filtros.channels).toEqual(['email', 'whatsapp']);
    expect(result.current.filtros.activeCount).toBe(2);
  });

  it('grava os filtros na URL e remove o período quando volta ao padrão', () => {
    const { result } = renderFiltros('/contatos/1/ficha-360');

    act(() => result.current.filtros.setDays(30));
    expect(result.current.url).toContain('periodo=30');
    expect(result.current.filtros.days).toBe(30);

    act(() => result.current.filtros.setChannels(['email', 'call']));
    expect(result.current.url).toContain('canais=email%2Ccall');

    act(() => result.current.filtros.setQ('  proposta  '));
    expect(result.current.url).toContain('q=proposta');

    act(() => result.current.filtros.setDays(90));
    expect(result.current.url).not.toContain('periodo=');
    expect(result.current.filtros.activeCount).toBe(2);
  });

  it('limpa todos os filtros e preserva os demais parâmetros da URL', () => {
    const { result } = renderFiltros(
      '/contatos/1/ficha-360?periodo=7&canais=email&q=abc&tags=orcamento&tab=interacoes',
    );
    expect(result.current.filtros.activeCount).toBe(4);

    act(() => result.current.filtros.clear());

    expect(result.current.url).toBe('?tab=interacoes');
    expect(result.current.filtros.activeCount).toBe(0);
  });
});