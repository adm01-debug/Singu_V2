import { useMutation, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import { montarArgsEnderecoPrincipal } from '@/hooks/enderecoPrincipal.regras';
import type { CompanyAddress } from '@/hooks/useCompanyRelatedData';

/** RPC upsert_company_address_por_id: marca o endereço como principal e desmarca os outros da empresa, de uma vez. */
export function useTornarEnderecoPrincipal(companyId: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (endereco: CompanyAddress) => {
      const { data, error } = await supabase.rpc('upsert_company_address_por_id', montarArgsEnderecoPrincipal(companyId, endereco));
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Endereço principal atualizado.');
      void qc.invalidateQueries({ queryKey: ['company_addresses'] });
      void qc.invalidateQueries({ queryKey: ['company', companyId] });
    },
    onError: (e) => {
      logger.error('[endereco] falha ao definir principal', e);
      toast.error(e instanceof Error && e.message.startsWith('Salve') ? e.message : 'Não foi possível definir o endereço principal.');
    },
  });
}
