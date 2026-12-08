import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';
import type { Tables } from '@/integrations/supabase/types';

export type CarrierPraca = Tables<'carrier_pracas'>;

export const PRACA_ORIGEM_LABELS: Record<string, string> = {
  manual: 'Manual',
  api: 'API',
  raspagem: 'Site (raspagem)',
  importacao: 'Importacao',
};

/**
 * Pracas (cidades atendidas) da transportadora ligada a empresa.
 * A empresa pode nao ser transportadora: nesse caso `carrierId` fica nulo e o card se esconde.
 */
export function useCarrierPracas(companyId: string | undefined) {
  const carrierQuery = useQuery({
    queryKey: ['carrier-by-company', companyId],
    enabled: !!companyId,
    retry: false,
    staleTime: 5 * 60 * 1000,
    queryFn: async () => {
      if (!companyId) return null;
      const { data, error } = await supabase
        .from('carriers')
        .select('id, tipo_transporte, grupo_economico')
        .eq('company_id', companyId)
        .limit(1)
        .maybeSingle();
      if (error) throw error;
      return data;
    },
  });

  const carrierId = carrierQuery.data?.id;

  const pracasQuery = useQuery({
    queryKey: ['carrier-pracas', carrierId],
    enabled: !!carrierId,
    retry: false,
    queryFn: async () => {
      if (!carrierId) return [];
      const { data, error } = await supabase
        .from('carrier_pracas')
        .select('*')
        .eq('carrier_id', carrierId)
        .order('uf', { ascending: true })
        .order('cidade', { ascending: true });
      if (error) throw error;
      return (data ?? []) as CarrierPraca[];
    },
  });

  const pracas = pracasQuery.data ?? [];

  return {
    carrierId: carrierId ?? null,
    tipoTransporte: carrierQuery.data?.tipo_transporte ?? null,
    pracas,
    total: pracas.length,
    pendentesConferencia: pracas.filter((p) => !p.conferida).length,
    isLoading: carrierQuery.isLoading || pracasQuery.isLoading,
  };
}

export function useCarrierPracasMutations(companyId: string | undefined, carrierId: string | null) {
  const { user } = useAuth();
  const queryClient = useQueryClient();

  const invalidate = () => {
    queryClient.invalidateQueries({ queryKey: ['carrier-pracas', carrierId] });
    queryClient.invalidateQueries({ queryKey: ['carrier-by-company', companyId] });
  };

  const addPraca = useMutation({
    mutationFn: async (
      data: Pick<CarrierPraca, 'uf' | 'cidade'> &
        Partial<Pick<CarrierPraca, 'prazo_dias' | 'codigo_ibge' | 'observacoes' | 'atendida' | 'origem'>>,
    ) => {
      if (!user || !carrierId) throw new Error('Transportadora invalida');
      const { error } = await supabase.from('carrier_pracas').insert({
        ...data,
        origem: data.origem ?? 'manual',
        carrier_id: carrierId,
      });
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Praca cadastrada');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao cadastrar praca: ${parseApiError(e)}`),
  });

  const updatePraca = useMutation({
    mutationFn: async ({ id, updates }: { id: string; updates: Partial<CarrierPraca> }) => {
      if (!carrierId) throw new Error('Transportadora invalida');
      const { error } = await supabase
        .from('carrier_pracas')
        .update(updates)
        .eq('carrier_id', carrierId)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Praca atualizada');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao atualizar praca: ${parseApiError(e)}`),
  });

  const removePraca = useMutation({
    mutationFn: async (id: string) => {
      if (!carrierId) throw new Error('Transportadora invalida');
      const { error } = await supabase
        .from('carrier_pracas')
        .delete()
        .eq('carrier_id', carrierId)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Praca removida');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao remover praca: ${parseApiError(e)}`),
  });

  /** Conferencia humana da praca automatica (regra do dono: o automatico passa por conferencia). */
  const conferirPraca = useMutation({
    mutationFn: async (id: string) => {
      if (!user || !carrierId) throw new Error('Transportadora invalida');
      const { error } = await supabase
        .from('carrier_pracas')
        .update({ conferida: true, conferida_em: new Date().toISOString(), conferida_por: user.id })
        .eq('carrier_id', carrierId)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Praca conferida');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao conferir praca: ${parseApiError(e)}`),
  });

  return { addPraca, updatePraca, removePraca, conferirPraca };
}