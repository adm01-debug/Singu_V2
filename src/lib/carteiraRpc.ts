/**
 * Chamada das RPCs da carteira (PRs #557 e desta: pesquisa de existência, selos, "Minha carteira",
 * proteções, fila da Inteligência Comercial e alertas). Elas ainda não estão nos tipos gerados
 * (`@/integrations/supabase/types`), então o cast fica isolado aqui, como em `rodizioRpc.ts`;
 * cada hook valida o retorno com Zod (`@/types/carteira`).
 */
import { supabase } from '@/integrations/supabase/client';

export type CarteiraRpc =
  | 'carteira_pesquisar_existencia'
  | 'carteira_selos'
  | 'carteira_minha_listar'
  | 'carteira_minhas_vagas'
  | 'carteira_proteger'
  | 'carteira_desproteger'
  | 'carteira_protecoes_listar'
  | 'carteira_alertas_listar'
  | 'ic_fila_listar'
  | 'ic_aprovar'
  | 'ic_reprovar';

export async function callCarteiraRpc(fn: CarteiraRpc, args?: Record<string, unknown>): Promise<unknown> {
  const { data, error } = await (
    supabase.rpc as unknown as (
      fn: string,
      args?: Record<string, unknown>,
    ) => Promise<{ data: unknown; error: { message: string } | null }>
  )(fn, args);
  if (error) throw new Error(error.message);
  return data;
}
