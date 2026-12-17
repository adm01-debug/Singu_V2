import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';

export const PRIORIDADES_LEMBRETE = [
  { value: 'high', label: 'Alta' }, { value: 'medium', label: 'Média' }, { value: 'low', label: 'Baixa' },
] as const;
export const TIPOS_REUNIAO = [
  { value: 'call', label: 'Ligação' }, { value: 'video', label: 'Vídeo' }, { value: 'presencial', label: 'Presencial' },
] as const;
export type TipoReuniao = (typeof TIPOS_REUNIAO)[number]['value'];

/** Converte "yyyy-MM-ddTHH:mm" (campo datetime-local, horário local) em ISO; null se inválido. */
export function paraIsoLocal(valor: string): string | null {
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(valor)) return null;
  const d = new Date(valor);
  return Number.isNaN(d.getTime()) ? null : d.toISOString();
}

export interface LembreteInput { titulo: string; quando: string; descricao: string }

export function validarLembrete(i: LembreteInput, agora: Date): string | null {
  const t = i.titulo.trim();
  if (t.length < 3) return 'Informe o título (ao menos 3 caracteres).';
  if (t.length > 200) return 'O título pode ter no máximo 200 caracteres.';
  if (i.descricao.length > 1000) return 'A descrição pode ter no máximo 1000 caracteres.';
  const iso = paraIsoLocal(i.quando);
  if (!iso) return 'Escolha a data e a hora do lembrete.';
  if (new Date(iso).getTime() < agora.getTime() - 60_000) return 'O lembrete precisa ser para agora ou para o futuro.';
  return null;
}

export interface ReuniaoInput { empresaId: string; titulo: string; inicio: string; duracao: string; descricao: string }

export function validarReuniao(i: ReuniaoInput, agora: Date): string | null {
  if (!i.empresaId) return 'Escolha a empresa da reunião.';
  const t = i.titulo.trim();
  if (t.length < 3) return 'Informe o título (ao menos 3 caracteres).';
  if (t.length > 200) return 'O título pode ter no máximo 200 caracteres.';
  const iso = paraIsoLocal(i.inicio);
  if (!iso) return 'Escolha a data e a hora da reunião.';
  if (new Date(iso).getTime() < agora.getTime() - 60_000) return 'A reunião precisa ser para agora ou para o futuro.';
  const d = Number(i.duracao);
  if (!Number.isInteger(d) || d < 5 || d > 480) return 'A duração vai de 5 a 480 minutos.';
  if (i.descricao.length > 1000) return 'A descrição pode ter no máximo 1000 caracteres.';
  return null;
}

/** Atrasado = o horário já passou; usado para destacar lembretes vencidos. */
export function lembreteVencido(reminderDate: string, agora: Date): boolean {
  return new Date(reminderDate).getTime() < agora.getTime();
}

/**
 * `snooze_reminder` soma horas à data atual do lembrete. Para um lembrete vencido, somar
 * 1 h à data antiga o deixaria vencido; por isso a conta parte do que for mais tarde
 * (agora ou a data do lembrete) e devolve quantas horas somar para chegar lá.
 */
export function horasParaAdiar(reminderDate: string, agora: Date, horasAFrente: number): number {
  const data = new Date(reminderDate).getTime();
  const alvo = Math.max(data, agora.getTime()) + horasAFrente * 3_600_000;
  return Math.max(1, Math.ceil((alvo - data) / 3_600_000));
}

function checar(ok: unknown, error: { message: string } | null, padrao: string): void {
  if (error) throw new Error(error.message);
  if (ok === false || ok === null) throw new ErroDeRegra(padrao);
}

export function useLembretesPendentes() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['meu-dia-lembretes', user?.id],
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase.from('reminders')
        .select('id, title, reminder_date, reminder_type, priority, notes, company_id')
        .eq('user_id', user.id).eq('is_completed', false).order('reminder_date').limit(100);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useReunioesProximas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['meu-dia-reunioes', user?.id],
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase.from('meetings')
        .select('id, title, scheduled_at, meeting_type, duration_minutes, status, company_id')
        .eq('user_id', user.id).in('status', ['scheduled', 'confirmed']).order('scheduled_at').limit(100);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useMeuDiaAcoes() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[meu-dia] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : `Não foi possível ${acao}.`);
  };

  const concluirLembrete = useMutation({
    mutationFn: async ({ id, registrarInteracao, notas }: { id: string; registrarInteracao: boolean; notas: string }) => {
      // Sem registro de interação, a função simples basta (só marca como concluído).
      const r = registrarInteracao
        ? await supabase.rpc('complete_reminder', { p_reminder_id: id, p_create_interaction: true, p_interaction_notes: notas.trim() || undefined })
        : await supabase.rpc('complete_reminder_simples', { p_reminder_id: id });
      checar(r.data, r.error, 'Lembrete não encontrado ou já concluído.');
    },
    onSuccess: () => { toast.success('Lembrete concluído.'); void qc.invalidateQueries({ queryKey: ['meu-dia-lembretes'] }); },
    onError: falha('concluir o lembrete'),
  });

  const criarLembrete = useMutation({
    mutationFn: async (i: LembreteInput & { prioridade: string; empresaId?: string }) => {
      if (!user) throw new ErroDeRegra('Faça login para criar lembretes.');
      const erro = validarLembrete(i, new Date());
      if (erro) throw new ErroDeRegra(erro);
      if (i.empresaId) {
        // Lembrete vinculado a uma empresa (a função fixa a prioridade em "média").
        const v = await supabase.rpc('create_reminder_vinculos', {
          p_user_id: user.id, p_title: i.titulo.trim(), p_reminder_date: paraIsoLocal(i.quando) as string, p_company_id: i.empresaId,
        });
        if (v.error) throw new Error(v.error.message);
        return;
      }
      // `create_smart_reminder` grava em smart_reminders, tabela que ninguém lê: o
      // lembrete criado não aparecia na lista nem no painel de notificações.
      const r = await supabase.from('reminders').insert({
        user_id: user.id,
        title: i.titulo.trim(),
        reminder_date: paraIsoLocal(i.quando) as string,
        priority: i.prioridade,
        reminder_type: 'follow_up',
        notes: i.descricao.trim() || null,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => { toast.success('Lembrete criado.'); void qc.invalidateQueries({ queryKey: ['meu-dia-lembretes'] }); },
    onError: falha('criar o lembrete'),
  });

  const criarReuniao = useMutation({
    mutationFn: async (i: ReuniaoInput & { tipo: TipoReuniao }) => {
      if (!user) throw new ErroDeRegra('Faça login para agendar reuniões.');
      const erro = validarReuniao(i, new Date());
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('create_meeting', {
        p_company_id: i.empresaId, p_title: i.titulo.trim(), p_scheduled_at: paraIsoLocal(i.inicio) as string,
        p_meeting_type: i.tipo, p_duration_minutes: Number(i.duracao), p_description: i.descricao.trim() || undefined, p_user_id: user.id,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => {
      toast.success('Reunião agendada (um lembrete automático também foi criado).');
      void qc.invalidateQueries({ queryKey: ['meu-dia-reunioes'] });
      void qc.invalidateQueries({ queryKey: ['meu-dia-lembretes'] });
    },
    onError: falha('agendar a reunião'),
  });

  return { concluirLembrete, criarLembrete, criarReuniao };
}
