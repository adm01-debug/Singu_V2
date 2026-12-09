import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import {
  ErroDeRegra,
  extrairErroDoResultado,
  mensagemErroRpc,
  montarArgsCriarOportunidade,
  montarArgsPerdaCompetitiva,
  validarMudancaStatus,
  type EntradaNovaOportunidade,
  type EntradaPerdaCompetitiva,
} from '@/hooks/oportunidadesRegras';

export interface OportunidadeLinha {
  id: string;
  company_id: string | null;
  title: string;
  opportunity_type: string;
  status: string | null;
  priority: string | null;
  estimated_value: number | null;
  due_date: string | null;
  notes: string | null;
  created_at: string | null;
  companies: { nome_crm: string } | null;
}

export interface NegocioPerdivel {
  id: string;
  titulo: string;
  valor: number | null;
  status: string | null;
  company_id: string | null;
}

export interface Concorrente {
  id: string;
  name: string;
}

const CHAVE_OPORTUNIDADES = 'oportunidades-lista';

export function useMinhasOportunidades() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_OPORTUNIDADES, user?.id],
    enabled: !!user,
    staleTime: 60 * 1000,
    queryFn: async (): Promise<OportunidadeLinha[]> => {
      const { data, error } = await supabase
        .from('sales_opportunities')
        .select(
          'id, company_id, title, opportunity_type, status, priority, estimated_value, due_date, notes, created_at, companies(nome_crm)',
        )
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return (data ?? []) as OportunidadeLinha[];
    },
  });
}

export function useCriarOportunidade() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaNovaOportunidade) => {
      const args = montarArgsCriarOportunidade(entrada, user?.id);
      const { data, error } = await supabase.rpc('create_sales_opportunity', args);
      if (error) throw error;
      const recusa = extrairErroDoResultado(data);
      if (recusa) throw new ErroDeRegra(recusa);
      return data;
    },
    onSuccess: () => {
      toast.success('Oportunidade criada.');
      void queryClient.invalidateQueries({ queryKey: [CHAVE_OPORTUNIDADES] });
    },
    onError: (erro: unknown) => {
      if (!(erro instanceof ErroDeRegra)) logger.error('Falha ao criar oportunidade', erro);
      toast.error(mensagemErroRpc(erro));
    },
  });
}

export interface EntradaMudancaStatus {
  oportunidadeId: string;
  statusAtual: string | null;
  novoStatus: string;
  notas: string;
}

export function useAtualizarStatusOportunidade() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (e: EntradaMudancaStatus) => {
      const erros = validarMudancaStatus(e.statusAtual, e.novoStatus, e.notas);
      if (erros.length > 0) throw new ErroDeRegra(erros[0]);
      const notas = e.notas.trim();
      const { data, error } = await supabase.rpc('update_opportunity_status', {
        p_opportunity_id: e.oportunidadeId,
        p_status: e.novoStatus,
        // sem texto, não envia: o banco usa COALESCE e preserva a observação anterior
        p_notes: notas || undefined,
      });
      if (error) throw error;
      const recusa = extrairErroDoResultado(data);
      if (recusa) throw new ErroDeRegra(recusa);
      return data;
    },
    onSuccess: () => {
      toast.success('Etapa da oportunidade atualizada.');
      void queryClient.invalidateQueries({ queryKey: [CHAVE_OPORTUNIDADES] });
    },
    onError: (erro: unknown) => {
      if (!(erro instanceof ErroDeRegra)) logger.error('Falha ao atualizar status da oportunidade', erro);
      toast.error(mensagemErroRpc(erro));
    },
  });
}

/** Negócios (deals) do usuário que ainda não foram ganhos: candidatos a perda competitiva. */
export function useNegociosParaPerda() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['oportunidades-negocios-perdiveis', user?.id],
    enabled: !!user,
    staleTime: 60 * 1000,
    queryFn: async (): Promise<NegocioPerdivel[]> => {
      const { data, error } = await supabase
        .from('deals')
        .select('id, titulo, valor, status, company_id')
        .eq('user_id', user!.id)
        .neq('status', 'ganho')
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return (data ?? []) as NegocioPerdivel[];
    },
  });
}

export function useConcorrentesAtivos() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['oportunidades-concorrentes', user?.id],
    enabled: !!user,
    staleTime: 5 * 60 * 1000,
    queryFn: async (): Promise<Concorrente[]> => {
      const { data, error } = await supabase
        .from('competitors')
        .select('id, name')
        .eq('is_active', true)
        .order('name', { ascending: true })
        .limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useRegistrarPerdaCompetitiva() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaPerdaCompetitiva) => {
      const args = montarArgsPerdaCompetitiva(entrada, user?.id);
      const { data, error } = await supabase.rpc('register_competitive_loss', args);
      if (error) throw error;
      const recusa = extrairErroDoResultado(data);
      if (recusa) throw new ErroDeRegra(recusa);
      return data;
    },
    onSuccess: () => {
      toast.success('Perda competitiva registrada.');
      void queryClient.invalidateQueries({ queryKey: ['oportunidades-negocios-perdiveis'] });
    },
    onError: (erro: unknown) => {
      if (!(erro instanceof ErroDeRegra)) logger.error('Falha ao registrar perda competitiva', erro);
      toast.error(mensagemErroRpc(erro));
    },
  });
}
