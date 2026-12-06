import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { renderHook } from '@testing-library/react';

const registrar = vi.fn((_sinal: string, _dados: Record<string, unknown>) => Promise.resolve());

vi.mock('@/lib/uxSignals', () => ({
  registrarSinalUx: (sinal: string, dados: Record<string, unknown>) => registrar(sinal, dados),
  seletorEstavel: (el: Element | null) => (el ? `[data-testid="${el.getAttribute('data-testid') ?? 'alvo'}"]` : null),
}));
vi.mock('@/lib/logger', () => ({ logger: { warn: vi.fn(), info: vi.fn(), error: vi.fn() } }));

import { useRageClickDetector, JANELA_CONCLUSAO_MS } from '@/hooks/useRageClickDetector';

function clicar(el: Element, x = 100, y = 100) {
  el.dispatchEvent(new MouseEvent('click', { bubbles: true, clientX: x, clientY: y }));
}

describe('useRageClickDetector', () => {
  beforeEach(() => {
    vi.useFakeTimers();
    registrar.mockClear();
  });
  afterEach(() => {
    vi.useRealTimers();
    document.body.innerHTML = '';
  });

  it('registra rage click e marca conclusao quando o usuario para de clicar', () => {
    const alvo = document.createElement('button');
    alvo.setAttribute('data-testid', 'salvar');
    document.body.appendChild(alvo);
    renderHook(() => useRageClickDetector());

    for (let i = 0; i < 5; i += 1) clicar(alvo);
    expect(registrar).not.toHaveBeenCalled();

    vi.advanceTimersByTime(JANELA_CONCLUSAO_MS);
    expect(registrar).toHaveBeenCalledTimes(1);
    expect(registrar).toHaveBeenCalledWith('rage_click', expect.objectContaining({
      seletor: '[data-testid="salvar"]',
      concluiu: true,
      cliques: 1,
    }));
  });

  it('marca frustracao nao resolvida quando o usuario insiste em outro ponto', () => {
    const alvo = document.createElement('button');
    document.body.appendChild(alvo);
    renderHook(() => useRageClickDetector());

    for (let i = 0; i < 5; i += 1) clicar(alvo, 10, 10);
    clicar(alvo, 300, 300);

    expect(registrar).toHaveBeenCalledWith('rage_click', expect.objectContaining({ concluiu: false }));
  });

  it('nao dispara abaixo do limiar', () => {
    const alvo = document.createElement('button');
    document.body.appendChild(alvo);
    renderHook(() => useRageClickDetector());
    for (let i = 0; i < 4; i += 1) clicar(alvo);
    vi.advanceTimersByTime(JANELA_CONCLUSAO_MS);
    expect(registrar).not.toHaveBeenCalled();
  });
});
