/**
 * Regras de negócio da Central de exportações e auditoria (funções puras, sem rede).
 * Validam o que o usuário digita antes de chamar o banco e montam os arquivos baixados.
 */

export const LIMITE_MINIMO = 1;
export const LIMITE_MAXIMO = 50000;
export const LIMITE_PADRAO = 1000;
export const DIAS_AUDITORIA_MAXIMO = 365;
export const DIAS_AUDITORIA_PADRAO = 30;
export const LIMITE_AUDITORIA_MAXIMO = 1000;
export const LIMITE_AUDITORIA_PADRAO = 100;

/** Marca de ordem de bytes: faz o Excel abrir o CSV em UTF-8 (acentos corretos). */
const BOM = String.fromCharCode(0xfeff);
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const IDENTIFICADOR_SQL = /^[a-z][a-z0-9_]{0,62}$/;

/** Mensagem de erro para quantidade inválida; `null` quando a quantidade é aceita. */
export function validarQuantidade(texto: string, maximo = LIMITE_MAXIMO, rotulo = 'Quantidade máxima'): string | null {
  const t = texto.trim();
  if (!t) return `${rotulo}: informe um número.`;
  if (!/^\d+$/.test(t)) return `${rotulo}: use apenas números inteiros, sem sinal.`;
  const n = Number(t);
  if (n < LIMITE_MINIMO) return `${rotulo}: o mínimo é ${LIMITE_MINIMO}.`;
  if (n > maximo) return `${rotulo}: o máximo é ${maximo.toLocaleString('pt-BR')}.`;
  return null;
}

/** Posição inicial (paginação): vazio vale 0. */
export function validarInicio(texto: string): string | null {
  const t = texto.trim();
  if (!t) return null;
  if (!/^\d+$/.test(t)) return 'Início: use apenas números inteiros, sem sinal.';
  if (Number(t) > 2_000_000) return 'Início: valor alto demais.';
  return null;
}

/** Datas no formato AAAA-MM-DD; vazio = sem limite. De não pode vir depois de Até. */
export function validarPeriodoExportacao(de: string, ate: string): string | null {
  const ok = (d: string) => !d || (/^\d{4}-\d{2}-\d{2}$/.test(d) && !Number.isNaN(Date.parse(`${d}T12:00:00`)));
  if (!ok(de)) return 'Data inicial inválida.';
  if (!ok(ate)) return 'Data final inválida.';
  if (de && ate && de > ate) return 'A data inicial não pode ser depois da final.';
  return null;
}

export function validarEmpresaEscolhida(id: string): string | null {
  return UUID.test(id.trim()) ? null : 'Escolha uma empresa na lista.';
}

/** Neutraliza fórmulas ao abrir no Excel (=, +, -, @, tab e retorno) e escapa aspas, vírgulas e quebras. */
export function celulaCsv(valor: unknown): string {
  if (valor === null || valor === undefined) return '';
  let t = typeof valor === 'object' ? JSON.stringify(valor) : String(valor);
  if (/^[=+\-@\t\r]/.test(t) && !/^-?\d+([.,]\d+)?$/.test(t)) t = `'${t}`;
  return /[",;\n\r]/.test(t) ? `"${t.replace(/"/g, '""')}"` : t;
}

/** Linhas do banco → texto CSV (com BOM para o Excel reconhecer acentos). Sem linhas, devolve `null`. */
export function linhasParaCsv(linhas: ReadonlyArray<Record<string, unknown>>): string | null {
  if (linhas.length === 0) return null;
  const colunas = Object.keys(linhas[0]);
  const corpo = linhas.map((l) => colunas.map((c) => celulaCsv(l[c])).join(','));
  return `${BOM}${[colunas.join(','), ...corpo].join('\r\n')}`;
}

export function nomeDoArquivo(base: string, hoje: Date, extensao: 'csv' | 'json'): string {
  const seguro = base.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '');
  const dia = `${hoje.getFullYear()}-${String(hoje.getMonth() + 1).padStart(2, '0')}-${String(hoje.getDate()).padStart(2, '0')}`;
  return `${seguro || 'exportacao'}_${dia}.${extensao}`;
}

/** Resumo mostrado no toast depois de exportar. */
export function resumoExportacao(linhas: number, formato: 'csv' | 'json'): string {
  if (formato === 'json') return 'Arquivo JSON gerado.';
  return linhas === 1 ? '1 linha exportada.' : `${linhas.toLocaleString('pt-BR')} linhas exportadas.`;
}

// ── Auditoria ───────────────────────────────────────────────────────────────

/** Nome técnico de tabela: só minúsculas, números e _ (impede texto livre na consulta de histórico). */
export function validarTabelaAuditoria(nome: string): string | null {
  const t = nome.trim();
  if (!t) return 'Informe a tabela.';
  return IDENTIFICADOR_SQL.test(t) ? null : 'Tabela inválida: use só letras minúsculas, números e _.';
}

export function validarRegistroAuditoria(id: string): string | null {
  const t = id.trim();
  if (!t) return 'Informe o identificador do registro.';
  return t.length > 80 ? 'Identificador longo demais.' : null;
}

export function validarDiasAuditoria(texto: string): string | null {
  return validarQuantidade(texto, DIAS_AUDITORIA_MAXIMO, 'Período (dias)');
}

const ACOES: Record<string, string> = {
  INSERT: 'Criação', UPDATE: 'Alteração', DELETE: 'Exclusão', SELECT: 'Consulta', EXPORT: 'Exportação', LOGIN: 'Acesso',
};

export function descreverAcaoAuditoria(acao: string | null | undefined): string {
  if (!acao) return 'Ação não informada';
  return ACOES[acao.toUpperCase()] ?? acao;
}

/** Campos que mudaram entre o antes e o depois (ignora carimbos automáticos). */
export function camposAlterados(antes: unknown, depois: unknown): string[] {
  const a = antes && typeof antes === 'object' ? (antes as Record<string, unknown>) : {};
  const d = depois && typeof depois === 'object' ? (depois as Record<string, unknown>) : {};
  const ignorar = new Set(['updated_at', 'created_at']);
  return [...new Set([...Object.keys(a), ...Object.keys(d)])]
    .filter((k) => !ignorar.has(k) && JSON.stringify(a[k]) !== JSON.stringify(d[k]))
    .sort();
}

export function mensagemDeErroExportacao(e: unknown): string {
  const t = e && typeof e === 'object' && 'message' in e ? String((e as { message: unknown }).message) : '';
  if (/permission|insufficient_privilege|Unauthorized/i.test(t)) return 'Sem permissão para esta operação.';
  if (/timeout|statement/i.test(t)) return 'A consulta demorou demais. Reduza a quantidade e tente de novo.';
  return t || 'Não foi possível concluir. Tente de novo.';
}

export const SITUACOES_EMPRESA = ['ativo', 'inativo', 'suspenso'] as const;

/** Situação cadastral aceita pelo banco (enum company_status); vazio = todas. */
export function validarSituacaoEmpresa(texto: string): string | null {
  const t = texto.trim();
  if (!t) return null;
  return (SITUACOES_EMPRESA as readonly string[]).includes(t) ? null : 'Situação: escolha ativo, inativo ou suspenso.';
}

/** UF com duas letras; vazio = todas. */
export function validarUf(texto: string): string | null {
  const t = texto.trim();
  if (!t) return null;
  return /^[A-Za-z]{2}$/.test(t) ? null : 'UF: use duas letras, por exemplo SP.';
}
