export type PeriodFilter = '7d' | '30d' | '90d';

export interface PeriodComparison {
  current: number;
  previous: number;
  change: number;
  changeType: 'positive' | 'negative' | 'neutral';
}

export const calcChange = (current: number, previous: number): PeriodComparison => {
  const change = previous === 0 ? 0 : Math.round(((current - previous) / previous) * 100);
  return { current, previous, change, changeType: change > 0 ? 'positive' : change < 0 ? 'negative' : 'neutral' };
};

// ============================================================
// Séries reais
//
// Única fonte dos gráficos da aba Analytics: as quatro leituras saem das
// linhas que o Dashboard já carrega (`useContacts` e `useInteractions`).
// As séries fixas que existiam aqui foram removidas — sem dado no período
// o card mostra estado vazio, nunca número inventado (A1-001).
// ============================================================

export interface ChartContactLike {
  role?: string | null;
  relationship_score?: number | null;
  created_at?: string | null;
  updated_at?: string | null;
  [key: string]: unknown;
}

export interface ChartInteractionLike {
  created_at?: string | null;
  type?: string | null;
  sentiment?: string | null;
  [key: string]: unknown;
}

const PERIOD_DAYS: Record<PeriodFilter, number> = { '7d': 7, '30d': 30, '90d': 90 };
const PERIOD_BUCKETS: Record<PeriodFilter, number> = { '7d': 7, '30d': 4, '90d': 3 };

interface Window { from: number; to: number }

export const periodWindows = (period: PeriodFilter, now = new Date()): { current: Window; previous: Window } => {
  const span = PERIOD_DAYS[period] * 86_400_000;
  const to = now.getTime();
  return { current: { from: to - span, to }, previous: { from: to - 2 * span, to: to - span } };
};

const inWindow = (iso: string | null | undefined, window: Window): boolean => {
  if (!iso) return false;
  const time = new Date(iso).getTime();
  return Number.isFinite(time) && time >= window.from && time < window.to;
};

export const getRealActivityStats = (interactions: ChartInteractionLike[], period: PeriodFilter, now = new Date()) => {
  const { current, previous } = periodWindows(period, now);
  const count = (window: Window) => {
    const totals = { email: 0, meeting: 0, call: 0 };
    for (const item of interactions) {
      if (!inWindow(item.created_at, window)) continue;
      if (item.type === 'email') totals.email += 1;
      else if (item.type === 'meeting') totals.meeting += 1;
      else if (item.type === 'call') totals.call += 1;
    }
    return totals;
  };
  const before = count(previous);
  const now_ = count(current);
  return {
    emails: calcChange(now_.email, before.email),
    reunioes: calcChange(now_.meeting, before.meeting),
    ligacoes: calcChange(now_.call, before.call),
  };
};

const bucketLabels = (period: PeriodFilter, now: Date): string[] => {
  const total = PERIOD_BUCKETS[period];
  if (period === '7d') {
    const weekdays = new Intl.DateTimeFormat('pt-BR', { weekday: 'short' });
    return Array.from({ length: total }, (_, index) => {
      const day = new Date(now.getTime() - (total - 1 - index) * 86_400_000);
      return weekdays.format(day).replace('.', '');
    });
  }
  if (period === '30d') return Array.from({ length: total }, (_, index) => `Sem ${index + 1}`);
  const months = new Intl.DateTimeFormat('pt-BR', { month: 'short' });
  return Array.from({ length: total }, (_, index) => {
    const month = new Date(now.getFullYear(), now.getMonth() - (total - 1 - index), 1);
    return months.format(month).replace('.', '');
  });
};

export interface EvolutionPoint { period: string; score: number | null; contatos: number; prevScore: number | null }

const averageScore = (contacts: ChartContactLike[], window: Window): number | null => {
  let sum = 0;
  let count = 0;
  for (const contact of contacts) {
    if (!inWindow(contact.updated_at, window)) continue;
    const score = contact.relationship_score;
    if (typeof score !== 'number') continue;
    sum += score;
    count += 1;
  }
  return count ? Math.round(sum / count) : null;
};

// 90d usa meses de calendario (Out/Nov/Dez), nao tercos de 90 dias: o rotulo
// precisa nomear o mes que os numeros representam. 7d/30d dividem a janela em
// dias/semanas, onde o balde anterior fica imediatamente antes do atual.
const calendarMonthWindows = (base: Date, offsets: number[]): Window[] =>
  offsets.map(offset => {
    const from = new Date(base.getFullYear(), base.getMonth() + offset, 1).getTime();
    const to = new Date(base.getFullYear(), base.getMonth() + offset + 1, 1).getTime();
    return { from, to };
  });

export const getRealEvolutionData = (contacts: ChartContactLike[], period: PeriodFilter, now = new Date()) => {
  const total = PERIOD_BUCKETS[period];
  const { current, previous } = periodWindows(period, now);
  const split = (window: Window): Window[] => {
    const step = (window.to - window.from) / total;
    return Array.from({ length: total }, (_, index) => ({
      from: window.from + index * step,
      to: window.from + (index + 1) * step,
    }));
  };
  const windows = period === '90d' ? calendarMonthWindows(now, [-2, -1, 0]) : split(current);
  const prevWindows = period === '90d' ? calendarMonthWindows(now, [-5, -4, -3]) : split(previous);
  const labels = bucketLabels(period, now);
  const data: EvolutionPoint[] = labels.map((label, index) => ({
    period: label,
    score: averageScore(contacts, windows[index]),
    contatos: contacts.filter(contact => inWindow(contact.created_at, windows[index])).length,
    prevScore: averageScore(contacts, prevWindows[index]),
  }));
  const hasData = data.some(point => point.score !== null || point.contatos > 0);
  const average = (key: 'score' | 'prevScore') => {
    const values = data.map(point => point[key]).filter((value): value is number => value !== null);
    return values.length ? Math.round(values.reduce((sum, value) => sum + value, 0) / values.length) : 0;
  };
  const created = windows.reduce((sum, window) => sum + contacts.filter(contact => inWindow(contact.created_at, window)).length, 0);
  const createdBefore = prevWindows.reduce((sum, window) => sum + contacts.filter(contact => inWindow(contact.created_at, window)).length, 0);
  return {
    data,
    hasData,
    stats: {
      score: calcChange(average('score'), average('prevScore')),
      contatos: calcChange(created, createdBefore),
    },
  };
};

export interface SentimentPoint { name: string; value: number; prevValue: number; color: string }

const SENTIMENT_COLORS: Record<string, string> = {
  Positivo: 'hsl(var(--success))',
  Neutro: 'hsl(var(--muted-foreground))',
  Negativo: 'hsl(var(--destructive))',
};

export const getRealSentimentData = (interactions: ChartInteractionLike[], period: PeriodFilter, now = new Date()) => {
  const { current, previous } = periodWindows(period, now);
  const count = (window: Window) => {
    const totals: Record<string, number> = { Positivo: 0, Neutro: 0, Negativo: 0 };
    for (const item of interactions) {
      if (!inWindow(item.created_at, window)) continue;
      const label = item.sentiment === 'positive' ? 'Positivo' : item.sentiment === 'negative' ? 'Negativo' : item.sentiment === 'neutral' ? 'Neutro' : null;
      if (label) totals[label] += 1;
    }
    return totals;
  };
  const before = count(previous);
  const now_ = count(current);
  const data: SentimentPoint[] = Object.keys(SENTIMENT_COLORS).map(name => ({
    name,
    value: now_[name],
    prevValue: before[name],
    color: SENTIMENT_COLORS[name],
  }));
  return {
    data,
    hasData: data.some(point => point.value > 0 || point.prevValue > 0),
    stats: {
      positivo: calcChange(data[0].value, data[0].prevValue),
      negativo: calcChange(data[2].value, data[2].prevValue),
    },
  };
};

export const getRealRelationshipGroups = (contacts: ChartContactLike[]) => {
  const excellent = contacts.filter(contact => (contact.relationship_score ?? 0) >= 80).length;
  const good = contacts.filter(contact => (contact.relationship_score ?? 0) >= 60 && (contact.relationship_score ?? 0) < 80).length;
  const regular = contacts.filter(contact => (contact.relationship_score ?? 0) >= 40 && (contact.relationship_score ?? 0) < 60).length;
  const weak = contacts.filter(contact => (contact.relationship_score ?? 0) < 40).length;
  return [
    { name: 'Excelente', value: excellent, color: 'hsl(var(--success))' },
    { name: 'Bom', value: good, color: 'hsl(var(--primary))' },
    { name: 'Regular', value: regular, color: 'hsl(var(--warning))' },
    { name: 'Fraco', value: weak, color: 'hsl(var(--destructive))' },
  ];
};
