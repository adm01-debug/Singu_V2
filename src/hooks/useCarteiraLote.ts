import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import { parseApiError } from '@/lib/errorMessages';
import {
  ErroDeRegra,
  falhaDoResultado,
  lerResultadoRpc,
  sanitizarBusca,
  validarDataFollowup,
  validarObservacao,
  validarSelecaoLote,
  validarStatusLote,
  validarVendedorDestino,
  type TipoCooperativa,
  type VendedorLite,
} from '@/hooks/carteiraLoteRegras';

/** Chave raiz de tudo o que esta fatia lê; as mutações invalidam por aqui. */
export const CARTEIRA_LOTE_KEY = ['carteira-lote'] as const;

export interface EmpresaLite {
  id: string;
  nome_crm: string;
  cnpj: string | null;
  status: string | null;
  user_id: string | null;
  tipo_cooperativa: string | null;
}

/** Erro de regra mostra a mensagem como está; qualquer outro vai para o log e vira texto seguro. */
export function notificarErro(erro: unknown, fallback: string, contexto: string): void {
  if (erro instanceof ErroDeRegra) {
    toast.error(erro.message);
    return;
  }
  logger.error(contexto, erro);
  toast.error(parseApiError(erro, fallback));
}

/** Invalida a fatia e as listas de empresas/carteira que dependem do dono ou do status. */
export function useInvalidarCarteira() {
  const qc = useQueryClient();
  return () => {
    void qc.invalidateQueries({ queryKey: CARTEIRA_LOTE_KEY });
    void qc.invalidateQueries({ queryKey: ['companies'] });
    void qc.invalidateQueries({ queryKey: ['minha-carteira'] });
  };
}

interface BuscaEmpresas {
  busca: string;
  /** Só empresas do usuário logado (as RPCs de escrita exigem ser o dono). */
  apenasMinhas?: boolean;
  tipoCooperativa?: TipoCooperativa;
  limite?: number;
  /** Exige ao menos N caracteres de busca antes de consultar. */
  minimoCaracteres?: number;
}

export function useBuscarEmpresas({ busca, apenasMinhas = true, tipoCooperativa, limite = 50, minimoCaracteres = 0 }: BuscaEmpresas) {
  const { user } = useAuth();
  const termo = sanitizarBusca(busca);
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'empresas', user?.id, apenasMinhas, tipoCooperativa ?? null, termo, limite],
    enabled: !!user && termo.length >= minimoCaracteres,
    staleTime: 30_000,
    queryFn: async (): Promise<EmpresaLite[]> => {
      let consulta = supabase
        .from('companies')
        .select('id, nome_crm, cnpj, status, user_id, tipo_cooperativa')
        .is('deleted_at', null)
        .order('nome_crm', { ascending: true })
        .limit(limite);
      if (apenasMinhas && user) consulta = consulta.eq('user_id', user.id);
      if (tipoCooperativa) consulta = consulta.eq('tipo_cooperativa', tipoCooperativa);
      if (termo !== '') consulta = consulta.or(`nome_crm.ilike.%${termo}%,cnpj.ilike.%${termo}%`);
      const { data, error } = await consulta;
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** Vendedores e SDRs (tabela `users` do comercial, ids inteiros usados pelas RPCs). */
export function useUsuariosComercial() {
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'usuarios-comercial'],
    staleTime: 5 * 60_000,
    queryFn: async (): Promise<VendedorLite[]> => {
      const { data, error } = await supabase
        .from('users')
        .select('id, name, is_active, is_vendedor, is_sdr, afastado_ate')
        .eq('is_active', true)
        .order('name', { ascending: true })
        .limit(500);
      if (error) throw error;
      return data ?? [];
    },
  });
}

function plural(n: number, singular: string, pluralTxt: string): string {
  return n === 1 ? singular : pluralTxt;
}

function resumoLote(afetadas: number | undefined, pedidas: number, acao: string): string {
  const feitas = afetadas ?? 0;
  const base = `${feitas} de ${pedidas} ${plural(pedidas, 'empresa', 'empresas')} ${acao}.`;
  return feitas < pedidas ? `${base} As demais foram ignoradas (sem registro de cliente ou fora da sua carteira).` : base;
}

export function useAtribuirVendedorLote() {
  const invalidar = useInvalidarCarteira();
  return useMutation({
    mutationFn: async (entrada: { companyIds: readonly string[]; vendedor: VendedorLite | null | undefined }) => {
      const ids = validarSelecaoLote(entrada.companyIds);
      const vendedor = validarVendedorDestino(entrada.vendedor);
      const { data, error } = await supabase.rpc('bulk_assign_salesperson', {
        p_company_ids: ids,
        p_vendedor_id: vendedor.id,
      });
      if (error) throw error;
      const resultado = lerResultadoRpc(data);
      const falha = falhaDoResultado(resultado);
      if (falha) throw new ErroDeRegra(falha);
      const afetadas = typeof resultado.empresas_atualizadas === 'number' ? resultado.empresas_atualizadas : undefined;
      return { afetadas, pedidas: ids.length, vendedor };
    },
    onSuccess: ({ afetadas, pedidas, vendedor }) => {
      toast.success(resumoLote(afetadas, pedidas, `passaram para ${vendedor.name}`));
      invalidar();
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível atribuir o vendedor em lote.', 'carteira-lote: bulk_assign_salesperson'),
  });
}

export function useAlterarStatusLote() {
  const invalidar = useInvalidarCarteira();
  return useMutation({
    mutationFn: async (entrada: { companyIds: readonly string[]; status: string }) => {
      const ids = validarSelecaoLote(entrada.companyIds);
      const status = validarStatusLote(entrada.status);
      const { data, error } = await supabase.rpc('bulk_update_status', { p_company_ids: ids, p_status: status });
      if (error) throw error;
      const resultado = lerResultadoRpc(data);
      const falha = falhaDoResultado(resultado);
      if (falha) throw new ErroDeRegra(falha);
      const afetadas = typeof resultado.empresas_atualizadas === 'number' ? resultado.empresas_atualizadas : undefined;
      return { afetadas, pedidas: ids.length, status };
    },
    onSuccess: ({ afetadas, pedidas, status }) => {
      toast.success(resumoLote(afetadas, pedidas, `marcadas como ${status}`));
      invalidar();
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível alterar o status em lote.', 'carteira-lote: bulk_update_status'),
  });
}

export function useAgendarFollowupsLote() {
  const invalidar = useInvalidarCarteira();
  return useMutation({
    mutationFn: async (entrada: { companyIds: readonly string[]; data: string; observacao: string }) => {
      const ids = validarSelecaoLote(entrada.companyIds);
      const data = validarDataFollowup(entrada.data);
      const observacao = validarObservacao(entrada.observacao);
      const { data: retorno, error } = await supabase.rpc('bulk_schedule_followups', {
        p_company_ids: ids,
        p_followup_date: data,
        ...(observacao ? { p_notes: observacao } : {}),
      });
      if (error) throw error;
      const resultado = lerResultadoRpc(retorno);
      const falha = falhaDoResultado(resultado);
      if (falha) throw new ErroDeRegra(falha);
      const agendados = typeof resultado.scheduled === 'number' ? resultado.scheduled : undefined;
      return { agendados, pedidas: ids.length, data };
    },
    onSuccess: ({ agendados, pedidas }) => {
      toast.success(`${agendados ?? pedidas} ${plural(agendados ?? pedidas, 'follow-up agendado', 'follow-ups agendados')}.`);
      invalidar();
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível agendar os follow-ups.', 'carteira-lote: bulk_schedule_followups'),
  });
}
