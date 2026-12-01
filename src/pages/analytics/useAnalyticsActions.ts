import { useState } from 'react';
import { toast } from 'sonner';
import { exportToCSV } from '@/lib/export-utils';
import {
  periodOptions, toAnalyticsExportRows,
  type EixoEngajamento, type EngajamentoCanal, type FatiaSentimento,
  type MetricasPeriodo, type PontoEvolucao,
} from '@/data/analyticsData';
import type { PeriodFilter } from '@/lib/tab-utils';

interface Params {
  period: PeriodFilter;
  /** `refetch` das queries que alimentam a Visao Geral. */
  refetches: Array<() => Promise<unknown>>;
  stats: MetricasPeriodo;
  evolucao: PontoEvolucao[];
  sentimento: Array<FatiaSentimento & { prevValue?: number }>;
  canais: EngajamentoCanal[];
  radar: EixoEngajamento[];
}

/**
 * REV-034: os botoes "Exportar" e "Atualizar" da barra de acoes de /analytics
 * existiam sem `onClick` desde que a pagina foi criada.
 */
export function useAnalyticsActions({ period, refetches, stats, evolucao, sentimento, canais, radar }: Params) {
  const [atualizando, setAtualizando] = useState(false);

  const atualizar = async () => {
    setAtualizando(true);
    try {
      await Promise.all(refetches.map(r => r()));
      toast.success('Numeros do periodo atualizados');
    } catch (e) {
      toast.error(`Nao foi possivel atualizar: ${e instanceof Error ? e.message : 'erro desconhecido'}`);
    } finally {
      setAtualizando(false);
    }
  };

  const exportar = () => {
    const rotulo = periodOptions.find(o => o.value === period)?.label ?? period;
    const linhas = toAnalyticsExportRows(rotulo, stats, evolucao, sentimento, canais, radar);
    if (!linhas.length) {
      toast.error('Nenhum dado para exportar');
      return;
    }
    exportToCSV(linhas, `analytics-${period}`);
    toast.success('Exportacao concluida');
  };

  return { atualizando, atualizar, exportar };
}
