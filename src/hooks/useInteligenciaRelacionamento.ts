/**
 * As quatro funções de inteligência do contato que existiam no banco sem nenhum chamador:
 * `calculate_client_health_score`, `generate_rapport_suggestions`,
 * `generate_pre_contact_briefing` e `get_adapted_script`.
 *
 * A regra de negócio é toda do banco (pesos do health score, dicas por perfil DISC, escolha da
 * versão do script). Estes hooks não recalculam nada: chamam, validam o retorno e devolvem.
 * Duas delas gravam — o health score atualiza `contacts.relationship_score` e o briefing
 * insere em `pre_contact_briefings` — então são mutações, não consultas.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import { chamarRpcRelacionamento } from '@/lib/relacionamentoDb';
import { parseApiError } from '@/lib/errorMessages';
import {
  briefingSchema,
  healthScoreSchema,
  sugestaoRapportSchema,
  type Briefing,
  type HealthScore,
  type SugestaoRapport,
  type TipoContatoPlanejado,
} from '@/types/relacionamento';

/** Função que devolve TABLE chega pelo PostgREST como lista; estas devolvem uma linha só. */
function primeira<T>(schema: z.ZodType<T>, dados: unknown): T | null {
  const linhas = z.array(z.unknown()).parse(dados);
  if (linhas.length === 0) return null;
  return schema.parse(linhas[0]);
}

/**
 * `calculate_client_health_score` também grava: atualiza `contacts.relationship_score`.
 * Por isso invalida as consultas do contato — sem isso o cabeçalho segue mostrando o score
 * velho até a próxima navegação.
 */
export function useCalcularHealthScore(contatoId: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (): Promise<HealthScore | null> =>
      primeira(
        healthScoreSchema,
        await chamarRpcRelacionamento('calculate_client_health_score', { p_contact_id: contatoId }),
      ),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['contact', contatoId] });
      void queryClient.invalidateQueries({ queryKey: ['contact-360', contatoId] });
      void queryClient.invalidateQueries({ queryKey: ['satisfaction-trend', contatoId] });
    },
  });
}

/**
 * Sugestões de rapport. Só lê (estilo de comunicação vigente, interesses ativos e o último
 * score de rapport), então pode ser consulta. Devolve padrões quando não há dado registrado —
 * é isso que a tela precisa mostrar como "ainda não há o que espelhar".
 */
export function useSugestoesRapport(contatoId: string | undefined) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['rapport-sugestoes', contatoId, user?.id],
    enabled: Boolean(contatoId && user?.id),
    queryFn: async (): Promise<SugestaoRapport | null> =>
      primeira(
        sugestaoRapportSchema,
        await chamarRpcRelacionamento('generate_rapport_suggestions', {
          p_user_id: user?.id,
          p_contact_id: contatoId,
        }),
      ),
    staleTime: 5 * 60 * 1000,
  });
}

/**
 * Briefing pré-contato. Grava uma linha em `pre_contact_briefings` a cada chamada, de
 * propósito: é o registro de como o vendedor foi preparado naquela data. Por isso é mutação,
 * e a lista de briefings do contato é invalidada depois.
 */
export function useGerarBriefing(contatoId: string) {
  const queryClient = useQueryClient();
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (tipo: TipoContatoPlanejado): Promise<Briefing | null> =>
      primeira(
        briefingSchema,
        await chamarRpcRelacionamento('generate_pre_contact_briefing', {
          p_contact_id: contatoId,
          p_contact_type: tipo,
          p_user_id: user?.id,
        }),
      ),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['briefings', contatoId] });
    },
  });
}

const trechoScriptSchema = z.object({
  script_name: z.string().nullable(),
  section_name: z.string().nullable(),
  section_order: z.number().nullable(),
  adapted_content: z.string().nullable(),
  delivery_tips: z.array(z.string()).nullable(),
  estimated_duration: z.number().nullable(),
});
export type TrechoScript = z.infer<typeof trechoScriptSchema>;

/**
 * Script de vendas adaptado ao contato: a função escolhe, seção por seção, a versão do perfil
 * DISC; se o contato não tem DISC, cai para a versão VAK; sem nenhum dos dois, usa o texto
 * padrão. Sem avaliação DISC registrada, portanto, o script sai genérico — é o que faz o
 * formulário de DISC desta mesma entrega valer a pena.
 */
export function useScriptAdaptado(scriptId: string | undefined, contatoId: string | undefined) {
  return useQuery({
    queryKey: ['script-adaptado', scriptId, contatoId],
    enabled: Boolean(scriptId && contatoId),
    queryFn: async (): Promise<TrechoScript[]> =>
      z.array(trechoScriptSchema).parse(
        await chamarRpcRelacionamento('get_adapted_script', {
          p_script_id: scriptId,
          p_contact_id: contatoId,
        }),
      ),
  });
}

/**
 * As funções do motor recusam com mensagem própria em português (`assert_contact_access` e
 * `assert_self_user_id` usam `insufficient_privilege`). Mostra o motivo do banco quando ele é
 * da regra; qualquer outro erro passa pelo sanitizador.
 */
export function mensagemDeErroRelacionamento(erro: unknown): string {
  const obj = (erro ?? {}) as { code?: unknown; message?: unknown };
  // PGRST202 = o PostgREST nao encontrou a funcao no schema cacheado; 42883 = o Postgres
  // nao a encontrou. Acontece com `fn_listar_colegas` enquanto 20261209170000 nao for
  // aplicada em producao. Dizer "ainda nao liberado" e honesto; "erro inesperado" nao.
  if (obj.code === 'PGRST202' || obj.code === '42883') {
    return 'Este recurso ainda não foi liberado no banco. Fale com quem administra o sistema.';
  }
  if (obj.code === '42501' && typeof obj.message === 'string') {
    // Falta o GRANT EXECUTE: a função existe mas `authenticated` não pode chamar.
    // Acontece com as quatro consertadas em 20261209160000 enquanto a migration não
    // for aplicada em produção. Dizer isso é mais útil que "permissão negada".
    if (obj.message.includes('permission denied for function')) {
      return 'Este recurso ainda não foi liberado no banco. Fale com quem administra o sistema.';
    }
    if (obj.message.includes('does not belong to the current user')) {
      return 'Este contato não é da sua carteira.';
    }
    if (obj.message.includes('on behalf of another user')) {
      return 'Não é possível executar em nome de outro usuário.';
    }
    return 'Permissão negada para esta operação.';
  }
  return parseApiError(erro, 'Não foi possível concluir. Tente novamente.');
}
