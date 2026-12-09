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
