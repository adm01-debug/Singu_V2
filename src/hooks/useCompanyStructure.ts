import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

/** Regra de negócio: uma empresa não pode ser matriz de si mesma e a matriz precisa ser escolhida. */
export function validarMatriz(companyId: string, matrizId: string): string | null {
  if (!matrizId) return 'Escolha a empresa matriz.';
  if (matrizId === companyId) return 'Uma empresa não pode ser filial de si mesma.';
  return null;
}

export function validarGrupo(grupoId: string, atual: string | null): string | null {
  if (!grupoId) return 'Escolha o grupo econômico.';
  if (grupoId === atual) return 'A empresa já pertence a este grupo.';
  return null;
}

interface ResultadoStatus { status?: string; message?: string }
function checar(data: unknown, error: { message: string } | null): void {
  if (error) throw new Error(error.message);
  const r = (data ?? {}) as ResultadoStatus;
  if (r.status === 'error') throw new Error(r.message ?? 'Operação recusada pelo banco.');
}

export function useEstruturaEmpresa(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresa-estrutura', companyId, user?.id],
    enabled: !!user && !!companyId,
    queryFn: async () => {
      const { data, error } = await supabase.from('companies')
        .select('grupo_economico_id, matriz_id').eq('id', companyId).maybeSingle();
      if (error) throw error;
      return { grupoId: data?.grupo_economico_id ?? null, matrizId: data?.matriz_id ?? null };
    },
  });
}

export function useGruposEconomicos(enabled: boolean) {
  return useQuery({
    queryKey: ['grupos-economicos-lista'],
    enabled,
    staleTime: 10 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('grupos_economicos').select('id, nome').order('nome').limit(500);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useAcoesEstrutura(companyId: string) {
  const qc = useQueryClient();
  const refresh = () => {
    void qc.invalidateQueries({ queryKey: ['empresa-estrutura', companyId] });
    void qc.invalidateQueries({ queryKey: ['companies'] });
  };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[estrutura] falha ao ${acao}`, e);
    toast.error(e instanceof Error ? e.message : `Não foi possível ${acao}.`);
  };

  const vincularGrupo = useMutation({
    mutationFn: async (grupoId: string) => {
      const r = await supabase.rpc('vincular_empresa_grupo', { p_company_id: companyId, p_grupo_id: grupoId });
      checar(r.data, r.error);
    },
    onSuccess: () => { toast.success('Empresa vinculada ao grupo.'); refresh(); },
    onError: falha('vincular ao grupo'),
  });

  const definirFilial = useMutation({
    mutationFn: async (matrizId: string) => {
      const erro = validarMatriz(companyId, matrizId);
      if (erro) throw new Error(erro);
      const r = await supabase.rpc('definir_como_filial', { p_filial_id: companyId, p_matriz_id: matrizId });
      checar(r.data, r.error);
    },
    onSuccess: () => { toast.success('Empresa definida como filial.'); refresh(); },
    onError: falha('definir como filial'),
  });

  return { vincularGrupo, definirFilial };
}
