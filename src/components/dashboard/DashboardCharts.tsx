import { motion } from 'framer-motion';
import { useMemo } from 'react';
import { Area, BarChart, Bar, PieChart, Pie, Cell, XAxis, YAxis,
  CartesianGrid, Tooltip, ResponsiveContainer, Legend, ComposedChart, Line,
} from 'recharts';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { TrendingUp, Activity, PieChart as PieChartIcon, BarChart3 } from 'lucide-react';
import { AccessibleChart } from '@/components/ui/accessible-chart';
import {
  type PeriodFilter,
  getRealActivityStats, getRealEvolutionData, getRealSentimentData, getRealRelationshipGroups,
} from './charts/ChartDataUtils';
import { startOfDay, format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { CustomTooltip, PieTooltip, ComparisonBadge, CountBadge, EmptyChartState } from './charts/ChartComponents';

export type { PeriodFilter };

export interface ChartContact {
  role?: string | null;
  relationship_score?: number | null;
  created_at?: string | null;
  updated_at?: string | null;
  [key: string]: unknown;
}

export interface ChartInteraction {
  created_at: string | null;
  type?: string | null;
  sentiment?: string | null;
  [key: string]: unknown;
}

interface ChartProps {
  period: PeriodFilter;
  contacts?: ChartContact[];
  interactions?: ChartInteraction[];
}

export const ActivityChart = ({ period, interactions = [] }: ChartProps) => {
  const temInteracoes = interactions.length > 0;
  const activityData = useMemo(() => {
    if (!interactions.length) return [];

    const now = new Date();
    const interval = period === '7d' ? 7 : period === '30d' ? 30 : 90;
    const data = [];
    
    for (let i = interval - 1; i >= 0; i--) {
      const day = startOfDay(new Date(now.getTime() - i * 24 * 60 * 60 * 1000));
      const nextDay = new Date(day.getTime() + 24 * 60 * 60 * 1000);
      
      const dayInteractions = interactions.filter(int => {
        const d = new Date(int.created_at ?? 0);
        return d >= day && d < nextDay;
      });
      
      data.push({
        name: format(day, interval <= 7 ? 'eee' : 'dd/MM', { locale: ptBR }),
        emails: dayInteractions.filter(int => int.type === 'email').length,
        reunioes: dayInteractions.filter(int => int.type === 'meeting').length,
        ligacoes: dayInteractions.filter(int => int.type === 'call').length,
      });
    }
    return data;
  }, [period, interactions]);

  // O badge compara o período atual com o anterior usando as linhas carregadas.
  // Sem interação nenhuma o card mostra o estado vazio: número inventado aqui
  // viraria decisão errada do gestor (A1-001).
  const stats = useMemo(() => getRealActivityStats(interactions, period), [period, interactions]);

  return (
    <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.2 }}>
      <Card className="h-full">
        <CardHeader className="pb-2">
          <div className="flex items-center justify-between">
            <CardTitle className="text-lg font-semibold flex items-center gap-2">
              <Activity className="w-5 h-5 text-primary" />
              Atividades Reais
            </CardTitle>
          </div>
          {temInteracoes && (
            <div className="flex flex-wrap gap-2 mt-2">
              <ComparisonBadge comparison={stats.emails} label="e-mails" />
              <ComparisonBadge comparison={stats.reunioes} label="reuniões" />
              <ComparisonBadge comparison={stats.ligacoes} label="ligações" />
            </div>
          )}
        </CardHeader>
        <CardContent>
          {!temInteracoes ? (
            <EmptyChartState message="Sem interação registrada no período" />
          ) : (
          <AccessibleChart 
            summary="Atividades reais do período" 
            data={activityData.map(d => ({ label: d.name, value: `${d.emails}e / ${d.reunioes}r / ${d.ligacoes}l` }))} 
            columns={['Período', 'Atividades']}
          >
            <div className="h-[260px]">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={activityData} barGap={2}>
                  <CartesianGrid strokeDasharray="3 3" className="stroke-border" />
                  <XAxis dataKey="name" tick={{ fill: 'hsl(var(--muted-foreground))', fontSize: 10 }} axisLine={{ stroke: 'hsl(var(--border))' }} />
                  <YAxis tick={{ fill: 'hsl(var(--muted-foreground))' }} axisLine={{ stroke: 'hsl(var(--border))' }} />
                  <Tooltip content={<CustomTooltip />} />
                  <Legend wrapperStyle={{ paddingTop: '10px' }} formatter={(value) => <span className="text-xs text-muted-foreground">{value}</span>} />
                  <Bar dataKey="emails" name="E-mails" fill="hsl(var(--primary))" radius={[2, 2, 0, 0]} />
                  <Bar dataKey="reunioes" name="Reuniões" fill="hsl(var(--success))" radius={[2, 2, 0, 0]} />
                  <Bar dataKey="ligacoes" name="Ligações" fill="hsl(var(--warning))" radius={[2, 2, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </AccessibleChart>
          )}
        </CardContent>
      </Card>
    </motion.div>
  );
};

export const RelationshipEvolutionChart = ({ period, contacts = [] }: ChartProps) => {
  // Serie calculada dos contatos carregados: score e a media do
  // relationship_score de quem foi atualizado no balde, contatos e a entrada
  // de contatos novos. Sem isso o card mostrava numeros inventados.
  const evolution = useMemo(() => getRealEvolutionData(contacts, period), [contacts, period]);
  return (
    <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.3 }}>
      <Card className="h-full">
        <CardHeader className="pb-2">
          <div className="flex items-center justify-between"><CardTitle className="text-lg font-semibold flex items-center gap-2"><TrendingUp className="w-5 h-5 text-success" />Evolução do Relacionamento</CardTitle></div>
          {evolution.hasData && (
            <div className="flex flex-wrap gap-2 mt-2"><ComparisonBadge comparison={evolution.stats.score} label="score" /><ComparisonBadge comparison={evolution.stats.contatos} label="contatos" /></div>
          )}
        </CardHeader>
        <CardContent>
          {!evolution.hasData ? (
            <EmptyChartState message="Sem contatos atualizados no período" />
          ) : (
          <div className="h-[260px]">
            <ResponsiveContainer width="100%" height="100%">
              <ComposedChart data={evolution.data}>
                <defs>
                  <linearGradient id="colorScore" x1="0" y1="0" x2="0" y2="1"><stop offset="5%" stopColor="hsl(var(--primary))" stopOpacity={0.3} /><stop offset="95%" stopColor="hsl(var(--primary))" stopOpacity={0} /></linearGradient>
                  <linearGradient id="colorContatos" x1="0" y1="0" x2="0" y2="1"><stop offset="5%" stopColor="hsl(var(--success))" stopOpacity={0.3} /><stop offset="95%" stopColor="hsl(var(--success))" stopOpacity={0} /></linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" className="stroke-border" />
                <XAxis dataKey="period" tick={{ fill: 'hsl(var(--muted-foreground))' }} axisLine={{ stroke: 'hsl(var(--border))' }} />
                <YAxis tick={{ fill: 'hsl(var(--muted-foreground))' }} axisLine={{ stroke: 'hsl(var(--border))' }} />
                <Tooltip content={<CustomTooltip />} />
                <Legend wrapperStyle={{ paddingTop: '10px' }} formatter={(value) => <span className="text-sm text-muted-foreground">{value}</span>} />
                <Area type="monotone" dataKey="score" name="Score Atual" stroke="hsl(var(--primary))" fillOpacity={1} fill="url(#colorScore)" strokeWidth={2} />
                <Line type="monotone" dataKey="prevScore" name="Score Anterior" stroke="hsl(var(--primary))" strokeDasharray="5 5" strokeWidth={2} dot={false} opacity={0.5} />
                <Area type="monotone" dataKey="contatos" name="Total Contatos" stroke="hsl(var(--success))" fillOpacity={1} fill="url(#colorContatos)" strokeWidth={2} />
              </ComposedChart>
            </ResponsiveContainer>
          </div>
          )}
        </CardContent>
      </Card>
    </motion.div>
  );
};

export const ContactDistributionChart = ({ contacts }: { contacts?: ChartContact[] }) => {
  const data = useMemo(() => {
    if (!contacts?.length) return [];
    const counts: Record<string, number> = {};
    contacts.forEach(c => {
      const role = c.role || 'contact';
      counts[role] = (counts[role] || 0) + 1;
    });
    
    const roleLabels: Record<string, { label: string, color: string }> = {
      owner: { label: 'Proprietário', color: 'hsl(var(--secondary))' },
      manager: { label: 'Gerente', color: 'hsl(var(--primary))' },
      buyer: { label: 'Comprador', color: 'hsl(var(--success))' },
      contact: { label: 'Contato', color: 'hsl(var(--muted-foreground))' },
    };

    return Object.entries(counts).map(([role, count]) => ({
      name: roleLabels[role]?.label || role,
      value: count,
      color: roleLabels[role]?.color || 'hsl(var(--muted))'
    }));
  }, [contacts]);

  return (
    <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.4 }}>
      <Card className="h-full">
        <CardHeader><CardTitle className="text-lg font-semibold flex items-center gap-2"><PieChartIcon className="w-5 h-5 text-info" />Distribuição Real</CardTitle></CardHeader>
        <CardContent>
          {data.length === 0 ? (
            <EmptyChartState message="Sem contato cadastrado para distribuir" className="h-[280px]" />
          ) : (
          <AccessibleChart summary="Distribuição real de contatos por função" data={data.map(d => ({ label: d.name, value: d.value }))} columns={['Função', 'Quantidade']}>
            <div className="h-[280px]">
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie data={data} cx="50%" cy="50%" innerRadius={60} outerRadius={100} paddingAngle={3} dataKey="value" label={({ name, percent }) => `${name} ${(percent * 100).toFixed(0)}%`} labelLine={{ stroke: 'hsl(var(--muted-foreground))' }}>
                    {data.map((entry, index) => <Cell key={`cell-${index}`} fill={entry.color} />)}
                  </Pie>
                  <Tooltip content={<PieTooltip />} />
                </PieChart>
              </ResponsiveContainer>
            </div>
          </AccessibleChart>
          )}
        </CardContent>
      </Card>
    </motion.div>
  );
};

export const RelationshipScoreChart = ({ period, contacts }: ChartProps) => {
  const hasContacts = Boolean(contacts?.length);
  const relationshipData = useMemo(
    () => (contacts?.length ? getRealRelationshipGroups(contacts) : []),
    [contacts],
  );

  return (
    <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.5 }}>
      <Card className="h-full">
        <CardHeader className="pb-2">
          <div className="flex items-center justify-between"><CardTitle className="text-lg font-semibold flex items-center gap-2"><BarChart3 className="w-5 h-5 text-warning" />Scores Reais</CardTitle></div>
          {/* Sem histórico do score por contato não existe "anterior": o badge
              mostra a contagem, não uma variação inventada. */}
          {hasContacts && (
            <div className="flex flex-wrap gap-2 mt-2">
              <CountBadge value={relationshipData[0].value} label="excelentes" />
            </div>
          )}
        </CardHeader>
        <CardContent>
          {!hasContacts ? (
            <EmptyChartState message="Sem contato com score para agrupar" />
          ) : (
          <div className="h-[260px]">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie data={relationshipData} cx="50%" cy="50%" innerRadius={50} outerRadius={85} paddingAngle={3} dataKey="value" label={({ percent }) => `${(percent * 100).toFixed(0)}%`} labelLine={{ stroke: 'hsl(var(--muted-foreground))' }}>
                  {relationshipData.map((entry, index) => <Cell key={`cell-${index}`} fill={entry.color} />)}
                </Pie>
                <Tooltip content={<PieTooltip />} />
                <Legend verticalAlign="bottom" formatter={(value) => <span className="text-xs text-muted-foreground">{value}</span>} />
              </PieChart>
            </ResponsiveContainer>
          </div>
          )}
        </CardContent>
      </Card>
    </motion.div>
  );
};

export const SentimentChart = ({ period, interactions = [] }: ChartProps) => {
  // Sentimento vem de interactions.sentiment (56k nulos, 7,4k neutral, 3k
  // positive na base). A serie anterior era fixa e comparava com um "anterior"
  // inventado; agora conta o periodo atual e o imediatamente anterior.
  const real = useMemo(() => getRealSentimentData(interactions, period), [interactions, period]);
  const comparisonData = real.data.map(item => ({ ...item, change: item.value - item.prevValue }));
  return (
    <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.6 }}>
      <Card className="h-full">
        <CardHeader className="pb-2">
          <div className="flex items-center justify-between"><CardTitle className="text-lg font-semibold flex items-center gap-2"><Activity className="w-5 h-5 text-accent" />Análise de Sentimento</CardTitle></div>
          {real.hasData && (
            <div className="flex flex-wrap gap-2 mt-2"><ComparisonBadge comparison={real.stats.positivo} label="positivo" /><ComparisonBadge comparison={real.stats.negativo} label="negativo" /></div>
          )}
        </CardHeader>
        <CardContent>
          {!real.hasData ? (
            <EmptyChartState message="Sem sentimento registrado no período" />
          ) : (
          <div className="h-[200px]">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={comparisonData} layout="vertical">
                <CartesianGrid strokeDasharray="3 3" className="stroke-border" />
                <XAxis type="number" tick={{ fill: 'hsl(var(--muted-foreground))' }} axisLine={{ stroke: 'hsl(var(--border))' }} />
                <YAxis type="category" dataKey="name" tick={{ fill: 'hsl(var(--muted-foreground))' }} axisLine={{ stroke: 'hsl(var(--border))' }} width={80} />
                <Tooltip content={<CustomTooltip />} />
                <Bar dataKey="value" name="Atual" radius={[0, 4, 4, 0]}>{comparisonData.map((entry, index) => <Cell key={`cell-${index}`} fill={entry.color} />)}</Bar>
                <Bar dataKey="prevValue" name="Anterior" radius={[0, 4, 4, 0]} opacity={0.4}>{comparisonData.map((entry, index) => <Cell key={`cell-prev-${index}`} fill={entry.color} />)}</Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
          )}
        </CardContent>
      </Card>
    </motion.div>
  );
};
