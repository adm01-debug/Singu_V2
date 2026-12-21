/**
 * Regras de `custom_reports` e das duas funções que o cliente pode chamar:
 * `get_available_reports(uuid)` e `save_custom_report(text,text,text,jsonb,jsonb,boolean,uuid)`.
 * Ambas têm EXECUTE para `authenticated` e são SECURITY INVOKER — funcionam hoje.
 *
 * `run_custom_report(uuid)` NÃO tem grant para `authenticated` e começa com
 * `IF auth.uid() IS NOT NULL THEN RAISE ... insufficient_privilege`. Ou seja: a execução é
 * de service_role por desenho, não por esquecimento. A tela salva e lista; quem roda é o
 * trabalho agendado. Dizer isso é melhor que oferecer um botão que sempre dá erro.
 *
 * O `query_config` tem exatamente duas chaves lidas pelo corpo da função: `status` e
 * `segment` (esta comparada com `companies.ramo_atividade` por ILIKE). Qualquer outra chave
 * é ignorada pelo relatório, então o formulário oferece só essas duas.
 */
import { z } from 'zod';

/** Enum real de `companies.status` (3 valores; 57.248 ativas, 377 inativas, 0 suspensas). */
export const STATUS_EMPRESA = ['ativo', 'inativo', 'suspenso'] as const;
export type StatusEmpresa = (typeof STATUS_EMPRESA)[number];

/**
 * `report_type` é texto livre sem CHECK, e o corpo da função devolve sempre o mesmo conjunto
 * de números — o tipo é só um rótulo que volta no resultado. A lista abaixo é a convenção
 * do repositório, e a tela diz que é rótulo.
 */
export const TIPOS_RELATORIO = ['table', 'summary', 'dashboard'] as const;
export type TipoRelatorio = (typeof TIPOS_RELATORIO)[number];

export const ROTULO_TIPO_RELATORIO: Record<TipoRelatorio, string> = {
  table: 'Tabela',
  summary: 'Resumo',
  dashboard: 'Painel',
};

export const relatorioDisponivelSchema = z.object({
  id: z.string(),
  name: z.string(),
  description: z.string().nullable(),
  report_type: z.string().nullable(),
  is_public: z.boolean().nullable(),
  owner_name: z.string().nullable(),
  run_count: z.number().nullable(),
  last_run_at: z.string().nullable(),
});
export type RelatorioDisponivel = z.infer<typeof relatorioDisponivelSchema>;

export interface EntradaDeRelatorio {
  name: string;
  description: string;
  report_type: TipoRelatorio;
  status: StatusEmpresa | 'todos';
  segment: string;
  is_public: boolean;
}

export const ENTRADA_VAZIA: EntradaDeRelatorio = {
  name: '',
  description: '',
  report_type: 'summary',
  status: 'todos',
  segment: '',
  is_public: false,
};

/**
 * Só as chaves que o corpo lê, e só quando têm valor: o filtro é
 * `v_config->>'status' IS NULL OR ...`, então chave ausente significa "sem filtro" e
 * `{"status": ""}` filtraria por status vazio e devolveria zero.
 */
export function montarQueryConfig(entrada: EntradaDeRelatorio): Record<string, string> {
  const config: Record<string, string> = {};
  if (entrada.status !== 'todos') config.status = entrada.status;
  const segmento = entrada.segment.trim();
  if (segmento.length > 0) config.segment = segmento;
  return config;
}

/** Caminho inverso de `montarQueryConfig`: preenche o formulário para editar um relatório salvo. */
export function entradaDoRelatorio(relatorio: RelatorioDisponivel, config: unknown): EntradaDeRelatorio {
  const obj = (config ?? {}) as Record<string, unknown>;
  const status = STATUS_EMPRESA.find((s) => s === obj.status) ?? 'todos';
  const tipo = TIPOS_RELATORIO.find((t) => t === relatorio.report_type) ?? 'summary';
  return {
    name: relatorio.name,
    description: relatorio.description ?? '',
    report_type: tipo,
    status,
    segment: typeof obj.segment === 'string' ? obj.segment : '',
    is_public: relatorio.is_public ?? false,
  };
}

/** As colunas que o resultado traz — fixas no corpo da função, não escolhidas pelo usuário. */
export const COLUNAS_DO_RESULTADO = [
  'companies.total',
  'companies.by_status',
  'companies.by_segment',
  'companies.by_state',
  'interactions.total_30d',
  'interactions.by_type',
  'contacts.total',
  'contacts.with_email',
  'contacts.with_phone',
] as const;

/** Regras que o banco não impõe: `name` é NOT NULL mas aceitaria espaço em branco. */
export function problemasDoRelatorio(entrada: EntradaDeRelatorio): string[] {
  const problemas: string[] = [];
  if (entrada.name.trim().length < 3) problemas.push('O nome precisa de pelo menos 3 letras.');
  if (entrada.name.trim().length > 120) problemas.push('O nome está longo demais.');
  if (entrada.segment.trim().length > 80) problemas.push('O segmento está longo demais.');
  return problemas;
}

/** Texto do filtro, para a lista mostrar o que cada relatório recorta. */
export function descricaoDoFiltro(config: unknown): string {
  const obj = (config ?? {}) as Record<string, unknown>;
  const partes: string[] = [];
  if (typeof obj.status === 'string' && obj.status.length > 0) partes.push(`status ${obj.status}`);
  if (typeof obj.segment === 'string' && obj.segment.length > 0) {
    partes.push(`ramo contém “${obj.segment}”`);
  }
  return partes.length === 0 ? 'Sem filtro: todas as empresas' : partes.join(' · ');
}
