import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import { useActionToast } from '@/hooks/useActionToast';
import { callCarteiraRpc } from '@/lib/carteiraRpc';
import { mensagemErroCarteira } from '@/lib/carteiraTextos';
import { RpcResultadoSchema, ValidacaoIcSchema, type RpcResultado, type ValidacaoIc } from '@/types/carteira';

const KEY_FILA = ['fila-ic'] as const;

/** Fila da Inteligência Comercial (ic_fila_listar: IC, gestor e admin; outros recebem lista vazia). */
export function useFilaIc(incluirDecididas: boolean) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY_FILA, user?.id, incluirDecididas],
    queryFn: async (): Promise<ValidacaoIc[]> =>
      z.array(ValidacaoIcSchema).parse(
        (await callCarteiraRpc('ic_fila_listar', { p_incluir_decididas: incluirDecididas })) ?? [],
      ),
    enabled: !!user,
    staleTime: 30_000,
    refetchOnWindowFocus: true,
  });
}

/** Aprovar / reprovar (ic_aprovar / ic_reprovar da PR #557: só IC ou admin decidem). */
export function useDecisaoIc() {
  const qc = useQueryClient();
  const toast = useActionToast();
  const aoTerminar = (titulo: string, erroTitulo: string) => (r: RpcResultado) => {
    if (r.status === 'success') {
      toast.success(titulo);
      void qc.invalidateQueries({ queryKey: KEY_FILA });
    } else {
      toast.error(erroTitulo, mensagemErroCarteira(r.code, r.message));
      if (r.code === 'VALIDACAO_JA_DECIDIDA') void qc.invalidateQueries({ queryKey: KEY_FILA });
    }
  };

  const aprovar = useMutation({
    mutationFn: async (validacaoId: string) =>
      RpcResultadoSchema.parse(await callCarteiraRpc('ic_aprovar', { p_validacao_id: validacaoId })),
    onSuccess: aoTerminar('Empresa aprovada: entra no rodízio normal', 'Não foi possível aprovar'),
    onError: (e) => toast.error('Não foi possível aprovar', e instanceof Error ? e.message : undefined),
  });

  const reprovar = useMutation({
    mutationFn: async ({ validacaoId, motivo }: { validacaoId: string; motivo: string }) =>
      RpcResultadoSchema.parse(await callCarteiraRpc('ic_reprovar', { p_validacao_id: validacaoId, p_motivo: motivo })),
    onSuccess: aoTerminar('Empresa reprovada: saiu da carteira e do rodízio', 'Não foi possível reprovar'),
    onError: (e) => toast.error('Não foi possível reprovar', e instanceof Error ? e.message : undefined),
  });

  return { aprovar, reprovar };
}
