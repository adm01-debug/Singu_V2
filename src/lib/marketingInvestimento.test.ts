import { describe, expect, it } from 'vitest';
import { agregarInvestimento } from './marketingInvestimento';

describe('agregarInvestimento', () => {
  it('sem dados nao inventa origem', () => {
    expect(agregarInvestimento([], [])).toEqual({ spend: 0, revenue: 0, leads: 0, conversoes: 0, origem: null });
  });

  it('usa o snapshot por campanha quando existe', () => {
    const r = agregarInvestimento(
      [{ spend: 1000, revenue: 4000, submissions: 50, conversions: 5 }, { spend: '500', revenue: null, submissions: 10, conversions: 1 } as never],
      [{ investment: 99999, revenue_generated: 1, leads_generated: 1, customers_acquired: 1 }],
    );
    expect(r).toEqual({ spend: 1500, revenue: 4000, leads: 60, conversoes: 6, origem: 'snapshot por campanha' });
  });

  it('cai para o ROI por canal quando nao ha snapshot', () => {
    const r = agregarInvestimento([], [
      { investment: 2000, revenue_generated: 8000, leads_generated: 80, customers_acquired: 8 },
      { investment: '500' as never, revenue_generated: '0' as never, leads_generated: 20, customers_acquired: 2 },
    ]);
    expect(r).toEqual({ spend: 2500, revenue: 8000, leads: 100, conversoes: 10, origem: 'ROI por canal' });
  });
});
