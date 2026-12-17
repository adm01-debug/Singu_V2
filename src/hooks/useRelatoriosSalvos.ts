/**
 * `custom_reports` com as duas funções que o cliente pode chamar.
 *
 * Medido em produção: `get_available_reports` e `save_custom_report` têm EXECUTE para
 * `authenticated`; `run_custom_report` não tem, e recusa qualquer chamada com `auth.uid()`
 * preenchido. A tabela tem as quatro policies por dono (`custom_reports_select` também
 * libera `is_public`), e `authenticated` tem SELECT/INSERT/UPDATE/DELETE.
 *
 * Por isso: salvar vai pela função (que já grava `user_id` e devolve o id), e alterar e
 * apagar vão pela tabela, onde a policy do dono resolve.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import {
  atualizarRelacionamento,
  chamarRpcRelacionamento,
  lerRelacionamento,
  removerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  montarQueryConfig,
  problemasDoRelatorio,
  relatorioDisponivelSchema,
  COLUNAS_DO_RESULTADO,
  type EntradaDeRelatorio,
  type RelatorioDisponivel,
} from '@/types/relatoriosSalvos';

const CHAVE = 'relatorios-salvos';

/** Os meus mais os públicos, com o nome de quem criou — é o que a função devolve. */
export function useRelatoriosDisponiveis() {
  const { user } = useAuth();
  return useQuery<RelatorioDisponivel[]>({
    queryKey: [CHAVE, user?.id],
    enabled: Boolean(user?.id),
    retry: false,
    staleTime: 60_000,
    queryFn: async () => {
      const dados = await chamarRpcRelacionamento('get_available_reports', {
        p_user_id: user!.id,
      });
      return z.array(relatorioDisponivelSchema).parse(dados ?? []);
    },
  });
}

/** O `query_config` salvo de um relatório, para a lista dizer o que ele recorta. */
export function useFiltrosDosRelatorios() {
  const { user } = useAuth();
  return useQuery<Record<string, unknown>>({
    queryKey: [CHAVE, 'filtros', user?.id],
    enabled: Boolean(user?.id),
    retry: false,
    staleTime: 60_000,
    queryFn: async () => {
      const linhas = await lerRelacionamento('custom_reports', {
        colunas: 'id, query_config',
        ordenarPor: 'created_at',
      });
      const mapa: Record<string, unknown> = {};
      for (const linha of linhas) {
        const obj = linha as { id?: unknown; query_config?: unknown };
        if (typeof obj.id === 'string') mapa[obj.id] = obj.query_config;
      }
      return mapa;
    },
  });
}

export function useSalvarRelatorio() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaDeRelatorio): Promise<string> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const problemas = problemasDoRelatorio(entrada);
      if (problemas.length > 0) throw new Error(problemas[0]);
      const id = await chamarRpcRelacionamento('save_custom_report', {
        p_name: entrada.name.trim(),
        p_description: entrada.description.trim() || null,
        p_report_type: entrada.report_type,
        p_query_config: montarQueryConfig(entrada),
        // As colunas do resultado são fixas no corpo da função; guardar a lista deixa
        // registrado o que aquele relatório devolve quando for executado.
        p_columns: [...COLUNAS_DO_RESULTADO],
        p_is_public: entrada.is_public,
        p_user_id: user.id,
      });
      return z.string().parse(id);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
    },
  });
}

export function useAtualizarRelatorio() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (args: { id: string; entrada: EntradaDeRelatorio }): Promise<void> => {
      const problemas = problemasDoRelatorio(args.entrada);
      if (problemas.length > 0) throw new Error(problemas[0]);
      const atualizado = await atualizarRelacionamento('custom_reports', args.id, {
        name: args.entrada.name.trim(),
        description: args.entrada.description.trim() || null,
        report_type: args.entrada.report_type,
        query_config: montarQueryConfig(args.entrada),
        is_public: args.entrada.is_public,
        updated_at: new Date().toISOString(),
      });
      // A policy de UPDATE só casa com o dono (ou admin): fora dela o banco não altera nada
      // e não devolve erro, então a linha vazia é o sinal de que a edição não valeu.
      if (!atualizado) throw new Error('Só quem criou o relatório pode alterá-lo.');
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
    },
  });
}

export function useRemoverRelatorio() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (id: string): Promise<void> => {
      await removerRelacionamento('custom_reports', id);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
    },
  });
}
