import { useParams } from 'react-router-dom';
import { Building2, Users, MessageSquare, Target, TrendingUp } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { useCompleteDashboard } from '@/hooks/useCompleteDashboard';

const DASHBOARD_TITLES: Record<string, { title: string; description: string; cards: string[] }> = {
  executive: {
    title: 'Vis\u00e3o Executiva',
    description: 'KPIs principais, pipeline e convers\u00e3o',
    cards: ['companies', 'contacts', 'interactions', 'conversion'],
  },
  sales: {
    title: 'Performance Comercial',
    description: 'M\u00e9tricas de vendas e convers\u00e3o',
    cards: ['conversion', 'deals', 'value'],
  },
  'customer-health': {
    title: 'Sa\u00fade do Cliente',
    description: 'Base ativa e sinais de relacionamento',
    cards: ['companies', 'contacts', 'interactions'],
  },
};

export default function EmbedDashboard() {
  const { id } = useParams<{ id: string }>();
  const { data, isLoading, error } = useCompleteDashboard();
  const config = DASHBOARD_TITLES[id ?? 'executive'] ?? DASHBOARD_TITLES.executive;

  if (isLoading) {
    return (
      <div className="p-4 space-y-3">
        <Skeleton className="h-6 w-48" />
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {[1, 2, 3, 4].map((i) => <Skeleton key={i} className="h-24" />)}
        </div>
      </div>
    );
  }

  if (error || !data) {
    return (
      <div className="p-6 text-center text-sm text-muted-foreground">
        N\u00e3o foi poss\u00edvel carregar este painel. Verifique se voc\u00ea est\u00e1 autenticado nesta sess\u00e3o.
      </div>
    );
  }

  const overview = data.overview;
  const cards: Record<string, { label: string; value: string; icon: typeof Building2 }> = {
    companies: { label: 'Empresas', value: overview.total_companies.toLocaleString('pt-BR'), icon: Building2 },
    contacts: { label: 'Contatos', value: overview.total_contacts.toLocaleString('pt-BR'), icon: Users },
    interactions: { label: 'Intera\u00e7\u00f5es', value: overview.total_interactions.toLocaleString('pt-BR'), icon: MessageSquare },
    conversion: { label: 'Conversão', value: `${overview.conversion_rate.toFixed(1)}%`, icon: Target },
    deals: { label: 'Neg\u00f3cios', value: overview.total_deals.toLocaleString('pt-BR'), icon: TrendingUp },
    value: { label: 'Valor ativo', value: 'R$ ' + overview.active_deals_value.toLocaleString('pt-BR'), icon: TrendingUp },
  };

  const shown = config.cards.map((c) => cards[c]).filter(Boolean);
  const maxStage = Math.max(1, ...data.pipeline.map((p) => p.count));

  return (
    <div className="p-4 space-y-4 bg-background min-h-screen">
      <div>
        <h1 className="text-lg font-semibold text-foreground">{config.title}</h1>
        <p className="text-xs text-muted-foreground">{config.description}</p>
      </div>

      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {shown.map((card) => (
          <Card key={card.label}>
            <CardContent className="pt-4">
              <div className="flex items-center gap-2 text-xs text-muted-foreground">
                <card.icon className="h-3.5 w-3.5" />
                {card.label}
              </div>
              <p className="mt-1 text-xl font-bold text-foreground">{card.value}</p>
            </CardContent>
          </Card>
        ))}
      </div>

      {data.pipeline.length > 0 && (
        <Card>
          <CardHeader className="pb-2">
            <CardTitle className="text-sm">Pipeline por est\u00e1gio</CardTitle>
            <CardDescription className="text-xs">Quantidade de neg\u00f3cios em cada etapa</CardDescription>
          </CardHeader>
          <CardContent className="space-y-2">
            {data.pipeline.slice(0, 8).map((stage) => (
              <div key={stage.stage} className="space-y-1">
                <div className="flex justify-between text-xs">
                  <span className="text-foreground">{stage.stage}</span>
                  <span className="text-muted-foreground">{stage.count}</span>
                </div>
                <div className="h-1.5 rounded-full bg-muted">
                  <div className="h-full rounded-full bg-primary" style={{ width: `${Math.round((stage.count / maxStage) * 100)}%` }} />
                </div>
              </div>
            ))}
          </CardContent>
        </Card>
      )}
    </div>
  );
}