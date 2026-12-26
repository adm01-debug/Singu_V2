/** Eficácia dos gatilhos por canal, a partir do histórico de uso registrado pelo vendedor. */
export interface UsoDeGatilho {
  channel: string | null;
  result: string | null;
}

export interface EficaciaDoCanal {
  channel: string;
  uses: number;
  /** Usos com resultado informado (sucesso, neutro ou falha). */
  completed: number;
  successes: number;
  /** Sucessos sobre usos com resultado; null quando nenhum tem resultado. */
  successRate: number | null;
}

const RESULTADOS_FINAIS = new Set(['success', 'neutral', 'failure']);

export function calcularEficaciaPorCanal(usos: UsoDeGatilho[]): EficaciaDoCanal[] {
  const canais = new Map<string, { uses: number; completed: number; successes: number }>();
  for (const uso of usos) {
    const canal = uso.channel?.trim() || 'Sem canal';
    const total = canais.get(canal) ?? { uses: 0, completed: 0, successes: 0 };
    total.uses += 1;
    if (uso.result && RESULTADOS_FINAIS.has(uso.result)) total.completed += 1;
    if (uso.result === 'success') total.successes += 1;
    canais.set(canal, total);
  }

  return Array.from(canais, ([channel, t]) => ({
    channel,
    ...t,
    successRate: t.completed > 0 ? (t.successes / t.completed) * 100 : null,
  })).sort((a, b) => (b.successRate ?? -1) - (a.successRate ?? -1) || b.uses - a.uses);
}
