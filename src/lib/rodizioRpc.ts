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
import { z } from 'zod';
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

/**
 * Assinaturas reais das RPCs do rodízio (conferidas em produção em 21/12/2026 com
 * `pg_get_function_identity_arguments`). Até a regeneração de tipos, esta é a única barreira
 * contra um argumento errado chegar ao banco e falhar só em uso.
 */
const ARGUMENTOS: Record<RodizioRpc | CarteiraRpc, z.ZodType<Record<string, unknown>>> = {
  rodizio_sugerir_distribuicao: z.object({
    p_onda: z.number().int().min(0),
    p_filtros: z.record(z.string(), z.unknown()).optional(),
    p_criado_por_id: z.number().int().nullable().optional(),
  }),
  rodizio_aplicar_onda: z.object({
    p_onda: z.number().int().min(0),
    p_modo: z.enum(['DRY_RUN', 'REAL']),
    p_executado_por_id: z.number().int().nullable().optional(),
  }),
  rodizio_reverter_execucao: z.object({
    p_execucao_id: z.string().uuid(),
    p_revertido_por_id: z.number().int().nullable().optional(),
  }),
  rodizio_closer_executar: z.object({
    p_modo: z.enum(['DRY_RUN', 'REAL']),
    p_limit: z.number().int().positive().optional(),
    p_executado_por_id: z.number().int().nullable().optional(),
  }),
  rodizio_sdr_executar: z.object({
    p_modo: z.enum(['DRY_RUN', 'REAL']),
    p_limit: z.number().int().positive().optional(),
    p_executado_por_id: z.number().int().nullable().optional(),
  }),
  rodizio_bloquear_cliente: z.object({
    p_customer_id: z.string().uuid(),
    p_dias: z.number().int().positive(),
    p_motivo: z.string().min(1),
    p_solicitado_por_id: z.number().int(),
  }),
  rodizio_aprovar_bloqueio: z.object({
    p_customer_id: z.string().uuid(),
    p_aprovado_por_id: z.number().int().nullable().optional(),
  }),
  // A4-002 (20261221130000): mesma forma da sugerir_distribuicao, com teto por chamada em p_limit.
  rodizio_sugerir_distribuicao_sem_dono: z.object({
    p_onda: z.number().int().min(0),
    p_limit: z.number().int().positive().optional(),
    p_criado_por_id: z.number().int().nullable().optional(),
  }),
  // A4-002 (20261221140000): nao recebe parametro nenhum; objeto vazio estrito recusa args inuteis.
  carteira_sem_dono_resumo: z.strictObject({}),
};

/** `supabase.rpc(...)` para as RPCs do rodízio ainda fora dos tipos gerados. */
export async function callRodizioRpc<T = unknown>(
  fn: RodizioRpc | CarteiraRpc,
  args?: Record<string, unknown>,
): Promise<T> {
  const validado = ARGUMENTOS[fn].safeParse(args ?? {});
  if (!validado.success) {
    const detalhe = validado.error.issues
      .map((i) => `${i.path.join('.') || '(raiz)'}: ${i.message}`)
      .join('; ');
    throw new Error(`Argumentos inválidos para ${fn} — ${detalhe}`);
  }
  const { data, error } = await (
    supabase.rpc as unknown as (
      fn: string,
      args?: Record<string, unknown>,
    ) => Promise<{ data: T; error: { message: string } | null }>
  )(fn, validado.data);
  if (error) throw new Error(error.message);
  return data;
}
