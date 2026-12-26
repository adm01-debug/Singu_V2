/** O PostgREST devolve no máximo 1000 linhas por chamada: lê até a página vir incompleta. */
export const TAMANHO_DA_PAGINA = 1000;

export async function lerTodasAsPaginas<T>(
  buscar: (de: number, ate: number) => PromiseLike<{ data: T[] | null; error: unknown }>,
): Promise<T[]> {
  const linhas: T[] = [];
  for (let de = 0; ; de += TAMANHO_DA_PAGINA) {
    const { data, error } = await buscar(de, de + TAMANHO_DA_PAGINA - 1);
    if (error) throw error;
    linhas.push(...(data ?? []));
    if ((data?.length ?? 0) < TAMANHO_DA_PAGINA) return linhas;
  }
}
