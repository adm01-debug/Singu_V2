import { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { usePageTitle } from '@/hooks/usePageTitle';
import { SEOHead } from '@/components/seo/SEOHead';
import { Sparkles, RefreshCw, Heart, Briefcase, PhoneOff } from 'lucide-react';
import { AppLayout } from '@/components/layout/AppLayout';
import { Header } from '@/components/layout/Header';
import { Button } from '@/components/ui/button';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { PortfolioCompatibilityReport } from '@/components/triggers/PortfolioCompatibilityReport';
import { CompatibilityAlertsList } from '@/components/triggers/CompatibilityAlertsList';
import { SmartBreadcrumbs } from '@/components/navigation/SmartBreadcrumbs';
import { CarnegieDashboard, CarnegieExtendedLibrary } from '@/components/carnegie';
import { CarteiraParadaPanel } from '@/components/insights/CarteiraParadaPanel';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useFuzzySearch } from '@/hooks/useFuzzySearch';
import { useAccessibleToast } from '@/hooks/useAccessibleToast';
import { cn } from '@/lib/utils';
import type { Tables } from '@/integrations/supabase/types';
import { logger } from "@/lib/logger";
import { parseApiError } from '@/lib/errorMessages';
import { InsightsContent } from './insights/InsightsContent';
import { z } from 'zod';

type Contact = Tables<'contacts'>;
type Company = Pick<Tables<'companies'>, 'id' | 'nome_crm' | 'ramo_atividade' | 'financial_health'>;

const insightsResponseSchema = z.object({
  insights: z.array(z.object({
    category: z.string(), title: z.string(), description: z.string(), action_suggestion: z.string(),
    confidence: z.number().finite(), actionable: z.boolean(), contact_id: z.string().optional(), priority: z.string(),
  })),
  // Quando o insert no banco falha a function ainda devolve os insights (para não
  // sumir com o resultado pago), mas marca a falha: a tela precisa avisar que o
  // insight NAO foi salvo, senao o usuario acredita que ele esta no historico.
  persistError: z.string().optional(),
});
interface AIInsight {
  category: string; title: string; description: string; action_suggestion: string;
  confidence: number; actionable: boolean; contact_id?: string; priority: string;
}

const ABAS = ['insights', 'compatibility', 'carnegie', 'carteira-parada'] as const;

const Insights = () => {
  usePageTitle('Insights');
  const [searchParams, setSearchParams] = useSearchParams();
  const abaParam = searchParams.get('tab');
  const abaAtiva = ABAS.find((a) => a === abaParam) ?? 'insights';
  const trocarAba = (aba: string) => {
    const next = new URLSearchParams(searchParams);
    if (aba === 'insights') next.delete('tab');
    else next.set('tab', aba);
    setSearchParams(next, { replace: true });
  };
  const { user } = useAuth();
  const accessibleToast = useAccessibleToast();
  const queryClient = useQueryClient();
  // Só é usado quando o insert no banco falha: aí a tela mostra o que a IA
  // devolveu mesmo sem histórico, em vez de parecer que nada foi gerado.
  const [insightsNaoSalvos, setInsightsNaoSalvos] = useState<AIInsight[]>([]);

  const chaveInsights = ['insights-persistidos', user?.id];

  const { data: insightsPersistidos = [], isLoading: carregandoInsights } = useQuery({
    queryKey: chaveInsights,
    enabled: !!user,
    staleTime: 2 * 60_000,
    queryFn: async (): Promise<AIInsight[]> => {
      if (!user) return [];
      const { data, error } = await supabase
        .from('insights')
        .select('id, user_id, contact_id, category, title, description, action_suggestion, confidence, actionable, source, created_at, expires_at, dismissed')
        .eq('user_id', user.id)
        .eq('dismissed', false)
        .order('created_at', { ascending: false })
        .limit(50);
      if (error) throw error;
      return (data ?? []).map((i) => ({
        category: i.category,
        title: i.title,
        description: i.description ?? '',
        action_suggestion: i.action_suggestion ?? '',
        confidence: i.confidence ?? 0,
        actionable: i.actionable ?? false,
        contact_id: i.contact_id ?? undefined,
        priority: '',
      }));
    },
  });

  const { data: contacts = [], isLoading: carregandoContatos } = useQuery({
    queryKey: ['insights-contatos', user?.id],
    enabled: !!user,
    staleTime: 5 * 60_000,
    queryFn: async (): Promise<Contact[]> => {
      if (!user) return [];
      const { data, error } = await supabase.from('contacts').select('*').eq('user_id', user.id).limit(50);
      if (error) throw error;
      return data ?? [];
    },
  });

  // Geração é paga (LLM) e por isso só acontece no clique do botão: antes rodava
  // dentro de um useEffect, ou seja, uma chamada de IA por visita à tela.
  const gerar = useMutation({
    mutationFn: async () => {
      if (!user) throw new Error('Você precisa estar logado para gerar insights');
      const [contatosRes, interacoesRes, empresasRes] = await Promise.all([
        supabase.from('contacts').select('*').eq('user_id', user.id).limit(50),
        supabase.from('interactions').select('*').eq('user_id', user.id).order('created_at', { ascending: false }).limit(100),
        supabase.from('companies').select('id, nome_crm, ramo_atividade, financial_health').eq('user_id', user.id).limit(20),
      ]);
      if (contatosRes.error) throw contatosRes.error;
      if (interacoesRes.error) throw interacoesRes.error;
      if (empresasRes.error) throw empresasRes.error;

      const contatos = contatosRes.data ?? [];
      const interacoes = interacoesRes.data ?? [];
      const empresas = (empresasRes.data ?? []) as Company[];
      if (!contatos.length && !interacoes.length) return null;

      const { data, error } = await supabase.functions.invoke('generate-insights', {
        body: {
          contacts: contatos.map((c) => ({ id: c.id, name: `${c.first_name} ${c.last_name}`, role: c.role_title, relationship_score: c.relationship_score, relationship_stage: c.relationship_stage, sentiment: c.sentiment, last_interaction: c.updated_at })),
          interactions: interacoes.map((i) => ({ id: i.id, type: i.type, title: i.title, content: i.content?.slice(0, 200), sentiment: i.sentiment, follow_up_required: i.follow_up_required, created_at: i.created_at, contact_id: i.contact_id })),
          companies: empresas.map((c) => ({ id: c.id, name: c.nome_crm, industry: c.ramo_atividade, financial_health: c.financial_health })),
        },
      });
      if (error) throw error;

      const parsed = insightsResponseSchema.safeParse(data);
      if (!parsed.success) throw new Error('Resposta inválida ao gerar insights. Tente novamente.');
      return parsed.data;
    },
    onSuccess: (resultado) => {
      if (!resultado) {
        accessibleToast.info('Adicione mais dados para gerar insights personalizados');
        return;
      }
      if (resultado.persistError) {
        setInsightsNaoSalvos(resultado.insights);
        accessibleToast.error(`Insights gerados, mas NAO foram salvos no historico (${resultado.persistError}).`);
        return;
      }
      setInsightsNaoSalvos([]);
      queryClient.invalidateQueries({ queryKey: chaveInsights });
      if (resultado.insights.length > 0) accessibleToast.success(`${resultado.insights.length} insights gerados com IA!`);
      else accessibleToast.info('Adicione mais dados para gerar insights personalizados');
    },
    onError: (erro: Error) => {
      logger.error('Error generating insights:', erro);
      accessibleToast.error(parseApiError(erro));
    },
  });

  const insights = insightsNaoSalvos.length > 0 ? insightsNaoSalvos : insightsPersistidos;
  const gerando = gerar.isPending;

  const { query: searchTerm, setQuery: setSearchTerm, results: fuzzyResults, isSearching, clearSearch } = useFuzzySearch(insights, {
    keys: ['title', 'description', 'action_suggestion', 'category'], threshold: 0.3, minChars: 1,
  });

  return (
    <AppLayout>
      <SEOHead title="Insights" description="Descobertas e recomendações de inteligência relacional" />
      <Header title="Insights com IA" subtitle="Análise inteligente dos seus relacionamentos e interações" hideBack />
      <div className="p-6 space-y-6">
        <SmartBreadcrumbs />
        <Tabs value={abaAtiva} onValueChange={trocarAba} className="space-y-6">
          <div className="flex items-center justify-between">
            <TabsList>
              <TabsTrigger value="insights" className="gap-2"><Sparkles className="w-4 h-4" />Insights IA</TabsTrigger>
              <TabsTrigger value="compatibility" className="gap-2"><Briefcase className="w-4 h-4" />Compatibilidade</TabsTrigger>
              <TabsTrigger value="carnegie" className="gap-2"><Heart className="w-4 h-4" />Carnegie</TabsTrigger>
              <TabsTrigger value="carteira-parada" className="gap-2"><PhoneOff className="w-4 h-4" />Carteira parada</TabsTrigger>
            </TabsList>
            <Button onClick={() => gerar.mutate()} disabled={gerando} className="gap-2">
              <RefreshCw className={cn("w-4 h-4", gerando && "animate-spin")} />
              {gerando ? 'Gerando...' : 'Gerar Novos Insights'}
            </Button>
          </div>
          <TabsContent value="compatibility" className="mt-0 space-y-6">
            <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
              <div className="lg:col-span-2"><PortfolioCompatibilityReport /></div>
              <div><CompatibilityAlertsList maxItems={10} /></div>
            </div>
          </TabsContent>
          <TabsContent value="carteira-parada" className="mt-0 space-y-6">
            <CarteiraParadaPanel />
          </TabsContent>
          <TabsContent value="carnegie" className="mt-0 space-y-6">
            <CarnegieDashboard />
            <CarnegieExtendedLibrary />
          </TabsContent>
          <TabsContent value="insights" className="mt-0 space-y-6">
            <InsightsContent
              insights={insights} contacts={contacts}
              loading={carregandoInsights || carregandoContatos} generating={gerando}
              searchTerm={searchTerm} setSearchTerm={setSearchTerm} isSearching={isSearching}
              clearSearch={clearSearch} fuzzyResults={fuzzyResults}
            />
          </TabsContent>
        </Tabs>
      </div>
    </AppLayout>
  );
};

export default Insights;
