/**
 * Acesso às tabelas e funções do motor de relacionamento do contato (DISC, estilo de
 * comunicação, interesses em comum, satisfação, valores, gatilhos, lembretes e briefing).
 *
 * A maioria existe em produção e ainda não entrou em `@/integrations/supabase/types`
 * (o gerador está 39 tabelas atrás; a PR #603 recupera os objetos para o repositório).
 * Como em `carteiraRpc.ts` e `rodizioRpc.ts`, o cast fica isolado aqui e cada chamador
 * valida o retorno com Zod — nada de `any` escapando para os hooks.
 *
 * Duas exceções, ditas aqui para ninguém se enganar: `trigger_types` e `audit_log` JÁ estão
 * nos tipos gerados. Elas entram nesta lista só para esta fatia ter um caminho de acesso,
 * com a validação Zod de sempre; quando os tipos forem regerados, a leitura delas pode voltar
 * ao cliente tipado sem mudar nenhum hook.
 *
 * Usa o cliente com o JWT do usuário de propósito: o RLS dessas tabelas é dona-escopado
 * (`contacts.user_id = auth.uid()`), então é o banco que decide o que cada um vê e grava.
 * Não passa pelo gateway `external-data`, que escreveria com service_role.
 */
import { supabase } from '@/integrations/supabase/client';

export type TabelaRelacionamento =
  | 'disc_assessments'
  | 'contact_communication_style'
  | 'shared_interests'
  | 'satisfaction_scores'
  | 'contact_values'
  | 'contact_trigger_preferences'
  | 'trigger_usage_log'
  | 'notification_settings'
  | 'user_disc_profile'
  | 'smart_reminders'
  | 'custom_reports'
  | 'trigger_templates'
  | 'trigger_types'
  | 'digest_history'
  | 'rapport_score_history'
  | 'user_contacts_link'
  | 'audit_log';

export type RpcRelacionamento =
  | 'calculate_client_health_score'
  | 'generate_rapport_suggestions'
  | 'generate_pre_contact_briefing'
  | 'get_adapted_script'
  | 'suggest_triggers_for_contact'
  | 'create_smart_reminder'
  | 'generate_daily_digest'
  | 'get_notification_summary'
  | 'get_available_reports'
  | 'save_custom_report'
  | 'get_entity_history'
  | 'compare_entity_versions'
  | 'fn_listar_colegas';

interface ErroPostgrest {
  message: string;
  code?: string;
  details?: string | null;
}

interface RespostaLista {
  data: unknown[] | null;
  error: ErroPostgrest | null;
}

interface RespostaUnica {
  data: unknown;
  error: ErroPostgrest | null;
}

/** Construtor mínimo do postgrest-js que este módulo usa, sem os tipos gerados. */
interface ConstrutorSemTipos {
  select: (colunas: string) => ConstrutorSemTipos;
  insert: (registro: Record<string, unknown>) => ConstrutorSemTipos;
  update: (campos: Record<string, unknown>) => ConstrutorSemTipos;
  delete: () => ConstrutorSemTipos;
  eq: (coluna: string, valor: unknown) => ConstrutorSemTipos;
  is: (coluna: string, valor: unknown) => ConstrutorSemTipos;
  order: (coluna: string, opcoes?: { ascending?: boolean }) => ConstrutorSemTipos;
  limit: (n: number) => ConstrutorSemTipos;
  maybeSingle: () => Promise<RespostaUnica>;
  then: (resolver: (r: RespostaLista) => void, rejeitar?: (e: unknown) => void) => void;
}

function tabela(nome: TabelaRelacionamento): ConstrutorSemTipos {
  return (supabase.from as unknown as (t: string) => ConstrutorSemTipos)(nome);
}

function erro(e: ErroPostgrest): Error {
  return Object.assign(new Error(e.message), { code: e.code, details: e.details });
}

export interface FiltroIgual {
  coluna: string;
  valor: unknown;
}

export interface OpcoesLeitura {
  colunas?: string;
  filtros?: FiltroIgual[];
  /** Coluna de ordenação; descendente por padrão, como as telas mostram (mais novo primeiro). */
  ordenarPor?: string;
  ascendente?: boolean;
  limite?: number;
}

/** SELECT em uma das tabelas do motor. Devolve `unknown[]`: quem chama valida com Zod. */
export async function lerRelacionamento(
  nome: TabelaRelacionamento,
  opcoes: OpcoesLeitura = {},
): Promise<unknown[]> {
  let consulta = tabela(nome).select(opcoes.colunas ?? '*');
  for (const filtro of opcoes.filtros ?? []) {
    consulta = filtro.valor === null
      ? consulta.is(filtro.coluna, null)
      : consulta.eq(filtro.coluna, filtro.valor);
  }
  if (opcoes.ordenarPor) consulta = consulta.order(opcoes.ordenarPor, { ascending: opcoes.ascendente ?? false });
  if (opcoes.limite !== undefined) consulta = consulta.limit(opcoes.limite);
  const { data, error } = await (consulta as unknown as Promise<RespostaLista>);
  if (error) throw erro(error);
  return data ?? [];
}

/** INSERT com retorno da linha criada. */
export async function inserirRelacionamento(
  nome: TabelaRelacionamento,
  registro: Record<string, unknown>,
): Promise<unknown> {
  const { data, error } = await tabela(nome).insert(registro).select('*').maybeSingle();
  if (error) throw erro(error);
  return data;
}

/** UPDATE por id, com retorno da linha alterada. */
export async function atualizarRelacionamento(
  nome: TabelaRelacionamento,
  id: string,
  campos: Record<string, unknown>,
): Promise<unknown> {
  const { data, error } = await tabela(nome).update(campos).eq('id', id).select('*').maybeSingle();
  if (error) throw erro(error);
  return data;
}

/** DELETE por id. */
export async function removerRelacionamento(nome: TabelaRelacionamento, id: string): Promise<void> {
  const { error } = await (tabela(nome).delete().eq('id', id) as unknown as Promise<RespostaLista>);
  if (error) throw erro(error);
}

/** Chamada das funções do motor que ainda não estão nos tipos gerados. */
export async function chamarRpcRelacionamento(
  fn: RpcRelacionamento,
  args: Record<string, unknown> = {},
): Promise<unknown> {
  const { data, error } = await (
    supabase.rpc as unknown as (
      fn: string,
      args?: Record<string, unknown>,
    ) => Promise<RespostaUnica>
  )(fn, args);
  if (error) throw erro(error);
  return data;
}
