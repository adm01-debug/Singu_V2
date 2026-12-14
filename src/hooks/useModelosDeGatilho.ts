/**
 * CRUD de `trigger_templates` — 14 colunas, 0 linhas, nenhum leitor antes desta fatia.
 *
 * O que a RLS medida permite hoje, sem migration nenhuma:
 *  - SELECT: `trigger_templates_select` e `trigger_templates_read_authenticated`, ambas
 *    `USING true` — todo mundo autenticado lê todos os modelos (é catálogo compartilhado).
 *  - INSERT: `trigger_templates_insert_own` exige `created_by = auth.uid()` no WITH CHECK.
 *    Por isso o insert manda `created_by` explicitamente: sem ele, 42501.
 *  - UPDATE/DELETE: `*_own` permite o autor ou admin.
 *
 * Então qualquer vendedor cria seus modelos e todos aproveitam, mas só o autor (ou admin)
 * altera os dele. É o desenho que estava na tabela; o código só passou a usá-lo.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import {
  atualizarRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
  removerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  modeloDeGatilhoSchema,
  problemasDoModelo,
  type EntradaDeModelo,
  type ModeloDeGatilho,
} from '@/types/gatilhos';

const CHAVE = 'modelos-de-gatilho';

const COLUNAS =
  'id, trigger_type_id, template_type, title, content, trigger_application, best_for, combine_with, is_active, success_rate, usage_count, created_by, created_at';

/** Todos os modelos, mais novos primeiro. A tela agrupa por gatilho. */
export function useModelosDeGatilho() {
  return useQuery<ModeloDeGatilho[]>({
    queryKey: [CHAVE],
    staleTime: 2 * 60 * 1000,
    queryFn: async () => {
      const linhas = await lerRelacionamento('trigger_templates', {
        colunas: COLUNAS,
        ordenarPor: 'created_at',
      });
      return z.array(modeloDeGatilhoSchema).parse(linhas);
    },
  });
}

/** Um modelo pelo id — é o que `suggest_triggers_for_contact` devolve em `suggested_template_id`. */
export function useModeloDeGatilho(id: string | null | undefined) {
  return useQuery<ModeloDeGatilho | null>({
    queryKey: [CHAVE, id],
    enabled: Boolean(id),
    staleTime: 2 * 60 * 1000,
    queryFn: async () => {
      const linhas = await lerRelacionamento('trigger_templates', {
        colunas: COLUNAS,
        filtros: [{ coluna: 'id', valor: id }],
        limite: 1,
      });
      if (linhas.length === 0) return null;
      return modeloDeGatilhoSchema.parse(linhas[0]);
    },
  });
}

function registroDaEntrada(entrada: EntradaDeModelo): Record<string, unknown> {
  return {
    trigger_type_id: entrada.trigger_type_id,
    template_type: entrada.template_type,
    title: entrada.title.trim(),
    content: entrada.content.trim(),
    trigger_application: entrada.trigger_application.trim() || null,
    best_for: entrada.best_for,
    combine_with: entrada.combine_with,
    success_rate: entrada.success_rate,
    is_active: entrada.is_active,
  };
}

export function useCriarModeloDeGatilho() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaDeModelo): Promise<ModeloDeGatilho> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const problemas = problemasDoModelo(entrada);
      if (problemas.length > 0) throw new Error(problemas[0]);
      const criado = await inserirRelacionamento('trigger_templates', {
        ...registroDaEntrada(entrada),
        // Exigido pelo WITH CHECK de trigger_templates_insert_own.
        created_by: user.id,
      });
      return modeloDeGatilhoSchema.parse(criado);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
      // Chave real de `useSugestoesDeGatilho`: ['gatilhos-medidos','sugestoes',contatoId,contexto].
      // O prefixo sozinho basta para o TanStack invalidar todas as variacoes.
      void queryClient.invalidateQueries({ queryKey: ['gatilhos-medidos', 'sugestoes'] });
    },
  });
}

export function useAtualizarModeloDeGatilho() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (args: { id: string; entrada: EntradaDeModelo }): Promise<ModeloDeGatilho> => {
      const problemas = problemasDoModelo(args.entrada);
      if (problemas.length > 0) throw new Error(problemas[0]);
      const salvo = await atualizarRelacionamento('trigger_templates', args.id, {
        ...registroDaEntrada(args.entrada),
        updated_at: new Date().toISOString(),
      });
      return modeloDeGatilhoSchema.parse(salvo);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
      // Chave real de `useSugestoesDeGatilho`: ['gatilhos-medidos','sugestoes',contatoId,contexto].
      // O prefixo sozinho basta para o TanStack invalidar todas as variacoes.
      void queryClient.invalidateQueries({ queryKey: ['gatilhos-medidos', 'sugestoes'] });
    },
  });
}

/** Ligar/desligar sem abrir o formulário: é o botão que a sugestão sente na hora. */
export function useAlternarModeloDeGatilho() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (args: { id: string; ativo: boolean }): Promise<void> => {
      await atualizarRelacionamento('trigger_templates', args.id, {
        is_active: args.ativo,
        updated_at: new Date().toISOString(),
      });
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
      // Chave real de `useSugestoesDeGatilho`: ['gatilhos-medidos','sugestoes',contatoId,contexto].
      // O prefixo sozinho basta para o TanStack invalidar todas as variacoes.
      void queryClient.invalidateQueries({ queryKey: ['gatilhos-medidos', 'sugestoes'] });
    },
  });
}

export function useRemoverModeloDeGatilho() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (id: string): Promise<void> => {
      await removerRelacionamento('trigger_templates', id);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
      // Chave real de `useSugestoesDeGatilho`: ['gatilhos-medidos','sugestoes',contatoId,contexto].
      // O prefixo sozinho basta para o TanStack invalidar todas as variacoes.
      void queryClient.invalidateQueries({ queryKey: ['gatilhos-medidos', 'sugestoes'] });
    },
  });
}
