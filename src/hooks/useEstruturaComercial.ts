import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { CARTEIRA_LOTE_KEY, notificarErro, useInvalidarCarteira } from '@/hooks/useCarteiraLote';
import {
  ErroDeRegra,
  ehUuid,
  falhaDoResultado,
  lerResultadoRpc,
  validarEmpresaCliente,
  validarHierarquia,
  validarMembroGrupo,
  validarNovoGrupo,
  validarSdr,
  type EntradaGrupo,
  type EntradaHierarquia,
  type EntradaMembroGrupo,
} from '@/hooks/carteiraLoteRegras';

export interface GrupoEconomico {
  id: string;
  name: string;
  description: string | null;
  main_company_id: string | null;
  total_companies: number | null;
}

export interface MembroGrupo {
  company_id: string | null;
  role: string | null;
  nome: string;
}

export function useGruposEconomicos() {
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'grupos'],
    staleTime: 60_000,
    queryFn: async (): Promise<GrupoEconomico[]> => {
      const { data, error } = await supabase
        .from('economic_groups')
        .select('id, name, description, main_company_id, total_companies')
        .order('name', { ascending: true })
        .limit(300);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useMembrosGrupo(grupoId: string | null) {
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'grupo-membros', grupoId],
    enabled: ehUuid(grupoId),
    staleTime: 30_000,
    queryFn: async (): Promise<MembroGrupo[]> => {
      const { data, error } = await supabase
        .from('economic_group_members')
        .select('company_id, role, companies(nome_crm)')
        .eq('group_id', grupoId ?? '')
        .order('joined_at', { ascending: true })
        .limit(200);
      if (error) throw error;
      return (data ?? []).map((m) => ({
        company_id: m.company_id,
        role: m.role,
        nome: m.companies?.nome_crm ?? 'Empresa sem nome',
      }));
    },
  });
}

export function useCriarGrupoEconomico() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaGrupo) => {
      const grupo = validarNovoGrupo(entrada);
      const { data, error } = await supabase.rpc('create_economic_group', {
        p_name: grupo.nome,
        p_main_company_id: grupo.empresaPrincipalId,
        ...(grupo.descricao ? { p_description: grupo.descricao } : {}),
      });
      if (error) throw error;
      const falha = falhaDoResultado(lerResultadoRpc(data));
      if (falha) throw new ErroDeRegra(falha);
      return grupo.nome;
    },
    onSuccess: (nome) => {
      toast.success(`Grupo "${nome}" criado.`);
      void qc.invalidateQueries({ queryKey: [...CARTEIRA_LOTE_KEY, 'grupos'] });
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível criar o grupo econômico.', 'carteira-lote: create_economic_group'),
  });
}

export function useAdicionarAoGrupo() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaMembroGrupo) => {
      const m = validarMembroGrupo(entrada);
      const { data, error } = await supabase.rpc('add_to_economic_group', {
        p_group_id: m.grupoId,
        p_company_id: m.empresaId,
        p_role: m.papel,
      });
      if (error) throw error;
      const falha = falhaDoResultado(lerResultadoRpc(data));
      if (falha) throw new ErroDeRegra(falha);
      return m.grupoId;
    },
    onSuccess: () => {
      toast.success('Empresa incluída no grupo.');
      void qc.invalidateQueries({ queryKey: [...CARTEIRA_LOTE_KEY, 'grupos'] });
      void qc.invalidateQueries({ queryKey: [...CARTEIRA_LOTE_KEY, 'grupo-membros'] });
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível incluir a empresa no grupo.', 'carteira-lote: add_to_economic_group'),
  });
}

export function useDefinirHierarquia() {
  const invalidar = useInvalidarCarteira();
  return useMutation({
    mutationFn: async (entrada: EntradaHierarquia) => {
      const h = validarHierarquia(entrada);
      const { data, error } = await supabase.rpc('definir_hierarquia_cooperativa', {
        p_company_id: h.empresaId,
        p_tipo_cooperativa: h.tipo,
        ...(h.centralId ? { p_central_id: h.centralId } : {}),
        ...(h.singularId ? { p_singular_id: h.singularId } : {}),
      });
      if (error) throw error;
      const falha = falhaDoResultado(lerResultadoRpc(data));
      if (falha) throw new ErroDeRegra(falha);
      return h.tipo;
    },
    onSuccess: (tipo) => {
      toast.success(`Hierarquia definida como ${tipo}.`);
      invalidar();
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível definir a hierarquia.', 'carteira-lote: definir_hierarquia_cooperativa'),
  });
}

export interface ClienteDaEmpresa {
  id: string;
  vendedor_id: number | null;
  sdr_id: number | null;
  sdr_nome: string | null;
}

/** Registro de cliente da empresa (null quando ainda não existe ou quando o usuário não o enxerga). */
export function useClienteDaEmpresa(companyId: string | null) {
  return useQuery({
    queryKey: [...CARTEIRA_LOTE_KEY, 'cliente-da-empresa', companyId],
    enabled: ehUuid(companyId),
    staleTime: 15_000,
    queryFn: async (): Promise<ClienteDaEmpresa | null> => {
      const { data, error } = await supabase
        .from('customers')
        .select('id, vendedor_id, sdr_id, sdr_nome')
        .eq('company_id', companyId ?? '')
        .is('deleted_at', null)
        .limit(1)
        .maybeSingle();
      if (error) throw error;
      return data;
    },
  });
}

export function useCriarCliente() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: { empresaId: string | null; vendedorId: number | null }) => {
      const c = validarEmpresaCliente(entrada.empresaId, entrada.vendedorId);
      const { data, error } = await supabase.rpc('create_customer', {
        p_company_id: c.empresaId,
        ...(c.vendedorId != null ? { p_vendedor_id: c.vendedorId } : {}),
      });
      if (error) throw error;
      const falha = falhaDoResultado(lerResultadoRpc(data));
      if (falha) throw new ErroDeRegra(falha);
    },
    onSuccess: () => {
      toast.success('Cliente criado para a empresa.');
      void qc.invalidateQueries({ queryKey: [...CARTEIRA_LOTE_KEY, 'cliente-da-empresa'] });
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível criar o cliente.', 'carteira-lote: create_customer'),
  });
}

export function useAtribuirSdr() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: { customerId: string | null; sdrId: number | null; sdrNome: string | null }) => {
      const s = validarSdr(entrada);
      const { data, error } = await supabase.rpc('atribuir_sdr_cliente', {
        p_customer_id: s.customerId,
        p_sdr_id: s.sdrId,
        p_sdr_nome: s.sdrNome,
      });
      if (error) throw error;
      const falha = falhaDoResultado(lerResultadoRpc(data));
      if (falha) throw new ErroDeRegra(falha);
      return s.sdrNome;
    },
    onSuccess: (nome) => {
      toast.success(`SDR ${nome} atribuído ao cliente.`);
      void qc.invalidateQueries({ queryKey: [...CARTEIRA_LOTE_KEY, 'cliente-da-empresa'] });
    },
    onError: (erro) => notificarErro(erro, 'Não foi possível atribuir o SDR.', 'carteira-lote: atribuir_sdr_cliente'),
  });
}
