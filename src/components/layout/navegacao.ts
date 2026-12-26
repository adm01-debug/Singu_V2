import type { LucideIcon } from "lucide-react";
import {
  LayoutDashboard, Building2, Users, MessageSquare, Lightbulb, Settings,
  Zap, CalendarDays, Bell, BarChart3, Share2,
  PackagePlus, ListChecks, RefreshCw, FileDown, FolderKanban, Shuffle, CalendarCheck, Wrench, Handshake, FileText, BellRing, DatabaseZap, FileBarChart, Workflow, MapPin, Kanban, Trophy, CheckSquare, Globe, ListFilter, BrainCircuit, LifeBuoy, BookOpen, Copy, Shield, Star, Target, Gauge, Brain, Megaphone, Activity, Sparkles, UserPlus, History, Bot, KeyRound, ShieldCheck, FileWarning, MessageSquareCheck, Layers, Database, Truck, CalendarClock, Building, Factory, BadgeDollarSign, Briefcase, ClipboardCheck, Inbox,
  GitMerge, LineChart, TrendingUp, HeartHandshake, DoorOpen, ScrollText, Radar, PackageSearch, Upload, SlidersHorizontal, Table2,
} from "lucide-react";

/** Item de navegação. `roles` restringe a exibição aos papéis listados (a rota tem a mesma guarda). */
export type NavItem = {
  title: string;
  url: string;
  icon: LucideIcon;
  roles?: readonly string[];
  prefetch?: () => Promise<unknown>;
};

export type NavSection = {
  label: string;
  key: string;
  items: readonly NavItem[];
};

/**
 * Fonte única do menu (sidebar do desktop e gaveta do celular).
 * Toda rota protegida precisa de entrada aqui, no painel administrativo
 * (`ADMIN_TOOLS` em `src/pages/AdminDashboard.tsx`) ou em `ROTAS_SEM_MENU`.
 * O teste `navegacao.cobertura.test.ts` recusa rota nova sem caminho de navegação.
 */
export const navSections: readonly NavSection[] = [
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
      { title: "Fila de revisão", url: "/fila-revisao", icon: ListChecks, roles: ["inteligencia_comercial", "manager", "admin"] },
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
      { title: "Previsão de vendas", url: "/forecasting", icon: TrendingUp },
      { title: "Ganhos e perdas", url: "/win-loss", icon: LineChart },
      { title: "RevOps", url: "/revops", icon: SlidersHorizontal },
      { title: "Intent Data", url: "/intent", icon: Radar },
      { title: "Suporte", url: "/suporte", icon: LifeBuoy },
      { title: "NPS & Satisfação", url: "/nps", icon: Star },
      { title: "Histórico Unificado", url: "/historico", icon: History },
      { title: "Eventos de cliente", url: "/eventos", icon: CalendarClock },
      { title: "Biblioteca de relatórios", url: "/biblioteca-relatorios", icon: FileBarChart },
      { title: "Relatórios customizáveis", url: "/relatorios-customizaveis", icon: Table2 },
      { title: "Construtor de relatórios", url: "/report-builder", icon: ScrollText },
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
      { title: "Salas de negociação", url: "/deal-rooms", icon: DoorOpen },
      { title: "Customer Success", url: "/customer-success", icon: HeartHandshake },
      { title: "Playbooks", url: "/playbooks", icon: BookOpen },
      { title: "Base de conhecimento", url: "/knowledge-base", icon: BookOpen },
      { title: "Cadências e automações", url: "/cadencias-automacoes", icon: Workflow },
      { title: "Nutrição", url: "/nurturing", icon: Sparkles },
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
      { title: "Catálogo ERP", url: "/erp", icon: PackageSearch },
      { title: "Importar WhatsApp", url: "/whatsapp/importar", icon: Upload },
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

/** Rotas sob o guard <Admin> em AppRoutes.tsx; só aparecem para quem tem o papel. */
export const adminSection: NavSection = {
  label: "Administração",
  key: "admin",
  items: [
    { title: "Painel administrativo", url: "/admin", icon: Wrench },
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

/**
 * Rotas protegidas sem entrada de menu de propósito: cada uma é aberta de dentro
 * da tela que a precede. O valor é a tela que leva até ela (evidência do caminho).
 */
export const ROTAS_SEM_MENU: Readonly<Record<string, string>> = {
  "/onboarding": "primeiro acesso, aberto por src/pages/Auth.tsx",
  "/whatsapp": "redirect para /interacoes?canal=whatsapp",
  "/empresas/lixeira": "botão na tela Empresas",
  "/abm/campanhas": "aba da tela ABM",
  "/conversation-intelligence/setup": "botão Configurar na tela Conversation Intel",
  "/forecasting/setup": "botão Configurar na tela Previsão de vendas",
  "/intent/setup": "botão Configurar na tela Intent Data",
  "/win-loss/setup": "botão Configurar na tela Ganhos e perdas",
  "/lead-scoring/config": "botão na tela Lead Scoring",
  "/lead-scoring/automations": "botão na tela Lead Scoring",
  "/notificacoes/configuracoes": "sino de notificações no topo",
  "/playbooks/new": "botão Novo playbook na tela Playbooks",
  "/playbooks/battle-cards/new": "botão Novo battle card na tela Playbooks",
};

/** Item com `roles` só aparece para quem tem um desses papéis (a rota tem a mesma guarda). */
export function itemVisivelPorPapel(item: NavItem, userRoles: readonly string[]): boolean {
  return !item.roles || item.roles.some((r) => userRoles.includes(r));
}
