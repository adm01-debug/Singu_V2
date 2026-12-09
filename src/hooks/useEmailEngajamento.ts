import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import { lerEngajamento, validarLinkClique, type EngajamentoEmail } from '@/hooks/emailEngajamento.regras';

const chave = (id: string) => ['email-engajamento', id];

/** Abertura e clique já registrados na interação de e-mail (só busca quando `ativo`). */
export function useEmailEngajamento(interacaoId: string, ativo: boolean) {
  return useQuery({
    queryKey: chave(interacaoId),
    enabled: ativo && !!interacaoId,
    queryFn: async (): Promise<EngajamentoEmail> => {
      const { data, error } = await supabase.from('interactions').select('metadata').eq('id', interacaoId).maybeSingle();
      if (error) throw error;
      return lerEngajamento(data?.metadata);
    },
  });
}

function aoFalhar(acao: string) {
  return (e: unknown) => {
    logger.error(`[email] falha ao ${acao}`, e);
    toast.error(e instanceof Error && !('code' in e) ? e.message : 'Você não tem acesso a esta interação ou ela não existe mais.');
  };
}

/** RPC track_email_open: grava a data de abertura no metadata da interação. */
export function useRegistrarAberturaEmail(interacaoId: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async () => {
      const { data, error } = await supabase.rpc('track_email_open', { p_interaction_id: interacaoId, p_opened_at: new Date().toISOString() });
      if (error) throw error;
      if (!data) throw new Error('Interação não encontrada.');
    },
    onSuccess: () => { toast.success('Abertura registrada.'); void qc.invalidateQueries({ queryKey: chave(interacaoId) }); },
    onError: aoFalhar('registrar a abertura do e-mail'),
  });
}

/** RPC track_email_click: grava data e link do clique no metadata da interação. */
export function useRegistrarCliqueEmail(interacaoId: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (link: string) => {
      const erro = validarLinkClique(link);
      if (erro) throw new Error(erro);
      const { data, error } = await supabase.rpc('track_email_click', { p_interaction_id: interacaoId, p_link_url: link.trim(), p_clicked_at: new Date().toISOString() });
      if (error) throw error;
      if (!data) throw new Error('Interação não encontrada.');
    },
    onSuccess: () => { toast.success('Clique registrado.'); void qc.invalidateQueries({ queryKey: chave(interacaoId) }); },
    onError: aoFalhar('registrar o clique no e-mail'),
  });
}
