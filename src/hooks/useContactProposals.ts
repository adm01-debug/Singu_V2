import { useQuery } from '@tanstack/react-query';
import { queryExternalData } from '@/lib/externalData';
import { useAuth } from './useAuth';

/** Os 6 valores aceitos por `proposals_status_check`. */
export type StatusProposta = 'rascunho' | 'enviada' | 'visualizada' | 'aceita' | 'rejeitada' | 'expirada';

/** Colunas reais de public.proposals — o tipo anterior usava nomes em inglês que não existem. */
export interface ContactProposal {
  id: string;
  company_id?: string | null;
  contact_id?: string | null;
  deal_id?: string | null;
  user_id?: string;
  numero?: string | null;
  titulo: string;
  descricao?: string | null;
  valor_total?: number | null;
  desconto_percentual?: number | null;
  valor_final?: number | null;
  status?: StatusProposta | null;
  validade_dias?: number | null;
  data_envio?: string | null;
  data_resposta?: string | null;
  motivo_rejeicao?: string | null;
  created_at: string;
  updated_at?: string | null;
}

export function useContactProposals(contactId?: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['contact-proposals', contactId, user?.id],
    queryFn: async () => {
      const { data, error } = await queryExternalData<ContactProposal>({
        table: 'proposals',
        select: '*',
        filters: [{ type: 'eq', column: 'contact_id', value: contactId }],
        order: { column: 'created_at', ascending: false },
        range: { from: 0, to: 49 },
      });
      if (error) throw error;
      return data || [];
    },
    enabled: !!contactId && !!user,
    staleTime: 5 * 60 * 1000,
  });
}
