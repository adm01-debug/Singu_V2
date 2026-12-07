import { describe, it, expect } from 'vitest';
import { ehErroDeChunk } from './chunkLoadError';

describe('ehErroDeChunk', () => {
  it('reconhece as mensagens de chunk antigo', () => {
    expect(ehErroDeChunk(new Error('Failed to fetch dynamically imported module: /a.js'))).toBe(true);
    expect(ehErroDeChunk(new Error('error loading dynamically imported module: /b.js'))).toBe(true);
    expect(ehErroDeChunk(new Error('Loading chunk 42 failed.'))).toBe(true);
  });

  it('nao confunde erro comum com chunk antigo', () => {
    expect(ehErroDeChunk(new Error('qualquer outro erro'))).toBe(false);
    expect(ehErroDeChunk(null)).toBe(false);
  });
});
