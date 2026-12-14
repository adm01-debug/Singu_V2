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

export const getActivityData = (period: PeriodFilter) => {
  const dataByPeriod = {
    '7d': [
      { name: 'Seg', emails: 2, reunioes: 1, ligacoes: 1, prevEmails: 1, prevReunioes: 1, prevLigacoes: 2 },
      { name: 'Ter', emails: 3, reunioes: 2, ligacoes: 1, prevEmails: 2, prevReunioes: 1, prevLigacoes: 1 },
      { name: 'Qua', emails: 4, reunioes: 1, ligacoes: 3, prevEmails: 3, prevReunioes: 2, prevLigacoes: 2 },
      { name: 'Qui', emails: 2, reunioes: 2, ligacoes: 1, prevEmails: 3, prevReunioes: 1, prevLigacoes: 1 },
      { name: 'Sex', emails: 5, reunioes: 2, ligacoes: 2, prevEmails: 4, prevReunioes: 2, prevLigacoes: 1 },
      { name: 'Sab', emails: 1, reunioes: 0, ligacoes: 1, prevEmails: 0, prevReunioes: 0, prevLigacoes: 0 },
      { name: 'Dom', emails: 0, reunioes: 0, ligacoes: 1, prevEmails: 1, prevReunioes: 0, prevLigacoes: 0 },
    ],
    '30d': [
      { name: 'Sem 1', emails: 12, reunioes: 8, ligacoes: 5, prevEmails: 10, prevReunioes: 6, prevLigacoes: 4 },
      { name: 'Sem 2', emails: 15, reunioes: 10, ligacoes: 7, prevEmails: 12, prevReunioes: 8, prevLigacoes: 5 },
      { name: 'Sem 3', emails: 14, reunioes: 6, ligacoes: 8, prevEmails: 11, prevReunioes: 7, prevLigacoes: 6 },
      { name: 'Sem 4', emails: 18, reunioes: 9, ligacoes: 8, prevEmails: 14, prevReunioes: 8, prevLigacoes: 7 },
    ],
    '90d': [
      { name: 'Out', emails: 42, reunioes: 25, ligacoes: 18, prevEmails: 38, prevReunioes: 22, prevLigacoes: 15 },
      { name: 'Nov', emails: 55, reunioes: 32, ligacoes: 25, prevEmails: 45, prevReunioes: 28, prevLigacoes: 20 },
      { name: 'Dez', emails: 48, reunioes: 28, ligacoes: 22, prevEmails: 50, prevReunioes: 30, prevLigacoes: 22 },
    ],
  };
  return dataByPeriod[period];
};

export const getActivityStats = (period: PeriodFilter) => {
  const s = { '7d': { emails: calcChange(17, 14), reunioes: calcChange(8, 7), ligacoes: calcChange(10, 7) }, '30d': { emails: calcChange(59, 47), reunioes: calcChange(33, 29), ligacoes: calcChange(28, 22) }, '90d': { emails: calcChange(145, 133), reunioes: calcChange(85, 80), ligacoes: calcChange(65, 57) } };
  return s[period];
};

export const getEvolutionData = (period: PeriodFilter) => {
  const d = {
    '7d': [{ period: 'Seg', score: 71, contatos: 68, prevScore: 68 }, { period: 'Ter', score: 72, contatos: 68, prevScore: 69 }, { period: 'Qua', score: 73, contatos: 69, prevScore: 70 }, { period: 'Qui', score: 72, contatos: 69, prevScore: 69 }, { period: 'Sex', score: 74, contatos: 70, prevScore: 70 }, { period: 'Sab', score: 74, contatos: 70, prevScore: 71 }, { period: 'Dom', score: 75, contatos: 70, prevScore: 71 }],
    '30d': [{ period: 'Sem 1', score: 68, contatos: 62, prevScore: 64 }, { period: 'Sem 2', score: 70, contatos: 65, prevScore: 66 }, { period: 'Sem 3', score: 72, contatos: 67, prevScore: 68 }, { period: 'Sem 4', score: 75, contatos: 70, prevScore: 70 }],
    '90d': [{ period: 'Out', score: 68, contatos: 55, prevScore: 62 }, { period: 'Nov', score: 72, contatos: 62, prevScore: 65 }, { period: 'Dez', score: 75, contatos: 70, prevScore: 68 }],
  };
  return d[period];
};

export const getEvolutionStats = (period: PeriodFilter) => {
  const s = { '7d': { score: calcChange(75, 71), contatos: calcChange(70, 68) }, '30d': { score: calcChange(75, 70), contatos: calcChange(70, 62) }, '90d': { score: calcChange(75, 68), contatos: calcChange(70, 55) } };
  return s[period];
};

export const getRelationshipData = (period: PeriodFilter) => {
  const d = {
    '7d': [{ name: 'Excelente', value: 8, prevValue: 7, color: 'hsl(var(--success))' }, { name: 'Bom', value: 15, prevValue: 14, color: 'hsl(var(--primary))' }, { name: 'Regular', value: 12, prevValue: 13, color: 'hsl(var(--warning))' }, { name: 'Fraco', value: 5, prevValue: 6, color: 'hsl(var(--destructive))' }],
    '30d': [{ name: 'Excelente', value: 10, prevValue: 8, color: 'hsl(var(--success))' }, { name: 'Bom', value: 18, prevValue: 15, color: 'hsl(var(--primary))' }, { name: 'Regular', value: 14, prevValue: 16, color: 'hsl(var(--warning))' }, { name: 'Fraco', value: 6, prevValue: 8, color: 'hsl(var(--destructive))' }],
    '90d': [{ name: 'Excelente', value: 12, prevValue: 9, color: 'hsl(var(--success))' }, { name: 'Bom', value: 22, prevValue: 18, color: 'hsl(var(--primary))' }, { name: 'Regular', value: 16, prevValue: 20, color: 'hsl(var(--warning))' }, { name: 'Fraco', value: 8, prevValue: 11, color: 'hsl(var(--destructive))' }],
  };
  return d[period];
};
export const getRelationshipStats = (period: PeriodFilter) => {
  const data = getRelationshipData(period);
  return {
    excellent: calcChange(data[0].value, data[0].prevValue),
    total: calcChange(data.reduce((s, i) => s + i.value, 0), data.reduce((s, i) => s + i.prevValue, 0))
  };
};
export const contactsByRole = [
  { name: 'Proprietário', value: 12, color: 'hsl(var(--secondary))' }, { name: 'Gerente', value: 18, color: 'hsl(var(--primary))' },
  { name: 'Comprador', value: 15, color: 'hsl(var(--success))' }, { name: 'Contato', value: 25, color: 'hsl(var(--muted-foreground))' },
];

export const getSentimentData = (period: PeriodFilter) => {
  const d = {
    '7d': [{ name: 'Positivo', value: 45, prevValue: 42, color: 'hsl(var(--success))' }, { name: 'Neutro', value: 35, prevValue: 38, color: 'hsl(var(--muted-foreground))' }, { name: 'Negativo', value: 8, prevValue: 10, color: 'hsl(var(--destructive))' }],
    '30d': [{ name: 'Positivo', value: 52, prevValue: 45, color: 'hsl(var(--success))' }, { name: 'Neutro', value: 42, prevValue: 45, color: 'hsl(var(--muted-foreground))' }, { name: 'Negativo', value: 12, prevValue: 16, color: 'hsl(var(--destructive))' }],
    '90d': [{ name: 'Positivo', value: 68, prevValue: 55, color: 'hsl(var(--success))' }, { name: 'Neutro', value: 55, prevValue: 60, color: 'hsl(var(--muted-foreground))' }, { name: 'Negativo', value: 18, prevValue: 25, color: 'hsl(var(--destructive))' }],
  };
  return d[period];
};

export const getSentimentStats = (period: PeriodFilter) => {
  const data = getSentimentData(period);
  return { positivo: calcChange(data[0].value, data[0].prevValue), negativo: calcChange(data[2].value, data[2].prevValue) };
};

// ============================================================
// Séries reais
//
// Os gráficos acima são as séries fixas que a aba usava. Elas continuam
// existindo apenas como retrato de uma base sem nenhuma linha (tela nova).
// Abaixo, as mesmas quatro leituras calculadas a partir das linhas que o
// Dashboard já carrega (`useContacts` e `useInteractions`).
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
