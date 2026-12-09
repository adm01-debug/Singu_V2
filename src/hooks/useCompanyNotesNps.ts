import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';

export const TIPOS_NOTA = [
  { value: 'general', label: 'Geral' }, { value: 'important', label: 'Importante' }, { value: 'followup', label: 'Follow-up' },
] as const;

export function validarNota(conteudo: string): string | null {
  const c = conteudo.trim();
  if (c.length < 3) return 'Escreva a nota (ao menos 3 caracteres).';
  if (c.length > 2000) return 'A nota pode ter no máximo 2000 caracteres.';
  return null;
}

/** NPS vai de 0 a 10, inteiro. O banco não valida a faixa: a regra fica aqui. */
export function validarNps(nota: string, feedback: string): string | null {
  if (nota.trim() === '') return 'Escolha a nota de 0 a 10.';
  const n = Number(nota);
  if (!Number.isInteger(n) || n < 0 || n > 10) return 'A nota do NPS vai de 0 a 10.';
  if (feedback.length > 1000) return 'O comentário pode ter no máximo 1000 caracteres.';
  return null;
}

export type CategoriaNps = 'promotor' | 'neutro' | 'detrator';
export function categoriaNps(nota: number): CategoriaNps {
  return nota >= 9 ? 'promotor' : nota >= 7 ? 'neutro' : 'detrator';
}

/** NPS = % promotores − % detratores, arredondado; null sem respostas. */
export function calcularNps(notas: number[]): number | null {
  if (notas.length === 0) return null;
  const p = notas.filter((n) => n >= 9).length;
  const d = notas.filter((n) => n <= 6).length;
  return Math.round(((p - d) / notas.length) * 100);
}

export function useNotasRapidas(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresa-notas-rapidas', companyId, user?.id],
    enabled: !!user && !!companyId,
    queryFn: async () => {
      const { data, error } = await supabase.from('quick_notes')
        .select('id, content, note_type, is_pinned, created_at').eq('company_id', companyId).eq('is_archived', false)
        .order('is_pinned', { ascending: false }).order('created_at', { ascending: false }).limit(50);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useRespostasNps(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresa-nps', companyId, user?.id],
    enabled: !!user && !!companyId,
    queryFn: async () => {
      const { data, error } = await supabase.from('customer_surveys')
        .select('id, score, feedback, responded_at').eq('company_id', companyId).eq('survey_type', 'nps')
        .not('score', 'is', null).order('responded_at', { ascending: false }).limit(50);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useNotasNpsAcoes(companyId: string) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const refreshNotas = () => { void qc.invalidateQueries({ queryKey: ['empresa-notas-rapidas', companyId] }); };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[notas-nps] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : `Não foi possível ${acao}.`);
  };

  const adicionarNota = useMutation({
    mutationFn: async ({ conteudo, tipo, fixar }: { conteudo: string; tipo: string; fixar: boolean }) => {
      if (!user) throw new ErroDeRegra('Faça login para anotar.');
      const erro = validarNota(conteudo);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('add_quick_note', {
        p_company_id: companyId, p_content: conteudo.trim(), p_note_type: tipo, p_is_pinned: fixar, p_user_id: user.id,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => { toast.success('Nota salva.'); refreshNotas(); },
    onError: falha('salvar a nota'),
  });

  const fixarNota = useMutation({
    mutationFn: async (id: string) => {
      const r = await supabase.rpc('toggle_note_pin', { p_note_id: id });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: refreshNotas,
    onError: falha('fixar a nota'),
  });

  const arquivarNota = useMutation({
    mutationFn: async (id: string) => {
      const r = await supabase.rpc('archive_note', { p_note_id: id });
      if (r.error) throw new Error(r.error.message);
      if (!r.data) throw new ErroDeRegra('Nota não encontrada.');
    },
    onSuccess: () => { toast.success('Nota arquivada.'); refreshNotas(); },
    onError: falha('arquivar a nota'),
  });

  const registrarNps = useMutation({
    mutationFn: async ({ nota, feedback }: { nota: string; feedback: string }) => {
      if (!user) throw new ErroDeRegra('Faça login para registrar o NPS.');
      const erro = validarNps(nota, feedback);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('register_nps_response', {
        p_company_id: companyId, p_score: Number(nota), p_feedback: feedback.trim() || undefined, p_sent_by: user.id,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => { toast.success('Resposta de NPS registrada.'); void qc.invalidateQueries({ queryKey: ['empresa-nps', companyId] }); },
    onError: falha('registrar o NPS'),
  });

  return { adicionarNota, fixarNota, arquivarNota, registrarNps };
}
