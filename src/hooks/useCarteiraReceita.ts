import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { useAuth } from '@/hooks/useAuth';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';

/** Cliente que não está ativo na Receita (migration 20270101190000): ver, procurar o CNPJ novo e decidir. */
const CHAVE = 'carteira-receita';
export const TAMANHO_PAGINA_RECEITA = 20;
export type AcaoReceita = 'manter' | 'novo_cnpj' | 'sair' | 'devolver';

export function useCarteiraReceita(pendentes: boolean, pagina: number) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE, 'lista', user?.id, pendentes, pagina],
    enabled: !!user,
    staleTime: 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('carteira_receita_listar', { p_pendentes: pendentes, p_limite: TAMANHO_PAGINA_RECEITA, p_offset: pagina * TAMANHO_PAGINA_RECEITA });
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** Empresas ativas daqui que podem ser a mesma, com outro CNPJ. */
export function useCnpjNovo(customerId: string) {
  return useQuery({
    queryKey: [CHAVE, 'cnpj-novo', customerId],
    staleTime: 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('carteira_receita_cnpj_novo', { p_customer_id: customerId });
      if (error) throw error;
      return data ?? [];
    },
  });
}

const FEITO: Record<AcaoReceita, string> = {
  manter: 'Cliente mantido na carteira',
  novo_cnpj: 'CNPJ novo anotado. O gestor confere',
  sair: 'Cliente fora da carteira. O histórico continua na ficha',
  devolver: 'Cliente devolvido ao vendedor',
};

export function useDecidirReceita() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (v: { customerId: string; acao: AcaoReceita; motivo: string; novaEmpresaId?: string }) => {
      const { error } = await supabase.rpc('carteira_receita_decidir', { p_customer_id: v.customerId, p_acao: v.acao, p_motivo: v.motivo, p_nova_empresa_id: v.novaEmpresaId });
      if (error) throw error;
      return v.acao;
    },
    onSuccess: (acao) => toast.success(FEITO[acao]),
    onError: (e) => toast.error(parseApiError(e)),
    onSettled: () => { for (const k of [CHAVE, 'minha-carteira']) void qc.invalidateQueries({ queryKey: [k] }); },
  });
}

/** CNPJ e situação na Receita das empresas da página, para o selo da carteira. */
export function useCadastroNaReceita(empresas: string[]) {
  return useQuery({
    queryKey: [CHAVE, 'selos', empresas],
    enabled: empresas.length > 0,
    staleTime: 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('companies').select('id, cnpj, situacao_rf, situacao_rf_data').in('id', empresas);
      if (error) throw error;
      return new Map(data.map((e) => [e.id, e]));
    },
  });
}
