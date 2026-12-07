import { describe, expect, it } from 'vitest';
import {
  fmtMes,
  fmtMoeda,
  parseExecutiveKpis,
  parseMonthClosing,
  parseRevenueForecast,
} from '@/hooks/useManagementPanel';

// Payloads capturados do banco de produção em 07/12/2026.
const KPIS_REAIS = {
  win_rate: null, updated_at: '2026-12-07T01:24:09.526852+00:00', revenue_mtd: 0, revenue_ytd: 15000,
  active_users: 23, deals_won_mtd: 0, pipeline_value: 25000, total_contacts: 4729, total_companies: 56979,
  total_customers: 54919, interactions_mtd: 0, total_deals_open: 1, avg_deal_cycle_days: null,
};
const FECHAMENTO_REAL = {
  mes_atual: 'December  2026', taxa_diaria: 0, dias_passados: 7, dias_restantes: 24, projecao_final: 0,
  clientes_no_mes: 0, empresas_no_mes: 0, valor_realizado: 0,
};
const PREVISAO_REAL = {
  projecao: [
    { mes: '2027-01-01T00:00:00+00:00', valor_projetado: null },
    { mes: '2027-02-01T00:00:00+00:00', valor_projetado: null },
  ],
  metodologia: 'Media móvel 6 meses', total_projetado: null, meses_projetados: 2, media_mensal_historica: null,
};

describe('parseExecutiveKpis', () => {
  it('normaliza o payload real, mantendo nulos onde o banco devolve null', () => {
    const k = parseExecutiveKpis(KPIS_REAIS);
    expect(k.revenueYtd).toBe(15000);
    expect(k.pipelineValue).toBe(25000);
    expect(k.winRate).toBeNull();
    expect(k.avgDealCycleDays).toBeNull();
    expect(k.activeUsers).toBe(23);
  });

  it('não quebra com entrada inválida', () => {
    for (const entrada of [null, undefined, 'x', 42, []]) {
      const k = parseExecutiveKpis(entrada);
      expect(k.revenueMtd).toBe(0);
      expect(k.winRate).toBeNull();
    }
  });

  it('converte número vindo como texto (numeric do Postgres)', () => {
    expect(parseExecutiveKpis({ revenue_mtd: '1234.5' }).revenueMtd).toBe(1234.5);
  });
});

describe('parseMonthClosing', () => {
  it('lê o payload real e aparda o espaço duplo do nome do mês', () => {
    const f = parseMonthClosing(FECHAMENTO_REAL);
    expect(f.diasPassados).toBe(7);
    expect(f.diasRestantes).toBe(24);
    expect(f.mesAtual).toBe('December  2026');
  });
  it('entrada inválida vira zeros e texto vazio', () => {
    expect(parseMonthClosing(null)).toMatchObject({ mesAtual: '', diasPassados: 0, projecaoFinal: 0 });
  });
});

describe('parseRevenueForecast', () => {
  it('preserva null como null (sem histórico), em vez de virar 0', () => {
    const p = parseRevenueForecast(PREVISAO_REAL);
    expect(p.meses).toHaveLength(2);
    expect(p.meses.every((m) => m.valorProjetado === null)).toBe(true);
    expect(p.mediaMensalHistorica).toBeNull();
  });
  it('lista ausente vira array vazio', () => {
    expect(parseRevenueForecast({}).meses).toEqual([]);
  });
});

describe('formatadores', () => {
  it('fmtMoeda usa travessão para nulo e separador pt-BR', () => {
    expect(fmtMoeda(null)).toBe('—');
    expect(fmtMoeda(undefined)).toBe('—');
    expect(fmtMoeda(25000)).toBe('R$ 25.000');
  });
  it('fmtMes formata em UTC, sem escorregar para o mês anterior', () => {
    expect(fmtMes('2027-01-01T00:00:00+00:00')).toBe('janeiro de 2027');
    expect(fmtMes('lixo')).toBe('—');
  });
});
