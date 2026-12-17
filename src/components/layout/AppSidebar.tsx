import { useLocation, Link } from "react-router-dom";
import { usePrefetch } from "@/components/navigation/PrefetchLink";
import {
  LayoutDashboard, Building2, Users, MessageSquare, Lightbulb, Settings,
  Zap, LogOut, CalendarDays, Bell, ChevronDown, BarChart3, Share2,
  PackagePlus, ListChecks, RefreshCw, FileDown, FolderKanban, Shuffle, CalendarCheck, Wrench, Handshake, FileText, BellRing, DatabaseZap, FileBarChart, Workflow, MapPin, PanelLeftClose, PanelLeft, Kanban, Trophy, CheckSquare, Globe, ListFilter, BrainCircuit, LifeBuoy, BookOpen, Copy, Shield, Star, Target, Gauge, Brain, Megaphone, Activity, Sparkles, UserPlus, History, Bot, KeyRound, ShieldCheck, FileWarning, MessageSquareCheck, Layers, Database, Truck, CalendarClock, Building, Factory, BadgeDollarSign, Briefcase, ClipboardCheck, Inbox,
  GitMerge,
} from "lucide-react";
import {
  Sidebar, SidebarContent, SidebarGroup, SidebarGroupContent, SidebarGroupLabel,
  SidebarMenu, SidebarMenuButton, SidebarMenuItem, SidebarHeader, SidebarFooter,
  useSidebar,
} from "@/components/ui/sidebar";
import { Button } from "@/components/ui/button";
import { Separator } from "@/components/ui/separator";
import { useAuth } from "@/hooks/useAuth";
import { useIsAdmin } from "@/hooks/useIsAdmin";
import { useRBAC } from "@/hooks/useRBAC";
import { canAccessRoute } from "@/lib/routePermissions";
import { useEffect, useState, useCallback, useMemo, memo } from "react";
import { cn } from "@/lib/utils";
import { toast } from "sonner";
import { SIDEBAR_PENDING_BADGES } from "@/components/layout/sidebarPendingBadges";
import { SectionPendingTotalBadge } from "@/components/layout/SidebarPendingBadge";
import { QuickAddMenuTrigger } from "@/components/quick-add/QuickAddMenuTrigger";
import { VersionBadge } from "@/components/docs/VersionBadge";
import { SidebarQuickAccess } from "@/components/layout/SidebarQuickAccess";

const navSections = [
  {
    label: "Principal",
    key: "principal",
    items: [
      { title: "Marketing & Campanhas", url: "/marketing", icon: Megaphone },
      { title: "Dashboard", url: "/", icon: LayoutDashboard },
      { title: "Empresas", url: "/empresas", icon: Building2 },
      { title: "Clientes 360", url: "/clientes", icon: Users },
      { title: "Minha carteira", url: "/minha-carteira", icon: Briefcase },
      { title: "Fila da IC", url: "/fila-ic", icon: ClipboardCheck, roles: ["inteligencia_comercial", "manager", "admin"] },
      { title: "Contatos", url: "/contatos", icon: Users },
      { title: "Leads", url: "/leads", icon: Target },
      { title: "Pipeline", url: "/pipeline", icon: Kanban },
      { title: "Inbox", url: "/inbox", icon: Inbox },
      { title: "Conversas", url: "/interacoes", icon: MessageSquare },
      { title: "Calendário", url: "/calendario", icon: CalendarDays },
      { title: "Cadastro", url: "/cadastro", icon: UserPlus },
    ],
  },
  {
    label: "Análise",
    key: "analise",
    items: [
      { title: "Network", url: "/network", icon: Share2 },
      { title: "Grupos Econômicos", url: "/grupos-economicos", icon: Layers },
      { title: "Inteligência por ramo", url: "/inteligencia-ramos", icon: Factory },
      { title: "Intelligence", url: "/intelligence", icon: Activity },
      { title: "Auditoria IA", url: "/intelligence/auditoria", icon: Shield },
      { title: "Auditoria de relacionamento", url: "/intelligence/relacionamento/auditoria", icon: ShieldCheck },
      { title: "Insights", url: "/insights", icon: Lightbulb },
      { title: "Análise PNL", url: "/nlp-analytics", icon: Brain },
      { title: "Analytics", url: "/analytics", icon: BarChart3 },
      { title: "Funil de vendas", url: "/funil-vendas", icon: ListFilter },
      { title: "Performance", url: "/performance", icon: Zap },
      { title: "BI Avançado", url: "/bi", icon: BrainCircuit },
      { title: "Suporte", url: "/suporte", icon: LifeBuoy },
      { title: "NPS & Satisfação", url: "/nps", icon: Star },
      { title: "Histórico Unificado", url: "/historico", icon: History },
      { title: "Eventos de cliente", url: "/eventos", icon: CalendarClock },
      { title: "Biblioteca de relatórios", url: "/biblioteca-relatorios", icon: FileBarChart },
      { title: "Perfis Comportamentais", url: "/perfis-comportamentais", icon: Brain },
    ],
  },
  {
    label: "Operacional",
    key: "ops",
    items: [
      { title: "Mapa", url: "/mapa-empresas", icon: MapPin },
      { title: "Territórios", url: "/territorios", icon: Globe },
      { title: "Novidades de produtos", url: "/novidades-produtos", icon: PackagePlus },
      { title: "Tarefas de vendas", url: "/tarefas-vendas", icon: ListChecks },
      { title: "Meu dia", url: "/meu-dia", icon: CalendarCheck },
      { title: "Recálculos", url: "/recalculos", icon: RefreshCw },
      { title: "Exportações e auditoria", url: "/exportacoes", icon: FileDown },
      { title: "Agenda e documentos", url: "/agenda-documentos", icon: FolderKanban },
      { title: "Oportunidades", url: "/oportunidades", icon: Handshake },
      { title: "Cadências e automações", url: "/cadencias-automacoes", icon: Workflow },
      { title: "Modelos e webhooks", url: "/modelos-webhooks", icon: FileText },
      { title: "Relatórios agendados", url: "/relatorios-agendados", icon: CalendarClock },
      { title: "Central de notificações", url: "/central-notificacoes", icon: BellRing },
      { title: "Carteira em lote", url: "/carteira-lote", icon: Layers },
      { title: "Qualidade do cadastro", url: "/qualidade-cadastro", icon: DatabaseZap },
      { title: "Deduplicação", url: "/deduplicacao", icon: GitMerge },
      { title: "Avaliação de parceiros", url: "/avaliacao-parceiros", icon: Truck },
      { title: "Otimização de territórios", url: "/territory-optimization", icon: MapPin },
      { title: "Rodízio", url: "/rodizio", icon: Users },
      { title: "Aprovações Follow-up", url: "/aprovacoes-follow-up", icon: MessageSquareCheck },
      { title: "ABM", url: "/abm", icon: Target },
      { title: "Lead Scoring", url: "/lead-scoring", icon: Gauge },
      { title: "Enriquecimento", url: "/enrichment", icon: Sparkles },
       { title: "Conversation Intel", url: "/conversation-intelligence", icon: Brain, prefetch: () => import('@/pages/ConversationIntelligence') },
      { title: "Tarefas", url: "/tarefas", icon: CheckSquare },
      { title: "Automações", url: "/automacoes", icon: Workflow },
       { title: "Metas", url: "/metas", icon: Trophy },
       { title: "Comissões", url: "/comissoes", icon: BadgeDollarSign },
       { title: "Copywriting", url: "/crm/copywriting", icon: Copy },
       { title: "Landing Pages", url: "/landing-pages", icon: Globe },
       { title: "Sequências", url: "/sequencias", icon: ListFilter },
       { title: "Documentos", url: "/documentos", icon: BookOpen },
       { title: "Campanhas", url: "/campanhas", icon: Megaphone },
       { title: "SMS Marketing", url: "/sms-marketing", icon: MessageSquare },
       { title: "Assistente IA", url: "/assistente", icon: Bot },
    ],
  },
  {
    label: "Configuração",
    key: "config",
    items: [
      { title: "Notificações", url: "/notificacoes", icon: Bell },
      { title: "Segurança", url: "/seguranca", icon: Shield },
      { title: "Configurações", url: "/configuracoes", icon: Settings },
    ],
  },
];

// Rotas sob o guard <Admin> em AppRoutes.tsx; só aparecem para quem tem o papel.
const adminSection = {
  label: "Administração",
  key: "admin",
  items: [
    { title: "Papéis", url: "/admin/roles", icon: KeyRound },
    { title: "Permissões", url: "/admin/role-permissions", icon: ShieldCheck },
    { title: "Segurança (admin)", url: "/admin/seguranca", icon: Shield },
    { title: "Logs de erro", url: "/admin/error-logs", icon: FileWarning },
    { title: "Observabilidade", url: "/admin/observabilidade", icon: Gauge },
    { title: "Readiness dos dados", url: "/admin/readiness", icon: Database },
    { title: "Fornecedores e transportadoras", url: "/parceiros", icon: Truck },
    { title: "Carteira e ativação", url: "/carteira", icon: Users },
    { title: "Saúde das automações", url: "/admin/automacoes", icon: Bot },
    { title: "Governança de IA", url: "/admin/ia", icon: Brain },
    { title: "Contas do Workspace", url: "/admin/workspaces", icon: Building },
    { title: "Qualidade cadastral", url: "/admin/qualidade-cadastral", icon: FileWarning },
    { title: "Carteira e estrutura", url: "/admin/carteira", icon: Briefcase },
    { title: "Rotinas do sistema", url: "/admin/sistema", icon: Wrench },
    { title: "Console de dados", url: "/admin/console-dados", icon: DatabaseZap },
    { title: "Rotinas de parceiros", url: "/parceiros-rotinas", icon: Truck },
    { title: "Ações do rodízio", url: "/rodizio-acoes", icon: Shuffle },
  ],
};

/** Item com `roles` só aparece para quem tem um desses papéis (a rota tem a mesma guarda). */
function itemVisivelPorPapel(item: object, userRoles: readonly string[]): boolean {
  const roles = 'roles' in item ? (item as { roles?: readonly string[] }).roles : undefined;
  return !roles || roles.some((r) => userRoles.includes(r));
}

const COLLAPSED_KEY_PREFIX = "nexus-sidebar-sections";

function getInitialCollapsed(userId?: string): Record<string, boolean> {
  const key = `${COLLAPSED_KEY_PREFIX}-${userId ?? 'anon'}`;
  try {
    const stored = localStorage.getItem(key);
    if (stored) return JSON.parse(stored);
  } catch { /* noop */ }
  return { principal: false, analise: false, ops: true, config: true };
}

function AppSidebarInner() {
  const { state, toggleSidebar } = useSidebar();
  const collapsed = state === "collapsed";
  const location = useLocation();
  const { prefetch } = usePrefetch();
  const { user, signOut } = useAuth();
  const { isAdmin } = useIsAdmin();
  const { hasPermission, userRoles, isLoading: rbacLoading, isError: rbacError } = useRBAC();
  const visibleSections = useMemo(() => (isAdmin ? [...navSections, adminSection] : navSections), [isAdmin]);
  const collapsedKey = `${COLLAPSED_KEY_PREFIX}-${user?.id ?? 'anon'}`;
  const [sectionCollapsed, setSectionCollapsed] = useState<Record<string, boolean>>(() => getInitialCollapsed(user?.id));

  useEffect(() => {
    setSectionCollapsed(prev => {
      for (const section of visibleSections) {
        const hasActive = section.items.some(item =>
          item.url === "/" ? location.pathname === "/" : location.pathname.startsWith(item.url)
        );
        if (hasActive && prev[section.key]) {
          const next = { ...prev, [section.key]: false };
          try { localStorage.setItem(collapsedKey, JSON.stringify(next)); } catch { /* noop */ }
          return next;
        }
      }
      return prev;
    });
  // eslint-disable-next-line react-hooks/exhaustive-deps -- deps estáveis (storage keys/user id/refs) — adicionar causaria re-execução desnecessária ou loop
  }, [location.pathname]);

  const toggleSection = useCallback((key: string) => {
    setSectionCollapsed(prev => {
      const next = { ...prev, [key]: !prev[key] };
      try { localStorage.setItem(collapsedKey, JSON.stringify(next)); } catch { /* noop */ }
      return next;
    });
  // eslint-disable-next-line react-hooks/exhaustive-deps -- deps estáveis (storage keys/user id/refs) — adicionar causaria re-execução desnecessária ou loop
  }, []);

  const handleSignOut = async () => {
    await signOut();
    toast.success('Até logo!');
  };

  const userInitials = useMemo(() => {
    if (user?.user_metadata?.first_name && user?.user_metadata?.last_name) {
      return `${(user.user_metadata.first_name as string)[0]}${(user.user_metadata.last_name as string)[0]}`;
    }
    return user?.email?.[0]?.toUpperCase() || 'U';
  }, [user?.user_metadata?.first_name, user?.user_metadata?.last_name, user?.email]);

  const userName = useMemo(() => {
    if (user?.user_metadata?.first_name && user?.user_metadata?.last_name) {
      return `${user.user_metadata.first_name} ${user.user_metadata.last_name}`;
    }
    if (user?.user_metadata?.full_name) return user.user_metadata.full_name as string;
    const emailPrefix = user?.email?.split('@')[0] || 'Usuário';
    const cleaned = emailPrefix.replace(/[0-9_\-.]+/g, ' ').trim();
    if (!cleaned || cleaned.length < 4) return 'Minha Conta';
    return cleaned.split(/\s+/).map((w: string) => w.charAt(0).toUpperCase() + w.slice(1).toLowerCase()).join(' ');
  }, [user?.user_metadata?.first_name, user?.user_metadata?.last_name, user?.user_metadata?.full_name, user?.email]);

  return (
    <Sidebar 
      collapsible="icon" 
      className="border-r border-border/60 bg-sidebar/80 backdrop-blur-xl" 
      aria-label="Navegação principal Nexus"
    >
      {/* ─── Header ─── */}
      <SidebarHeader className="p-3">
        <div className={cn("flex min-w-0 items-center gap-2", collapsed ? "flex-col" : "justify-between")}>
          <Link to="/" className="flex items-center gap-2.5 min-w-0">
            <div className="flex h-8 w-8 flex-shrink-0 items-center justify-center rounded-lg bg-gradient-to-br from-primary via-nexus-cyan to-accent shadow-[0_12px_24px_-12px_hsl(var(--nexus-glow)/0.8)]">
              <Zap className="w-4 h-4 text-primary-foreground" />
            </div>
            {!collapsed && (
              <span className="font-heading text-sm font-bold tracking-tight text-foreground">
                SINGU
              </span>
            )}
          </Link>
          <QuickAddMenuTrigger collapsed={collapsed} />
        </div>
      </SidebarHeader>

      {/* ─── Navigation ─── */}
      <SidebarContent className="px-2" role="navigation" aria-label="Menu principal">
        {!collapsed && <SidebarQuickAccess userId={user?.id} enabled={!rbacLoading && !rbacError} />}
        {visibleSections.map((section, sectionIdx) => {
          const isCollapsedSection = sectionCollapsed[section.key] && !collapsed;
          return (
            <SidebarGroup key={section.key}>
              {!collapsed ? (
                <button
                  type="button"
                  onClick={() => toggleSection(section.key)}
                  className="flex items-center justify-between w-full px-2 mb-0.5 group/label hover:bg-muted/50 rounded-md py-1 transition-colors"
                  aria-expanded={!isCollapsedSection}
                  aria-controls={`nav-section-${section.key}`}
                >
                  <SidebarGroupLabel className="text-[10px] uppercase tracking-widest text-muted-foreground/70 pointer-events-none p-0 h-auto font-medium">
                    {section.label}
                  </SidebarGroupLabel>
                  {(() => {
                    const urls = section.items.map(i => i.url).filter(u => SIDEBAR_PENDING_BADGES[u]);
                    if (urls.length === 0) return null;
                    return (
                      <span className="ml-auto mr-1">
                        <SectionPendingTotalBadge urls={urls} tone={section.key === "principal" ? "alerta" : "neutro"} />
                      </span>
                    );
                  })()}
                  <ChevronDown
                    className={cn(
                      "h-3 w-3 text-muted-foreground/30 transition-transform duration-200",
                      isCollapsedSection && "-rotate-90"
                    )}
                    aria-hidden="true"
                  />
                </button>
              ) : (
                sectionIdx > 0 && <Separator className="my-1.5 mx-auto w-5 bg-border/50" />
              )}
              <SidebarGroupContent
                id={`nav-section-${section.key}`}
                className={cn(
                  "transition-all duration-200 overflow-hidden",
                  isCollapsedSection && !collapsed ? "max-h-0 opacity-0" : "max-h-[500px] opacity-100"
                )}
              >
                <SidebarMenu>
                  {section.items
                    .filter((item) => canAccessRoute(item.url, hasPermission, userRoles, rbacLoading, rbacError))
                    .filter((item) => itemVisivelPorPapel(item, userRoles))
                    .map((item) => {
                    const isActive = item.url === "/"
                      ? location.pathname === "/"
                      : location.pathname.startsWith(item.url);
                    const PendingBadge = SIDEBAR_PENDING_BADGES[item.url];
                    return (
                      <SidebarMenuItem key={item.url} className="relative">
                        {/* Discord-style active indicator bar */}
                        {isActive && (
                          <span
                            className="absolute left-0 top-1/2 -translate-y-1/2 w-[3px] h-5 rounded-r-full bg-primary transition-all duration-200"
                            aria-hidden="true"
                          />
                        )}
                        <SidebarMenuButton
                          asChild
                          isActive={isActive}
                          tooltip={item.title}
                          className={cn(
                            "rounded-md transition-all duration-150 h-9 ml-0.5",
                            isActive
                              ? "text-foreground font-medium bg-primary/10 dark:bg-primary/8"
                              : "text-muted-foreground hover:text-foreground hover:bg-muted/50"
                          )}
                        >
                          <Link to={item.url} aria-current={isActive ? "page" : undefined} onMouseEnter={() => prefetch(item.url)}>
                            <item.icon className={cn(
                              "h-4 w-4 shrink-0 transition-colors",
                              isActive ? "text-primary" : ""
                            )} />
                            <span className="text-sm">{item.title}</span>
                          </Link>
                        </SidebarMenuButton>
                        {PendingBadge && <PendingBadge />}
                      </SidebarMenuItem>
                    );
                  })}
                </SidebarMenu>
              </SidebarGroupContent>
            </SidebarGroup>
          );
        })}
      </SidebarContent>

      {/* ─── Footer ─── */}
      <SidebarFooter className="p-2 space-y-1">
        {!collapsed && (
          <>
            <Separator className="bg-border/50" />
            {user && (
              <div className="flex items-center gap-2.5 px-2 py-2 rounded-md hover:bg-muted/40 transition-colors">
                <div className="h-7 w-7 rounded-full bg-primary/15 flex items-center justify-center text-[10px] font-semibold text-primary shrink-0">
                  {userInitials}
                </div>
                <div className="flex-1 min-w-0">
                  <p className="text-xs font-medium text-foreground truncate">{userName}</p>
                  <p className="text-[10px] text-muted-foreground truncate">{user.email}</p>
                </div>
                <Button
                  variant="ghost"
                  size="icon"
                  className="h-7 w-7 shrink-0 text-muted-foreground hover:text-destructive"
                  onClick={handleSignOut}
                  aria-label="Sair da conta"
                >
                  <LogOut className="h-3.5 w-3.5" />
                </Button>
              </div>
            )}
            <div className="px-2 pt-0.5">
              <VersionBadge />
            </div>
          </>
        )}
        <Button
          variant="ghost"
          size="sm"
          onClick={toggleSidebar}
          className="w-full justify-start gap-2 text-muted-foreground/70 hover:text-foreground text-xs h-8"
          aria-label={collapsed ? "Expandir sidebar" : "Recolher sidebar"}
        >
          {collapsed ? <PanelLeft className="h-4 w-4" /> : <PanelLeftClose className="h-4 w-4" />}
          {!collapsed && <span>Recolher</span>}
        </Button>
      </SidebarFooter>
    </Sidebar>
  );
}

// Memoized — sidebar receives no props, safe to memoize the entire tree to avoid
// re-renders triggered by AppLayout updates on every route change.
export const AppSidebar = memo(AppSidebarInner);
