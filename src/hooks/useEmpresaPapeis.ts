import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useActionToast } from '@/hooks/useActionToast';
import { parseApiError } from '@/lib/errorMessages';

/** Papéis que uma empresa pode ter ao mesmo tempo (migration 20261226200000). */
export const PAPEIS_EMPRESA = ['cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro'] as const;
export type PapelEmpresa = (typeof PAPEIS_EMPRESA)[number];

export const PAPEL_ROTULO: Record<PapelEmpresa, string> = {
  cliente: 'Cliente',
  fornecedor: 'Fornecedor',
  prestador: 'Prestador de serviço',
  transportadora: 'Transportadora',
  parceiro: 'Parceiro',
};

export const SUBTIPO_FORNECEDOR: Record<string, string> = {
  revenda: 'Produtos para revenda',
  suprimentos: 'Suprimentos',
};

const ResultadoSchema = z.object({ status: z.string(), message: z.string().optional() });

export function usePapeisDaEmpresa(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresa-papeis', user?.id, companyId],
    enabled: !!user && !!companyId,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase
        .from('company_roles')
        .select('id, papel, subtipo, iniciado_em, encerrado_em')
        .eq('company_id', companyId)
        .order('iniciado_em', { ascending: false });
      if (error) throw error;
      return data;
    },
  });
}

export function useDefinirPapel(companyId: string) {
  const qc = useQueryClient();
  const toast = useActionToast();
  return useMutation({
    mutationFn: async (args: { papel: PapelEmpresa; ativo: boolean; subtipo?: string }) => {
      const { data, error } = await supabase.rpc('empresa_papel_definir', {
        p_company_id: companyId,
        p_papel: args.papel,
        p_ativo: args.ativo,
        p_subtipo: args.subtipo,
      });
      if (error) throw error;
      const r = ResultadoSchema.parse(data);
      if (r.status !== 'success') throw new Error(r.message ?? 'Não foi possível mudar o papel.');
    },
    onSuccess: (_r, args) => {
      toast.success(args.ativo ? `${PAPEL_ROTULO[args.papel]} salvo` : `${PAPEL_ROTULO[args.papel]} encerrado`);
      void qc.invalidateQueries({ queryKey: ['empresa-papeis'] });
      void qc.invalidateQueries({ queryKey: ['companies'] });
    },
    onError: (e) => toast.error('Não foi possível mudar o papel', e instanceof Error ? e.message : undefined),
  });
}

export function useEmpresasDoContato(contactId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['entity-relationships', 'contato-empresas', user?.id, contactId],
    enabled: !!user && !!contactId,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('contato_empresas', { p_contact_id: contactId });
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useContatosVinculados(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['entity-relationships', 'empresa-contatos', user?.id, companyId],
    enabled: !!user && !!companyId,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('empresa_contatos_vinculados', { p_company_id: companyId });
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useVincularContato(contactId: string) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const toast = useActionToast();
  return useMutation({
    mutationFn: async (args: { companyId: string; cargo: string }) => {
      if (!user) throw new Error('Sua sessão expirou. Entre novamente.');
      const cargo = args.cargo.trim();
      const { error } = await supabase.from('entity_relationships').insert({
        from_type: 'contact',
        from_id: contactId,
        to_type: 'company',
        to_id: args.companyId,
        role: 'employee_of',
        started_at: new Date().toISOString().slice(0, 10),
        metadata: cargo ? { cargo } : {},
        created_by: user.id,
      });
      if (error?.code === '23505') throw new Error('Este contato já está ligado a esta empresa.');
      if (error) throw new Error(parseApiError(error, 'Tente novamente.'));
    },
    onSuccess: () => {
      toast.success('Contato ligado à empresa');
      void qc.invalidateQueries({ queryKey: ['entity-relationships'] });
    },
    onError: (e) => toast.error('Não foi possível ligar o contato', e instanceof Error ? e.message : undefined),
  });
}
