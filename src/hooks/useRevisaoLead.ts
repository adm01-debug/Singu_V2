import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';
import { CHAVE_FILA_REVISAO } from '@/hooks/useFilaRevisao';

/** Casos de lead do Bitrix: escolher o cadastro certo, dizer que nenhum serve e voltar atrás (migration 20270101180000). */
export const TIPO_LEAD = 'lead_bitrix_vinculo';

/** Quem combina com o lead do caso, por telefone, e-mail, domínio ou nome. */
export function useCandidatosDoCaso(casoId: string, ativo: boolean) {
  return useQuery({
    queryKey: [...CHAVE_FILA_REVISAO, 'candidatos', casoId],
    enabled: ativo,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('revisao_lead_candidatos', { p_caso_id: casoId });
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** O que já se fez neste caso: a ligação que vale e o último "nenhum destes". */
export function useHistoricoDoCaso(casoId: string, ativo: boolean) {
  return useQuery({
    queryKey: [...CHAVE_FILA_REVISAO, 'historico', casoId],
    enabled: ativo,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('lead_vinculo_revisao').select('id, acao, motivo, feito_em, desfeito_em').eq('caso_id', casoId)
        .order('feito_em', { ascending: false });
      if (error) throw error;
      return { ligado: data.some((h) => h.acao === 'ligou' && !h.desfeito_em), nenhum: data.find((h) => h.acao === 'nenhum') ?? null };
    },
  });
}

function useMudarCaso<V>(fn: (v: V) => Promise<void>) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: fn,
    onError: (e) => toast.error(parseApiError(e)),
    onSettled: () => void qc.invalidateQueries({ queryKey: CHAVE_FILA_REVISAO }),
  });
}

export function useDesfazerCaso() {
  return useMudarCaso(async (casoId: string) => {
    const { data, error } = await supabase.rpc('revisao_lead_desfazer', { p_caso_id: casoId });
    if (error) throw error;
    const { lead_devolvido } = z.object({ lead_devolvido: z.boolean() }).parse(data);
    if (lead_devolvido) toast.success('Ligação desfeita', { description: 'O caso voltou para a fila.' });
    else toast.warning('O caso voltou para a fila', { description: 'Alguém já tinha mudado este lead, então ele ficou como está.' });
  });
}

export function useEscolherNoCaso() {
  const desfazer = useDesfazerCaso();
  return useMudarCaso(async (v: { casoId: string; escolha: string }) => {
    const { error } = await supabase.rpc('revisao_lead_vincular', { p_caso_id: v.casoId, p_escolha: v.escolha });
    if (error) throw error;
    toast.success('Lead ligado', { action: { label: 'Desfazer', onClick: () => desfazer.mutate(v.casoId) } });
  });
}

export function useNenhumServe() {
  return useMudarCaso(async (v: { casoId: string; motivo: string }) => {
    const { error } = await supabase.rpc('revisao_lead_nenhum', { p_caso_id: v.casoId, p_motivo: v.motivo });
    if (error) throw error;
    toast.success('Anotado', { description: 'O caso continua pendente e foi para o fim da fila.' });
  });
}
