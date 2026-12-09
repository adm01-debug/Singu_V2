import { useMutation, useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { montarArgs, type Relatorio } from '@/domain/relatoriosCatalogo';
import { toRows } from '@/hooks/useRpcCatalog';

type RpcRunner = (fn: string, args?: Record<string, unknown>) => Promise<{ data: unknown; error: { message: string } | null }>;

/** Os nomes das RPCs são dinâmicos (catálogo curado), então não passam pelo tipo gerado. */
const rpc: RpcRunner = (fn, args) => (supabase as unknown as { rpc: RpcRunner }).rpc(fn, args);

export interface ResultadoRelatorio {
  rows: Array<Record<string, unknown>>;
  bruto: unknown;
  ms: number;
}

export function useRodarRelatorio() {
  return useMutation({
    mutationFn: async ({ relatorio, valores }: { relatorio: Relatorio; valores: Record<string, string> }): Promise<ResultadoRelatorio> => {
      const args = montarArgs(relatorio.params, valores);
      const inicio = performance.now();
      const { data, error } = await rpc(relatorio.rpc, Object.keys(args).length ? args : undefined);
      if (error) throw new Error(error.message);
      return { rows: toRows(data), bruto: data, ms: Math.round(performance.now() - inicio) };
    },
  });
}

export interface Vendedor { id: number; nome: string }

export function useVendedores() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['relatorios-vendedores'],
    enabled: !!user,
    staleTime: 10 * 60_000,
    queryFn: async (): Promise<Vendedor[]> => {
      const { data, error } = await rpc('list_salespeople_with_metrics');
      if (error) throw new Error(error.message);
      return (Array.isArray(data) ? data : [])
        .map((v: { id: number; nome: string }) => ({ id: v.id, nome: v.nome }))
        .sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR'));
    },
  });
}

export interface Opcao { id: string; rotulo: string }

/** Busca empresas ou contatos por nome (mín. 2 letras), para os filtros de relatório. */
export function useBuscaEntidade(tipo: 'empresa' | 'contato', termo: string) {
  const { user } = useAuth();
  const q = termo.trim();
  return useQuery({
    queryKey: ['relatorios-busca', tipo, q],
    enabled: !!user && q.length >= 2,
    staleTime: 60_000,
    queryFn: async (): Promise<Opcao[]> => {
      if (tipo === 'empresa') {
        const { data, error } = await supabase.from('companies').select('id, nome_crm').is('deleted_at', null).ilike('nome_crm', `%${q}%`).limit(10);
        if (error) throw error;
        return (data ?? []).map((c) => ({ id: c.id, rotulo: c.nome_crm }));
      }
      // vírgula e parênteses quebram a sintaxe do filtro .or() do PostgREST; cada palavra precisa aparecer no nome ou sobrenome
      const palavras = q.replace(/[(),%*\\]/g, ' ').split(/\s+/).filter(Boolean).slice(0, 4);
      if (palavras.length === 0) return [];
      let consulta = supabase.from('contacts').select('id, first_name, last_name');
      for (const w of palavras) consulta = consulta.or(`first_name.ilike.%${w}%,last_name.ilike.%${w}%`);
      const { data, error } = await consulta.limit(10);
      if (error) throw error;
      return (data ?? []).map((c) => ({ id: c.id, rotulo: `${c.first_name ?? ''} ${c.last_name ?? ''}`.trim() }));
    },
  });
}
