/**
 * Leitor e escritor de `notification_settings`.
 *
 * Duas coisas medidas no banco guiam o código:
 *
 *  1. A policy é `notification_settings_owner_access` em ALL com
 *     `user_id = (SELECT auth.uid())` no USING e no WITH CHECK, e `authenticated` tem
 *     SELECT/INSERT/UPDATE/DELETE. Então isto funciona hoje, sem migration nenhuma.
 *  2. NÃO existe UNIQUE em `user_id` (as únicas constraints são a PK em `id` e a FK para
 *     `profiles`). Por isso não dá para usar `upsert({ onConflict: 'user_id' })`: seria
 *     insert cego, criando uma segunda linha a cada salvamento. Lê primeiro, decide depois.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import {
  atualizarRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  configuracoesDeNotificacaoSchema,
  horarioCurto,
  PADRAO_CONFIGURACOES,
  type ConfiguracoesDeNotificacao,
} from '@/types/notificacoesDetalhadas';

const CHAVE = 'configuracoes-notificacao';

/** A linha como o Postgres devolve: `time` vem com segundos, booleanos podem ser nulos. */
const linhaCruaSchema = z.object({ id: z.string(), user_id: z.string() }).passthrough();

function normalizar(linha: Record<string, unknown>, userId: string): ConfiguracoesDeNotificacao {
  const bool = (chave: keyof typeof PADRAO_CONFIGURACOES): boolean => {
    const valor = linha[chave];
    return typeof valor === 'boolean' ? valor : (PADRAO_CONFIGURACOES[chave] as boolean);
  };
  const hora = (chave: 'daily_digest_time' | 'weekly_digest_time' | 'quiet_hours_start' | 'quiet_hours_end'): string =>
    horarioCurto(typeof linha[chave] === 'string' ? (linha[chave] as string) : PADRAO_CONFIGURACOES[chave]);

  return configuracoesDeNotificacaoSchema.parse({
    id: typeof linha.id === 'string' ? linha.id : undefined,
    user_id: userId,
    in_app_enabled: bool('in_app_enabled'),
    push_enabled: bool('push_enabled'),
    email_enabled: bool('email_enabled'),
    sms_enabled: bool('sms_enabled'),
    whatsapp_enabled: bool('whatsapp_enabled'),
    daily_digest_enabled: bool('daily_digest_enabled'),
    daily_digest_time: hora('daily_digest_time'),
    weekly_digest_enabled: bool('weekly_digest_enabled'),
    weekly_digest_day:
      typeof linha.weekly_digest_day === 'number'
        ? linha.weekly_digest_day
        : PADRAO_CONFIGURACOES.weekly_digest_day,
    weekly_digest_time: hora('weekly_digest_time'),
    notify_follow_up_due: bool('notify_follow_up_due'),
    notify_meeting_reminder: bool('notify_meeting_reminder'),
    notify_deal_stage_change: bool('notify_deal_stage_change'),
    notify_contact_birthday: bool('notify_contact_birthday'),
    notify_inactivity_alert: bool('notify_inactivity_alert'),
    notify_churn_risk: bool('notify_churn_risk'),
    notify_closing_opportunity: bool('notify_closing_opportunity'),
    notify_new_lead: bool('notify_new_lead'),
    notify_task_assigned: bool('notify_task_assigned'),
    notify_mention: bool('notify_mention'),
    quiet_hours_enabled: bool('quiet_hours_enabled'),
    quiet_hours_start: hora('quiet_hours_start'),
    quiet_hours_end: hora('quiet_hours_end'),
    work_days: Array.isArray(linha.work_days)
      ? (linha.work_days as unknown[]).filter((d): d is number => typeof d === 'number')
      : PADRAO_CONFIGURACOES.work_days,
    timezone: typeof linha.timezone === 'string' ? linha.timezone : PADRAO_CONFIGURACOES.timezone,
  });
}

/**
 * Quando não há linha, devolve os padrões da própria tabela (sem `id`). A tela já mostra o
 * estado certo antes do primeiro salvamento, e nada é gravado só por abrir a página.
 */
export function useConfiguracoesDeNotificacao() {
  const { user } = useAuth();
  return useQuery<ConfiguracoesDeNotificacao>({
    queryKey: [CHAVE, user?.id],
    enabled: Boolean(user?.id),
    staleTime: 60_000,
    queryFn: async () => {
      const linhas = await lerRelacionamento('notification_settings', {
        filtros: [{ coluna: 'user_id', valor: user!.id }],
        ordenarPor: 'created_at',
        ascendente: true,
        limite: 1,
      });
      if (linhas.length === 0) return { user_id: user!.id, ...PADRAO_CONFIGURACOES };
      const linha = linhaCruaSchema.parse(linhas[0]);
      return normalizar(linha as Record<string, unknown>, user!.id);
    },
  });
}

export type RemendoConfiguracoes = Partial<Omit<ConfiguracoesDeNotificacao, 'id' | 'user_id'>>;

/** Salva um remendo: insere a linha na primeira vez, atualiza pelo `id` depois. */
export function useSalvarConfiguracoesDeNotificacao() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (remendo: RemendoConfiguracoes): Promise<ConfiguracoesDeNotificacao> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const linhas = await lerRelacionamento('notification_settings', {
        colunas: 'id',
        filtros: [{ coluna: 'user_id', valor: user.id }],
        ordenarPor: 'created_at',
        ascendente: true,
        limite: 1,
      });
      const existente = linhas[0] as { id?: string } | undefined;
      const campos: Record<string, unknown> = { ...remendo, updated_at: new Date().toISOString() };

      const salva = existente?.id
        ? await atualizarRelacionamento('notification_settings', existente.id, campos)
        : await inserirRelacionamento('notification_settings', {
            ...PADRAO_CONFIGURACOES,
            ...remendo,
            user_id: user.id,
          });

      const linha = linhaCruaSchema.parse(salva);
      return normalizar(linha as Record<string, unknown>, user.id);
    },
    onSuccess: (configuracoes) => {
      queryClient.setQueryData([CHAVE, user?.id], configuracoes);
    },
  });
}
