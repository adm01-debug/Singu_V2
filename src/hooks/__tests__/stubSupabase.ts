/** Stub de consultas do Supabase: qualquer cadeia de métodos resolve no resultado informado. */
export function cadeia(resultado: unknown) {
  const proxy: unknown = new Proxy({}, {
    get(_alvo, prop) {
      if (prop === 'then') {
        return (ok: (v: unknown) => unknown, bad?: (e: unknown) => unknown) => Promise.resolve(resultado).then(ok, bad);
      }
      if (prop === 'catch') return (bad: (e: unknown) => unknown) => Promise.resolve(resultado).catch(bad);
      if (prop === 'finally') return (f: () => void) => Promise.resolve(resultado).finally(f);
      return () => proxy;
    },
  });
  return proxy;
}

/** Resultado por tabela; tabelas não mapeadas devolvem lista vazia. */
export function roteador(mapa: Record<string, unknown>) {
  return (tabela: string) => cadeia(mapa[tabela] ?? { data: [], error: null });
}
