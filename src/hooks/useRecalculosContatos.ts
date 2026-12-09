import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { falhaDeRotina, type ExecucaoRotina, type OpcaoBusca } from '@/hooks/useRecalculos';
import {
  BUSCA_MIN_CARACTERES,
  etapaEsperada,
  rotuloEtapa,
  termoDeBuscaSeguro,
  validarDiasInativo,
} from '@/hooks/recalculos.regras';

/** detect_inactive_contacts: só leitura (até 500 contatos). `dias` null = ainda não consultou. */
export function useContatosInativos(dias: number | null) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['recalculos-inativos', user?.id, dias],
    enabled: !!user && dias !== null,
    retry: false,
    queryFn: async (): Promise<ExecucaoRotina> => {
      if (dias === null || validarDiasInativo(String(dias))) throw new ErroDeRegra('Informe os dias sem interação.');
      const t0 = performance.now();
      const { data, error } = await supabase.rpc('detect_inactive_contacts', { dias_inativo: dias });
      if (error) throw error;
      return { resultado: data ?? [], ms: Math.round(performance.now() - t0) };
    },
  });
}

async function contarAlertasAbertos(userId: string): Promise<number> {
  const { count, error } = await supabase.from('crm_alerts')
    .select('id', { count: 'exact', head: true }).eq('user_id', userId).eq('is_resolved', false);
  if (error) throw error;
  return count ?? 0;
}

export interface ResultadoAlertasSaude { antes: number; depois: number; novos: number }

/**
 * check_contact_health_alerts (retorna void): cria alertas de inatividade, risco de churn e
 * follow-up. O efeito é medido contando os alertas abertos do usuário antes e depois.
 */
export function useGerarAlertasDeSaude() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (): Promise<ResultadoAlertasSaude> => {
      if (!user) throw new ErroDeRegra('Faça login para gerar os alertas.');
      const antes = await contarAlertasAbertos(user.id);
      const { error } = await supabase.rpc('check_contact_health_alerts');
      if (error) throw error;
      const depois = await contarAlertasAbertos(user.id);
      return { antes, depois, novos: Math.max(0, depois - antes) };
    },
    onSuccess: ({ novos }) => {
      toast.success(novos === 0 ? 'Nenhum alerta novo: tudo já estava avisado.' : `${novos} alerta(s) novo(s) criado(s).`);
      void qc.invalidateQueries({ queryKey: ['crm-alerts'] });
    },
    onError: falhaDeRotina('gerar os alertas de saúde'),
  });
}

/** Contatos da carteira do usuário (determine_relationship_stage só grava nos contatos dele). */
export function useBuscaContatos(termo: string) {
  const { user } = useAuth();
  const t = termoDeBuscaSeguro(termo);
  return useQuery({
    queryKey: ['recalculos-busca-contatos', user?.id, t],
    enabled: !!user && t.length >= BUSCA_MIN_CARACTERES,
    queryFn: async (): Promise<OpcaoBusca[]> => {
      if (!user) return [];
      const { data, error } = await supabase.from('contacts')
        .select('id, first_name, last_name')
        .eq('user_id', user.id).is('deleted_at', null)
        .or(`first_name.ilike.%${t}%,last_name.ilike.%${t}%`)
        .order('first_name').limit(20);
      if (error) throw error;
      return (data ?? []).map((c) => ({ id: c.id, rotulo: [c.first_name, c.last_name].filter(Boolean).join(' ') || 'Contato sem nome' }));
    },
  });
}

export interface PreviaEtapa { atual: string | null; score: number | null; temCompra: boolean; prevista: string }

/** Mostra, antes de gravar, a etapa atual e a que a regra do banco vai gravar. */
export function usePreviaEtapa(contatoId: string) {
  return useQuery({
    queryKey: ['recalculos-previa-etapa', contatoId],
    enabled: !!contatoId,
    queryFn: async (): Promise<PreviaEtapa> => {
      const [contato, compras] = await Promise.all([
        supabase.from('contacts').select('relationship_score, relationship_stage').eq('id', contatoId).maybeSingle(),
        supabase.from('purchase_history').select('id', { count: 'exact', head: true }).eq('contact_id', contatoId),
      ]);
      if (contato.error) throw contato.error;
      if (compras.error) throw compras.error;
      if (!contato.data) throw new ErroDeRegra('Contato não encontrado.');
      const score = contato.data.relationship_score;
      const temCompra = (compras.count ?? 0) > 0;
      return { atual: contato.data.relationship_stage, score, temCompra, prevista: etapaEsperada(score, temCompra) };
    },
  });
}

/** determine_relationship_stage: grava a etapa do relacionamento calculada pela regra. */
export function useDefinirEtapaRelacionamento() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (contatoId: string) => {
      if (!contatoId) throw new ErroDeRegra('Escolha o contato.');
      const t0 = performance.now();
      const { data, error } = await supabase.rpc('determine_relationship_stage', { p_contact_id: contatoId });
      if (error) throw error;
      return { etapa: data, ms: Math.round(performance.now() - t0) };
    },
    onSuccess: ({ etapa }) => {
      toast.success(`Etapa do relacionamento definida: ${rotuloEtapa(etapa)}.`);
      void qc.invalidateQueries({ queryKey: ['recalculos-previa-etapa'] });
      void qc.invalidateQueries({ queryKey: ['contacts'] });
      void qc.invalidateQueries({ queryKey: ['contact'] });
    },
    onError: falhaDeRotina('definir a etapa do relacionamento'),
  });
}
