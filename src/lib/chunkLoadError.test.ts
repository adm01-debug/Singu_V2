import { describe, it, expect, vi, afterEach } from 'vitest';
import { ehErroDeChunk, recarregarUmaVezPorChunk } from './chunkLoadError';

function comReadyState(valor: DocumentReadyState, corpo: () => void) {
  const original = Object.getOwnPropertyDescriptor(Document.prototype, 'readyState');
  Object.defineProperty(document, 'readyState', { configurable: true, get: () => valor });
  try {
    corpo();
  } finally {
    Object.defineProperty(document, 'readyState', original ?? { configurable: true, get: () => 'complete' });
  }
}

describe('recarregarUmaVezPorChunk', () => {
  afterEach(() => {
    window.sessionStorage.clear();
    vi.restoreAllMocks();
  });

  it('nao recarrega enquanto a navegacao nao terminou', () => {
    const reload = vi.fn();
    vi.spyOn(window, 'location', 'get').mockReturnValue({
      ...window.location,
      pathname: '/contatos',
      reload,
    } as unknown as Location);
    comReadyState('loading', () => {
      expect(recarregarUmaVezPorChunk('/contatos')).toBe(false);
    });
    expect(reload).not.toHaveBeenCalled();
    expect(window.sessionStorage.getItem('singu:recarga-chunk:/contatos')).toBeNull();
  });

  it('reconhece as mensagens de chunk antigo', () => {
    expect(ehErroDeChunk(new Error('Failed to fetch dynamically imported module: /a.js'))).toBe(true);
    expect(ehErroDeChunk(new Error('qualquer outro erro'))).toBe(false);
  });
});
