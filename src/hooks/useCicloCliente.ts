import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import {
  ErroDeRegra,
  extrairErroDoResultado,
  mensagemErroRpc,
  validarAvancoLead,
  validarCompra,
  validarReativacao,
  type EntradaCompra,
} from '@/hooks/oportunidadesRegras';

export interface EmpresaResumo {
  id: string;
  nome_crm: string;
  lead_status: string | null;
}

export interface EmpresaCiclo extends EmpresaResumo {
  /** quantidade de registros de cliente (customers) ativos da empresa */
  registrosCliente: number;
}

const CHAVE_BUSCA = 'ciclo-cliente-busca';
const CHAVE_EMPRESA = 'ciclo-cliente-empresa';

/** Busca empresas da carteira do usuário (as RPCs só aceitam empresas do próprio dono). */
export function useBuscaMinhasEmpresas(termo: string) {
  const { user } = useAuth();
  const limpo = termo.trim().replace(/[%,()]/g, ' ').trim();
  return useQuery({
    queryKey: [CHAVE_BUSCA, user?.id, limpo],
    enabled: !!user && limpo.length >= 2,
    staleTime: 60 * 1000,
    queryFn: async (): Promise<EmpresaResumo[]> => {
      const { data, error } = await supabase
        .from('companies')
        .select('id, nome_crm, lead_status')
        .eq('user_id', user!.id)
        .is('deleted_at', null)
        .ilike('nome_crm', `%${limpo}%`)
        .order('nome_crm', { ascending: true })
        .limit(20);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useEmpresaCiclo(companyId: string | null) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_EMPRESA, user?.id, companyId],
    enabled: !!user && !!companyId,
    staleTime: 30 * 1000,
    queryFn: async (): Promise<EmpresaCiclo> => {
      const [empresa, clientes] = await Promise.all([
        supabase
          .from('companies')
          .select('id, nome_crm, lead_status')
          .eq('id', companyId!)
          .eq('user_id', user!.id)
          .maybeSingle(),
        supabase
          .from('customers')
          .select('id', { count: 'exact', head: true })
          .eq('company_id', companyId!)
          .is('deleted_at', null),
      ]);
      if (empresa.error) throw empresa.error;
      if (clientes.error) throw clientes.error;
      if (!empresa.data) throw new ErroDeRegra('Empresa não encontrada na sua carteira.');
      return { ...empresa.data, registrosCliente: clientes.count ?? 0 };
    },
  });
}

function useInvalidarCiclo() {
  const queryClient = useQueryClient();
  return () => {
    void queryClient.invalidateQueries({ queryKey: [CHAVE_EMPRESA] });
    void queryClient.invalidateQueries({ queryKey: [CHAVE_BUSCA] });
  };
}

export interface EntradaAvancoLead {
  companyId: string;
  statusAtual: string | null;
  novoStatus: string;
}

export function useAvancarLead() {
  const { user } = useAuth();
  const invalidar = useInvalidarCiclo();
  return useMutation({
    mutationFn: async (e: EntradaAvancoLead) => {
      const erros = validarAvancoLead(e.statusAtual, e.novoStatus);
      if (erros.length > 0) throw new ErroDeRegra(erros[0]);
      if (!user) throw new ErroDeRegra('Sessão expirada. Entre novamente.');
      const { data, error } = await supabase.rpc('advance_lead_status', {
        p_company_id: e.companyId,
        p_new_status: e.novoStatus,
        p_user_id: user.id,
      });
      if (error) throw error;
      const recusa = extrairErroDoResultado(data);
      if (recusa) throw new ErroDeRegra(recusa);
      return data;
    },
    onSuccess: () => {
      toast.success('Status do lead atualizado.');
      invalidar();
    },
    onError: (erro: unknown) => {
      if (!(erro instanceof ErroDeRegra)) logger.error('Falha ao avançar status do lead', erro);
      toast.error(mensagemErroRpc(erro));
    },
  });
}

export interface EntradaReativacao {
  companyId: string;
  statusAtual: string | null;
  notas: string;
}

export function useReativarEmpresa() {
  const { user } = useAuth();
  const invalidar = useInvalidarCiclo();
  return useMutation({
    mutationFn: async (e: EntradaReativacao) => {
      const erros = validarReativacao(e.statusAtual, e.notas);
      if (erros.length > 0) throw new ErroDeRegra(erros[0]);
      if (!user) throw new ErroDeRegra('Sessão expirada. Entre novamente.');
      const { data, error } = await supabase.rpc('mark_company_reactivated', {
        p_company_id: e.companyId,
        p_user_id: user.id,
        p_notes: e.notas.trim(),
      });
      if (error) throw error;
      if (data !== true) throw new ErroDeRegra('A reativação não foi registrada.');
      return data;
    },
    onSuccess: () => {
      toast.success('Cliente marcado como reativado.');
      invalidar();
    },
    onError: (erro: unknown) => {
      if (!(erro instanceof ErroDeRegra)) logger.error('Falha ao reativar empresa', erro);
      toast.error(mensagemErroRpc(erro));
    },
  });
}

export interface EntradaRegistroCompra extends EntradaCompra {
  companyId: string;
  registrosCliente: number;
}

export function useRegistrarCompra() {
  const invalidar = useInvalidarCiclo();
  return useMutation({
    mutationFn: async (e: EntradaRegistroCompra) => {
      const erros = validarCompra(e);
      if (erros.length > 0) throw new ErroDeRegra(erros[0]);
      if (e.registrosCliente === 0) {
        throw new ErroDeRegra('Essa empresa não tem registro de cliente: a compra não seria contabilizada.');
      }
      const { data, error } = await supabase.rpc('mark_as_purchased', {
        p_company_id: e.companyId,
        p_valor: e.valor,
        p_ticket: e.ticket ?? undefined,
      });
      if (error) throw error;
      const recusa = extrairErroDoResultado(data);
      if (recusa) throw new ErroDeRegra(recusa);
      return data;
    },
    onSuccess: () => {
      toast.success('Compra registrada no histórico do cliente.');
      invalidar();
    },
    onError: (erro: unknown) => {
      if (!(erro instanceof ErroDeRegra)) logger.error('Falha ao registrar compra', erro);
      toast.error(mensagemErroRpc(erro));
    },
  });
}
