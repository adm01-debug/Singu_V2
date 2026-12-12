import { describe, it, expect } from 'vitest';
import { withSearchTerm } from './searchUrlSync';

describe('withSearchTerm', () => {
  it('grava o termo em ?q=', () => {
    expect(withSearchTerm('/contatos', 'acme')).toBe('/contatos?q=acme');
  });

  it('preserva os outros parâmetros da rota', () => {
    expect(withSearchTerm('/contatos?view=table', 'acme')).toBe('/contatos?view=table&q=acme');
  });

  it('remove o ?q= quando o termo é apagado, mantendo o resto', () => {
    expect(withSearchTerm('/contatos?view=table&q=acme', '   ')).toBe('/contatos?view=table');
    expect(withSearchTerm('/contatos?q=acme', '')).toBe('/contatos');
  });

  it('preserva o hash', () => {
    expect(withSearchTerm('/contatos?a=1#secao', 'x y')).toBe('/contatos?a=1&q=x+y#secao');
  });
});
