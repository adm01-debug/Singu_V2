import { describe, it, expect } from 'vitest';
import { shortestPath, pathLinkKeys } from './graphPath';

const nodes = [{ id: 'you' }, { id: 'contact-a' }, { id: 'company-1' }, { id: 'contact-b' }, { id: 'ilha' }];
const links = [
  { source: 'you', target: 'contact-a' },
  { source: 'contact-a', target: 'company-1' },
  { source: 'contact-b', target: 'company-1' },
];

describe('shortestPath', () => {
  it('encontra o caminho passando por arestas reais, nos dois sentidos', () => {
    expect(shortestPath(nodes, links, 'contact-b', 'you')).toEqual(['contact-b', 'company-1', 'contact-a', 'you']);
  });

  it('prefere o caminho mais curto', () => {
    const extra = [...links, { source: 'you', target: 'contact-b' }];
    expect(shortestPath(nodes, extra, 'you', 'contact-b')).toEqual(['you', 'contact-b']);
  });

  it('devolve null para entidade desconectada em vez de inventar ligacao', () => {
    expect(shortestPath(nodes, links, 'ilha', 'you')).toBeNull();
  });

  it('devolve null quando o id nao esta no grafo', () => {
    expect(shortestPath(nodes, links, 'fantasma', 'you')).toBeNull();
    expect(shortestPath(nodes, links, 'you', 'you')).toEqual(['you']);
  });

  it('aceita links ja resolvidos pelo force-graph (objeto no lugar do id)', () => {
    const resolvidos = [{ source: { id: 'you' }, target: { id: 'company-1' } }];
    expect(shortestPath(nodes, resolvidos, 'you', 'company-1')).toEqual(['you', 'company-1']);
  });
});

describe('pathLinkKeys', () => {
  it('gera chave ordenada por par', () => {
    expect([...pathLinkKeys(['b', 'a', 'c'])]).toEqual(['a|b', 'a|c']);
  });

  it('vazio para caminho nulo ou de um no', () => {
    expect(pathLinkKeys(null).size).toBe(0);
    expect(pathLinkKeys(['a']).size).toBe(0);
  });
});
