export interface InvestimentoAgregado {
  spend: number;
  revenue: number;
  leads: number;
  conversoes: number;
  origem: 'snapshot por campanha' | 'ROI por canal' | null;
}

export interface StatCampanha {
  spend: number | null;
  revenue: number | null;
  submissions: number | null;
  conversions: number | null;
}

export interface LinhaRoi {
  investment: number | null;
  revenue_generated: number | null;
  leads_generated: number | null;
  customers_acquired: number | null;
}

const num = (v: unknown) => (Number.isFinite(Number(v)) ? Number(v) : 0);

/**
 * Snapshot por campanha (marketing_campaign_stats) tem precedencia; sem ele, o
 * investimento lancado em ROI por canal (marketing_roi_data) e a base real de CPL/CAC/LTV.
 */
export function agregarInvestimento(stats: StatCampanha[], roi: LinhaRoi[]): InvestimentoAgregado {
  if (stats.length > 0) {
    return stats.reduce<InvestimentoAgregado>((acc, s) => ({
      spend: acc.spend + num(s.spend),
      revenue: acc.revenue + num(s.revenue),
      leads: acc.leads + num(s.submissions),
      conversoes: acc.conversoes + num(s.conversions),
      origem: 'snapshot por campanha',
    }), { spend: 0, revenue: 0, leads: 0, conversoes: 0, origem: 'snapshot por campanha' });
  }
  if (roi.length > 0) {
    const acc = roi.reduce((a, r) => ({
      spend: a.spend + num(r.investment),
      revenue: a.revenue + num(r.revenue_generated),
      leads: a.leads + num(r.leads_generated),
      conversoes: a.conversoes + num(r.customers_acquired),
    }), { spend: 0, revenue: 0, leads: 0, conversoes: 0 });
    return { ...acc, origem: 'ROI por canal' };
  }
  return { spend: 0, revenue: 0, leads: 0, conversoes: 0, origem: null };
}
