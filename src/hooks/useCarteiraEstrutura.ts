import { useMutation, useQuery } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import {
  CARTEIRA_LOTE_KEY,
  notificarErro,
  useInvalidarCarteira,
} from '@/hooks/useCarteiraLote';
import {
  ErroDeRegra,
  ehUuid,
  falhaDoResultado,
  lerResultadoRpc,
  validarMescla,
  validarRedistribuicao,
  type EmpresaMescla,
  type EnderecoLite,
  type TerritorioLite,
} from '@/hooks/carteiraLoteRegras';

export interface LinhaRebalanceamento {
  user_name: string;
  before_count: number;
  after_count: number;
  change: number;
}

/**
 * rebalance_portfolio só ANALISA (não move nada): devolve, por usuário ativo, quantas empresas tem e
 * quanto falta ou sobra para chegar à média. A contagem respeita o que o usuário logado enxerga.
 */
export function useRebalanceamento() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'rebalanceamento', user?.id],
    enabled: !!user,
    staleTime: 60_000,
    queryFn: async (): Promise<LinhaRebalanceamento[]> => {
      const { data, error } = await supabase.rpc('rebalance_portfolio');
      if (error) throw error;
      return [...(data ?? [])].sort((a, b) => a.change - b.change);
    },
  });
}

/** Quantas empresas ativas o usuário logado tem (base da redistribuição). */
export function useTotalMinhasEmpresas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'total-minhas', user?.id],
    enabled: !!user,
    staleTime: 30_000,
    queryFn: async (): Promise<number> => {
      if (!user) return 0;
      const { count, error } = await supabase
        .from('companies')
        .select('id', { count: 'exact', head: true })
        .eq('user_id', user.id)
        .is('deleted_at', null);
      if (error) throw error;
      return count ?? 0;
    },
  });
}

export interface PerfilDestino {
  id: string;
  nome: string;
}

/** Usuários que podem receber a carteira. A leitura de `profiles` é liberada só a administradores. */
export function usePerfisDestino() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'perfis-destino', user?.id],
    enabled: !!user,
    staleTime: 5 * 60_000,
    queryFn: async (): Promise<PerfilDestino[]> => {
      const { data, error } = await supabase
        .from('profiles')
        .select('id, full_name, email')
        .eq('is_active', true)
        .order('full_name', { ascending: true })
        .limit(200);
      if (error) throw error;
      return (data ?? [])
        .filter((p) => p.id !== user?.id)
        .map((p) => ({ id: p.id, nome: p.full_name?.trim() || p.email || p.id }));
    },
  });
}

export function useRedistribuirCarteira() {
  const { user } = useAuth();
  const invalidar = useInvalidarCarteira();
  return useMutation({
    mutationFn: async (entrada: { destinos: readonly string[]; totalEmpresas: number }) => {
      const destinos = validarRedistribuicao({
        usuarioLogadoId: user?.id,
        deUserId: user?.id ?? '',
        destinos: entrada.destinos,
        totalEmpresas: entrada.totalEmpresas,
      });
      const { data, error } = await supabase.rpc('redistribute_portfolio', {
        p_from_user_id: user?.id ?? '',
        p_to_user_ids: destinos,
      });
      if (error) throw error;
      const resultado = lerResultadoRpc(data);
      const falha = falhaDoResultado(resultado);
      if (falha) throw new ErroDeRegra(falha);
      return typeof resultado.total_redistributed === 'number' ? resultado.total_redistributed : 0;
    },
    onSuccess: (total) => {
      toast.success(`${total} ${total === 1 ? 'empresa redistribuída' : 'empresas redistribuídas'}.`);
      invalidar();
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível redistribuir a carteira.', 'carteira-lote: redistribute_portfolio'),
  });
}

export function useMesclarEmpresas() {
  const invalidar = useInvalidarCarteira();
  return useMutation({
    mutationFn: async (entrada: { manter: EmpresaMescla | null; mesclar: EmpresaMescla | null; cnpjDivergenteConfirmado: boolean }) => {
      const { keepId, mergeId } = validarMescla(entrada);
      const { data, error } = await supabase.rpc('merge_duplicate_companies', { p_keep_id: keepId, p_merge_id: mergeId });
      if (error) throw error;
      const resultado = lerResultadoRpc(data);
      const falha = falhaDoResultado(resultado);
      if (falha) throw new ErroDeRegra(falha);
      return {
        contatos: Number(resultado.contacts_moved ?? 0),
        interacoes: Number(resultado.interactions_moved ?? 0),
        clientes: Number(resultado.customers_updated ?? 0),
        jaMesclada: resultado.already_merged === true,
      };
    },
    onSuccess: (r) => {
      toast.success(
        r.jaMesclada
          ? 'Estas empresas já tinham sido mescladas.'
          : `Empresas mescladas: ${r.contatos} contato(s), ${r.interacoes} interação(ões) e ${r.clientes} cliente(s) movidos.`,
      );
      invalidar();
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível mesclar as empresas.', 'carteira-lote: merge_duplicate_companies'),
  });
}

export function useTerritorios() {
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'territorios'],
    staleTime: 5 * 60_000,
    queryFn: async (): Promise<TerritorioLite[]> => {
      const { data, error } = await supabase
        .from('territories')
        .select('id, name, states, cities, manager_id, is_active')
        .order('name', { ascending: true })
        .limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useEnderecosEmpresa(companyId: string | null) {
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'enderecos', companyId],
    enabled: ehUuid(companyId),
    staleTime: 60_000,
    queryFn: async (): Promise<EnderecoLite[]> => {
      const { data, error } = await supabase
        .from('company_addresses')
        .select('estado, cidade')
        .eq('company_id', companyId ?? '')
        .limit(20);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** auto_assign_territory é leitura pura: devolve o id do território que cobre a UF (não altera nada). */
export function useSugestaoTerritorioPorUf(companyId: string | null) {
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'sugestao-territorio', companyId],
    enabled: ehUuid(companyId),
    staleTime: 60_000,
    queryFn: async (): Promise<string | null> => {
      const { data, error } = await supabase.rpc('auto_assign_territory', { p_company_id: companyId ?? '' });
      if (error) throw error;
      return data ?? null;
    },
  });
}

export function useAtribuirTerritorio() {
  const invalidar = useInvalidarCarteira();
  return useMutation({
    mutationFn: async (companyId: string | null) => {
      if (!ehUuid(companyId)) throw new ErroDeRegra('Escolha a empresa.');
      const { data, error } = await supabase.rpc('assign_company_to_territory', { p_company_id: companyId });
      if (error) throw error;
      if (!data) throw new ErroDeRegra('Nenhum território compatível: a empresa não foi alterada.');
      return data;
    },
    onSuccess: () => {
      toast.success('Empresa atribuída ao responsável do território.');
      invalidar();
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível atribuir ao território.', 'carteira-lote: assign_company_to_territory'),
  });
}
