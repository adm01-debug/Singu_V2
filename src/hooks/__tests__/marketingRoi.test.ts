import { describe, expect, it } from 'vitest';
import { ROI_CHANNELS, computeRoiMetrics, validateRoi } from '../useMarketingRoi';
import type { RoiInput } from '../useMarketingRoi';

const base: RoiInput = {
  channel: 'Meta Ads', investment: 1000, period_start: '2026-11-01', period_end: '2026-11-30',
  leads_generated: 100, customers_acquired: 10, revenue_generated: 3000,
};

describe('ROI de marketing', () => {
  it('canal e período obrigatórios, fim não antes do início', () => {
    expect(validateRoi({ ...base, channel: ' ' })).toMatch(/canal/);
    expect(validateRoi({ ...base, period_start: '' })).toMatch(/período/);
    expect(validateRoi({ ...base, period_end: '2026-10-01' })).toMatch(/anterior ao início/);
    expect(validateRoi(base)).toBeNull();
  });
  it('valores não negativos e clientes não superam leads', () => {
    expect(validateRoi({ ...base, investment: -1 })).toMatch(/não podem ser negativos/);
    expect(validateRoi({ ...base, revenue_generated: Number.NaN })).toMatch(/não podem ser negativos/);
    expect(validateRoi({ ...base, customers_acquired: 101 })).toMatch(/não pode superar/);
  });
  it('canais suportados', () => {
    expect(ROI_CHANNELS).toContain('Google Ads');
    expect(ROI_CHANNELS).toContain('WhatsApp');
    expect(ROI_CHANNELS.length).toBeGreaterThanOrEqual(8);
  });
  it('métricas: ROI, CAC, CPL e conversão; divisão por zero vira null', () => {
    expect(computeRoiMetrics(base)).toEqual({ roi: 200, cac: 100, cpl: 10, conversion: 10 });
    expect(computeRoiMetrics({ investment: 0, leads_generated: 0, customers_acquired: 0, revenue_generated: 0 }))
      .toEqual({ roi: null, cac: null, cpl: null, conversion: null });
  });
});
