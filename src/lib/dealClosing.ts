import type { PipelineDeal } from '@/hooks/usePipeline';

/** Resultado do fechamento de um negócio, do ponto de vista de quem fecha. */
export type DealOutcome = 'won' | 'lost';

/**
 * Valores que significam "negócio já fechado" em `deals.status`. 'won'/'lost' são
 * legado gravado antes da padronização em português e continuam no banco.
 */
const STATUS_FECHADOS = ['ganho', 'perdido', 'won', 'lost'];

/** Coluna terminal do Kanban para um status, ou null se o negócio ainda está aberto. */
export function colunaDeFechamento(status: string | null | undefined): 'ganho' | 'perdido' | null {
  if (status === 'ganho' || status === 'won') return 'ganho';
  if (status === 'perdido' || status === 'lost') return 'perdido';
  return null;
}

/**
 * Único lugar que define o que é gravado ao fechar um negócio — usado pela gaveta do
 * negócio e pelo Kanban, para os dois gravarem o mesmo. `closed_at` só é gravado quando
 * o negócio ainda não estava fechado: reabrir e fechar de novo não reescreve a data
 * original.
 */
export function montarPayloadDeFechamento(
  deal: Pick<PipelineDeal, 'status' | 'pipeline_stage'>,
  outcome: DealOutcome,
): Record<string, unknown> {
  return {
    status: outcome === 'won' ? 'ganho' : 'perdido',
    ...(STATUS_FECHADOS.includes(deal.status ?? '') ? {} : { closed_at: new Date().toISOString() }),
    pipeline_stage: outcome === 'won' ? 'fechamento' : deal.pipeline_stage,
    probabilidade: outcome === 'won' ? 100 : 0,
  };
}
