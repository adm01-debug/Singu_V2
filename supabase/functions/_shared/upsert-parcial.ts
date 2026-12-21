/** Linha minima aceita por um upsert parcial (so id + as colunas alteradas). */
export type LinhaParcial = { id: string } & Record<string, unknown>;

/** Remove `id` e as chaves opcionais nao definidas na linha. */
export function camposAlterados(linha: Record<string, unknown>, opcionais: readonly string[] = []): string[] {
  return Object.keys(linha).filter((k) => k !== "id" && !(opcionais.includes(k) && linha[k] === undefined));
}

export type Patch = { campos: string[]; valor: Record<string, unknown> };

/**
 * Plano de gravacao por colunas: um grupo (com os mesmos campos) por update.
 * Sem isso o `upsert(linhas, { onConflict: "id" })` vira INSERT com as colunas
 * faltando e responde 23502 nas NOT NULL sem default (EDGE-033).
 */
export function planejarPatches<T extends LinhaParcial>(
  linhas: readonly T[],
  opcionais: readonly string[] = [],
): Patch[] {
  const grupos = new Map<string, Patch>();
  for (const linha of linhas) {
    const campos = camposAlterados(linha, opcionais);
    if (campos.length === 0) continue;
    const chave = [...campos].sort().join(",");
    const grupo = grupos.get(chave) ?? { campos, valor: {} };
    for (const campo of campos) grupo.valor[campo] = linha[campo];
    grupos.set(chave, grupo);
  }
  return [...grupos.values()];
}

/** Lista de id por grupo, para o `.in("id", ids)` de cada update. */
export function idsPorGrupo<T extends LinhaParcial>(
  linhas: readonly T[],
  campos: readonly string[],
): string[] {
  return linhas.filter((l) => [...campos].sort().join(",") === [...camposAlterados(l)].sort().join(",")).map((l) => l.id);
}
