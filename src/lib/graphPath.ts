/**
 * Menor caminho entre duas entidades do grafo de relacionamentos (BFS nao ponderado).
 * O grafo e nao direcionado: um link "works_at" conecta contato e empresa nos dois sentidos.
 */

export interface GraphPathNode {
  id: string;
}

export interface GraphPathLink {
  source: string | GraphPathNode;
  target: string | GraphPathNode;
}

const endpoint = (value: string | GraphPathNode): string =>
  typeof value === 'string' ? value : value.id;

/** Retorna a sequencia de ids do caminho (inclusive origem e destino) ou null se desconectados. */
export function shortestPath(
  nodes: ReadonlyArray<GraphPathNode>,
  links: ReadonlyArray<GraphPathLink>,
  from: string,
  to: string,
): string[] | null {
  if (!from || !to) return null;
  const conhecidos = new Set(nodes.map((n) => n.id));
  if (!conhecidos.has(from) || !conhecidos.has(to)) return null;
  if (from === to) return [from];

  const vizinhos = new Map<string, string[]>();
  for (const link of links) {
    const a = endpoint(link.source);
    const b = endpoint(link.target);
    if (!vizinhos.has(a)) vizinhos.set(a, []);
    if (!vizinhos.has(b)) vizinhos.set(b, []);
    vizinhos.get(a)!.push(b);
    vizinhos.get(b)!.push(a);
  }

  const anterior = new Map<string, string>();
  const visitados = new Set<string>([from]);
  const fila = [from];

  while (fila.length > 0) {
    const atual = fila.shift()!;
    for (const vizinho of vizinhos.get(atual) ?? []) {
      if (visitados.has(vizinho)) continue;
      visitados.add(vizinho);
      anterior.set(vizinho, atual);
      if (vizinho === to) {
        const caminho = [to];
        let passo = atual;
        while (passo !== from) {
          caminho.unshift(passo);
          passo = anterior.get(passo)!;
        }
        caminho.unshift(from);
        return caminho;
      }
      fila.push(vizinho);
    }
  }
  return null;
}

/** Conjunto de ids de links (chave "a|b") que pertencem ao caminho. */
export function pathLinkKeys(path: readonly string[] | null): Set<string> {
  const chaves = new Set<string>();
  if (!path) return chaves;
  for (let i = 0; i < path.length - 1; i += 1) {
    const [a, b] = [path[i], path[i + 1]].sort();
    chaves.add(`${a}|${b}`);
  }
  return chaves;
}
