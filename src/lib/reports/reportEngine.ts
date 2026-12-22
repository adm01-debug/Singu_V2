/**
 * Report Engine — motor de relatórios customizáveis.
 * Define entidades, campos disponíveis, operadores de filtro, agregações e
 * fornece executores que rodam a query no Supabase + agregam client-side.
 */
import { supabase } from '@/integrations/supabase/client';
import type { Database } from '@/integrations/supabase/types';

export type EntityKey = 'contacts' | 'companies' | 'interactions' | 'deals' | 'tickets';

export type FieldType = 'text' | 'number' | 'date' | 'enum' | 'boolean';

export interface ReportField {
  key: string;
  label: string;
  type: FieldType;
  /** Caminho real no Supabase (ex: "company.name") */
  selectPath?: string;
  enumValues?: string[];
}

export interface EntityDef {
  key: EntityKey;
  label: string;
  table: string;
  /** Select padrão (campos + relations) */
  defaultSelect: string;
  fields: ReportField[];
}

export const ENTITIES: Record<EntityKey, EntityDef> = {
  contacts: {
    key: 'contacts',
    label: 'Contatos',
    table: 'contacts',
    defaultSelect: '*, company:companies(nome_crm, industry, company_addresses(cidade, estado))',
    fields: [
      { key: 'first_name', label: 'Nome', type: 'text' },
      { key: 'last_name', label: 'Sobrenome', type: 'text' },
      { key: 'email', label: 'Email', type: 'text' },
      { key: 'phone', label: 'Telefone', type: 'text' },
      { key: 'role_title', label: 'Cargo', type: 'text' },
      { key: 'sentiment', label: 'Sentimento', type: 'enum', enumValues: ['positive', 'neutral', 'negative'] },
      { key: 'relationship_score', label: 'Score Relacionamento', type: 'number' },
      { key: 'relationship_stage', label: 'Estágio', type: 'enum', enumValues: ['lead', 'prospect', 'customer', 'champion'] },
      { key: 'created_at', label: 'Criado em', type: 'date' },
      { key: 'updated_at', label: 'Atualizado em', type: 'date' },
      { key: 'company.nome_crm', label: 'Empresa', type: 'text' },
      { key: 'company.industry', label: 'Setor', type: 'text' },
      { key: 'company.company_addresses.0.cidade', label: 'Cidade', type: 'text' },
      { key: 'company.company_addresses.0.estado', label: 'Estado', type: 'text' },
    ],
  },
  companies: {
    key: 'companies',
    label: 'Empresas',
    table: 'companies',
    defaultSelect: '*',
    fields: [
      { key: 'nome_crm', label: 'Nome', type: 'text' },
      { key: 'industry', label: 'Setor', type: 'text' },
      { key: 'employee_count', label: 'Funcionários', type: 'text' },
      { key: 'annual_revenue', label: 'Receita Anual', type: 'text' },
      { key: 'is_customer', label: 'É Cliente', type: 'boolean' },
      { key: 'is_supplier', label: 'É Fornecedor', type: 'boolean' },
      { key: 'created_at', label: 'Criada em', type: 'date' },
    ],
  },
  interactions: {
    key: 'interactions',
    label: 'Interações',
    table: 'interactions',
    defaultSelect: '*, contact:contacts(first_name, last_name)',
    fields: [
      { key: 'title', label: 'Título', type: 'text' },
      { key: 'type', label: 'Tipo', type: 'enum', enumValues: ['email', 'call', 'meeting', 'whatsapp', 'note'] },
      { key: 'sentiment', label: 'Sentimento', type: 'enum', enumValues: ['positive', 'neutral', 'negative'] },
      { key: 'created_at', label: 'Data', type: 'date' },
      { key: 'contact.first_name', label: 'Contato (Nome)', type: 'text' },
      { key: 'contact.last_name', label: 'Contato (Sobrenome)', type: 'text' },
    ],
  },
  deals: {
    key: 'deals',
    label: 'Oportunidades',
    table: 'deals',
    defaultSelect: '*, contact:contacts(first_name, last_name), company:companies(nome_crm)',
    fields: [
      { key: 'titulo', label: 'Título', type: 'text' },
      { key: 'valor', label: 'Valor', type: 'number' },
      { key: 'pipeline_stage', label: 'Estágio', type: 'text' },
      { key: 'probabilidade', label: 'Probabilidade', type: 'number' },
      { key: 'previsao_fechamento', label: 'Fechamento Esperado', type: 'date' },
      { key: 'created_at', label: 'Criado em', type: 'date' },
      { key: 'company.nome_crm', label: 'Empresa', type: 'text' },
    ],
  },
  tickets: {
    key: 'tickets',
    label: 'Tickets',
    table: 'support_tickets',
    defaultSelect: '*, contact:contacts(first_name, last_name)',
    fields: [
      { key: 'subject', label: 'Assunto', type: 'text' },
      { key: 'status', label: 'Status', type: 'enum', enumValues: ['open', 'in_progress', 'resolved', 'closed'] },
      { key: 'priority', label: 'Prioridade', type: 'enum', enumValues: ['low', 'medium', 'high', 'urgent'] },
      { key: 'created_at', label: 'Aberto em', type: 'date' },
      { key: 'resolved_at', label: 'Resolvido em', type: 'date' },
    ],
  },
};

export type FilterOperator =
  | 'eq' | 'neq' | 'gt' | 'gte' | 'lt' | 'lte'
  | 'contains' | 'starts_with' | 'is_null' | 'is_not_null';

export interface ReportFilter {
  fieldKey: string;
  operator: FilterOperator;
  value?: string | number | boolean | null;
}

export type AggregationFn = 'count' | 'sum' | 'avg' | 'min' | 'max';

export interface ReportAggregation {
  fieldKey: string;
  fn: AggregationFn;
  label?: string;
}

export interface ReportConfig {
  id?: string;
  name: string;
  entity: EntityKey;
  fields: string[];
  filters: ReportFilter[];
  groupBy?: string;
  aggregations: ReportAggregation[];
  orderBy?: { field: string; direction: 'asc' | 'desc' };
  limit?: number;
}

/** Helper: lê valor aninhado por dot-path */
export function getValue(row: Record<string, unknown>, path: string): unknown {
  return path.split('.').reduce<unknown>((acc, k) => {
    if (acc && typeof acc === 'object' && k in (acc as Record<string, unknown>)) {
      return (acc as Record<string, unknown>)[k];
    }
    return undefined;
  }, row);
}

/** Aplica filtros client-side (após query base). */
export function applyFilters(rows: Record<string, unknown>[], filters: ReportFilter[]): Record<string, unknown>[] {
  return rows.filter(row =>
    filters.every(f => {
      const v = getValue(row, f.fieldKey);
      switch (f.operator) {
        case 'eq': return v == f.value;
        case 'neq': return v != f.value;
        case 'gt': return typeof v === 'number' && typeof f.value === 'number' && v > f.value;
        case 'gte': return typeof v === 'number' && typeof f.value === 'number' && v >= f.value;
        case 'lt': return typeof v === 'number' && typeof f.value === 'number' && v < f.value;
        case 'lte': return typeof v === 'number' && typeof f.value === 'number' && v <= f.value;
        case 'contains': return String(v ?? '').toLowerCase().includes(String(f.value ?? '').toLowerCase());
        case 'starts_with': return String(v ?? '').toLowerCase().startsWith(String(f.value ?? '').toLowerCase());
        case 'is_null': return v === null || v === undefined || v === '';
        case 'is_not_null': return v !== null && v !== undefined && v !== '';
        default: return true;
      }
    }),
  );
}

/** Calcula agregação para um conjunto de linhas. */
export function aggregate(rows: Record<string, unknown>[], agg: ReportAggregation): number {
  if (agg.fn === 'count') return rows.length;
  const nums = rows
    .map(r => Number(getValue(r, agg.fieldKey)))
    .filter(n => !Number.isNaN(n));
  if (nums.length === 0) return 0;
  switch (agg.fn) {
    case 'sum': return nums.reduce((a, b) => a + b, 0);
    case 'avg': return nums.reduce((a, b) => a + b, 0) / nums.length;
    case 'min': return Math.min(...nums);
    case 'max': return Math.max(...nums);
  }
}

export interface ReportResult {
  rows: Record<string, unknown>[];
  groups?: Array<{ key: string; rows: Record<string, unknown>[]; aggregations: Record<string, number> }>;
  totals: Record<string, number>;
}

/** Caracteres que o PostgREST usa na sintaxe de filtro: em valor livre viram curinga/quebra de filtro. */
const ESCAPE_POSTGREST: Record<string, string> = {
  '\\': '\\\\',
  '%': '\\%',
  _: '\\_',
  ',': '\\,',
  '(': '\\(',
  ')': '\\)',
};

/**
 * Escapa um valor antes de mandá-lo na URL do PostgREST.
 * Sem isso `contains` com vírgula ou parêntese quebra o filtro inteiro (erro 400),
 * e `%`/`_` do usuário viram curinga do ilike.
 */
export function escaparValorPostgrest(valor: string): string {
  return valor.replace(/[\\%_,()]/g, (ch) => ESCAPE_POSTGREST[ch] ?? ch);
}

/**
 * Traduz um filtro do relatório para a query do Supabase, devolvendo a linha já
 * filtrada pelo banco. Antes o `limit` era aplicado e só depois o filtro rodava no
 * cliente: relatório com mais de `limit` linhas saía com total e agrupamento errados
 * (FNC-022).
 *
 * `contains`/`starts_with` viram `ilike` — quando o usuário digita `%` ou `_` eles são
 * escapados, então não existe caminho para curinga arbitrário no servidor. O filtro
 * equivalente continua sendo reaplicado no cliente (applyFilters) sobre as colunas aninhadas.
 */
export function aplicarFiltroNoServidor(query: FiltroQuery, f: ReportFilter): FiltroQuery {
  const valor = f.value;
  switch (f.operator) {
    case 'eq':
      return valor === null || valor === undefined ? query.is(f.fieldKey, null) : query.eq(f.fieldKey, valor);
    case 'neq':
      return valor === null || valor === undefined ? query.not(f.fieldKey, 'is', null) : query.neq(f.fieldKey, valor);
    case 'gt':
    case 'gte':
    case 'lt':
    case 'lte':
      return query[f.operator](f.fieldKey, valor as string | number);
    case 'contains':
      return query.ilike(f.fieldKey, `%${escaparValorPostgrest(String(valor ?? ''))}%`);
    case 'starts_with':
      return query.ilike(f.fieldKey, `${escaparValorPostgrest(String(valor ?? ''))}%`);
    case 'is_null':
      return query.is(f.fieldKey, null);
    case 'is_not_null':
      return query.not(f.fieldKey, 'is', null);
    default:
      return query;
  }
}

type ConsultaRelatorio = ReturnType<typeof consultaBase>;

function consultaBase(config: ReportConfig, userId: string) {
  const def = ENTITIES[config.entity];
  const query = supabase.from(def.table as keyof Database['public']['Tables']).select(def.defaultSelect).eq('user_id' as never, userId as never);

  // Filtro na origem: a RLS continua sendo a fronteira de segurança (só o dono lê a linha).
  for (const f of config.filters) {
    aplicarFiltroNoServidor(query as unknown as FiltroQuery, f);
  }
  if (config.orderBy) {
    query.order(config.orderBy.field, { ascending: config.orderBy.direction === 'asc' });
  }
  return query;
}

export interface FiltroQuery {
  eq(coluna: string, valor: unknown): FiltroQuery;
  neq(coluna: string, valor: unknown): FiltroQuery;
  gt(coluna: string, valor: unknown): FiltroQuery;
  gte(coluna: string, valor: unknown): FiltroQuery;
  lt(coluna: string, valor: unknown): FiltroQuery;
  lte(coluna: string, valor: unknown): FiltroQuery;
  ilike(coluna: string, padrao: string): FiltroQuery;
  is(coluna: string, valor: unknown): FiltroQuery;
  not(coluna: string, operador: string, valor: unknown): FiltroQuery;
}

/** Teto de linhas por página ao paginar a exportação. */
export const PAGINA_RELATORIO = 1000;
const MAX_PAGINAS_RELATORIO = 50;

export async function runReport(config: ReportConfig, userId: string): Promise<ReportResult> {
  const query = consultaBase(config, userId) as unknown as ConsultaRelatorio;

  const teto = config.limit && config.limit > 0 ? config.limit : Infinity;
  const rawRows: Record<string, unknown>[] = [];
  for (let pagina = 0; pagina < MAX_PAGINAS_RELATORIO; pagina += 1) {
    const inicio = pagina * PAGINA_RELATORIO;
    const tamanho = Math.min(PAGINA_RELATORIO, (teto === Infinity ? Infinity : teto) - rawRows.length);
    if (tamanho <= 0) break;
    const { data, error } = await query.range(inicio, inicio + tamanho - 1);
    if (error) throw error;
    const lote = (data || []) as unknown as Record<string, unknown>[];
    rawRows.push(...lote);
    if (lote.length < tamanho) break;
  }

  if (teto !== Infinity && rawRows.length > teto) rawRows.length = teto;

  // Reaplica no cliente: cobre colunas aninhadas (company.nome_crm) e valores numéricos digitados como texto.
  const filtered = applyFilters(rawRows, config.filters);

  // Totals (sem agrupamento)
  const totals: Record<string, number> = {};
  for (const a of config.aggregations) {
    totals[`${a.fn}:${a.fieldKey}`] = aggregate(filtered, a);
  }

  // Group-by
  let groups: ReportResult['groups'];
  if (config.groupBy) {
    const buckets = new Map<string, Record<string, unknown>[]>();
    for (const row of filtered) {
      const key = String(getValue(row, config.groupBy) ?? '—');
      const bucket = buckets.get(key) || [];
      bucket.push(row);
      buckets.set(key, bucket);
    }
    groups = Array.from(buckets.entries()).map(([key, rows]) => {
      const aggregations: Record<string, number> = {};
      for (const a of config.aggregations) {
        aggregations[`${a.fn}:${a.fieldKey}`] = aggregate(rows, a);
      }
      return { key, rows, aggregations };
    }).sort((a, b) => a.key.localeCompare(b.key));
  }

  return { rows: filtered, groups, totals };
}

/** Exporta resultado para CSV. */
export function exportToCsv(result: ReportResult, config: ReportConfig): string {
  const headers = config.fields;
  const lines = [headers.join(',')];
  for (const row of result.rows) {
    const cells = headers.map(h => {
      const v = getValue(row, h);
      const s = v === null || v === undefined ? '' : String(v);
      return `"${s.replace(/"/g, '""')}"`;
    });
    lines.push(cells.join(','));
  }
  return lines.join('\n');
}

export function downloadCsv(filename: string, csv: string) {
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}
