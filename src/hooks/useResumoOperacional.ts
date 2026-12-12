/**
 * `get_notification_summary` e `generate_daily_digest`, as duas funções de resumo do dia que
 * existiam no banco sem nenhum chamador e falhavam com 42703 (consertadas em 20261209160000).
 *
 * `generate_daily_digest` GRAVA: insere uma linha em `digest_history` e devolve o id. É
 * mutação, não consulta — por isso nunca roda sozinha ao abrir a tela. Quem decide gerar é a
 * pessoa, no botão. `digest_history` também nunca tinha leitor: a lista abaixo é o primeiro.
 *
 * Ambas exigem `assert_self_user_id`, então só respondem sobre o próprio usuário.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import { chamarRpcRelacionamento, lerRelacionamento } from '@/lib/relacionamentoDb';
import {
  resumoDiarioSchema,
  resumoNotificacoesSchema,
  type ResumoDiario,
  type ResumoNotificacoes,
} from '@/types/gatilhos';

const CHAVE = 'resumo-operacional';

/**
 * Função que devolve TABLE chega como lista de uma linha.
 * Sem linha nenhuma devolve null em vez de zeros: zero é um número medido, ausência não é.
 */
export function useResumoDeNotificacoes() {
  const { user } = useAuth();
  return useQuery<ResumoNotificacoes | null>({
    queryKey: [CHAVE, 'notificacoes', user?.id ?? null],
    enabled: Boolean(user?.id),
    retry: false,
    staleTime: 60 * 1000,
    queryFn: async () => {
      const dados = await chamarRpcRelacionamento('get_notification_summary', {
        p_user_id: user?.id,
      });
      const linhas = z.array(z.unknown()).parse(dados ?? []);
      if (linhas.length === 0) return null;
      return resumoNotificacoesSchema.parse(linhas[0]);
    },
  });
}

/** Os resumos já gerados, do mais novo para o mais velho. */
export function useResumosDiarios(limite = 7) {
  const { user } = useAuth();
  return useQuery<ResumoDiario[]>({
    queryKey: [CHAVE, 'historico', user?.id ?? null, limite],
    enabled: Boolean(user?.id),
    queryFn: async () => {
      const linhas = await lerRelacionamento('digest_history', {
        filtros: [{ coluna: 'user_id', valor: user?.id }],
        ordenarPor: 'created_at',
        limite,
      });
      return z.array(resumoDiarioSchema).parse(linhas);
    },
  });
}

/**
 * Gera o resumo das últimas 24 h. A função mede sozinha (interações, contatos novos,
 * follow-ups feitos e pendentes) e escreve os destaques e os alertas que ela mesma decide.
 * Nada é calculado aqui — a regra é do banco.
 */
export function useGerarResumoDiario() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (): Promise<string> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const id = await chamarRpcRelacionamento('generate_daily_digest', { p_user_id: user.id });
      return z.string().parse(id);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE, 'historico', user?.id ?? null] });
      void queryClient.invalidateQueries({ queryKey: [CHAVE, 'notificacoes', user?.id ?? null] });
    },
  });
}
