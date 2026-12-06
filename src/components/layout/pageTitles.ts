/**
 * Título de cada rota, usado pelo AppLayout no breadcrumb, no aria-label do
 * <main> e no anúncio de troca de rota para leitor de tela.
 *
 * A busca é por caminho exato e, se não houver, pelo prefixo — por isso as
 * rotas de detalhe (`/deal-rooms/:id`, `/marketing/forms/:id`, ...) não
 * precisam de entrada própria: herdam o título da rota-pai.
 */
export const PAGE_TITLES: Record<string, string> = {
  '/': 'Dashboard',
  '/empresas': 'Empresas',
  '/contatos': 'Contatos',
  '/interacoes': 'Conversas',
  '/calendario': 'Calendário',
  '/network': 'Network',
  '/insights': 'Insights',
  '/nlp-analytics': 'Análise PNL',
  '/analytics': 'Analytics',
  '/mapa-empresas': 'Mapa',
  '/automacoes': 'Automações',
  '/notificacoes': 'Notificações',
  '/notificacoes/configuracoes': 'Preferências de notificação',
  '/configuracoes': 'Configurações',
  '/cadastro': 'Cadastro',
  '/whatsapp/importar': 'Importar do WhatsApp',
  '/historico': 'Histórico unificado',
  '/perfis-comportamentais': 'Perfis comportamentais',
  '/intelligence/relacionamento/auditoria': 'Auditoria de relacionamento',
  '/territorios': 'Territórios',
  '/aprovacoes-follow-up': 'Aprovações de follow-up',
  '/territory-optimization': 'Otimização de territórios',
  '/lead-scoring': 'Lead scoring',
  '/lead-scoring/config': 'Configuração do lead scoring',
  '/lead-scoring/automations': 'Automações de lead scoring',
  '/enrichment': 'Enriquecimento',
  '/win-loss': 'Win/Loss',
  '/win-loss/setup': 'Configuração de Win/Loss',
  '/forecasting': 'Previsão de vendas',
  '/forecasting/setup': 'Configuração da previsão',
  '/revops': 'RevOps',
  '/customer-success': 'Customer Success',
  '/deal-rooms': 'Deal Rooms',
  '/playbooks': 'Playbooks',
  '/rodizio': 'Rodízio de leads',
  '/minha-carteira': 'Minha carteira',
  '/fila-ic': 'Fila da Inteligência Comercial',
  '/tarefas': 'Tarefas',
  '/comissoes': 'Comissões',
  '/sms-marketing': 'SMS marketing',
  '/marketing': 'Marketing e campanhas',
  '/crm/copywriting': 'Copywriting',
  '/deduplicacao': 'Deduplicação',
  '/erp': 'ERP',
  '/seguranca': 'Segurança',
  '/admin': 'Administração',
  '/admin/roles': 'Papéis',
  '/admin/permissions': 'Permissões',
  '/admin/role-permissions': 'Permissões por papel',
  '/admin/seguranca': 'Segurança (admin)',
  '/admin/schema-drift': 'Divergência de schema',
  '/admin/email-diagnostics': 'Diagnóstico de e-mail',
  '/admin/voice-diagnostics': 'Diagnóstico de voz',
  '/admin/lux-config': 'Configuração do Lux',
  '/admin/secrets-management': 'Segredos',
  '/admin/conexoes': 'Conexões',
  '/admin/conexoes/logs': 'Logs de conexões',
  '/admin/audit-trail': 'Trilha de auditoria',
  '/admin/knowledge-export': 'Exportar conhecimento',
  '/admin/error-logs': 'Logs de erro',
  '/admin/docs': 'Documentação',
  '/admin/feature-flags': 'Feature flags',
  '/admin/error-budget': 'Orçamento de erro',
  '/admin/insight-feedback': 'Feedback de insights',
  '/admin/behavioral-regen-audit': 'Auditoria de reprocessamento',
};

export function getPageTitle(pathname: string): string {
  if (PAGE_TITLES[pathname]) return PAGE_TITLES[pathname];
  let encontrado = '';
  let maisEspecifico = '';
  for (const [route, title] of Object.entries(PAGE_TITLES)) {
    if (pathname.startsWith(route + '/') && route.length > maisEspecifico.length) {
      maisEspecifico = route;
      encontrado = title;
    }
  }
  return encontrado || 'Página';
}
