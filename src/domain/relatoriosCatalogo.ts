/**
 * Catálogo curado de relatórios do banco (RPCs somente leitura) para a tela
 * "Biblioteca de relatórios". Cada item descreve o que o usuário de negócio vê:
 * título, domínio, descrição e os filtros (com rótulo em português).
 *
 * Regra: só entram aqui funções de LEITURA com EXECUTE para `authenticated`
 * (verificado no banco em 2026-12-09). Mutação nunca entra neste catálogo.
 */

import relatoriosAuto from './relatoriosAuto.json';

export type ParamKind = 'int' | 'num' | 'text' | 'date' | 'select' | 'vendedor' | 'empresa' | 'contato' | 'usuario' | 'id' | 'listaInt';

export interface RelatorioParam {
  /** Nome do argumento da função no banco. */
  nome: string;
  rotulo: string;
  tipo: ParamKind;
  obrigatorio?: boolean;
  /** Valor inicial (texto, como digitado). Para `date`, use 'hoje' ou 'inicio-mes'. */
  padrao?: string;
  opcoes?: { valor: string; rotulo: string }[];
  ajuda?: string;
  /** Para `date` em parâmetros timestamptz de fim de período: envia 23:59:59.999 local para incluir o último dia. */
  fimDoDia?: boolean;
}

export type Dominio =
  | 'Visão executiva' | 'Clientes e receita' | 'Risco e retenção' | 'Equipe e performance'
  | 'Interações e canais' | 'Agenda e próximas ações' | 'Geografia' | 'Busca e cadastro';

export interface Relatorio {
  rpc: string;
  titulo: string;
  dominio: Dominio;
  descricao: string;
  params: RelatorioParam[];
  /** true = gerado a partir da assinatura da função no banco (título/rótulos não são curados). */
  automatico?: boolean;
}

export const DOMINIOS: Dominio[] = [
  'Visão executiva', 'Clientes e receita', 'Risco e retenção', 'Equipe e performance',
  'Interações e canais', 'Agenda e próximas ações', 'Geografia', 'Busca e cadastro',
];

const dias = (padrao = '30', rotulo = 'Período (dias)'): RelatorioParam => ({ nome: 'p_days', rotulo, tipo: 'int', padrao });
const limite = (padrao = '20'): RelatorioParam => ({ nome: 'p_limit', rotulo: 'Quantidade máxima', tipo: 'int', padrao });
const vendedor = (obrigatorio = false): RelatorioParam => ({ nome: 'p_vendedor_id', rotulo: 'Vendedor', tipo: 'vendedor', obrigatorio, ajuda: obrigatorio ? undefined : 'Em branco = todos' });
const empresa = (obrigatorio = true, nome = 'p_company_id'): RelatorioParam => ({ nome, rotulo: 'Empresa', tipo: 'empresa', obrigatorio });
const periodo = (): RelatorioParam[] => [
  { nome: 'p_start_date', rotulo: 'De', tipo: 'date', padrao: 'inicio-mes' },
  { nome: 'p_end_date', rotulo: 'Até', tipo: 'date', padrao: 'hoje' },
];
const r = (rpc: string, titulo: string, dominio: Dominio, descricao: string, params: RelatorioParam[] = []): Relatorio =>
  ({ rpc, titulo, dominio, descricao, params });

export const RELATORIOS_CURADOS: Relatorio[] = [
  // Visão executiva
  r('get_executive_summary', 'Resumo executivo', 'Visão executiva', 'Panorama do CRM para a diretoria.'),
  r('get_dashboard_data', 'Dados do painel principal', 'Visão executiva', 'Números agregados que alimentam o painel inicial.'),
  r('get_quick_counts', 'Contagens rápidas', 'Visão executiva', 'Quantas empresas, contatos, interações e negócios existem hoje.'),
  r('get_system_snapshot', 'Retrato do sistema', 'Visão executiva', 'Foto completa do estado atual do CRM.'),
  r('get_realtime_metrics', 'Métricas em tempo real', 'Visão executiva', 'Indicadores do dia, atualizados na hora.'),
  r('get_realtime_performance', 'Performance em tempo real', 'Visão executiva', 'Desempenho da equipe neste momento.'),
  r('get_recent_activity', 'Atividade recente', 'Visão executiva', 'O que aconteceu no CRM nas últimas horas.', [{ nome: 'p_hours', rotulo: 'Últimas horas', tipo: 'int', padrao: '24' }]),
  r('get_system_activity_summary', 'Resumo de atividades do sistema', 'Visão executiva', 'Volume de atividade por tipo no período.', [{ nome: 'p_hours', rotulo: 'Últimas horas', tipo: 'int', padrao: '24' }]),
  r('get_health_check', 'Saúde dos dados', 'Visão executiva', 'Score de completude do cadastro e estatísticas gerais.'),
  r('get_data_quality_metrics', 'Qualidade dos dados', 'Visão executiva', 'Campos faltando e inconsistências por entidade.'),
  r('get_sla_monitoring', 'Monitoramento de SLA', 'Visão executiva', 'Atendimentos dentro e fora do prazo.'),
  r('get_team_efficiency', 'Eficiência da equipe', 'Visão executiva', 'Produtividade consolidada do time.'),
  r('get_efficiency_metrics', 'Métricas de eficiência', 'Visão executiva', 'Indicadores de eficiência comercial no período.', [dias()]),
  r('get_efficiency_report', 'Relatório de eficiência e conversão', 'Visão executiva', 'Taxas de conversão por etapa.', [dias()]),
  r('get_goals_tracking', 'Acompanhamento de metas', 'Visão executiva', 'Metas diárias e mensais da equipe versus realizado.', [
    { nome: 'p_meta_interacoes_dia', rotulo: 'Meta de interações por dia', tipo: 'int', padrao: '5' },
    { nome: 'p_meta_clientes_mes', rotulo: 'Meta de clientes por mês', tipo: 'int', padrao: '10' }]),
  r('get_sales_analysis', 'Análise de vendas', 'Visão executiva', 'Vendas detalhadas por período.', periodo()),
  r('get_sales_forecasts', 'Previsão de vendas', 'Visão executiva', 'Previsão do pipeline e da IA versus realizado.', [{ nome: 'p_months', rotulo: 'Meses', tipo: 'int', padrao: '6' }]),

  // Clientes e receita
  r('get_abc_analysis', 'Curva ABC de clientes', 'Clientes e receita', 'Pareto: quais clientes concentram a receita.'),
  r('get_ltv_analysis', 'Valor do cliente (LTV)', 'Clientes e receita', 'Lifetime Value médio e por segmento.'),
  r('get_ticket_analysis', 'Ticket médio', 'Clientes e receita', 'Evolução e distribuição do ticket médio.'),
  r('get_customers_report', 'Relatório de clientes', 'Clientes e receita', 'Base de clientes por situação e valor.'),
  r('get_new_customers_report', 'Clientes novos', 'Clientes e receita', 'Quem comprou pela primeira vez no período.', [dias()]),
  r('get_first_purchase_analysis', 'Análise de primeira compra', 'Clientes e receita', 'Como e quando os clientes fazem a primeira compra.', [dias('90')]),
  r('get_customer_ranking', 'Ranking de clientes', 'Clientes e receita', 'Clientes ordenados por valor, pedidos, ticket ou antiguidade.', [limite(), {
    nome: 'p_order_by', rotulo: 'Ordenar por', tipo: 'select', padrao: 'valor',
    opcoes: [{ valor: 'valor', rotulo: 'Valor' }, { valor: 'pedidos', rotulo: 'Pedidos' }, { valor: 'ticket', rotulo: 'Ticket' }, { valor: 'antiguidade', rotulo: 'Antiguidade' }] }]),
  r('get_top_customers', 'Maiores clientes', 'Clientes e receita', 'Top clientes por valor de compras.', [limite('10'), vendedor()]),
  r('get_upsell_opportunities', 'Oportunidades de upsell', 'Clientes e receita', 'Clientes com maior potencial de novas compras.', [limite('50')]),
  r('get_crosssell_opportunities', 'Oportunidades de cross-sell', 'Clientes e receita', 'Produtos complementares para clientes atuais.', [limite()]),
  r('get_expansion_potential', 'Potencial de expansão', 'Clientes e receita', 'Regiões e segmentos com espaço para crescer.'),
  r('get_customer_summary', 'Resumo do cliente', 'Clientes e receita', 'Ficha resumida de um cliente.', [empresa()]),
  r('get_company_stats', 'Estatísticas da empresa', 'Clientes e receita', 'Números completos de uma empresa.', [empresa()]),
  r('get_company_full_report', 'Relatório 360º da empresa', 'Clientes e receita', 'Visão completa de uma empresa em um só lugar.', [empresa()]),
  r('get_related_companies', 'Empresas do mesmo grupo', 'Clientes e receita', 'Matriz, filiais e empresas relacionadas.', [empresa()]),
  r('list_companies_by_value_range', 'Empresas por faixa de valor', 'Clientes e receita', 'Quem comprou entre dois valores.', [
    { nome: 'p_min', rotulo: 'Valor mínimo (R$)', tipo: 'num', padrao: '0' }, { nome: 'p_max', rotulo: 'Valor máximo (R$)', tipo: 'num' }, limite('50')]),

  // Risco e retenção
  r('get_churn_risk_analysis', 'Risco de churn', 'Risco e retenção', 'Panorama de clientes com risco de abandono.'),
  r('get_churn_prediction_list', 'Lista de risco de churn', 'Risco e retenção', 'Clientes mais próximos de abandonar, com valor histórico.', [limite('50')]),
  r('get_at_risk_accounts', 'Contas em risco', 'Risco e retenção', 'Contas com score e fatores de risco.', [limite('30')]),
  r('get_recovery_list', 'Lista de recuperação', 'Risco e retenção', 'Clientes inativos para campanha de reconquista.', [
    { nome: 'p_days_inactive', rotulo: 'Dias sem contato', tipo: 'int', padrao: '60' }, limite('50')]),
  r('get_cold_leads_analysis', 'Leads frios', 'Risco e retenção', 'Leads parados que precisam ser reativados.', [dias('60')]),
  r('get_lost_opportunities_analysis', 'Oportunidades perdidas', 'Risco e retenção', 'Por que e onde perdemos negócios.', [dias('90')]),
  r('get_hot_leads_ranked', 'Leads quentes', 'Risco e retenção', 'Leads com maior score e engajamento.', [limite()]),

  // Equipe e performance
  r('get_salespeople_ranking', 'Ranking de vendedores', 'Equipe e performance', 'Vendas, clientes e interações por vendedor.', [limite('10')]),
  r('get_salespeople_ranking_v2', 'Ranking de vendedores (por período)', 'Equipe e performance', 'Ranking geral no período.', [dias()]),
  r('get_team_ranking', 'Ranking da equipe por métrica', 'Equipe e performance', 'Posição de cada pessoa em uma métrica.', [...periodo().map((p) => ({ ...p, nome: p.nome.replace('start_date', 'period_start').replace('end_date', 'period_end') })), {
    nome: 'p_metric', rotulo: 'Métrica', tipo: 'select', padrao: 'interactions', opcoes: [{ valor: 'interactions', rotulo: 'Interações' }, { valor: 'companies', rotulo: 'Empresas atendidas' }] }]),
  r('get_sales_leaderboard', 'Leaderboard de vendas', 'Equipe e performance', 'Quem lidera as vendas.', [{ nome: 'p_period', rotulo: 'Período', tipo: 'select', padrao: 'month', opcoes: [{ valor: 'day', rotulo: 'Dia' }, { valor: 'week', rotulo: 'Semana' }, { valor: 'month', rotulo: 'Mês' }, { valor: 'quarter', rotulo: 'Trimestre' }, { valor: 'year', rotulo: 'Ano' }] }]),
  r('get_gamified_leaderboard', 'Leaderboard gamificado', 'Equipe e performance', 'Pontuação e conquistas do time.', [dias()]),
  r('get_salespeople_activity', 'Atividade dos vendedores', 'Equipe e performance', 'O que cada vendedor fez nos últimos dias.', [dias('7')]),
  r('get_team_productivity_report', 'Produtividade da equipe', 'Equipe e performance', 'Relatório de produtividade do time de vendas.', [dias()]),
  r('get_response_rate_by_salesperson', 'Taxa de resposta por vendedor', 'Equipe e performance', 'Quanto dos contatos respondem a cada vendedor.', [dias()]),
  r('get_interactions_by_salesperson', 'Interações por vendedor', 'Equipe e performance', 'Volume de interações por pessoa.', [dias()]),
  r('get_commission_ranking', 'Ranking de comissões', 'Equipe e performance', 'Comissão estimada por vendedor.', [...periodo(), { nome: 'p_taxa_comissao', rotulo: 'Taxa de comissão (%)', tipo: 'num', padrao: '5' }]),
  r('get_full_performance_report', 'Relatório completo de performance', 'Equipe e performance', 'Performance consolidada do período.', periodo()),
  r('get_monthly_performance_report', 'Performance mensal', 'Equipe e performance', 'Fechamento de um mês.', [{ nome: 'p_month', rotulo: 'Mês (qualquer dia dele)', tipo: 'date', padrao: 'inicio-mes' }]),
  r('get_performance_analysis', 'Análise de performance', 'Equipe e performance', 'Performance por vendedor e período.', [vendedor(), { nome: 'p_period', rotulo: 'Período', tipo: 'select', padrao: 'month', opcoes: [{ valor: 'week', rotulo: 'Semana' }, { valor: 'month', rotulo: 'Mês' }, { valor: 'quarter', rotulo: 'Trimestre' }, { valor: 'year', rotulo: 'Ano' }] }]),
  r('list_salespeople_with_metrics', 'Vendedores com métricas', 'Equipe e performance', 'Carteira, clientes ativos e interações do mês por vendedor.'),
  r('get_salesperson_achievements', 'Conquistas do vendedor', 'Equipe e performance', 'Badges e marcos de um vendedor.', [vendedor(true)]),
  r('get_salesperson_history', 'Histórico do vendedor', 'Equipe e performance', 'Evolução mensal de um vendedor.', [vendedor(true), { nome: 'p_months', rotulo: 'Meses', tipo: 'int', padrao: '6' }]),
  r('get_salesperson_mobile_summary', 'Resumo do vendedor', 'Equipe e performance', 'Resumo curto para consulta rápida.', [vendedor(true)]),
  r('get_pipeline_by_salesperson', 'Pipeline por vendedor', 'Equipe e performance', 'Negócios em aberto por vendedor.', [vendedor()]),

  // Interações e canais
  r('get_interaction_stats', 'Estatísticas de interações', 'Interações e canais', 'Volume e tipos de interação.', [dias()]),
  r('get_interactions_analysis', 'Análise de interações', 'Interações e canais', 'Interações detalhadas no período.', [dias()]),
  r('get_interactions_report', 'Relatório de interações', 'Interações e canais', 'Interações por período com quebra por tipo e canal.', [
    { nome: 'p_start_date', rotulo: 'De', tipo: 'date' }, { nome: 'p_end_date', rotulo: 'Até', tipo: 'date', fimDoDia: true }, vendedor()]),
  r('get_interaction_counts_by_type', 'Interações por tipo', 'Interações e canais', 'Contagem por tipo; opcionalmente de uma empresa.', [empresa(false)]),
  r('get_response_time_analysis', 'Tempo de resposta', 'Interações e canais', 'Quanto demoramos para responder.', [dias()]),
  r('get_channel_effectiveness', 'Efetividade por canal', 'Interações e canais', 'Qual canal converte melhor.', [dias('90')]),
  r('get_whatsapp_stats', 'Estatísticas de WhatsApp', 'Interações e canais', 'Mensagens, respostas e tempo médio no WhatsApp.', [dias()]),
  r('get_active_conversations', 'Conversas ativas', 'Interações e canais', 'Conversas recentes e quem aguarda resposta.', [{ nome: 'p_hours', rotulo: 'Últimas horas', tipo: 'int', padrao: '24' }]),
  r('list_interactions_paginated', 'Lista de interações', 'Interações e canais', 'Interações recentes, com filtro opcional.', [
    { nome: 'p_page', rotulo: 'Página', tipo: 'int', padrao: '1' }, { nome: 'p_page_size', rotulo: 'Itens por página', tipo: 'int', padrao: '20' }, empresa(false), vendedor()]),
  r('search_notes', 'Busca em notas', 'Interações e canais', 'Procura um texto nas anotações das interações.', [
    { nome: 'p_query', rotulo: 'Texto', tipo: 'text', obrigatorio: true }, limite('50')]),
  r('get_company_notes', 'Notas da empresa', 'Interações e canais', 'Anotações rápidas, fixadas primeiro.', [empresa(), limite('20')]),

  // Agenda e próximas ações
  r('get_weekly_agenda', 'Agenda semanal', 'Agenda e próximas ações', 'Follow-ups pendentes da semana.', [vendedor()]),
  r('get_weekly_plan', 'Plano da semana', 'Agenda e próximas ações', 'Planejamento semanal sugerido.', [vendedor()]),
  r('get_daily_productivity', 'Produtividade do dia', 'Agenda e próximas ações', 'O que foi feito em um dia.', [{ nome: 'p_date', rotulo: 'Dia', tipo: 'date', padrao: 'hoje' }]),
  r('get_smart_suggestions', 'Sugestões inteligentes', 'Agenda e próximas ações', 'Próximas ações sugeridas.', [vendedor(), limite('10')]),
  r('get_urgent_actions', 'Ações urgentes', 'Agenda e próximas ações', 'Clientes ativos sem interação recente.', [vendedor(), limite('30')]),
  r('get_next_recommended_action', 'Próxima ação recomendada', 'Agenda e próximas ações', 'O que fazer agora com uma empresa.', [empresa()]),
  r('get_portfolio_balance_suggestion', 'Balanceamento de carteira', 'Agenda e próximas ações', 'Sugestão de redistribuição entre vendedores.'),
  r('get_portfolio_saturation', 'Saturação da carteira', 'Agenda e próximas ações', 'Vendedores com carteira acima da capacidade.'),
  r('get_unassigned_companies', 'Empresas sem vendedor', 'Agenda e próximas ações', 'Empresas ativas sem responsável.', [limite('100')]),
  r('get_pending_duplicates', 'Duplicidades pendentes', 'Agenda e próximas ações', 'Cadastros que parecem repetidos.', [
    { nome: 'p_entity_type', rotulo: 'Tipo', tipo: 'select', opcoes: [{ valor: 'company', rotulo: 'Empresa' }, { valor: 'contact', rotulo: 'Contato' }] }, limite('50')]),

  // Geografia
  r('get_geographic_analysis', 'Análise geográfica', 'Geografia', 'Empresas por estado e cidade.'),
  r('get_heatmap_by_uf', 'Mapa de calor por UF', 'Geografia', 'Intensidade de negócios por estado.'),
  r('get_regional_coverage', 'Cobertura regional', 'Geografia', 'Onde temos e onde não temos presença.'),
  r('get_stats_by_uf', 'Estatísticas por estado', 'Geografia', 'Números de um estado (vazio = todos).', [{ nome: 'p_uf', rotulo: 'UF', tipo: 'text', ajuda: 'Ex.: SP' }]),
  r('get_stats_by_city', 'Estatísticas por cidade', 'Geografia', 'Números de uma cidade.', [
    { nome: 'p_cidade', rotulo: 'Cidade', tipo: 'text', obrigatorio: true }, { nome: 'p_uf', rotulo: 'UF', tipo: 'text' }]),
  r('list_companies_by_region', 'Empresas por região', 'Geografia', 'Lista por estado e/ou cidade.', [
    { nome: 'p_uf', rotulo: 'UF', tipo: 'text' }, { nome: 'p_cidade', rotulo: 'Cidade', tipo: 'text' }, limite('50')]),

  // Busca e cadastro
  r('search_companies_advanced', 'Busca avançada de empresas', 'Busca e cadastro', 'Combina nome, estado, cidade, situação e vendedor.', [
    { nome: 'p_query', rotulo: 'Nome ou CNPJ', tipo: 'text' }, { nome: 'p_uf', rotulo: 'UF', tipo: 'text' }, { nome: 'p_cidade', rotulo: 'Cidade', tipo: 'text' },
    { nome: 'p_status', rotulo: 'Situação', tipo: 'text' }, vendedor(), limite('50')]),
  r('get_company_social_media', 'Redes sociais da empresa', 'Busca e cadastro', 'Perfis conhecidos da empresa.', [empresa()]),
  r('get_contact_social_media', 'Redes sociais do contato', 'Busca e cadastro', 'Perfis conhecidos do contato.', [{ nome: 'p_contact_id', rotulo: 'Contato', tipo: 'contato', obrigatorio: true }]),
];

/**
 * Funções de leitura restantes, geradas da assinatura real no banco (nome, tipos, DEFAULTs).
 * Ficam atrás do mesmo executor da biblioteca; erros de execução aparecem na tela.
 */
const AUTOMATICOS: Relatorio[] = (relatoriosAuto as Relatorio[])
  .filter((a) => !RELATORIOS_CURADOS.some((c) => c.rpc === a.rpc))
  .map((a) => ({ ...a, automatico: true }));

export const RELATORIOS: Relatorio[] = [...RELATORIOS_CURADOS, ...AUTOMATICOS];

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function relatoriosDoDominio(d: Dominio): Relatorio[] {
  return RELATORIOS.filter((x) => x.dominio === d);
}

/** Resolve os valores padrão simbólicos ('hoje', 'inicio-mes') para ISO yyyy-mm-dd. */
export function valorPadrao(p: RelatorioParam, hoje = new Date()): string {
  const iso = (y: number, m: number, d: number) => `${y}-${String(m + 1).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
  // Data local (não UTC): às 22h em Brasília o dia UTC já virou.
  if (p.padrao === 'hoje') return iso(hoje.getFullYear(), hoje.getMonth(), hoje.getDate());
  if (p.padrao === 'inicio-mes') return iso(hoje.getFullYear(), hoje.getMonth(), 1);
  return p.padrao ?? '';
}

/**
 * Converte os campos digitados em argumentos da RPC. Vazio é omitido (a função usa o
 * próprio DEFAULT); obrigatório vazio e número inválido viram erro legível.
 */
export function montarArgs(params: RelatorioParam[], valores: Record<string, string>): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const p of params) {
    const bruto = (valores[p.nome] ?? '').trim();
    if (!bruto) {
      if (p.obrigatorio) throw new Error(`Preencha "${p.rotulo}".`);
      continue;
    }
    if (p.tipo === 'int' || p.tipo === 'vendedor') {
      const n = Number(bruto);
      if (!Number.isInteger(n)) throw new Error(`"${p.rotulo}" precisa ser um número inteiro.`);
      out[p.nome] = n;
    } else if (p.tipo === 'num') {
      const n = Number(bruto.replace(',', '.'));
      if (!Number.isFinite(n)) throw new Error(`"${p.rotulo}" precisa ser um número.`);
      out[p.nome] = n;
    } else if (p.tipo === 'listaInt') {
      const itens = bruto.split(/[,;\s]+/).filter(Boolean).map(Number);
      if (itens.length === 0 || itens.some((n) => !Number.isInteger(n))) throw new Error(`"${p.rotulo}" precisa ser uma lista de números inteiros separados por vírgula.`);
      out[p.nome] = itens;
    } else if (p.tipo === 'id') {
      if (!UUID.test(bruto)) throw new Error(`"${p.rotulo}" precisa ser um identificador válido (UUID).`);
      out[p.nome] = bruto;
    } else if (p.tipo === 'date') {
      // Meio-dia local: `YYYY-MM-DD` vira meia-noite UTC e o dia anterior no fuso do Brasil.
      out[p.nome] = p.nome.endsWith('_end_date') || p.nome === 'p_end_date'
        ? new Date(`${bruto}T23:59:59`).toISOString()
        : new Date(`${bruto}T12:00:00`).toISOString();
    } else {
      out[p.nome] = bruto;
    }
  }
  return out;
}
