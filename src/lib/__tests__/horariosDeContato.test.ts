import { describe, it, expect } from 'vitest';
import { agregarHorariosDeContato, type EventoDeContato } from '../horariosDeContato';

// Datas montadas no fuso local: a regra agrupa pelo dia/hora do navegador.
const em = (dia: number, hora: number, minuto = 0) => new Date(2026, 5, dia, hora, minuto).toISOString();
const saida = (quando: string): EventoDeContato => ({ quando, direcao: 'saida' });
const entrada = (quando: string): EventoDeContato => ({ quando, direcao: 'entrada' });
const AGORA = new Date(2026, 5, 30, 12).getTime();
const SEGUNDA = 1; // 01/06/2026

describe('agregarHorariosDeContato', () => {
  it('conta a rajada como uma tentativa e mede a resposta desde a última mensagem', () => {
    const slots = agregarHorariosDeContato(
      [saida(em(1, 10)), saida(em(1, 10, 5)), entrada(em(1, 10, 35)), entrada(em(1, 10, 40))],
      AGORA,
    );
    expect(slots).toEqual([
      { day_of_week: SEGUNDA, hour_of_day: 10, total_attempts: 1, success_count: 1, avg_response_time_minutes: 30 },
    ]);
  });

  it('marca como falha a tentativa substituída ou respondida depois de 48h', () => {
    const slots = agregarHorariosDeContato(
      [saida(em(1, 9)), saida(em(1, 15)), entrada(em(5, 15))],
      AGORA,
    );
    expect(slots.map(s => [s.hour_of_day, s.total_attempts, s.success_count])).toEqual([[9, 1, 0], [15, 1, 0]]);
  });

  it('ignora mensagem recebida sem tentativa nossa e tentativa ainda em aberto', () => {
    expect(agregarHorariosDeContato([entrada(em(1, 9)), saida(em(30, 9))], AGORA)).toEqual([]);
  });

  it('ligação atendida conta como sucesso, sem tempo de resposta', () => {
    const slots = agregarHorariosDeContato(
      [saida(em(1, 14)), { quando: em(1, 14, 10), direcao: 'saida', atendida: true }],
      AGORA,
    );
    expect(slots).toEqual([
      { day_of_week: SEGUNDA, hour_of_day: 14, total_attempts: 1, success_count: 1, avg_response_time_minutes: null },
    ]);
  });
});
