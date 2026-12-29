import { useQuery } from '@tanstack/react-query';
import { callExternalRpc } from '@/lib/externalData';

// A RPC devolve outros campos, mas são constantes ou derivados de valores que a
// tabela não aceita; só o total de interações é medição real.
export interface ContactEffectiveness {
  total_interactions: number;
}

export function useContactEffectiveness(contactId?: string) {
  return useQuery({
    queryKey: ['contact-effectiveness', contactId],
    queryFn: async () => {
      const { data, error } = await callExternalRpc<ContactEffectiveness>(
        'get_contact_effectiveness',
        { p_contact_id: contactId }
      );
      if (error) throw error;
      return data;
    },
    enabled: !!contactId,
    staleTime: 10 * 60 * 1000,
    gcTime: 15 * 60 * 1000,
  });
}
