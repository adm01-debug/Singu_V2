/**
 * Painel do barramento de eventos (outbox/inbox do kit promo-tarefas).
 *
 * Toda leitura e toda escrita passa por uma das 7 funções `eventos_*` criadas em
 * supabase/migrations/20261209120000_barramento_painel_rpc.sql. Nenhuma delas é
 * `.from('outbox')`: as tabelas do barramento não têm privilégio para `authenticated`
 * (medido: 16 asserções em B1/B2 da bateria local), então a única porta é a RPC —
 * e cada RPC exige papel admin na primeira linha do corpo.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { useAuth } from '@/hooks/useAuth';
import { useIsAdmin } from '@/hooks/useIsAdmin';

/*
 * O erro sobe como ErroDeRegra (convenção de src/lib/erroDeRegra.ts) porque as 7
 * funções já escrevem a mensagem em português para o operador: 'barramento: somente
 * admin' (42501) e as recusas de regra (22023). Não há nada a traduzir na UI.
 */

/**
 * Os cinco estados que `outbox_entregas.status` aceita (o resto a RPC recusa com 22023).
 * 'erro' (kit 0.15.5) = falhou e espera a próxima tentativa.
 */
export const STATUS_ENTREGA = ['pendente', 'enviando', 'erro', 'entregue', 'morto'] as const;
export type StatusEntrega = (typeof STATUS_ENTREGA)[number];

/** Teto que a própria função aplica (`LIMIT LEAST(GREATEST(...),500)`); espelhado aqui. */
export const TETO_LINHAS = 500;

export interface ResumoBarramento {
  destinos_total: number;
  destinos_ativos: number;
  eventos_total: number;
  saida_pendente: number;
  saida_enviando: number;
  saida_entregue: number;
  saida_morta: number;
  atraso_minutos: number;
  ultima_entrega_em: string | null;
  entrada_total: number;
  entrada_processada: number;
  entrada_pendente: number;
  medido_em: string;
}

export interface DestinoBarramento {
  nome: string;
  url: string;
  tipos: string[];
  segredo_env: string;
  ativo: boolean;
  max_tentativas: number;
  criado_em: string;
  pendentes: number;
  entregues: number;
  mortos: number;
  ultima_entrega_em: string | null;
  ultimo_erro: string | null;
}

export interface EntregaBarramento {
  evento_id: string;
  destino: string;
  status: string;
  tentativas: number;
  proxima_tentativa_em: string;
  reservado_em: string | null;
  entregue_em: string | null;
  ultimo_erro: string | null;
  tipo: string;
  origem: string;
  ocorrido_em: string;
}

export interface EventoRecebido {
  evento_id: string;
  tipo: string;
  origem: string;
  ocorrido_em: string;
  recebido_em: string;
  processado_em: string | null;
}

export interface DestinoParaSalvar {
  nome: string;
  url: string;
  tipos: string[];
  segredo_env: string;
  ativo?: boolean;
  max_tentativas?: number;
}

/** Toda chave começa com 'barramento' para que uma invalidação só alcance este painel. */
export const CHAVES_BARRAMENTO = {
  resumo: ['barramento', 'resumo'] as const,
  destinos: ['barramento', 'destinos'] as const,
  fila: (status: StatusEntrega | 'todos', limite: number) =>
    ['barramento', 'fila', status, limite] as const,
  entrada: (pendentes: boolean, limite: number) =>
    ['barramento', 'entrada', pendentes, limite] as const,
};

function limitar(limite: number) {
  return Math.min(Math.max(Math.trunc(limite) || 1, 1), TETO_LINHAS);
}

export function useResumoBarramento() {
  const { user } = useAuth();
  const { isAdmin } = useIsAdmin();

  return useQuery({
    queryKey: CHAVES_BARRAMENTO.resumo,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('eventos_painel_resumo');
      if (error) throw new ErroDeRegra(error.message);
      return data as unknown as ResumoBarramento;
    },
    enabled: !!user && isAdmin,
    refetchInterval: 30_000,
  });
}

export function useDestinosBarramento() {
  const { user } = useAuth();
  const { isAdmin } = useIsAdmin();

  return useQuery({
    queryKey: CHAVES_BARRAMENTO.destinos,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('eventos_painel_destinos');
      if (error) throw new ErroDeRegra(error.message);
      return (data ?? []) as DestinoBarramento[];
    },
    enabled: !!user && isAdmin,
  });
}

export function useFilaBarramento(status: StatusEntrega | 'todos' = 'todos', limite = 100) {
  const { user } = useAuth();
  const { isAdmin } = useIsAdmin();

  return useQuery({
    queryKey: CHAVES_BARRAMENTO.fila(status, limite),
    queryFn: async () => {
      const { data, error } = await supabase.rpc('eventos_painel_fila', {
        p_status: status === 'todos' ? undefined : status,
        p_limite: limitar(limite),
      });
      if (error) throw new ErroDeRegra(error.message);
      return (data ?? []) as EntregaBarramento[];
    },
    enabled: !!user && isAdmin,
  });
}

export function useEntradaBarramento(pendentes = false, limite = 100) {
  const { user } = useAuth();
  const { isAdmin } = useIsAdmin();

  return useQuery({
    queryKey: CHAVES_BARRAMENTO.entrada(pendentes, limite),
    queryFn: async () => {
      const { data, error } = await supabase.rpc('eventos_painel_entrada', {
        p_pendentes: pendentes,
        p_limite: limitar(limite),
      });
      if (error) throw new ErroDeRegra(error.message);
      return (data ?? []) as EventoRecebido[];
    },
    enabled: !!user && isAdmin,
  });
}

/** Invalida só o painel: o resto do cache do app não é tocado. */
export function useInvalidarBarramento() {
  const qc = useQueryClient();
  return () => qc.invalidateQueries({ queryKey: ['barramento'] });
}

export function useReenfileirarEntrega() {
  const invalidar = useInvalidarBarramento();

  return useMutation({
    mutationFn: async ({ evento_id, destino }: { evento_id: string; destino: string }) => {
      const { data, error } = await supabase.rpc('eventos_painel_reenfileirar', {
        p_evento_id: evento_id,
        p_destino: destino,
      });
      if (error) throw new ErroDeRegra(error.message);
      return data as string;
    },
    onSuccess: () => invalidar(),
  });
}

export function useSalvarDestino() {
  const invalidar = useInvalidarBarramento();

  return useMutation({
    mutationFn: async (destino: DestinoParaSalvar) => {
      const { data, error } = await supabase.rpc('eventos_painel_destino_salvar', {
        p_nome: destino.nome,
        p_url: destino.url,
        p_tipos: destino.tipos,
        p_segredo_env: destino.segredo_env,
        p_ativo: destino.ativo ?? true,
        p_max_tentativas: destino.max_tentativas ?? 8,
      });
      if (error) throw new ErroDeRegra(error.message);
      return data as string;
    },
    onSuccess: () => invalidar(),
  });
}

export function useAtivarDestino() {
  const invalidar = useInvalidarBarramento();

  return useMutation({
    mutationFn: async ({ nome, ativo }: { nome: string; ativo: boolean }) => {
      const { data, error } = await supabase.rpc('eventos_painel_destino_ativar', {
        p_nome: nome,
        p_ativo: ativo,
      });
      if (error) throw new ErroDeRegra(error.message);
      return data as boolean;
    },
    onSuccess: () => invalidar(),
  });
}
