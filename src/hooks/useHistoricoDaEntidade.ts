/**
 * Porta de entrada de `get_entity_history` e `compare_entity_versions` — as duas tinham
 * EXECUTE para `authenticated` e nenhum chamador.
 *
 * Elas leem `entity_change_logs` (0 linhas, sem escritor possível) em vez de `audit_log` (o
 * log vivo). A migration 20261209180000 corrige isso, e NÃO está aplicada em produção.
 *
 * Para a tela não nascer morta, a leitura tem um desvio explícito: chama a função primeiro e,
 * se ela voltar vazia, lê `audit_log` direto, com o mesmo mapeamento de colunas, e devolve
 * `viaLogDireto: true` — o cartão diz isso na tela. Quando a migration for aplicada, a
 * função passa a responder e o desvio deixa de ser usado; aí estas ~15 linhas saem em um
 * commit só. A RLS é a mesma nos dois caminhos (as funções são SECURITY INVOKER), então o
 * desvio não mostra nada que a função esconderia.
 */
import { useMutation, useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { chamarRpcRelacionamento, lerRelacionamento } from '@/lib/relacionamentoDb';
import {
  comparacaoSchema,
  versaoDaEntidadeSchema,
  type Comparacao,
  type VersaoDaEntidade,
} from '@/types/historicoEntidade';

const CHAVE = 'historico-entidade';

export interface HistoricoDaEntidade {
  versoes: VersaoDaEntidade[];
  viaLogDireto: boolean;
}

/** `audit_log` → o mesmo formato que a função devolve. */
function daLinhaDoLog(linha: unknown): VersaoDaEntidade {
  const obj = linha as Record<string, unknown>;
  return versaoDaEntidadeSchema.parse({
    log_id: obj.id,
    action: obj.action ?? null,
    changed_fields: Array.isArray(obj.changed_fields) ? obj.changed_fields : null,
    old_value: obj.old_data ?? null,
    new_value: obj.new_data ?? null,
    // A função resolve o nome por LEFT JOIN em profiles; aqui fica nulo e a tela mostra
    // "processo do sistema ou outro usuário", sem inventar nome.
    changed_by: null,
    changed_at: obj.created_at ?? null,
  });
}

export function useHistoricoDaEntidade(
  entityType: string,
  entityId: string,
  limite = 20,
) {
  return useQuery<HistoricoDaEntidade>({
    queryKey: [CHAVE, entityType, entityId, limite],
    enabled: Boolean(entityType && entityId),
    retry: false,
    staleTime: 60_000,
    queryFn: async () => {
      const dados = await chamarRpcRelacionamento('get_entity_history', {
        p_entity_type: entityType,
        p_entity_id: entityId,
        p_limit: limite,
      });
      const pelaFuncao = z.array(versaoDaEntidadeSchema).parse(dados ?? []);
      if (pelaFuncao.length > 0) return { versoes: pelaFuncao, viaLogDireto: false };

      const linhas = await lerRelacionamento('audit_log', {
        colunas: 'id, action, changed_fields, old_data, new_data, created_at',
        filtros: [
          { coluna: 'entity_type', valor: entityType },
          { coluna: 'entity_id', valor: entityId },
        ],
        ordenarPor: 'created_at',
        limite,
      });
      return { versoes: linhas.map(daLinhaDoLog), viaLogDireto: linhas.length > 0 };
    },
  });
}

export function useCompararVersoes() {
  return useMutation({
    mutationFn: async (args: {
      entityType: string;
      entityId: string;
      versao1: string;
      versao2: string;
    }): Promise<Comparacao> => {
      const dados = await chamarRpcRelacionamento('compare_entity_versions', {
        p_entity_type: args.entityType,
        p_entity_id: args.entityId,
        p_version1_id: args.versao1,
        p_version2_id: args.versao2,
      });
      const comparacao = comparacaoSchema.parse(dados ?? {});
      if (comparacao.error) throw new Error('Não foi possível comparar: versão não encontrada.');
      if (comparacao.version1 && comparacao.version2) return comparacao;

      // Mesmo desvio da leitura: enquanto a função olha a tabela vazia, as duas versões vêm
      // do log vivo e a comparação é feita aqui, com a regra idêntica à da função corrigida.
      const linhas = await lerRelacionamento('audit_log', {
        colunas: 'id, action, new_data, created_at',
        filtros: [{ coluna: 'entity_type', valor: args.entityType }, { coluna: 'entity_id', valor: args.entityId }],
        ordenarPor: 'created_at',
      });
      const porId = new Map<string, Record<string, unknown>>();
      for (const linha of linhas) {
        const obj = linha as Record<string, unknown>;
        if (typeof obj.id === 'string') porId.set(obj.id, obj);
      }
      const a = porId.get(args.versao1);
      const b = porId.get(args.versao2);
      if (!a || !b) throw new Error('Não foi possível comparar: versão não encontrada.');
      return {
        entity_type: args.entityType,
        entity_id: args.entityId,
        version1: {
          id: args.versao1,
          action: (a.action as string | null) ?? null,
          data: a.new_data ?? null,
          date: (a.created_at as string | null) ?? null,
        },
        version2: {
          id: args.versao2,
          action: (b.action as string | null) ?? null,
          data: b.new_data ?? null,
          date: (b.created_at as string | null) ?? null,
        },
      };
    },
  });
}
