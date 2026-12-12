/**
 * Regras da tabela `notification_settings` — 29 colunas, 0 linhas, nenhum leitor em SQL
 * (`pg_proc.prosrc ILIKE '%notification_settings%'` devolveu 0) e nenhum byte de código
 * no repositório antes desta fatia.
 *
 * O que ela acrescenta ao que já existe em `notification_preferences` (essa sim viva, em
 * `useNotificationPreferences`, filtrando o sino dentro do app):
 *
 *  - 11 chaves por TIPO DE EVENTO (`notify_*`). Nada no sistema tinha isso: o filtro vivo
 *    é por urgência, e `notifications.type` é severidade (`info|warning|success|error|
 *    action_required`, CHECK `notifications_type_check`), não tipo de evento.
 *  - resumo diário e semanal com HORA e DIA da semana.
 *  - dias úteis, fuso e janela silenciosa com MINUTO (a tela viva usa hora inteira).
 *
 * Convenção de `work_days` e `weekly_digest_day`: 1 = segunda … 7 = domingo (ISODOW do
 * Postgres). O padrão da coluna é `ARRAY[1,2,3,4,5]`, que dá segunda a sexta tanto em DOW
 * quanto em ISODOW, então o padrão não desempata — e como nenhuma função do banco lê a
 * coluna, é o repositório que fixa a convenção. Fica ISODOW porque nunca usa 0.
 */
import { z } from 'zod';

/** As 11 colunas `notify_*`, na ordem em que aparecem na tabela. */
export const EVENTOS_NOTIFICACAO = [
  'notify_follow_up_due',
  'notify_meeting_reminder',
  'notify_deal_stage_change',
  'notify_contact_birthday',
  'notify_inactivity_alert',
  'notify_churn_risk',
  'notify_closing_opportunity',
  'notify_new_lead',
  'notify_task_assigned',
  'notify_mention',
] as const;
export type EventoNotificacao = (typeof EVENTOS_NOTIFICACAO)[number];

export interface DescricaoEvento {
  rotulo: string;
  /** Quem dispara isso hoje, de verdade. `null` = coluna sem produtor ainda. */
  produtor: string | null;
}

/**
 * O produtor de cada evento, medido: `useNotifications` roda três verificações de hora em
 * hora quando a página de notificações está aberta e a permissão do navegador foi dada
 * (`checkFollowUpAlerts`, `checkBirthdayAlerts`, `checkStakeholderAlerts`). Dizer na tela
 * quais chaves ainda não têm produtor é mais honesto que oferecer dez interruptores iguais.
 */
export const DESCRICAO_EVENTO: Record<EventoNotificacao, DescricaoEvento> = {
  notify_follow_up_due: {
    rotulo: 'Follow-up do dia',
    produtor: 'Aviso no navegador, de hora em hora, pelos follow-ups marcados para hoje',
  },
  notify_contact_birthday: {
    rotulo: 'Aniversário de contato',
    produtor: 'Aviso no navegador, de hora em hora, pelos aniversários do dia',
  },
  notify_churn_risk: {
    rotulo: 'Risco de perder o cliente',
    produtor: 'Aviso no navegador pelos alertas de stakeholder em aberto',
  },
  notify_meeting_reminder: { rotulo: 'Lembrete de reunião', produtor: null },
  notify_deal_stage_change: { rotulo: 'Mudança de etapa do negócio', produtor: null },
  notify_inactivity_alert: { rotulo: 'Contato parado há muito tempo', produtor: null },
  notify_closing_opportunity: { rotulo: 'Oportunidade de fechamento', produtor: null },
  notify_new_lead: { rotulo: 'Lead novo', produtor: null },
  notify_task_assigned: { rotulo: 'Tarefa atribuída a mim', produtor: null },
  notify_mention: { rotulo: 'Menção a mim', produtor: null },
};

export const CANAIS_NOTIFICACAO = [
  'in_app_enabled',
  'push_enabled',
  'email_enabled',
  'sms_enabled',
  'whatsapp_enabled',
] as const;
export type CanalNotificacao = (typeof CANAIS_NOTIFICACAO)[number];

/** Rótulo e se existe remetente de verdade no sistema (medido nas edge functions). */
export const DESCRICAO_CANAL: Record<CanalNotificacao, { rotulo: string; remetente: string | null }> = {
  in_app_enabled: { rotulo: 'No app', remetente: 'Sino do próprio sistema' },
  push_enabled: { rotulo: 'Push do navegador', remetente: 'Service worker (pushNotifications)' },
  email_enabled: { rotulo: 'E-mail', remetente: 'send-transactional-email' },
  sms_enabled: { rotulo: 'SMS', remetente: 'send-sms-campaign' },
  whatsapp_enabled: { rotulo: 'WhatsApp', remetente: null },
};

export const DIAS_DA_SEMANA = [
  { valor: 1, rotulo: 'Seg', nome: 'segunda' },
  { valor: 2, rotulo: 'Ter', nome: 'terça' },
  { valor: 3, rotulo: 'Qua', nome: 'quarta' },
  { valor: 4, rotulo: 'Qui', nome: 'quinta' },
  { valor: 5, rotulo: 'Sex', nome: 'sexta' },
  { valor: 6, rotulo: 'Sáb', nome: 'sábado' },
  { valor: 7, rotulo: 'Dom', nome: 'domingo' },
] as const;

/** Fusos que a operação usa. A coluna é texto livre; a tela não precisa ser. */
export const FUSOS = [
  'America/Sao_Paulo',
  'America/Manaus',
  'America/Belem',
  'America/Cuiaba',
  'America/Fortaleza',
  'America/Rio_Branco',
] as const;

const horaSchema = z
  .string()
  .regex(/^\d{2}:\d{2}(:\d{2})?$/, 'Horário deve estar no formato HH:MM');

export const configuracoesDeNotificacaoSchema = z.object({
  id: z.string().optional(),
  user_id: z.string(),
  in_app_enabled: z.boolean(),
  push_enabled: z.boolean(),
  email_enabled: z.boolean(),
  sms_enabled: z.boolean(),
  whatsapp_enabled: z.boolean(),
  daily_digest_enabled: z.boolean(),
  daily_digest_time: horaSchema,
  weekly_digest_enabled: z.boolean(),
  weekly_digest_day: z.number().int().min(1).max(7),
  weekly_digest_time: horaSchema,
  notify_follow_up_due: z.boolean(),
  notify_meeting_reminder: z.boolean(),
  notify_deal_stage_change: z.boolean(),
  notify_contact_birthday: z.boolean(),
  notify_inactivity_alert: z.boolean(),
  notify_churn_risk: z.boolean(),
  notify_closing_opportunity: z.boolean(),
  notify_new_lead: z.boolean(),
  notify_task_assigned: z.boolean(),
  notify_mention: z.boolean(),
  quiet_hours_enabled: z.boolean(),
  quiet_hours_start: horaSchema,
  quiet_hours_end: horaSchema,
  work_days: z.array(z.number().int().min(1).max(7)),
  timezone: z.string().min(1),
});
export type ConfiguracoesDeNotificacao = z.infer<typeof configuracoesDeNotificacaoSchema>;

/** Idêntico aos `column_default` da tabela, para a tela não inventar outro padrão. */
export const PADRAO_CONFIGURACOES: Omit<ConfiguracoesDeNotificacao, 'user_id' | 'id'> = {
  in_app_enabled: true,
  push_enabled: true,
  email_enabled: true,
  sms_enabled: false,
  whatsapp_enabled: false,
  daily_digest_enabled: true,
  daily_digest_time: '08:00',
  weekly_digest_enabled: true,
  weekly_digest_day: 1,
  weekly_digest_time: '09:00',
  notify_follow_up_due: true,
  notify_meeting_reminder: true,
  notify_deal_stage_change: true,
  notify_contact_birthday: true,
  notify_inactivity_alert: true,
  notify_churn_risk: true,
  notify_closing_opportunity: true,
  notify_new_lead: true,
  notify_task_assigned: true,
  notify_mention: true,
  quiet_hours_enabled: true,
  quiet_hours_start: '20:00',
  quiet_hours_end: '08:00',
  work_days: [1, 2, 3, 4, 5],
  timezone: 'America/Sao_Paulo',
};

/** 'HH:MM' ou 'HH:MM:SS' → minutos desde a meia-noite. */
export function minutosDoHorario(valor: string): number {
  const [h, m] = valor.split(':');
  return Number(h) * 60 + Number(m);
}

/** Corta os segundos que o Postgres devolve em colunas `time`, para caber no input. */
export function horarioCurto(valor: string | null | undefined): string {
  if (!valor) return '00:00';
  return valor.slice(0, 5);
}

/** Hora/minuto e dia da semana (ISODOW) de um instante no fuso escolhido. */
export function instanteNoFuso(
  quando: Date,
  timezone: string,
): { minutos: number; diaIso: number } {
  const partes = new Intl.DateTimeFormat('en-GB', {
    timeZone: timezone,
    hour: '2-digit',
    minute: '2-digit',
    weekday: 'short',
    hour12: false,
  }).formatToParts(quando);
  const pegar = (tipo: string): string => partes.find((p) => p.type === tipo)?.value ?? '';
  const hora = Number(pegar('hour'));
  const minuto = Number(pegar('minute'));
  const mapa: Record<string, number> = { Mon: 1, Tue: 2, Wed: 3, Thu: 4, Fri: 5, Sat: 6, Sun: 7 };
  return { minutos: hora * 60 + minuto, diaIso: mapa[pegar('weekday')] ?? 1 };
}

/**
 * Pode avisar agora? Regra: o dia tem de estar na lista de dias escolhidos (lista vazia =
 * nenhum dia) e o instante tem de estar fora da janela silenciosa. A janela atravessa a meia-noite quando o fim é menor que o início
 * (20:00 → 08:00 é o padrão da tabela, e é justamente um caso desses).
 */
export function dentroDaJanelaDeEnvio(
  cfg: Pick<
    ConfiguracoesDeNotificacao,
    'quiet_hours_enabled' | 'quiet_hours_start' | 'quiet_hours_end' | 'work_days' | 'timezone'
  >,
  quando: Date = new Date(),
): boolean {
  const { minutos, diaIso } = instanteNoFuso(quando, cfg.timezone);
  // Lista vazia = nenhum dia liberado, e nao "sem restricao". A tela deixa desmarcar todos
  // os dias e diz na tela que assim nao sai aviso; tratar vazio como "sempre" seria mentir.
  if (!cfg.work_days.includes(diaIso)) return false;
  if (!cfg.quiet_hours_enabled) return true;
  const inicio = minutosDoHorario(cfg.quiet_hours_start);
  const fim = minutosDoHorario(cfg.quiet_hours_end);
  if (inicio === fim) return true;
  const silencio =
    inicio < fim ? minutos >= inicio && minutos < fim : minutos >= inicio || minutos < fim;
  return !silencio;
}

/** Um evento só avisa se a chave dele está ligada e a janela permite. */
export function podeAvisar(
  cfg: ConfiguracoesDeNotificacao,
  evento: EventoNotificacao,
  quando: Date = new Date(),
): boolean {
  if (!cfg[evento]) return false;
  return dentroDaJanelaDeEnvio(cfg, quando);
}

export function quantidadeDeEventosLigados(cfg: ConfiguracoesDeNotificacao): number {
  return EVENTOS_NOTIFICACAO.reduce((total, e) => (cfg[e] ? total + 1 : total), 0);
}
