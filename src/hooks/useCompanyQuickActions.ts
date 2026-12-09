import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { paraIso } from '@/hooks/useCompanyAgenda';
import { logger } from '@/lib/logger';

export type TipoAtividade = 'call' | 'email' | 'visit' | 'schedule_visit';
export type StatusEmpresa = 'ativo' | 'inativo' | 'suspenso';

export const TIPOS_ATIVIDADE: ReadonlyArray<{ value: TipoAtividade; label: string }> = [
  { value: 'call', label: 'Ligação realizada' },
  { value: 'email', label: 'E-mail enviado' },
  { value: 'visit', label: 'Visita realizada' },
  { value: 'schedule_visit', label: 'Agendar visita' },
];

export const STATUS_EMPRESA: ReadonlyArray<{ value: StatusEmpresa; label: string }> = [
  { value: 'ativo', label: 'Ativo' },
  { value: 'inativo', label: 'Inativo' },
  { value: 'suspenso', label: 'Suspenso' },
];

export interface AtividadeInput {
  tipo: TipoAtividade;
  vendedorId: number | null;
  resumo: string;
  /** yyyy-MM-dd (follow-up opcional; obrigatório e futuro ao agendar visita) */
  data: string;
}

/** Regra de negócio: vendedor obrigatório; resumo de 3 a 2000 caracteres; agendamento exige data de hoje em diante. */
export function validarAtividade(i: AtividadeInput, hoje: string): string | null {
  if (i.vendedorId == null) return 'Escolha o vendedor responsável.';
  const resumo = i.resumo.trim();
  if (i.tipo !== 'schedule_visit' && resumo.length < 3) return 'Descreva em ao menos 3 caracteres o que aconteceu.';
  if (resumo.length > 2000) return 'O resumo pode ter no máximo 2000 caracteres.';
  if (i.tipo === 'schedule_visit') {
    if (!i.data) return 'Informe a data da visita.';
    if (i.data < hoje) return 'A visita precisa ser agendada para hoje ou depois.';
  } else if (i.data && i.data < hoje) {
    return 'O follow-up precisa ser hoje ou depois.';
  }
  return null;
}

/** Tag normalizada igual ao banco (remove_company_tag usa LOWER(TRIM())). */
export function normalizarTag(tag: string): string {
  return tag.trim().toLowerCase().replace(/\s+/g, ' ');
}

export function validarTag(tag: string, existentes: string[]): string | null {
  const t = normalizarTag(tag);
  if (t.length < 2) return 'A tag precisa de ao menos 2 caracteres.';
  if (t.length > 40) return 'A tag pode ter no máximo 40 caracteres.';
  if (existentes.some((e) => normalizarTag(e) === t)) return 'Essa tag já está na empresa.';
  return null;
}

/** Inativar/suspender tira a empresa das rotinas ativas: pede confirmação. */
export function statusExigeConfirmacao(atual: StatusEmpresa | null, novo: StatusEmpresa): boolean {
  return novo !== 'ativo' && atual !== novo;
}

interface ResultadoRpc { success?: boolean; message?: string }

function checar(data: unknown, error: { message: string } | null, padrao: string): void {
  if (error) throw new Error(error.message);
  const r = (data ?? {}) as ResultadoRpc;
  if (r.success === false) throw new Error(r.message ?? padrao);
}

export function useEstadoEmpresa(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresa-acoes-rapidas', companyId, user?.id],
    enabled: !!user && !!companyId,
    queryFn: async () => {
      const { data, error } = await supabase
        .from('companies')
        .select('tags_array, status')
        .eq('id', companyId)
        .maybeSingle();
      if (error) throw error;
      return { tags: data?.tags_array ?? [], status: (data?.status ?? null) as StatusEmpresa | null };
    },
  });
}

export function useAcoesEmpresa(companyId: string) {
  const qc = useQueryClient();
  const { user } = useAuth();
  const refresh = () => {
    void qc.invalidateQueries({ queryKey: ['empresa-acoes-rapidas', companyId] });
    void qc.invalidateQueries({ queryKey: ['interactions'] });
  };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`Falha ao ${acao}`, e);
    toast.error(e instanceof Error ? e.message : `Não foi possível ${acao}.`);
  };

  const registrar = useMutation({
    mutationFn: async (i: AtividadeInput) => {
      if (!user) throw new Error('Faça login para registrar atividades.');
      const base = { p_company_id: companyId, p_vendedor_id: i.vendedorId as number };
      const resumo = i.resumo.trim() || undefined;
      const followup = i.data ? paraIso(i.data) : undefined;
      const r =
        i.tipo === 'call' ? await supabase.rpc('register_call', { ...base, p_resumo: resumo, p_data_followup: followup })
        : i.tipo === 'email' ? await supabase.rpc('register_email', { ...base, p_resumo: resumo, p_data_followup: followup })
        : i.tipo === 'visit' ? await supabase.rpc('register_visit', { ...base, p_resumo: resumo, p_data_followup: followup })
        : await supabase.rpc('schedule_visit', { ...base, p_data_agendada: paraIso(i.data), p_observacao: resumo });
      checar(r.data, r.error, 'Não foi possível registrar a atividade.');
    },
    onSuccess: (_d, i) => { toast.success(i.tipo === 'schedule_visit' ? 'Visita agendada.' : 'Atividade registrada.'); refresh(); },
    onError: falha('registrar a atividade'),
  });

  const adicionarTag = useMutation({
    mutationFn: async (tag: string) => {
      const { data, error } = await supabase.rpc('bulk_add_tag', { p_company_ids: [companyId], p_tag: normalizarTag(tag) });
      if (error) throw new Error(error.message);
      if (!data) throw new Error('Tag não adicionada: a empresa já tem a tag ou você não é o responsável.');
    },
    onSuccess: () => { toast.success('Tag adicionada.'); refresh(); },
    onError: falha('adicionar a tag'),
  });

  const removerTag = useMutation({
    mutationFn: async (tag: string) => {
      const { data, error } = await supabase.rpc('remove_company_tag', { p_company_id: companyId, p_tag: tag });
      if (error) throw new Error(error.message);
      if (!data) throw new Error('Tag não removida: você não é o responsável pela empresa.');
    },
    onSuccess: () => { toast.success('Tag removida.'); refresh(); },
    onError: falha('remover a tag'),
  });

  const mudarStatus = useMutation({
    mutationFn: async (status: StatusEmpresa) => {
      const r = await supabase.rpc('update_company_status', { p_company_id: companyId, p_status: status });
      checar(r.data, r.error, 'Não foi possível alterar o status.');
    },
    onSuccess: () => { toast.success('Status atualizado.'); refresh(); void qc.invalidateQueries({ queryKey: ['companies'] }); },
    onError: falha('alterar o status'),
  });

  return { registrar, adicionarTag, removerTag, mudarStatus };
}
