import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useActionToast } from '@/hooks/useActionToast';

/**
 * Fila de revisão dos casos duvidosos (migration 20261231121500). As RPCs ainda não estão nos tipos
 * gerados (`@/integrations/supabase/types`, que outros chats também editam): o cast fica isolado aqui e
 * o retorno é validado com Zod. Ler: admin, gestor e Inteligência Comercial (os demais recebem lista
 * vazia). Decidir: `revisao_decidir`. Aprovar grava nos cadastros repetidos (20261231210500) e nos leads do Bitrix
 * (20270101180000, com a escolha em useRevisaoLead); nos demais tipos, só registra a decisão.
 */
type RpcFilaRevisao = 'revisao_fila_listar' | 'revisao_fila_contagem' | 'revisao_decidir';

async function chamarRpc(fn: RpcFilaRevisao, args?: Record<string, unknown>): Promise<unknown> {
  const { data, error } = await (
    supabase.rpc as unknown as (
      fn: string,
      args?: Record<string, unknown>,
    ) => Promise<{ data: unknown; error: { message: string } | null }>
  )(fn, args);
  if (error) throw new Error(error.message);
  return data;
}

export const StatusRevisaoSchema = z.enum(['pendente', 'aprovada', 'recusada']);
export type StatusRevisao = z.infer<typeof StatusRevisaoSchema>;

/** Valor exibível (texto, número, lista curta); objetos aninhados viram JSON curto na tela. */
const CamposSchema = z.record(z.string(), z.unknown());

export const PayloadRevisaoSchema = z
  .object({
    titulo: z.string().optional(),
    motivo_revisao: z.string().optional(),
    motivo_texto: z.string().optional(),
    proposta: CamposSchema.optional(),
    prova: CamposSchema.optional(),
    referencias: CamposSchema.optional(),
  })
  .passthrough();
export type PayloadRevisao = z.infer<typeof PayloadRevisaoSchema>;

export const CasoRevisaoSchema = z.object({
  id: z.string(),
  tipo: z.string(),
  chave_origem: z.string(),
  origem: z.string(),
  payload: PayloadRevisaoSchema,
  status: StatusRevisaoSchema,
  decidido_por: z.string().nullable(),
  decidido_em: z.string().nullable(),
  motivo: z.string().nullable(),
  created_at: z.string(),
});
export type CasoRevisao = z.infer<typeof CasoRevisaoSchema>;

const ContagemSchema = z.object({
  tipo: z.string(),
  pendentes: z.coerce.number(),
  aprovadas: z.coerce.number(),
  recusadas: z.coerce.number(),
});
export type ContagemRevisao = z.infer<typeof ContagemSchema>;

const ResultadoSchema = z.object({
  status: z.string(),
  code: z.string().optional(),
  message: z.string().optional(),
});

export const CHAVE_FILA_REVISAO = ['fila-revisao'] as const;
const KEY = CHAVE_FILA_REVISAO;
export const LIMITE_PAGINA = 100;

export function useFilaRevisao(tipo: string | null, status: StatusRevisao | null) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY, 'lista', user?.id, tipo, status],
    queryFn: async (): Promise<CasoRevisao[]> =>
      z.array(CasoRevisaoSchema).parse(
        (await chamarRpc('revisao_fila_listar', {
          p_tipo: tipo,
          p_status: status,
          p_limite: LIMITE_PAGINA,
          p_offset: 0,
        })) ?? [],
      ),
    enabled: !!user,
    staleTime: 30_000,
  });
}

export function useContagemRevisao() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY, 'contagem', user?.id],
    queryFn: async (): Promise<ContagemRevisao[]> =>
      z.array(ContagemSchema).parse((await chamarRpc('revisao_fila_contagem')) ?? []),
    enabled: !!user,
    staleTime: 30_000,
  });
}

const MENSAGENS: Record<string, string> = {
  SEM_PERMISSAO: 'Só admin, gestor ou Inteligência Comercial decidem.',
  MOTIVO_OBRIGATORIO: 'Informe o motivo da recusa.',
  JA_DECIDIDO: 'Outra pessoa já decidiu este caso.',
  NAO_ENCONTRADO: 'Caso não encontrado.',
};

export function useDecisaoRevisao() {
  const qc = useQueryClient();
  const toast = useActionToast();
  return useMutation({
    mutationFn: async (args: { id: string; decisao: 'aprovada' | 'recusada'; motivo?: string }) =>
      ResultadoSchema.parse(
        await chamarRpc('revisao_decidir', { p_id: args.id, p_decisao: args.decisao, p_motivo: args.motivo ?? null }),
      ),
    onSuccess: (r, args) => {
      if (r.status === 'success') {
        toast.success(args.decisao === 'aprovada' ? 'Caso aprovado' : 'Caso recusado');
      } else {
        toast.error('Não foi possível registrar a decisão', (r.code && MENSAGENS[r.code]) ?? r.message);
      }
      void qc.invalidateQueries({ queryKey: KEY });
    },
    onError: (e) => toast.error('Não foi possível registrar a decisão', e instanceof Error ? e.message : undefined),
  });
}
