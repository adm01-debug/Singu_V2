/**
 * Helper para chamar as RPCs e views novas do Rodízio de Carteira (Bloco 3).
 *
 * As views `vw_rodizio_*`, a tabela `rodizio_distribuicao_staging` e as RPCs
 * `rodizio_*` ainda não estão no arquivo de tipos gerado
 * (`@/integrations/supabase/types`), pois a migration que as cria (PR #50)
 * ainda não foi mergeada — embora já esteja aplicada em produção. Por isso
 * usamos casts pontuais para `any` aqui, isolados neste helper, em vez de
 * espalhar `as any` pelos hooks. Quando os tipos forem regenerados
 * (`supabase gen types`), este helper pode ser removido e as chamadas podem
 * voltar a usar `supabase.rpc(...)` / `supabase.from(...)` tipados
 * diretamente.
 */
import { supabase } from '@/integrations/supabase/client';

/** Nome das RPCs novas do rodízio ainda não presentes nos tipos gerados. */
export type RodizioRpc =
  | 'rodizio_sugerir_distribuicao'
  | 'rodizio_aplicar_onda'
  | 'rodizio_bloquear_cliente'
  | 'rodizio_aprovar_bloqueio'
  | 'rodizio_reverter_execucao'
  | 'rodizio_closer_executar'
  | 'rodizio_sdr_executar'
  | 'rodizio_sugerir_distribuicao_sem_dono';

/** RPCs de carteira (A4-002) fora dos tipos gerados; a de resumo e chamavel pelo admin no front. */
export type CarteiraRpc = 'carteira_sem_dono_resumo';

/** `supabase.rpc(...)` para as RPCs do rodízio ainda fora dos tipos gerados. */
export async function callRodizioRpc<T = unknown>(
  fn: RodizioRpc | CarteiraRpc,
  args?: Record<string, unknown>,
): Promise<T> {
  const { data, error } = await (
    supabase.rpc as unknown as (
      fn: string,
      args?: Record<string, unknown>,
    ) => Promise<{ data: T; error: { message: string } | null }>
  )(fn, args);
  if (error) throw new Error(error.message);
  return data;
}
