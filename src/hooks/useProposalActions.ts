import { useMutation, useQueryClient } from '@tanstack/react-query';
import { callExternalRpc } from '@/lib/externalData';
import { toast } from 'sonner';

export interface NovaPropostaInput {
  companyId: string;
  titulo: string;
  valorTotal?: number;
  descontoPercentual?: number;
  validadeDias?: number;
  contactId?: string;
  dealId?: string;
}

/**
 * Monta os argumentos exatamente com os nomes que `create_proposal` aceita. `p_user_id` é
 * omitido de propósito: o default da função é `auth.uid()`, que é o que a policy de insert
 * exige, e o gateway sobrescreveria a chave de qualquer forma.
 */
export function montarArgsCriarProposta(input: NovaPropostaInput) {
  const titulo = input.titulo.trim();
  if (!titulo) throw new Error('Informe o título da proposta');
  const valorTotal = input.valorTotal ?? 0;
  if (!Number.isFinite(valorTotal) || valorTotal < 0) throw new Error('Valor da proposta inválido');
  const desconto = input.descontoPercentual ?? 0;
  if (!Number.isFinite(desconto) || desconto < 0 || desconto > 100) throw new Error('Desconto deve ficar entre 0 e 100');
  const validade = input.validadeDias ?? 30;
  if (!Number.isInteger(validade) || validade <= 0) throw new Error('Validade deve ser um número de dias maior que zero');
  return {
    p_company_id: input.companyId,
    p_titulo: titulo,
    p_valor_total: valorTotal,
    p_desconto_percentual: desconto,
    p_validade_dias: validade,
    p_contact_id: input.contactId ?? null,
    p_deal_id: input.dealId ?? null,
  };
}

const CHAVES_DE_PROPOSTA = ['contact-proposals', 'company-proposals'];
// respond_to_proposal (aceitar) e o gatilho trg_update_deal_on_proposal mexem em `deals`:
// aceita -> negócio ganho com o valor final da proposta; rejeitada -> negócio perdido.
const CHAVES_DE_NEGOCIO = ['company-deals', 'contact-deals', 'deals-pipeline', 'pipeline-summary', 'weighted-forecast'];

function useInvalidarPropostas(incluirNegocios: boolean) {
  const queryClient = useQueryClient();
  return () => {
    for (const key of incluirNegocios ? [...CHAVES_DE_PROPOSTA, ...CHAVES_DE_NEGOCIO] : CHAVES_DE_PROPOSTA) {
      queryClient.invalidateQueries({ queryKey: [key] });
    }
  };
}

export function useCriarProposta() {
  const invalidar = useInvalidarPropostas(false);
  return useMutation({
    mutationFn: async (input: NovaPropostaInput) => {
      const { data, error } = await callExternalRpc<string>('create_proposal', montarArgsCriarProposta(input));
      if (error) throw error;
      if (typeof data !== 'string' || !data) throw new Error('Não foi possível confirmar a proposta criada');
      return data;
    },
    onSuccess: () => {
      invalidar();
      toast.success('Proposta criada como rascunho');
    },
    onError: (e: Error) => toast.error(e.message || 'Erro ao criar proposta'),
  });
}

export function useEnviarProposta() {
  const invalidar = useInvalidarPropostas(false);
  return useMutation({
    mutationFn: async (proposalId: string) => {
      const { data, error } = await callExternalRpc<boolean>('send_proposal', { p_proposal_id: proposalId });
      if (error) throw error;
      // send_proposal devolve FOUND do próprio UPDATE: false = já saiu do rascunho.
      if (data === false) throw new Error('A proposta não está mais em rascunho');
      return true;
    },
    onSuccess: () => {
      invalidar();
      toast.success('Proposta enviada');
    },
    onError: (e: Error) => toast.error(e.message || 'Erro ao enviar proposta'),
  });
}

export function useResponderProposta() {
  const invalidar = useInvalidarPropostas(true);
  return useMutation({
    mutationFn: async ({ proposalId, aceita, motivo }: { proposalId: string; aceita: boolean; motivo?: string }) => {
      const { data, error } = await callExternalRpc<boolean>('respond_to_proposal', {
        p_proposal_id: proposalId,
        p_accepted: aceita,
        p_motivo: aceita ? null : (motivo?.trim() || null),
      });
      if (error) throw error;
      // Só a recusa pode confiar no retorno. Na aceitação, o corpo da função faz um segundo
      // UPDATE (em `deals`) antes do RETURN FOUND, então uma proposta aceita sem negócio
      // vinculado devolve false mesmo tendo gravado.
      if (!aceita && data === false) throw new Error('A proposta não está mais aguardando resposta');
      return aceita;
    },
    onSuccess: (aceita) => {
      invalidar();
      toast.success(aceita ? 'Proposta aceita' : 'Proposta recusada');
    },
    onError: (e: Error) => toast.error(e.message || 'Erro ao responder a proposta'),
  });
}
