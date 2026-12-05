import React, { lazy, Suspense, useEffect, useMemo, useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { LayoutGrid } from 'lucide-react';
import { AppLayout } from '@/components/layout/AppLayout';
import { PageHeader } from '@/components/navigation/PageHeader';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Skeleton } from '@/components/ui/skeleton';
import { Button } from '@/components/ui/button';
import { DashboardErrorBoundary } from '@/components/dashboard/DashboardErrorBoundary';
import { BiLayoutEditor, type BitTabDefinition } from '@/components/bi/BiLayoutEditor';
import { useDashboardLayout } from '@/hooks/useDashboardLayout';
import { useToast } from '@/hooks/use-toast';

const CohortAnalysisAdvanced = lazy(() => import('@/components/bi/CohortAnalysisAdvanced'));
const DemandForecastPanel = lazy(() => import('@/components/bi/DemandForecastPanel'));
const ProfitabilityPanel = lazy(() => import('@/components/bi/ProfitabilityPanel'));
const GeoSalesHeatmap = lazy(() => import('@/components/bi/GeoSalesHeatmap'));
const EmbeddableDashboards = lazy(() => import('@/components/bi/EmbeddableDashboards'));

const TabSkeleton = () => <Skeleton className="h-96 rounded-lg" />;

const TAB_DEFS: BitTabDefinition[] = [
  { value: 'cohort', label: 'Coorte' },
  { value: 'forecast', label: 'Previs\u00e3o de Demanda' },
  { value: 'profitability', label: 'Rentabilidade' },
  { value: 'geo', label: 'Heat Map Geogr\u00e1fico' },
  { value: 'dashboards', label: 'Dashboards Embeddable' },
];

const PANELS: Record<string, { section: string; node: React.ReactNode }> = {
  cohort: { section: 'Coorte', node: <CohortAnalysisAdvanced /> },
  forecast: { section: 'Previs\u00e3o de Demanda', node: <DemandForecastPanel /> },
  profitability: { section: 'Rentabilidade', node: <ProfitabilityPanel /> },
  geo: { section: 'Heat Map Geogr\u00e1fico', node: <GeoSalesHeatmap /> },
  dashboards: { section: 'Dashboards Embeddable', node: <EmbeddableDashboards /> },
};

export default function BIAvancado() {
  const { toast } = useToast();
  const { savedWidgets, save } = useDashboardLayout();
  const [editing, setEditing] = useState(false);
  const [order, setOrder] = useState<string[]>(() => TAB_DEFS.map((t) => t.value));
  const [hidden, setHidden] = useState<string[]>([]);
  const [active, setActive] = useState('cohort');

  useEffect(() => {
    const widgets = savedWidgets;
    if (!widgets || widgets.length === 0) return;
    const visible = widgets.filter((v) => PANELS[v]);
    const off = TAB_DEFS.map((t) => t.value).filter((v) => !visible.includes(v));
    setOrder([...visible, ...off]);
    setHidden(off);
  }, [savedWidgets]);

  const visibleTabs = useMemo(
    () => order.filter((v) => !hidden.includes(v)).map((v) => TAB_DEFS.find((t) => t.value === v)).filter((t): t is BitTabDefinition => !!t),
    [order, hidden],
  );

  const activeValue = visibleTabs.some((t) => t.value === active) ? active : visibleTabs[0]?.value;

  const handleSave = () => {
    save.mutate(visibleTabs.map((t) => t.value), {
      onSuccess: () => {
        setEditing(false);
        toast({ title: 'Layout salvo', description: 'Sua ordem de abas foi aplicada.' });
      },
      onError: () => toast({ title: 'N\u00e3o foi poss\u00edvel salvar o layout', variant: 'destructive' }),
    });
  };

  return (
    <AppLayout>
      <Helmet>
        <title>BI Avan\u00e7ado | SINGU</title>
        <meta name="description" content="Business Intelligence avan\u00e7ado com cohort, forecasting, rentabilidade e heat maps geogr\u00e1ficos." />
      </Helmet>
      <div className="min-h-screen p-4 md:p-6 space-y-4">
        <PageHeader
          backTo="/"
          backLabel="Dashboard"
          title="Business Intelligence Avan\u00e7ado"
        />

        <div className="flex justify-end">
          <Button variant="outline" size="sm" onClick={() => setEditing((v) => !v)}>
            <LayoutGrid className="mr-1.5 h-4 w-4" />
            {editing ? 'Fechar layout' : 'Personalizar layout'}
          </Button>
        </div>

        {editing && (
          <BiLayoutEditor
            tabs={TAB_DEFS}
            order={order}
            hidden={hidden}
            onChange={({ order: nextOrder, hidden: nextHidden }) => {
              setOrder(nextOrder);
              setHidden(nextHidden);
            }}
            onSave={handleSave}
            isSaving={save.isPending}
          />
        )}

        {visibleTabs.length === 0 ? (
          <p className="text-sm text-muted-foreground py-8 text-center">Nenhuma aba vis\u00edvel. Abra "Personalizar layout" e ative ao menos uma.</p>
        ) : (
          <Tabs value={activeValue} onValueChange={setActive} className="space-y-4">
            <TabsList className="w-full overflow-x-auto scrollbar-hide flex h-auto gap-1 bg-muted/50 p-1">
              {visibleTabs.map((tab) => (
                <TabsTrigger key={tab.value} value={tab.value} className="text-xs sm:text-sm">
                  {tab.label}
                </TabsTrigger>
              ))}
            </TabsList>

            {visibleTabs.map((tab) => (
              <TabsContent key={tab.value} value={tab.value}>
                <DashboardErrorBoundary sectionName={PANELS[tab.value].section}>
                  <Suspense fallback={<TabSkeleton />}>
                    {PANELS[tab.value].node}
                  </Suspense>
                </DashboardErrorBoundary>
              </TabsContent>
            ))}
          </Tabs>
        )}
      </div>
    </AppLayout>
  );
}