import { useMutation, useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useIsAdmin } from '@/hooks/useIsAdmin';

export interface RpcArgumento {
  nome: string;
  tipo: string;
  tem_default: boolean;
}

export interface RpcCatalogItem {
  nome: string;
  categoria: string | null;
  argumentos: RpcArgumento[];
  assinatura: string;
  tipo_retorno: string;
  somente_leitura: boolean;
  security_definer: boolean;
  retorna_conjunto: boolean;
  comentario: string | null;
}

type RpcRunner = (
  fn: string,
  args?: Record<string, unknown>,
) => Promise<{ data: unknown; error: { message: string } | null }>;

/** `supabase.rpc` aceita só nomes presentes nos tipos gerados; aqui o nome é dinâmico. */
function rpcRunner(): RpcRunner {
  return (fn, args) => (supabase as unknown as { rpc: RpcRunner }).rpc(fn, args);
}

const NUMERICOS = ['smallint', 'integer', 'bigint', 'numeric', 'real', 'double precision'];

/**
 * Converte o que foi digitado no formulário para o tipo que a função espera.
 * Campo vazio com DEFAULT é omitido (a função usa o próprio default);
 * campo vazio sem DEFAULT vira null.
 */
export function coerceArgs(
  argumentos: RpcArgumento[],
  valores: Record<string, string>,
): Record<string, unknown> {
  const saida: Record<string, unknown> = {};

  for (const arg of argumentos) {
    const bruto = (valores[arg.nome] ?? '').trim();

    if (bruto === '') {
      if (!arg.tem_default) saida[arg.nome] = null;
      continue;
    }

    const tipo = arg.tipo.toLowerCase();

    if (tipo === 'boolean') {
      saida[arg.nome] = bruto === 'true';
    } else if (NUMERICOS.includes(tipo)) {
      const n = Number(bruto);
      if (Number.isNaN(n)) throw new Error(`"${arg.nome}" espera um número`);
      saida[arg.nome] = n;
    } else if (tipo === 'json' || tipo === 'jsonb' || tipo.endsWith('[]')) {
      try {
        saida[arg.nome] = JSON.parse(bruto);
      } catch {
        throw new Error(`"${arg.nome}" espera JSON válido`);
      }
    } else {
      saida[arg.nome] = bruto;
    }
  }

  return saida;
}

/** Normaliza o retorno da função em linhas para a tabela de resultado. */
export function toRows(data: unknown): Array<Record<string, unknown>> {
  if (data === null || data === undefined) return [];
  if (Array.isArray(data)) {
    return data.map((item) =>
      item !== null && typeof item === 'object' && !Array.isArray(item)
        ? (item as Record<string, unknown>)
        : { valor: item },
    );
  }
  if (typeof data === 'object') return [data as Record<string, unknown>];
  return [{ valor: data }];
}

export function useRpcCatalog() {
  const { user } = useAuth();
  const { isAdmin } = useIsAdmin();

  return useQuery({
    queryKey: ['rpc-catalog', user?.id],
    queryFn: async () => {
      const { data, error } = await rpcRunner()('get_rpc_catalog');
      if (error) throw new Error(error.message);
      return (Array.isArray(data) ? data : []) as RpcCatalogItem[];
    },
    enabled: !!user && isAdmin,
    staleTime: 10 * 60_000,
    refetchOnWindowFocus: false,
  });
}

export interface RpcRunInput {
  nome: string;
  argumentos: RpcArgumento[];
  valores: Record<string, string>;
}

export function useRunRpc() {
  return useMutation({
    mutationFn: async ({ nome, argumentos, valores }: RpcRunInput) => {
      const args = coerceArgs(argumentos, valores);
      const inicio = performance.now();
      const { data, error } = await rpcRunner()(
        nome,
        Object.keys(args).length > 0 ? args : undefined,
      );
      if (error) throw new Error(error.message);
      return { rows: toRows(data), bruto: data, ms: Math.round(performance.now() - inicio) };
    },
  });
}
