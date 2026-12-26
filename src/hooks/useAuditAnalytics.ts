import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { invokeEdge } from '@/lib/invokeEdge';

/**
 * Resumo de 30 dias do log de auditoria, vindo da edge function `audit-analytics`.
 *
 * A function já estava publicada em produção e não tinha nenhum chamador: a
 * tela de Audit Trail listava linha crua sobre uma tabela de ~400 mil
 * registros, sem nenhuma visão agregada. O resumo é escopado ao usuário que
 * chama (a function filtra por `user_id` do JWT).
 */

export interface ResumoAuditoria {
  total_logs: number;
  top_entities: { entity: string; count: number }[];
  operations_by_type: { action: string; count: number }[];
  activity_by_hour: { hour: number; count: number }[];
  period: string;
}

const resumoSchema: z.ZodType<ResumoAuditoria> = z.object({
  total_logs: z.number(),
  top_entities: z.array(z.object({ entity: z.string(), count: z.number() })),
  operations_by_type: z.array(z.object({ action: z.string(), count: z.number() })),
  activity_by_hour: z.array(z.object({ hour: z.number(), count: z.number() })),
  period: z.string(),
});

export function useAuditAnalytics(habilitado = true) {
  return useQuery<ResumoAuditoria>({
    queryKey: ['audit-analytics', '30d'],
    enabled: habilitado,
    staleTime: 5 * 60_000,
    refetchOnWindowFocus: false,
    queryFn: () => invokeEdge('audit-analytics', {}, resumoSchema),
  });
}
