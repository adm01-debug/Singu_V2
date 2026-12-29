import { Suspense } from 'react';
import { Routes, Route, Navigate, Outlet, useParams, useLocation } from 'react-router-dom';
 import { RequireAuth } from '@/hooks/useAuth';
import { ErrorBoundary } from '@/components/feedback/ErrorBoundary';
import { RequirePermission } from '@/components/auth/RequirePermission';
import { RequireAnyRole } from '@/components/auth/RequireAnyRole';
import { PageLoadingFallback } from '@/components/feedback/PageLoadingFallback';
import { useRageClickDetector } from '@/hooks/useRageClickDetector';
import { useWebVitals } from '@/hooks/useWebVitals';
import { useOnlineStatus } from '@/hooks/useOnlineStatus';
import { useCircuitBreakerHandler } from '@/hooks/useCircuitBreakerHandler';
import { useViewTransitions } from '@/hooks/useViewTransitions';
import {
  ContactsPageSkeleton,
  CompaniesPageSkeleton,
  InteractionsPageSkeleton,
  AnalyticsPageSkeleton,
  InsightsPageSkeleton,
  CalendarPageSkeleton,
  SettingsPageSkeleton,
  NetworkPageSkeleton,
} from '@/components/skeletons/PageSkeletons';
import { AppLayout } from '@/components/layout/AppLayout';
import * as P from './lazyPages';

/** FX-1: redireciona o deep link legado `/ficha-360/<id>` para `/contatos/<id>/ficha-360`, mantendo filtros. */
const Ficha360LegacyRedirect = () => {
  const { id } = useParams();
  const { search } = useLocation();
  return <Navigate to={`/contatos/${id}/ficha-360${search}`} replace />;
};
/** Suspense + ErrorBoundary wrapper for lazy routes */
const LazyPage = ({ children, fallback }: { children: React.ReactNode; fallback?: React.ReactNode }) => (
  <ErrorBoundary showDetails={import.meta.env.DEV}>
    <Suspense fallback={fallback || <PageLoadingFallback />}>{children}</Suspense>
  </ErrorBoundary>
);

 const Protected = ({ children, fallback }: { children: React.ReactNode; fallback?: React.ReactNode }) => (
   <RequireAuth>
     <LazyPage fallback={fallback}>
       <P.MFAGuardLazy setupFallback={<P.SecurityPage recoveryOnly />}>
         {children}
       </P.MFAGuardLazy>
     </LazyPage>
   </RequireAuth>
 );

const Admin = ({ children }: { children: React.ReactNode }) => (
  <RequireAuth>
    <LazyPage>
      <P.MFAGuardLazy>
        <P.RequireAdminLazy>{children}</P.RequireAdminLazy>
      </P.MFAGuardLazy>
    </LazyPage>
  </RequireAuth>
);

/** Quem vê a fila da Inteligência Comercial e a fila de revisão (as RPCs checam o mesmo no banco). */
const PAPEIS_FILA_IC = ['inteligencia_comercial', 'manager', 'admin'] as const;

/** Shell autenticado das rotas abaixo: sidebar, header, breadcrumb e chrome global. */
const AppShell = () => (
  <RequireAuth>
    <AppLayout>
      <Outlet />
    </AppLayout>
  </RequireAuth>
);

export const AppRoutes = () => {
  // FRON-223: o detector de rage click estava preso ao AppLayout, que não é shell
  // global (admin, /whatsapp e páginas públicas não passam por ele). Uma única
  // chamada aqui cobre todas as rotas; AppLayout não chama mais o hook.
  useRageClickDetector();
  useWebVitals();
  useViewTransitions();
  useOnlineStatus({
    onOffline: () => import('sonner').then(m => m.toast.warning('Conexão perdida', { description: 'Você está offline.' })),
    onOnline: () => import('sonner').then(m => m.toast.success('Conexão restaurada')),
  });
  useCircuitBreakerHandler();

  return (
    <Routes>
      {/* Public routes */}
      <Route path="/auth" element={<LazyPage><P.Auth /></LazyPage>} />
      <Route path="/survey/:token" element={<LazyPage><P.PublicSurvey /></LazyPage>} />
      <Route path="/lp/:slug" element={<LazyPage><P.PublicLandingPage /></LazyPage>} />
      <Route path="/f/:slug" element={<LazyPage><P.PublicForm /></LazyPage>} />
      <Route path="/lm/:slug" element={<LazyPage><P.PublicLeadMagnet /></LazyPage>} />
      <Route path="/dr/:token" element={<LazyPage><P.PublicDealRoomPage /></LazyPage>} />
      <Route path="/signature/:token" element={<LazyPage><P.PublicSignaturePage /></LazyPage>} />
      <Route path="/status" element={<LazyPage><P.StatusPage /></LazyPage>} />
      <Route path="/design-system" element={<LazyPage><P.DesignSystem /></LazyPage>} />
      <Route path="/reset-password" element={<LazyPage><P.ResetPassword /></LazyPage>} />
      <Route path="/sso/callback" element={<LazyPage><P.SSOCallbackPage /></LazyPage>} />
      <Route path="/onboarding" element={<Protected><P.Onboarding /></Protected>} />

      {/* Protected — core */}
      <Route path="/empresas" element={<Protected fallback={<CompaniesPageSkeleton />}><P.Empresas /></Protected>} />
      <Route path="/empresas/lixeira" element={<Protected fallback={<CompaniesPageSkeleton />}><P.EmpresasLixeira /></Protected>} />
      <Route path="/empresas/:id" element={<Protected fallback={<CompaniesPageSkeleton />}><P.EmpresaDetalhe /></Protected>} />
      <Route path="/empresas/:companyId/analytics" element={<Protected fallback={<CompaniesPageSkeleton />}><P.CompanyProfileAnalytics /></Protected>} />
      <Route path="/contatos" element={<Protected fallback={<ContactsPageSkeleton />}><P.Contatos /></Protected>} />
      <Route path="/contatos/:id" element={<Protected fallback={<ContactsPageSkeleton />}><P.ContatoDetalhe /></Protected>} />
      <Route path="/contatos/:id/ficha-360" element={<Protected fallback={<ContactsPageSkeleton />}><P.Ficha360 /></Protected>} />
      {/* FX-1: alias dos links antigos `/ficha-360/<id>` compartilhados antes da rota canônica, preservando query string */}
      <Route
        path="/ficha-360/:id"
        element={<Protected fallback={<ContactsPageSkeleton />}><Ficha360LegacyRedirect /></Protected>}
      />
      <Route path="/interacoes" element={<Protected fallback={<InteractionsPageSkeleton />}><P.Interacoes /></Protected>} />
      <Route path="/insights" element={<Protected fallback={<InsightsPageSkeleton />}><P.Insights /></Protected>} />
      <Route path="/nlp-analytics" element={<Protected fallback={<AnalyticsPageSkeleton />}><RequirePermission permission="view_analytics"><P.NLPAnalytics /></RequirePermission></Protected>} />
      <Route path="/analytics" element={<Protected fallback={<AnalyticsPageSkeleton />}><RequirePermission permission="view_analytics"><P.Analytics /></RequirePermission></Protected>} />
      <Route path="/inteligencia-ramos" element={<Protected fallback={<AnalyticsPageSkeleton />}><P.InteligenciaRamos /></Protected>} />
      <Route path="/funil-vendas" element={<Protected fallback={<AnalyticsPageSkeleton />}><RequirePermission permission="view_analytics"><P.FunilVendas /></RequirePermission></Protected>} />
      <Route path="/configuracoes" element={<Protected fallback={<SettingsPageSkeleton />}><RequirePermission permission="view_settings"><P.Configuracoes /></RequirePermission></Protected>} />
      <Route path="/calendario" element={<Protected fallback={<CalendarPageSkeleton />}><P.Calendario /></Protected>} />
      <Route path="/network" element={<Protected fallback={<NetworkPageSkeleton />}><P.Network /></Protected>} />
      <Route path="/relatorio/:id" element={<Protected><P.RelatorioContato /></Protected>} />

      {/* Protected — automação/marketing */}
      <Route path="/whatsapp" element={<RequireAuth><Navigate to="/interacoes?canal=whatsapp" replace /></RequireAuth>} />

      {/* Admin routes */}

      {/* Embed: sem shell de proposito (iframe externo). */}
      <Route path="/embed/dashboard/:id" element={<Protected><P.EmbedDashboard /></Protected>} />

      {/* Shell autenticado — o AppLayout entra uma vez, pela rota-pai, para todas as
          rotas abaixo (UX-001). As guardas seguem em cada filha: o RequireAuth aqui
          só impede o shell de montar antes do redirect para /auth. Rota-pai sem
          `path` de propósito — assim cada filha mantém o caminho absoluto e nenhuma
          URL muda. Página que já renderiza o próprio <AppLayout> NÃO entra aqui:
          dois shells = duas sidebars (travado em shell-de-rotas.test.ts). */}
      <Route element={<AppShell />}>
        <Route path="/cadastro" element={<Protected><P.Cadastro /></Protected>} />
        <Route path="/whatsapp/importar" element={<Protected><P.WhatsAppImport /></Protected>} />
        <Route path="/historico" element={<Protected><P.Historico /></Protected>} />
        <Route path="/perfis-comportamentais" element={<Protected><P.PerfisComportamentais /></Protected>} />
        <Route path="/notificacoes/configuracoes" element={<Protected><P.NotificacoesConfig /></Protected>} />
        <Route path="/intelligence/relacionamento/auditoria" element={<Protected><RequirePermission permission="view_audit"><P.CRMRelationshipAudit /></RequirePermission></Protected>} />
        <Route path="/biblioteca-relatorios" element={<Protected><P.BibliotecaRelatorios /></Protected>} />
        <Route path="/novidades-produtos" element={<Protected><P.NovidadesProdutos /></Protected>} />
        <Route path="/tarefas-vendas" element={<Protected><P.TarefasVendas /></Protected>} />
        <Route path="/meu-dia" element={<Protected><P.MeuDia /></Protected>} />
        <Route path="/oportunidades" element={<Protected><P.Oportunidades /></Protected>} />
        <Route path="/cadencias-automacoes" element={<Protected><P.CadenciasAutomacoes /></Protected>} />
        <Route path="/modelos-webhooks" element={<Protected><P.ModelosWebhooks /></Protected>} />
        <Route path="/relatorios-agendados" element={<Protected><P.RelatoriosAgendados /></Protected>} />
        <Route path="/central-notificacoes" element={<Protected><P.CentralNotificacoes /></Protected>} />
        <Route path="/carteira-lote" element={<Protected><P.CarteiraLote /></Protected>} />
        <Route path="/qualidade-cadastro" element={<Protected><P.QualidadeCadastro /></Protected>} />
        <Route path="/avaliacao-parceiros" element={<Protected><P.AvaliacaoParceiros /></Protected>} />
        <Route path="/territorios" element={<Protected><P.Territorios /></Protected>} />
        <Route path="/aprovacoes-follow-up" element={<Protected><P.AprovacoesFollowUp /></Protected>} />
        <Route path="/territory-optimization" element={<Protected><P.TerritoryOptimization /></Protected>} />
        <Route path="/leads" element={<Protected><P.Leads /></Protected>} />
        <Route path="/lead-scoring" element={<Protected><P.LeadScoringPage /></Protected>} />
        <Route path="/lead-scoring/config" element={<Protected><P.LeadScoringConfigPage /></Protected>} />
        <Route path="/lead-scoring/automations" element={<Protected><P.LeadScoringAutomationsPage /></Protected>} />
        <Route path="/enrichment" element={<Protected><P.EnrichmentPage /></Protected>} />
        <Route path="/win-loss" element={<Protected><P.WinLossPage /></Protected>} />
        <Route path="/win-loss/setup" element={<Protected><P.WinLossSetupPage /></Protected>} />
        <Route path="/forecasting" element={<Protected><P.ForecastingPage /></Protected>} />
        <Route path="/forecasting/setup" element={<Protected><P.ForecastingSetupPage /></Protected>} />
        <Route path="/revops" element={<Protected><P.RevOpsPage /></Protected>} />
        <Route path="/customer-success" element={<Protected><P.CustomerSuccessPage /></Protected>} />
        <Route path="/customer-success/account/:id" element={<Protected><P.CustomerSuccessAccountPage /></Protected>} />
        <Route path="/deal-rooms" element={<Protected><P.DealRoomsPage /></Protected>} />
        <Route path="/deal-rooms/:id" element={<Protected><P.DealRoomDetailPage /></Protected>} />
        <Route path="/playbooks" element={<Protected><RequirePermission permission="view_playbooks"><P.PlaybooksPage /></RequirePermission></Protected>} />
        <Route path="/playbooks/new" element={<Protected><RequirePermission permission="view_playbooks"><P.PlaybookFormPage /></RequirePermission></Protected>} />
        <Route path="/playbooks/battle-cards/new" element={<Protected><RequirePermission permission="view_playbooks"><P.BattleCardFormPage /></RequirePermission></Protected>} />
        <Route path="/playbooks/battle-cards/:id/edit" element={<Protected><RequirePermission permission="view_playbooks"><P.BattleCardFormPage /></RequirePermission></Protected>} />
        <Route path="/playbooks/battle-cards/:id" element={<Protected><RequirePermission permission="view_playbooks"><P.BattleCardDetailPage /></RequirePermission></Protected>} />
        <Route path="/playbooks/:id/edit" element={<Protected><RequirePermission permission="view_playbooks"><P.PlaybookFormPage /></RequirePermission></Protected>} />
        <Route path="/playbooks/:id" element={<Protected><RequirePermission permission="view_playbooks"><P.PlaybookDetailPage /></RequirePermission></Protected>} />
        <Route path="/tarefas" element={<Protected><P.Tarefas /></Protected>} />
        <Route path="/minha-carteira" element={<Protected><P.MinhaCarteira /></Protected>} />
        <Route path="/fila-ic" element={<Protected><RequireAnyRole roles={PAPEIS_FILA_IC}><P.FilaInteligenciaComercial /></RequireAnyRole></Protected>} />
        <Route path="/fila-revisao" element={<Protected><RequireAnyRole roles={PAPEIS_FILA_IC}><P.FilaRevisao /></RequireAnyRole></Protected>} />
        <Route path="/comissoes" element={<Protected><RequirePermission permission="view_sales"><P.Comissoes /></RequirePermission></Protected>} />
        <Route path="/sms-marketing" element={<Protected><P.SmsMarketing /></Protected>} />
        <Route path="/marketing" element={<Protected><P.MarketingHub /></Protected>} />
        <Route path="/marketing/forms/:id" element={<Protected><P.MarketingFormDetail /></Protected>} />
        <Route path="/marketing/lead-magnets/:id" element={<Protected><P.MarketingMagnetDetail /></Protected>} />
        <Route path="/crm/copywriting" element={<Protected><P.CopywritingEnterprise /></Protected>} />
        <Route path="/deduplicacao" element={<Protected><P.Deduplicacao /></Protected>} />
        <Route path="/erp" element={<Protected><P.ErpViewer /></Protected>} />
        <Route path="/seguranca" element={<Protected><P.SecurityPage /></Protected>} />

        {/* Admin */}
        <Route path="/rodizio" element={<Admin><P.Rodizio /></Admin>} />
        <Route path="/admin" element={<Admin><P.AdminDashboard /></Admin>} />
        <Route path="/admin/roles" element={<Admin><P.RolesPage /></Admin>} />
        <Route path="/admin/permissions" element={<Admin><P.PermissionsPage /></Admin>} />
        <Route path="/admin/role-permissions" element={<Admin><P.RolePermissionsPage /></Admin>} />
        <Route path="/admin/seguranca" element={<Admin><P.AdminSegurancaPage /></Admin>} />
        <Route path="/admin/schema-drift" element={<Admin><P.AdminSchemaDrift /></Admin>} />
        <Route path="/admin/carteira" element={<Admin><P.AdminCarteira /></Admin>} />
        <Route path="/admin/sistema" element={<Admin><P.AdminSistema /></Admin>} />
        <Route path="/admin/console-dados" element={<Admin><P.AdminConsoleDados /></Admin>} />
        <Route path="/recalculos" element={<Protected><P.Recalculos /></Protected>} />
        <Route path="/exportacoes" element={<Protected><P.Exportacoes /></Protected>} />
        <Route path="/agenda-documentos" element={<Protected><P.AgendaDocumentos /></Protected>} />
        <Route path="/parceiros-rotinas" element={<Admin><P.ParceirosRotinas /></Admin>} />
        <Route path="/rodizio-acoes" element={<Admin><P.RodizioAcoes /></Admin>} />
        <Route path="/admin/catalogo-rpc" element={<Admin><P.AdminCatalogoRpc /></Admin>} />
        <Route path="/admin/barramento" element={<Admin><P.AdminBarramento /></Admin>} />
        <Route path="/admin/email-diagnostics" element={<Admin><P.AdminEmailDiagnostics /></Admin>} />
        <Route path="/admin/voice-diagnostics" element={<Admin><P.AdminVoiceDiagnostics /></Admin>} />
        <Route path="/admin/lux-config" element={<Admin><P.AdminLuxConfig /></Admin>} />
        <Route path="/admin/secrets-management" element={<Admin><P.AdminSecretsManagement /></Admin>} />
        <Route path="/admin/conexoes" element={<Admin><P.AdminConexoes /></Admin>} />
        <Route path="/admin/conexoes/logs" element={<Admin><P.AdminConexoesLogs /></Admin>} />
        <Route path="/admin/audit-trail" element={<Admin><P.AdminAuditTrail /></Admin>} />
        <Route path="/admin/knowledge-export" element={<Admin><P.AdminKnowledgeExport /></Admin>} />
        <Route path="/admin/error-logs" element={<Admin><P.AdminErrorLogs /></Admin>} />
        <Route path="/admin/docs" element={<Admin><P.DocsPage /></Admin>} />
        <Route path="/admin/feature-flags" element={<Admin><P.AdminFeatureFlagsPage /></Admin>} />
        <Route path="/admin/error-budget" element={<Admin><P.AdminErrorBudget /></Admin>} />
        <Route path="/admin/insight-feedback" element={<Admin><P.AdminInsightFeedback /></Admin>} />
        <Route path="/admin/behavioral-regen-audit" element={<Admin><P.AdminBehavioralRegenAudit /></Admin>} />
        {/* __MOVED_START__ */}
      <Route path="/" element={<Protected><P.Index /></Protected>} />
      {/* __MOVED_END__ */}
        <Route path="/grupos-economicos" element={<Protected><P.GruposEconomicos /></Protected>} />
        <Route path="/inbox" element={<Protected><P.Inbox /></Protected>} />
        <Route path="/pipeline" element={<Protected><P.PipelinePage /></Protected>} />
        <Route path="/notificacoes" element={<Protected><P.Notificacoes /></Protected>} />
        <Route path="/intelligence" element={<Protected><P.Intelligence /></Protected>} />
        <Route path="/intelligence/auditoria" element={<Protected><RequirePermission permission="view_audit"><P.RecommendationAudit /></RequirePermission></Protected>} />
        <Route path="/automacoes" element={<Protected><P.Automacoes /></Protected>} />
        <Route path="/sequencias" element={<Protected><RequirePermission permission="view_cadences"><P.Sequencias /></RequirePermission></Protected>} />
        <Route path="/mapa-empresas" element={<Protected><P.MapaEmpresas /></Protected>} />
        <Route path="/metas" element={<Protected><RequirePermission permission="view_goals"><P.Metas /></RequirePermission></Protected>} />
        <Route path="/performance" element={<Protected><P.Performance /></Protected>} />
        <Route path="/abm" element={<Protected><P.ABM /></Protected>} />
        <Route path="/abm/campanhas" element={<Protected><P.ABMCampaigns /></Protected>} />
        <Route path="/abm/:id" element={<Protected><P.ABMAccountDetail /></Protected>} />
        <Route path="/intent" element={<Protected><P.IntentPage /></Protected>} />
        <Route path="/intent/setup" element={<Protected><P.IntentSetupPage /></Protected>} />
        <Route path="/conversation-intelligence" element={<Protected><P.ConversationIntelligencePage /></Protected>} />
        <Route path="/conversation-intelligence/setup" element={<Protected><P.ConversationIntelligenceSetupPage /></Protected>} />
        <Route path="/bi" element={<Protected><P.BIAvancado /></Protected>} />
        <Route path="/suporte" element={<Protected><P.Suporte /></Protected>} />
        <Route path="/report-builder" element={<Protected><P.ReportBuilder /></Protected>} />
        <Route path="/relatorios-customizaveis" element={<Protected><P.CustomReports /></Protected>} />
        <Route path="/assistente" element={<Protected><P.Assistente /></Protected>} />
        <Route path="/nps" element={<Protected><P.NPS /></Protected>} />
        <Route path="/campanhas" element={<Protected><P.Campanhas /></Protected>} />
        <Route path="/knowledge-base" element={<Protected><P.KnowledgeBase /></Protected>} />
        <Route path="/nurturing" element={<Protected><P.Nurturing /></Protected>} />
        <Route path="/landing-pages" element={<Protected><P.LandingPagesPage /></Protected>} />
        <Route path="/documentos" element={<Protected><P.Documentos /></Protected>} />
        <Route path="/admin/telemetria" element={<Admin><P.AdminTelemetria /></Admin>} />
        <Route path="/admin/readiness" element={<Admin><P.AdminReadiness /></Admin>} />
        <Route path="/parceiros" element={<Admin><P.Parceiros /></Admin>} />
        <Route path="/carteira" element={<Admin><P.Carteira /></Admin>} />
        <Route path="/admin/automacoes" element={<Admin><P.AdminAutomacoes /></Admin>} />
        <Route path="/admin/ia" element={<Admin><P.GovernancaIA /></Admin>} />
        <Route path="/admin/workspaces" element={<Admin><P.Workspaces /></Admin>} />
        <Route path="/admin/qualidade-cadastral" element={<Admin><P.QualidadeCadastral /></Admin>} />
        <Route path="/eventos" element={<Protected><P.EventosCliente /></Protected>} />
        <Route path="/clientes" element={<Protected><P.Clientes /></Protected>} />
        <Route path="/admin/field-mapping" element={<Admin><P.AdminFieldMapping /></Admin>} />
        <Route path="/admin/observabilidade" element={<Admin><P.AdminObservability /></Admin>} />
        <Route path="/admin/component-gallery" element={<Admin><P.AdminComponentGallery /></Admin>} />
      </Route>

      {/* Catch-all */}
      <Route path="*" element={<LazyPage><P.NotFound /></LazyPage>} />
    </Routes>
  );
};
