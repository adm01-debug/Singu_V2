import { useState, useEffect, useCallback, useRef } from 'react';
import { usePageTitle } from '@/hooks/usePageTitle';
import { SEOHead } from '@/components/seo/SEOHead';
import { Sparkles, RefreshCw, Heart, Briefcase } from 'lucide-react';
import { AppLayout } from '@/components/layout/AppLayout';
import { Header } from '@/components/layout/Header';
import { Button } from '@/components/ui/button';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { PortfolioCompatibilityReport } from '@/components/triggers/PortfolioCompatibilityReport';
import { CompatibilityAlertsList } from '@/components/triggers/CompatibilityAlertsList';
import { SmartBreadcrumbs } from '@/components/navigation/SmartBreadcrumbs';
import { CarnegieDashboard, CarnegieExtendedLibrary } from '@/components/carnegie';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useFuzzySearch } from '@/hooks/useFuzzySearch';
import { toast } from 'sonner';
import { useAccessibleToast } from '@/hooks/useAccessibleToast';
import { cn } from '@/lib/utils';
import type { Tables } from '@/integrations/supabase/types';
import { logger } from "@/lib/logger";
import { InsightsContent } from './insights/InsightsContent';
import { z } from 'zod';

type Contact = Tables<'contacts'>;
type Interaction = Tables<'interactions'>;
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

const Insights = () => {
  usePageTitle('Insights');
  const { user, session } = useAuth();
  const accessibleToast = useAccessibleToast();
  const [insights, setInsights] = useState<AIInsight[]>([]);
  const [contacts, setContacts] = useState<Contact[]>([]);
  const [loading, setLoading] = useState(true);
  const [generating, setGenerating] = useState(false);

  const { query: searchTerm, setQuery: setSearchTerm, results: fuzzyResults, isSearching, clearSearch } = useFuzzySearch(insights, {
    keys: ['title', 'description', 'action_suggestion', 'category'], threshold: 0.3, minChars: 1,
  });

  const abortRef = useRef<AbortController | null>(null);

  const loadPersistedInsights = useCallback(async () => {
    if (!user) return;
    const { data, error } = await supabase
      .from('insights')
      .select('id, user_id, contact_id, category, title, description, action_suggestion, confidence, actionable, source, created_at, expires_at, dismissed')
      .eq('user_id', user.id)
      .eq('dismissed', false)
      .order('created_at', { ascending: false })
      .limit(50);
    if (error) { logger.error('Erro ao carregar insights persistidos:', error); return; }
    if (data?.length) {
      setInsights(data.map((i) => ({
        category: i.category,
        title: i.title,
        description: i.description ?? '',
        action_suggestion: i.action_suggestion ?? '',
        confidence: i.confidence ?? 0,
        actionable: i.actionable ?? false,
        contact_id: i.contact_id ?? undefined,
        priority: '',
      })));
    }
  }, [user]);

  const fetchData = useCallback(async () => {
    if (!user) return;
    abortRef.current?.abort();
    const controller = new AbortController();
    abortRef.current = controller;
    setLoading(true);
    // Os insights gerados nas visitas anteriores agora ficam persistidos
    // (PR #288) — carrega-os primeiro para a tela nunca abrir vazia.
    await loadPersistedInsights();
    try {
      const [contactsRes, interactionsRes, companiesRes] = await Promise.all([
        supabase.from('contacts').select('*').eq('user_id', user.id).limit(50),
        supabase.from('interactions').select('*').eq('user_id', user.id).order('created_at', { ascending: false }).limit(100),
        supabase.from('companies').select('id, nome_crm, ramo_atividade, financial_health').eq('user_id', user.id).limit(20),
      ]);
      if (controller.signal.aborted) return;
      if (contactsRes.error) throw contactsRes.error;
      if (interactionsRes.error) throw interactionsRes.error;
      if (companiesRes.error) throw companiesRes.error;
      setContacts(contactsRes.data || []);
      if (contactsRes.data?.length || interactionsRes.data?.length) {
        await generateInsights(contactsRes.data || [], interactionsRes.data || [], companiesRes.data || [], controller.signal);
      }
    } catch (error) {
      if (error instanceof Error && error.name === 'AbortError') return;
      logger.error('Error fetching data:', error);
      toast.error('Não foi possível carregar os dados para gerar insights.');
    }
    finally { if (!controller.signal.aborted) setLoading(false); }
  // session?.access_token can refresh hourly; including it ensures fetchData always
  // calls generateInsights with the current token, not a stale one from the initial render.
  }, [user, session?.access_token]); // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => { fetchData(); return () => { abortRef.current?.abort(); }; }, [fetchData]);

  const generateInsights = async (contactsData: Contact[], interactionsData: Interaction[], companiesData: Company[], signal?: AbortSignal) => {
    if (!session?.access_token) { toast.error('Você precisa estar logado para gerar insights'); return; }
    setGenerating(true);
    try {
      const response = await fetch(`${import.meta.env.VITE_SUPABASE_URL}/functions/v1/generate-insights`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${session.access_token}` },
        signal,
        body: JSON.stringify({
          contacts: contactsData.map(c => ({ id: c.id, name: `${c.first_name} ${c.last_name}`, role: c.role_title, relationship_score: c.relationship_score, relationship_stage: c.relationship_stage, sentiment: c.sentiment, last_interaction: c.updated_at })),
          interactions: interactionsData.map(i => ({ id: i.id, type: i.type, title: i.title, content: i.content?.slice(0, 200), sentiment: i.sentiment, follow_up_required: i.follow_up_required, created_at: i.created_at, contact_id: i.contact_id })),
          companies: companiesData.map(c => ({ id: c.id, name: c.nome_crm, industry: c.ramo_atividade, financial_health: c.financial_health })),
        }),
      });
      if (signal?.aborted) return;
      if (!response.ok) {
        const errorData: unknown = await response.json();
        const parsedError = z.object({ error: z.string() }).safeParse(errorData);
        throw new Error(parsedError.success ? parsedError.data.error : 'Erro ao gerar insights');
      }
      const payload: unknown = await response.json();
      const parsed = insightsResponseSchema.safeParse(payload);
      if (!parsed.success) throw new Error('Resposta inválida ao gerar insights. Tente novamente.');
      const data = parsed.data;
      setInsights(data.insights.map(insight => ({
        category: insight.category, title: insight.title, description: insight.description,
        action_suggestion: insight.action_suggestion, confidence: insight.confidence,
        actionable: insight.actionable, contact_id: insight.contact_id, priority: insight.priority,
      })));
      if (data.persistError) {
        accessibleToast.error(`Insights gerados, mas NAO foram salvos no historico (${data.persistError}).`);
      } else if (data.insights?.length > 0) accessibleToast.success(`${data.insights.length} insights gerados com IA!`);
      else accessibleToast.info('Adicione mais dados para gerar insights personalizados');
    } catch (error) {
      if (error instanceof Error && error.name === 'AbortError') return;
      logger.error('Error generating insights:', error); accessibleToast.error(error instanceof Error ? error.message : 'Erro ao gerar insights');
    }
    finally { if (!signal?.aborted) setGenerating(false); }
  };

  const handleRefreshInsights = async () => {
    try {
      if (!user) return;
      const [contactsRes, interactionsRes, companiesRes] = await Promise.all([
        supabase.from('contacts').select('*').eq('user_id', user.id).limit(50),
        supabase.from('interactions').select('*').eq('user_id', user.id).order('created_at', { ascending: false }).limit(100),
        supabase.from('companies').select('id, nome_crm, ramo_atividade, financial_health').eq('user_id', user.id).limit(20),
      ]);
      if (contactsRes.error) throw contactsRes.error;
      if (interactionsRes.error) throw interactionsRes.error;
      if (companiesRes.error) throw companiesRes.error;
      await generateInsights(contactsRes.data || [], interactionsRes.data || [], companiesRes.data || []);
    } catch (error) { logger.error('Error refreshing insights:', error); toast.error('Erro ao atualizar insights. Tente novamente.'); }
  };

  return (
    <AppLayout>
      <SEOHead title="Insights" description="Descobertas e recomendações de inteligência relacional" />
      <Header title="Insights com IA" subtitle="Análise inteligente dos seus relacionamentos e interações" hideBack />
      <div className="p-6 space-y-6">
        <SmartBreadcrumbs />
        <Tabs defaultValue="insights" className="space-y-6">
          <div className="flex items-center justify-between">
            <TabsList>
              <TabsTrigger value="insights" className="gap-2"><Sparkles className="w-4 h-4" />Insights IA</TabsTrigger>
              <TabsTrigger value="compatibility" className="gap-2"><Briefcase className="w-4 h-4" />Compatibilidade</TabsTrigger>
              <TabsTrigger value="carnegie" className="gap-2"><Heart className="w-4 h-4" />Carnegie</TabsTrigger>
            </TabsList>
            <Button onClick={handleRefreshInsights} disabled={generating} className="gap-2">
              <RefreshCw className={cn("w-4 h-4", generating && "animate-spin")} />
              {generating ? 'Gerando...' : 'Gerar Novos Insights'}
            </Button>
          </div>
          <TabsContent value="compatibility" className="mt-0 space-y-6">
            <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
              <div className="lg:col-span-2"><PortfolioCompatibilityReport /></div>
              <div><CompatibilityAlertsList maxItems={10} /></div>
            </div>
          </TabsContent>
          <TabsContent value="carnegie" className="mt-0 space-y-6">
            <CarnegieDashboard />
            <CarnegieExtendedLibrary />
          </TabsContent>
          <TabsContent value="insights" className="mt-0 space-y-6">
            <InsightsContent
              insights={insights} contacts={contacts} loading={loading} generating={generating}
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
