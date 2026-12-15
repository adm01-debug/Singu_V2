import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import {
  interpretarRespostaTeto, lerTeto, montarTetos, type TetoRodizio,
} from '@/hooks/rodizioTetos.regras';

const CHAVE_TETOS = ['rodizio-tetos'];
const CHAVE_HISTORICO = ['rodizio-teto-historico'];

export interface AlteracaoTeto {
  id: number;
  chave: string;
  valor_anterior: string | null;
  valor_novo: string;
  alterado_por_nome: string | null;
  alterado_em: string;
}

/** Tetos vigentes do rodízio (por closer e por execução). */
export function useRodizioTetos() {
  return useQuery({
    queryKey: CHAVE_TETOS,
    queryFn: async (): Promise<TetoRodizio[]> => {
      const { data, error } = await supabase.from('config_regras_negocio')
        .select('chave, valor, updated_at')
        .in('chave', ['RODIZIO_MAX_POR_CLOSER_POR_ONDA', 'RODIZIO_MAX_POR_EXECUCAO']);
      if (error) throw error;
      return montarTetos(data as Array<{ chave: string; valor: string | null; updated_at: string | null }>);
    },
    staleTime: 30_000,
  });
}

/** Últimas alterações dos tetos (quem, quando, de quanto para quanto). */
export function useHistoricoTetos(limite = 10) {
  return useQuery({
    queryKey: [...CHAVE_HISTORICO, limite],
    queryFn: async (): Promise<AlteracaoTeto[]> => {
      const { data, error } = await supabase.from('rodizio_teto_historico')
        .select('id, chave, valor_anterior, valor_novo, alterado_por_nome, alterado_em')
        .order('alterado_em', { ascending: false })
        .limit(limite);
      if (error) throw error;
      return (data ?? []) as AlteracaoTeto[];
    },
    staleTime: 15_000,
  });
}

/** Grava um teto (RPC rodizio_teto_definir; só admin, gestor, coordenador ou diretoria). */
export function useDefinirTetoRodizio() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ chave, valor }: { chave: string; valor: number }) => {
      const { data, error } = await supabase.rpc('rodizio_teto_definir', { p_chave: chave, p_valor: valor });
      if (error) throw error;
      return interpretarRespostaTeto(data);
    },
    onSuccess: (r) => {
      qc.setQueryData<TetoRodizio[]>(CHAVE_TETOS, (atuais) =>
        (atuais ?? []).map(t => (t.chave === r.chave ? { ...t, valor: lerTeto(r.chave, r.valor) } : t)));
      void qc.invalidateQueries({ queryKey: CHAVE_TETOS });
      void qc.invalidateQueries({ queryKey: CHAVE_HISTORICO });
      toast.success(`Teto atualizado para ${r.valor}.`);
    },
    onError: (e) => {
      logger.error('[rodizio] falha ao gravar teto', e);
      toast.error(e instanceof Error ? e.message : 'Não foi possível alterar o teto.');
    },
  });
}