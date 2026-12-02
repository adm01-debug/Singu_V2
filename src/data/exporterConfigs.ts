export type EntityType = 'contacts' | 'companies' | 'interactions';

export interface ColumnConfig {
  key: string;
  label: string;
  selected: boolean;
  /**
   * Expressao PostgREST a pedir quando o valor nao e uma coluna escalar da
   * propria tabela. Default: `key`.
   */
  select?: string;
  /**
   * Relacao embutida de onde o valor sai. `companies` nao tem email/telefone/
   * cidade como coluna: eles vivem em company_emails/company_phones/
   * company_addresses (CORE-017).
   */
  from?: { relation: string; field: string };
}

export const entityConfigs: Record<EntityType, { label: string; columns: ColumnConfig[] }> = {
  contacts: {
    label: 'Contatos',
    columns: [
      { key: 'first_name', label: 'Nome', selected: true },
      { key: 'last_name', label: 'Sobrenome', selected: true },
      { key: 'email', label: 'Email', selected: true },
      { key: 'phone', label: 'Telefone', selected: true },
      { key: 'whatsapp', label: 'WhatsApp', selected: true },
      { key: 'role', label: 'Cargo', selected: true },
      { key: 'relationship_score', label: 'Score de Relacionamento', selected: true },
      { key: 'relationship_stage', label: 'Estágio', selected: true },
      { key: 'tags', label: 'Tags', selected: true },
      { key: 'notes', label: 'Notas', selected: false },
      { key: 'linkedin', label: 'LinkedIn', selected: false },
      { key: 'instagram', label: 'Instagram', selected: false },
      { key: 'twitter', label: 'Twitter', selected: false },
      { key: 'birthday', label: 'Aniversário', selected: false },
      { key: 'created_at', label: 'Data de Criação', selected: true },
      { key: 'updated_at', label: 'Última Atualização', selected: true },
    ],
  },
  companies: {
    label: 'Empresas',
    columns: [
      { key: 'nome_crm', label: 'Nome', selected: true },
      { key: 'industry', label: 'Indústria', selected: true },
      { key: 'website', label: 'Website', selected: true },
      { key: 'email', label: 'Email', selected: true, select: 'company_emails(email,is_primary)', from: { relation: 'company_emails', field: 'email' } },
      { key: 'phone', label: 'Telefone', selected: true, select: 'company_phones(numero,is_primary)', from: { relation: 'company_phones', field: 'numero' } },
      { key: 'employee_count', label: 'Funcionários', selected: true },
      { key: 'annual_revenue', label: 'Faturamento Anual', selected: true },
      { key: 'financial_health', label: 'Saúde Financeira', selected: true },
      { key: 'city', label: 'Cidade', selected: true, select: 'company_addresses(cidade,estado,is_primary)', from: { relation: 'company_addresses', field: 'cidade' } },
      { key: 'state', label: 'Estado', selected: true, select: 'company_addresses(cidade,estado,is_primary)', from: { relation: 'company_addresses', field: 'estado' } },
      { key: 'tags', label: 'Tags', selected: true },
      { key: 'notes', label: 'Notas', selected: false },
      { key: 'created_at', label: 'Data de Criação', selected: true },
      { key: 'updated_at', label: 'Última Atualização', selected: true },
    ],
  },
  interactions: {
    label: 'Interações',
    columns: [
      { key: 'title', label: 'Título', selected: true },
      { key: 'type', label: 'Tipo', selected: true },
      { key: 'content', label: 'Conteúdo', selected: true },
      { key: 'sentiment', label: 'Sentimento', selected: true },
      { key: 'duration', label: 'Duração', selected: true },
      { key: 'follow_up_required', label: 'Follow-up Necessário', selected: true },
      { key: 'follow_up_date', label: 'Data do Follow-up', selected: true },
      { key: 'tags', label: 'Tags', selected: true },
      { key: 'key_insights', label: 'Insights', selected: false },
      { key: 'created_at', label: 'Data', selected: true },
    ],
  },
};

/**
 * Valor de uma coluna da exportacao. Colunas escalares saem direto da linha;
 * as que vem de relacao embutida (CORE-017) saem do registro primario da
 * relacao, com fallback no primeiro.
 */
export function extractColumnValue(row: Record<string, unknown>, column: ColumnConfig): unknown {
  if (!column.from) return row[column.key];
  const related = row[column.from.relation];
  if (!Array.isArray(related) || related.length === 0) return null;
  const list = related as Record<string, unknown>[];
  const chosen = list.find(item => item.is_primary === true) ?? list[0];
  return chosen?.[column.from.field] ?? null;
}

/** Expressao `select` do PostgREST para as colunas escolhidas, sem repetir relacao. */
export function buildSelectExpression(selected: ColumnConfig[]): string {
  return [...new Set(selected.map(column => column.select ?? column.key))].join(',');
}
