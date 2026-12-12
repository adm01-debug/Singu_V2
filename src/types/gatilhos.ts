/**
 * Vocabulário e regras do catálogo de gatilhos que vive no banco.
 *
 * O Singu tem dois catálogos de gatilho que não se falam:
 *
 *  1. `src/types/triggers.ts` + `src/data/persuasionTemplates.ts` — 23 gatilhos escritos em
 *     TypeScript, pontuados no navegador por `useClientTriggers`. É o que a tela mostra hoje.
 *  2. `trigger_types` no banco — 18 linhas semeadas em português, com `effective_for_disc`,
 *     `avoid_for_disc`, `name_pt`, `description_pt` e `examples_pt`, mais `trigger_usage_log`
 *     (histórico de uso), `contact_trigger_preferences` (preferência por contato) e
 *     `trigger_templates`. Nenhuma linha do código tocava nessas quatro tabelas.
 *
 * Os códigos coincidem em três (`anticipation`, `exclusivity`, `storytelling`): são taxonomias
 * diferentes, não duplicatas. Por isso este módulo NÃO substitui o catálogo do navegador — o
 * que a tela mostra hoje continua igual, sem regressão. O que entra é o que só o banco sabe e
 * o navegador não tem como saber: o que já foi usado com este contato e o que deu resultado.
 *
 * Duas regras que o banco não garante e portanto moram aqui:
 *
 *  a. `contact_trigger_preferences` não tem UNIQUE em `contact_id` (conferido em pg_constraint,
 *     2026-12-09), então não existe upsert por conflito: é ler, e então gravar ou atualizar.
 *  b. `trigger_usage_log.trigger_code` é `text` sem FK para `trigger_types.code`, então nada
 *     impede gravar um código inexistente. A UI só oferece códigos do catálogo.
 */
import { z } from 'zod';

/** CHECK `trigger_usage_log_outcome_check`. */
export const RESULTADOS_GATILHO = ['positive', 'neutral', 'negative', 'no_response', 'pending'] as const;
export type ResultadoGatilho = (typeof RESULTADOS_GATILHO)[number];

export const ROTULO_RESULTADO: Record<ResultadoGatilho, string> = {
  positive: 'Reagiu bem',
  neutral: 'Indiferente',
  negative: 'Reagiu mal',
  no_response: 'Não respondeu',
  pending: 'Aguardando',
};

/** CHECK `trigger_types_category_check`. */
export const CATEGORIAS_GATILHO = [
  'urgency', 'social', 'authority', 'reciprocity', 'commitment', 'liking', 'emotion', 'logic', 'value',
] as const;
export type CategoriaGatilho = (typeof CATEGORIAS_GATILHO)[number];

export const ROTULO_CATEGORIA: Record<CategoriaGatilho, string> = {
  urgency: 'Urgência',
  social: 'Prova social',
  authority: 'Autoridade',
  reciprocity: 'Reciprocidade',
  commitment: 'Compromisso',
  liking: 'Afinidade',
  emotion: 'Emoção',
  logic: 'Lógica',
  value: 'Valor',
};

/** CHECK de 1 a 5 em `trigger_usage_log.intensity_used` e `contact_trigger_preferences.preferred_intensity`. */
export const INTENSIDADE_MINIMA = 1;
export const INTENSIDADE_MAXIMA = 5;

export const ROTULO_INTENSIDADE: Record<number, string> = {
  1: 'Muito suave',
  2: 'Suave',
  3: 'Equilibrada',
  4: 'Forte',
  5: 'Muito forte',
};

export const gatilhoDoCatalogoSchema = z.object({
  id: z.string(),
  code: z.string(),
  name: z.string().nullable(),
  name_pt: z.string().nullable(),
  description: z.string().nullable(),
  description_pt: z.string().nullable(),
  category: z.string().nullable(),
  examples: z.array(z.string()).nullable(),
  examples_pt: z.array(z.string()).nullable(),
  effective_for_disc: z.array(z.string()).nullable(),
  avoid_for_disc: z.array(z.string()).nullable(),
  default_intensity: z.number().nullable(),
  is_active: z.boolean().nullable(),
});
export type GatilhoDoCatalogo = z.infer<typeof gatilhoDoCatalogoSchema>;

/** Uma linha de `suggest_triggers_for_contact`. `numeric` chega como string no PostgREST. */
export const sugestaoDeGatilhoSchema = z.object({
  trigger_type_id: z.string(),
  trigger_name: z.string().nullable(),
  trigger_description: z.string().nullable(),
  effectiveness_score: z.coerce.number().nullable(),
  times_used: z.number().nullable(),
  last_used: z.string().nullable(),
  recommendation_reason: z.string().nullable(),
  example_application: z.string().nullable(),
  suggested_template_id: z.string().nullable(),
});
export type SugestaoDeGatilho = z.infer<typeof sugestaoDeGatilhoSchema>;

export const usoDeGatilhoSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  trigger_code: z.string(),
  context: z.string().nullable(),
  intensity_used: z.number().nullable(),
  message_excerpt: z.string().nullable(),
  outcome: z.string().nullable(),
  response_received: z.boolean().nullable(),
  led_to_conversion: z.boolean().nullable(),
  notes: z.string().nullable(),
  created_at: z.string().nullable(),
});
export type UsoDeGatilho = z.infer<typeof usoDeGatilhoSchema>;

export const preferenciaDeGatilhoSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  effective_triggers: z.array(z.string()).nullable(),
  avoid_triggers: z.array(z.string()).nullable(),
  preferred_intensity: z.number().nullable(),
  notes: z.string().nullable(),
  updated_at: z.string().nullable(),
});
export type PreferenciaDeGatilho = z.infer<typeof preferenciaDeGatilhoSchema>;

/** `get_notification_summary`: devolve TABLE de uma linha; os seis números são integer. */
export const resumoNotificacoesSchema = z.object({
  total_unread: z.coerce.number(),
  urgent_count: z.coerce.number(),
  follow_ups_today: z.coerce.number(),
  meetings_today: z.coerce.number(),
  alerts_active: z.coerce.number(),
  reminders_overdue: z.coerce.number(),
});
export type ResumoNotificacoes = z.infer<typeof resumoNotificacoesSchema>;

export const resumoDiarioSchema = z.object({
  id: z.string(),
  digest_type: z.string().nullable(),
  period_start: z.string().nullable(),
  period_end: z.string().nullable(),
  total_interactions: z.number().nullable(),
  new_contacts: z.number().nullable(),
  follow_ups_completed: z.number().nullable(),
  follow_ups_pending: z.number().nullable(),
  highlights: z.array(z.string()).nullable(),
  alerts: z.array(z.string()).nullable(),
  created_at: z.string().nullable(),
});
export type ResumoDiario = z.infer<typeof resumoDiarioSchema>;

/** Nome a mostrar: o catálogo tem o par pt/en e a tela é em português. */
export function nomeDoGatilho(g: Pick<GatilhoDoCatalogo, 'name' | 'name_pt' | 'code'>): string {
  return g.name_pt ?? g.name ?? g.code;
}

export function descricaoDoGatilho(
  g: Pick<GatilhoDoCatalogo, 'description' | 'description_pt'>,
): string | null {
  return g.description_pt ?? g.description ?? null;
}

export function exemploDoGatilho(g: Pick<GatilhoDoCatalogo, 'examples' | 'examples_pt'>): string | null {
  return g.examples_pt?.[0] ?? g.examples?.[0] ?? null;
}

/**
 * Efetividade medida de um gatilho com um contato, a partir do histórico.
 * Mesma conta que `suggest_triggers_for_contact` faz no banco (conversão vale 100, resposta
 * sem conversão vale 60, nada vale 0), repetida aqui para a lista por gatilho da tela não
 * precisar de uma chamada por linha. Devolve null quando nunca foi usado — nunca 0, que
 * significaria "usado e não funcionou".
 */
export function efetividadeMedida(usos: Pick<UsoDeGatilho, 'response_received' | 'led_to_conversion'>[]):
  number | null {
  if (usos.length === 0) return null;
  const soma = usos.reduce(
    (total, uso) => total + (uso.led_to_conversion ? 100 : uso.response_received ? 60 : 0),
    0,
  );
  return Math.round(soma / usos.length);
}

/**
 * Resultado derivado do par de booleanos, para não pedir duas informações à pessoa.
 * O CHECK aceita cinco valores; estes três são os que o par consegue expressar sem
 * adivinhação — "reagiu mal" e "indiferente" são escolha de quem registra.
 */
export function resultadoDerivado(args: {
  respondeu: boolean;
  converteu: boolean;
}): ResultadoGatilho {
  if (args.converteu) return 'positive';
  if (args.respondeu) return 'neutral';
  return 'no_response';
}

// ---------------------------------------------------------------------------
// trigger_templates — os textos prontos de cada gatilho.
//
// A tabela existia com 14 colunas, 0 linhas e nenhum leitor. Ela tem um uso exato e
// comprovado: `suggest_triggers_for_contact` devolve, em `suggested_template_id`, o modelo
// ATIVO de maior `success_rate` do tipo de gatilho sugerido
// (20261209160000, linhas 156-160). Sem nenhuma linha aqui, essa coluna vem sempre nula.
//
// `template_type` é varchar SEM CHECK no banco: a lista abaixo é a convenção do repositório.
// `success_rate` e `usage_count` são preenchidos à mão de propósito — `trigger_usage_log` não
// tem coluna de modelo (15 colunas, nenhuma aponta para `trigger_templates`), então nenhum uso
// registrado pode ser atribuído a um modelo. A tela diz isso em vez de mostrar um número que
// pareceria calculado.
// ---------------------------------------------------------------------------

export const TIPOS_MODELO_GATILHO = ['message', 'email', 'call', 'meeting', 'proposal'] as const;
export type TipoModeloGatilho = (typeof TIPOS_MODELO_GATILHO)[number];

export const ROTULO_TIPO_MODELO: Record<TipoModeloGatilho, string> = {
  message: 'Mensagem (WhatsApp/chat)',
  email: 'E-mail',
  call: 'Roteiro de ligação',
  meeting: 'Fala de reunião',
  proposal: 'Trecho de proposta',
};

/** `best_for` guarda perfis DISC, como `trigger_types.effective_for_disc`. */
export const PERFIS_DISC_MODELO = ['D', 'I', 'S', 'C'] as const;
export type PerfilDiscModelo = (typeof PERFIS_DISC_MODELO)[number];

export const modeloDeGatilhoSchema = z.object({
  id: z.string(),
  trigger_type_id: z.string().nullable(),
  template_type: z.string(),
  title: z.string(),
  content: z.string(),
  trigger_application: z.string().nullable(),
  best_for: z.array(z.string()).nullable(),
  combine_with: z.array(z.string()).nullable(),
  is_active: z.boolean().nullable(),
  success_rate: z.coerce.number().nullable(),
  usage_count: z.number().nullable(),
  created_by: z.string().nullable(),
  created_at: z.string().nullable(),
});
export type ModeloDeGatilho = z.infer<typeof modeloDeGatilhoSchema>;

export const SUCESSO_MINIMO = 0;
export const SUCESSO_MAXIMO = 100;

export interface EntradaDeModelo {
  trigger_type_id: string;
  template_type: TipoModeloGatilho;
  title: string;
  content: string;
  trigger_application: string;
  best_for: PerfilDiscModelo[];
  combine_with: string[];
  success_rate: number;
  is_active: boolean;
}

/**
 * Regras que o banco não impõe: `title` e `content` são NOT NULL mas aceitariam espaço em
 * branco, `success_rate` é numeric sem faixa, e sem `trigger_type_id` o modelo nunca seria
 * alcançado pela sugestão (a subconsulta casa por `trigger_type_id`).
 */
export function problemasDoModelo(entrada: EntradaDeModelo): string[] {
  const problemas: string[] = [];
  if (!entrada.trigger_type_id) problemas.push('Escolha o gatilho a que este modelo pertence.');
  if (entrada.title.trim().length < 3) problemas.push('O título precisa de pelo menos 3 letras.');
  if (entrada.content.trim().length < 10) problemas.push('O texto do modelo está curto demais.');
  if (
    !Number.isFinite(entrada.success_rate) ||
    entrada.success_rate < SUCESSO_MINIMO ||
    entrada.success_rate > SUCESSO_MAXIMO
  ) {
    problemas.push('A taxa de sucesso vai de 0 a 100.');
  }
  return problemas;
}

/** Qual modelo a sugestão escolheria: ativo, do tipo pedido, maior taxa primeiro. */
export function modeloQueASugestaoEscolhe(
  modelos: readonly ModeloDeGatilho[],
  triggerTypeId: string,
): ModeloDeGatilho | null {
  const candidatos = modelos
    .filter((m) => m.trigger_type_id === triggerTypeId && m.is_active === true)
    .sort((a, b) => (b.success_rate ?? 0) - (a.success_rate ?? 0));
  return candidatos[0] ?? null;
}
