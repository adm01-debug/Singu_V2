import { describe, expect, it } from 'vitest';
import {
  CANAIS_NOTIFICACAO,
  DESCRICAO_CANAL,
  DESCRICAO_EVENTO,
  EVENTOS_NOTIFICACAO,
  PADRAO_CONFIGURACOES,
  configuracoesDeNotificacaoSchema,
  dentroDaJanelaDeEnvio,
  horarioCurto,
  instanteNoFuso,
  minutosDoHorario,
  podeAvisar,
  quantidadeDeEventosLigados,
} from '@/types/notificacoesDetalhadas';

const BASE = { user_id: 'u1', ...PADRAO_CONFIGURACOES };

describe('horários', () => {
  it('converte HH:MM e HH:MM:SS para minutos', () => {
    expect(minutosDoHorario('00:00')).toBe(0);
    expect(minutosDoHorario('08:30')).toBe(510);
    expect(minutosDoHorario('20:00:00')).toBe(1200);
  });

  it('corta os segundos que o Postgres devolve em colunas time', () => {
    expect(horarioCurto('08:00:00')).toBe('08:00');
    expect(horarioCurto(null)).toBe('00:00');
  });
});

describe('instanteNoFuso', () => {
  it('lê hora e dia da semana no fuso pedido', () => {
    // Quarta-feira, 10/12/2026, 12:00 UTC = 09:00 em São Paulo (UTC-3).
    const quando = new Date('2026-12-09T12:00:00Z');
    const sp = instanteNoFuso(quando, 'America/Sao_Paulo');
    expect(sp.minutos).toBe(9 * 60);
    expect(sp.diaIso).toBe(3);
  });

  it('o mesmo instante pode cair em outro dia em outro fuso', () => {
    // 02:00 UTC de quarta = 23:00 de terça em São Paulo.
    const { diaIso, minutos } = instanteNoFuso(new Date('2026-12-09T02:00:00Z'), 'America/Sao_Paulo');
    expect(diaIso).toBe(2);
    expect(minutos).toBe(23 * 60);
  });
});

describe('dentroDaJanelaDeEnvio', () => {
  it('cala no silêncio que atravessa a meia-noite', () => {
    // Padrão da tabela: 20:00 → 08:00.
    expect(dentroDaJanelaDeEnvio(BASE, new Date('2026-12-09T02:00:00Z'))).toBe(false); // 23h SP
    expect(dentroDaJanelaDeEnvio(BASE, new Date('2026-12-09T09:00:00Z'))).toBe(false); // 06h SP
    expect(dentroDaJanelaDeEnvio(BASE, new Date('2026-12-09T15:00:00Z'))).toBe(true); // 12h SP
  });

  it('respeita os dias escolhidos', () => {
    const quando = new Date('2026-12-12T15:00:00Z'); // sábado, 12h SP
    expect(dentroDaJanelaDeEnvio(BASE, quando)).toBe(false);
    expect(dentroDaJanelaDeEnvio({ ...BASE, work_days: [1, 2, 3, 4, 5, 6, 7] }, quando)).toBe(true);
  });

  it('sem nenhum dia marcado não avisa em dia nenhum', () => {
    expect(dentroDaJanelaDeEnvio({ ...BASE, work_days: [] }, new Date('2026-12-09T15:00:00Z'))).toBe(false);
  });

  it('com o silêncio desligado, só os dias importam', () => {
    const madrugada = new Date('2026-12-09T05:00:00Z'); // 02h SP, quarta
    expect(dentroDaJanelaDeEnvio({ ...BASE, quiet_hours_enabled: false }, madrugada)).toBe(true);
  });

  it('início igual ao fim não cala nada', () => {
    const cfg = { ...BASE, quiet_hours_start: '08:00', quiet_hours_end: '08:00' };
    expect(dentroDaJanelaDeEnvio(cfg, new Date('2026-12-09T11:00:00Z'))).toBe(true);
  });
});

describe('podeAvisar', () => {
  const dentro = new Date('2026-12-09T15:00:00Z');

  it('exige a chave do evento ligada', () => {
    expect(podeAvisar(BASE, 'notify_follow_up_due', dentro)).toBe(true);
    expect(podeAvisar({ ...BASE, notify_follow_up_due: false }, 'notify_follow_up_due', dentro)).toBe(false);
  });

  it('a chave ligada não vence o silêncio', () => {
    expect(podeAvisar(BASE, 'notify_follow_up_due', new Date('2026-12-09T02:00:00Z'))).toBe(false);
  });
});

describe('catálogo', () => {
  it('são as 10 colunas notify_* da tabela, todas descritas', () => {
    expect(EVENTOS_NOTIFICACAO).toHaveLength(10);
    for (const evento of EVENTOS_NOTIFICACAO) {
      expect(DESCRICAO_EVENTO[evento].rotulo.length).toBeGreaterThan(0);
    }
  });

  it('diz a verdade sobre quem tem produtor hoje: três têm, sete não', () => {
    const comProdutor = EVENTOS_NOTIFICACAO.filter((e) => DESCRICAO_EVENTO[e].produtor !== null);
    expect(comProdutor).toEqual([
      'notify_follow_up_due',
      'notify_contact_birthday',
      'notify_churn_risk',
    ]);
  });

  it('WhatsApp é o único canal sem remetente de saída', () => {
    const sem = CANAIS_NOTIFICACAO.filter((c) => DESCRICAO_CANAL[c].remetente === null);
    expect(sem).toEqual(['whatsapp_enabled']);
  });

  it('o padrão da tela é o column_default da tabela e passa no schema', () => {
    expect(configuracoesDeNotificacaoSchema.parse(BASE)).toMatchObject({
      daily_digest_time: '08:00',
      quiet_hours_start: '20:00',
      quiet_hours_end: '08:00',
      weekly_digest_day: 1,
      work_days: [1, 2, 3, 4, 5],
      timezone: 'America/Sao_Paulo',
      sms_enabled: false,
      whatsapp_enabled: false,
    });
    expect(quantidadeDeEventosLigados(BASE)).toBe(10);
  });

  it('recusa horário em formato que a coluna time não aceitaria', () => {
    expect(configuracoesDeNotificacaoSchema.safeParse({ ...BASE, daily_digest_time: '8h' }).success).toBe(false);
    expect(configuracoesDeNotificacaoSchema.safeParse({ ...BASE, weekly_digest_day: 8 }).success).toBe(false);
  });
});
