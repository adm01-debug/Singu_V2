/** Maps route prefixes to their lazy chunk import */
const routeChunks: Record<string, () => Promise<unknown>> = {
  '/empresas': () => import('@/pages/Empresas'),
  '/contatos': () => import('@/pages/Contatos'),
  '/interacoes': () => import('@/pages/Interacoes'),
  '/analytics': () => import('@/pages/Analytics'),
  '/insights': () => import('@/pages/Insights'),
  '/calendario': () => import('@/pages/Calendario'),
   '/configuracoes': () => import('@/pages/Configuracoes'),
   '/pipeline': () => import('@/pages/Pipeline'),
   '/marketing': () => import('@/pages/MarketingHub'),
   '/network': () => import('@/pages/Network'),
   '/intelligence': () => import('@/pages/Intelligence'),
   '/nlp-analytics': () => import('@/pages/NLPAnalytics'),
   '/performance': () => import('@/pages/Performance'),
   '/bi': () => import('@/pages/BIAvancado'),
   '/suporte': () => import('@/pages/Suporte'),
   '/nps': () => import('@/pages/NPS'),
   '/mapa-empresas': () => import('@/pages/MapaEmpresas'),
   '/territorios': () => import('@/pages/Territorios'),
   '/abm': () => import('@/pages/ABM'),
   '/lead-scoring': () => import('@/pages/LeadScoring'),
   '/enrichment': () => import('@/pages/Enrichment'),
   '/conversation-intelligence': () => import('@/pages/ConversationIntelligence'),
   '/tarefas': () => import('@/pages/Tarefas'),
   '/automacoes': () => import('@/pages/Automacoes'),
   '/metas': () => import('@/pages/Metas'),
   '/landing-pages': () => import('@/pages/LandingPages'),
   '/sequencias': () => import('@/pages/Sequencias'),
   '/documentos': () => import('@/pages/Documentos'),
};

const prefetched = new Set<string>();

function prefetchRoute(path: string) {
  const key = Object.keys(routeChunks).find(k => path.startsWith(k));
  if (key && !prefetched.has(key)) {
    prefetched.add(key);
    routeChunks[key]();
  }
}

/** Hook to prefetch a route on demand (e.g., on hover of a non-link element) */
export function usePrefetch() {
  return { prefetch: prefetchRoute };
}
