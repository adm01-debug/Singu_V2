import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import { useActionToast } from '@/hooks/useActionToast';
import { callCarteiraRpc } from '@/lib/carteiraRpc';
import { mensagemErroCarteira, formatarDataBr } from '@/lib/carteiraTextos';
import { CARTEIRA_SELO_KEY } from '@/hooks/useCarteiraSelo';
import {
  AlertaCarteiraSchema,
  MinhaCarteiraLinhaSchema,
  PesquisaRespostaSchema,
  ProtecaoGestorSchema,
  RpcResultadoSchema,
  VagasSchema,
  type AlertaCarteira,
  type MinhaCarteiraLinha,
  type PesquisaResposta,
  type ProtecaoGestor,
  type RpcResultado,
  type Vagas,
} from '@/types/carteira';

export const TAMANHO_PAGINA_CARTEIRA = 50;
export type FiltroCarteira = 'PROTEGIDAS' | 'SAINDO' | 'RECEITA' | 'SEM_CNPJ' | null;

const KEY_LISTA = ['minha-carteira'] as const;
const KEY_VAGAS = ['carteira-vagas'] as const;
const KEY_ALERTAS = ['carteira-alertas'] as const;
const KEY_PROTECOES = ['carteira-protecoes-gestor'] as const;

export function useMinhaCarteiraLista(busca: string, filtro: FiltroCarteira, pagina: number) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY_LISTA, user?.id, busca, filtro, pagina],
    queryFn: async (): Promise<MinhaCarteiraLinha[]> => {
      const data = await callCarteiraRpc('carteira_minha_listar', {
        p_busca: busca.trim() || null,
        p_filtro: filtro,
        p_limit: TAMANHO_PAGINA_CARTEIRA,
        p_offset: pagina * TAMANHO_PAGINA_CARTEIRA,
      });
      return z.array(MinhaCarteiraLinhaSchema).parse(data ?? []);
    },
    enabled: !!user,
    staleTime: 60_000,
    placeholderData: (anterior) => anterior,
  });
}

export function useMinhasVagas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY_VAGAS, user?.id],
    queryFn: async (): Promise<Vagas> => VagasSchema.parse(await callCarteiraRpc('carteira_minhas_vagas')),
    enabled: !!user,
    staleTime: 60_000,
  });
}

export function useAlertasCarteira() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY_ALERTAS, user?.id],
    queryFn: async (): Promise<AlertaCarteira[]> =>
      z.array(AlertaCarteiraSchema).parse((await callCarteiraRpc('carteira_alertas_listar')) ?? []),
    enabled: !!user,
    staleTime: 5 * 60_000,
  });
}

export function useProtecoesGestor(incluirEncerradas: boolean) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY_PROTECOES, user?.id, incluirEncerradas],
    queryFn: async (): Promise<ProtecaoGestor[]> =>
      z.array(ProtecaoGestorSchema).parse(
        (await callCarteiraRpc('carteira_protecoes_listar', { p_incluir_encerradas: incluirEncerradas })) ?? [],
      ),
    enabled: !!user,
    staleTime: 60_000,
  });
}

function useInvalidarCarteira() {
  const qc = useQueryClient();
  return () => {
    for (const key of [KEY_LISTA, KEY_VAGAS, KEY_ALERTAS, KEY_PROTECOES, CARTEIRA_SELO_KEY]) {
      void qc.invalidateQueries({ queryKey: key });
    }
  };
}

/** Proteger / retirar proteção (RPCs carteira_proteger / carteira_desproteger da PR #557). */
export function useProtecaoCarteira() {
  const invalidar = useInvalidarCarteira();
  const toast = useActionToast();

  const proteger = useMutation({
    mutationFn: async (customerId: string): Promise<RpcResultado> =>
      RpcResultadoSchema.parse(await callCarteiraRpc('carteira_proteger', { p_customer_id: customerId })),
    onSuccess: (r) => {
      if (r.status === 'success') {
        toast.success('Empresa protegida', `Não sai no rodízio até ${formatarDataBr(r.expira_em)}` +
          (r.vagas_usadas !== undefined && r.vagas_max !== undefined ? ` · ${r.vagas_usadas}/${r.vagas_max} vagas` : ''));
        invalidar();
      } else {
        toast.error('Não foi possível proteger', mensagemErroCarteira(r.code, r.message));
      }
    },
    onError: (e) => toast.error('Não foi possível proteger', e instanceof Error ? e.message : undefined),
  });

  const desproteger = useMutation({
    mutationFn: async (customerId: string): Promise<RpcResultado> =>
      RpcResultadoSchema.parse(await callCarteiraRpc('carteira_desproteger', { p_customer_id: customerId })),
    onSuccess: (r) => {
      if (r.status === 'success') {
        toast.success('Proteção retirada', 'A vaga foi liberada. Esta empresa não pode ser protegida de novo neste ciclo.');
        invalidar();
      } else {
        toast.error('Não foi possível retirar a proteção', mensagemErroCarteira(r.code, r.message));
      }
    },
    onError: (e) => toast.error('Não foi possível retirar a proteção', e instanceof Error ? e.message : undefined),
  });

  return { proteger, desproteger };
}

/** Pesquisa de existência (só veredito). Cada chamada é registrada e conta no limite de 30/10 min. */
export function usePesquisaExistencia() {
  return useMutation({
    mutationFn: async (termo: string): Promise<PesquisaResposta> =>
      PesquisaRespostaSchema.parse(await callCarteiraRpc('carteira_pesquisar_existencia', { p_termo: termo })),
  });
}
