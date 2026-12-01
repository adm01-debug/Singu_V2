import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { janelaDeIntervalo, type JanelaAtividade, type PeriodoAtividade } from '@/hooks/useActivityOverview';
import { periodOptions } from '@/data/analyticsData';
import type { PeriodFilter } from '@/lib/tab-utils';

/**
 * REV-041: /analytics so tinha os quatro periodos fixos do `periodOptions`.
 *
 * O intervalo escolhido a mao tem precedencia sobre o Select enquanto existir,
 * e e guardado fora do `PeriodFilter` de proposito: aquele tipo e compartilhado
 * por dez telas e varios `Record<PeriodFilter, ...>` exaustivos, entao acrescentar
 * um valor 'custom' ali quebraria codigo que nao tem nada a ver com esta tela.
 */
export function useAnalyticsPeriodo(inicial: PeriodFilter = '30d') {
  const [period, setPeriod] = useState<PeriodFilter>(inicial);
  const [de, setDe] = useState<Date | undefined>();
  const [ate, setAte] = useState<Date | undefined>();

  const temIntervalo = !!de && !!ate;

  const janela = (deslocamento: 0 | 1): PeriodoAtividade | JanelaAtividade =>
    temIntervalo ? janelaDeIntervalo(de!, ate!, deslocamento) : (period as PeriodoAtividade);

  /** Rotulo do periodo em vigor, usado no cabecalho do CSV exportado. */
  const rotulo = temIntervalo
    ? `${format(de!, 'd MMM yyyy', { locale: ptBR })} a ${format(ate!, 'd MMM yyyy', { locale: ptBR })}`
    : periodOptions.find(o => o.value === period)?.label ?? period;

  /** Sufixo do nome do arquivo exportado. */
  const sufixo = temIntervalo
    ? `${format(de!, 'yyyy-MM-dd')}_${format(ate!, 'yyyy-MM-dd')}`
    : period;

  const applyDateRange = (novoDe?: Date, novoAte?: Date): boolean => {
    if (novoDe === de && novoAte === ate) return false;
    setDe(novoDe);
    setAte(novoAte);
    return true;
  };

  const clearDateRange = (): boolean => {
    if (!de && !ate) return false;
    setDe(undefined);
    setAte(undefined);
    return true;
  };

  return { period, setPeriod, de, ate, temIntervalo, janela, rotulo, sufixo, applyDateRange, clearDateRange };
}
