/**
 * Melhor horário de contato calculado do histórico real (mensagens e interações).
 *
 * Regra:
 * - tentativa: contato nosso (saída). Saídas com até 1h entre si e sem resposta
 *   no meio contam como uma só;
 * - sucesso: o contato respondeu em até 48h da nossa última saída, ou atendeu a
 *   ligação (registrada com duração);
 * - tentativa sem resposta há menos de 48h ainda está em aberto e não entra.
 * Dia e hora são os da tentativa, no fuso do navegador.
 */

export interface EventoDeContato {
  quando: string;
  direcao: 'saida' | 'entrada';
  /** Ligação nossa com duração registrada: o contato atendeu. */
  atendida?: boolean;
}

export interface HorarioDeContato {
  day_of_week: number;
  hour_of_day: number;
  total_attempts: number;
  success_count: number;
  avg_response_time_minutes: number | null;
}

const JANELA_RESPOSTA_MS = 48 * 60 * 60 * 1000;
const MESMA_TENTATIVA_MS = 60 * 60 * 1000;

export function agregarHorariosDeContato(
  eventos: EventoDeContato[],
  agora: number = Date.now(),
): HorarioDeContato[] {
  const ordenados = eventos
    .map(e => ({ ...e, ms: new Date(e.quando).getTime() }))
    .filter(e => Number.isFinite(e.ms) && e.ms <= agora)
    .sort((a, b) => a.ms - b.ms);

  const slots = new Map<string, { dia: number; hora: number; tentativas: number; sucessos: number; somaMin: number; respostas: number }>();

  const contar = (inicio: number, sucesso: boolean, minutos?: number) => {
    const data = new Date(inicio);
    const chave = `${data.getDay()}-${data.getHours()}`;
    const slot = slots.get(chave) ?? { dia: data.getDay(), hora: data.getHours(), tentativas: 0, sucessos: 0, somaMin: 0, respostas: 0 };
    slot.tentativas += 1;
    if (sucesso) slot.sucessos += 1;
    if (minutos !== undefined) {
      slot.somaMin += minutos;
      slot.respostas += 1;
    }
    slots.set(chave, slot);
  };

  let aberta: { inicio: number; ultima: number } | null = null;

  for (const evento of ordenados) {
    const mesmaRajada = aberta !== null && evento.ms - aberta.ultima <= MESMA_TENTATIVA_MS;

    if (evento.direcao === 'entrada') {
      if (!aberta) continue;
      const espera = evento.ms - aberta.ultima;
      if (espera <= JANELA_RESPOSTA_MS) contar(aberta.inicio, true, espera / 60000);
      else contar(aberta.inicio, false);
      aberta = null;
    } else if (evento.atendida) {
      if (aberta && !mesmaRajada) contar(aberta.inicio, false);
      contar(aberta && mesmaRajada ? aberta.inicio : evento.ms, true);
      aberta = null;
    } else if (aberta && mesmaRajada) {
      aberta.ultima = evento.ms;
    } else {
      if (aberta) contar(aberta.inicio, false);
      aberta = { inicio: evento.ms, ultima: evento.ms };
    }
  }

  if (aberta && agora - aberta.ultima > JANELA_RESPOSTA_MS) contar(aberta.inicio, false);

  return Array.from(slots.values()).map(s => ({
    day_of_week: s.dia,
    hour_of_day: s.hora,
    total_attempts: s.tentativas,
    success_count: s.sucessos,
    avg_response_time_minutes: s.respostas > 0 ? Math.round(s.somaMin / s.respostas) : null,
  }));
}
