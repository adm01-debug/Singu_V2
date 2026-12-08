import { describe, it, expect } from 'vitest';
import { parseSearchQuery, suggestPrefixes, suggestTerms } from '../searchPrefixes';

describe('parseSearchQuery (PD-2.3)', () => {
  it('sem prefixo mantém escopo aberto', () => {
    expect(parseSearchQuery('acme')).toEqual({ scope: 'all', term: 'acme', rawPrefix: '' });
  });

  it('@empresa restringe a empresas e devolve o termo limpo', () => {
    const parsed = parseSearchQuery('@empresa acme ltda');
    expect(parsed.scope).toBe('companies');
    expect(parsed.term).toBe('acme ltda');
    expect(parsed.rawPrefix).toBe('@empresa');
  });

  it('aceita acento e caixa alta', () => {
    expect(parseSearchQuery('@CONTATO Silva').scope).toBe('contacts');
    expect(parseSearchQuery('@interação reunião').scope).toBe('interactions');
    expect(parseSearchQuery('@interacao reuniao').scope).toBe('interactions');
  });

  it('prefixo desconhecido vira aviso e não filtra', () => {
    const parsed = parseSearchQuery('@nada');
    expect(parsed.scope).toBe('all');
    expect(parsed.invalidPrefix).toBe('@nada');
  });

  it('@ sozinho lista as opções e não busca nada', () => {
    const parsed = parseSearchQuery('@');
    expect(parsed.scope).toBe('all');
    expect(parsed.term).toBe('');
    expect(suggestPrefixes('@').length).toBeGreaterThanOrEqual(3);
  });
});

describe('sugestões (PD-10.4)', () => {
  it('filtra prefixos enquanto digita', () => {
    expect(suggestPrefixes('@em').map(p => p.scope)).toEqual(['companies']);
    expect(suggestPrefixes('@cont').map(p => p.scope)).toEqual(['contacts']);
  });

  it('não sugere prefixo quando o texto não começa com @', () => {
    expect(suggestPrefixes('empresa')).toEqual([]);
  });

  it('sugere termos já conhecidos, sem duplicar', () => {
    const out = suggestTerms('ac', ['Acme Ltda', 'acme ltda', 'Beta', 'Acquaflex']);
    expect(out).toEqual(['Acme Ltda', 'Acquaflex']);
  });

  it('exige ao menos 2 caracteres', () => {
    expect(suggestTerms('a', ['Acme'])).toEqual([]);
  });
});