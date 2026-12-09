/**
 * Regras de validação (puras) dos relatórios salvos/agendados e campanhas.
 * Espelham o que o banco valida (CHECKs) e acrescentam regras de front para o
 * que o banco aceita sem validar (as RPCs só fazem INSERT, sem checar conteúdo).
 */

/** Erro de validação de regra de negócio: a mensagem já é exibível ao usuário. */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}

export const FORMATOS_RELATORIO = ['pdf', 'xlsx', 'csv'] as const; // CHECK scheduled_reports_format_check
export type FormatoRelatorio = (typeof FORMATOS_RELATORIO)[number];

export const ENTIDADES_IMPORTACAO = ['companies', 'contacts', 'interactions', 'deals'] as const; // CHECK import_jobs_entity_type_check
export type EntidadeImportacao = (typeof ENTIDADES_IMPORTACAO)[number];

export const TIPOS_RELATORIO_SALVO = ['table', 'summary'] as const;
export type TipoRelatorioSalvo = (typeof TIPOS_RELATORIO_SALVO)[number];

export const LIMITES = {
  nome: 120,
  descricao: 500,
  destinatarios: 20,
  empresasEmMassa: 500,
  linhasImportacao: 1_000_000,
  diasReativacaoMax: 1095,
  antecedenciaMinimaMs: 60_000,
  antecedenciaMaximaMs: 366 * 24 * 60 * 60 * 1000,
} as const;

/** Um único "@", texto antes dele e um domínio com ponto no meio (sem espaços). */
function emailValido(email: string): boolean {
  if (/\s/.test(email)) return false;
  const partes = email.split('@');
  if (partes.length !== 2 || !partes[0]) return false;
  const dominio = partes[1];
  const ponto = dominio.lastIndexOf('.');
  return ponto > 0 && ponto < dominio.length - 1;
}

export function validarNome(nome: string, rotulo = 'O nome'): string {
  const limpo = nome.trim();
  if (!limpo) throw new ErroDeRegra(`${rotulo} é obrigatório.`);
  if (limpo.length > LIMITES.nome) throw new ErroDeRegra(`${rotulo} deve ter no máximo ${LIMITES.nome} caracteres.`);
  return limpo;
}

export function validarDescricao(descricao: string): string | undefined {
  const limpa = descricao.trim();
  if (limpa.length > LIMITES.descricao) {
    throw new ErroDeRegra(`A descrição deve ter no máximo ${LIMITES.descricao} caracteres.`);
  }
  return limpa || undefined;
}

/** Separa por vírgula, ponto e vírgula, espaço ou quebra de linha; normaliza e remove duplicados. */
export function validarDestinatarios(texto: string): string[] {
  const lista = texto
    .split(/[\s,;]+/)
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean);
  const unicos = [...new Set(lista)];
  if (unicos.length === 0) throw new ErroDeRegra('Informe ao menos um e-mail de destinatário.');
  if (unicos.length > LIMITES.destinatarios) {
    throw new ErroDeRegra(`No máximo ${LIMITES.destinatarios} destinatários por relatório.`);
  }
  const invalido = unicos.find((e) => !emailValido(e));
  if (invalido) throw new ErroDeRegra(`E-mail inválido: ${invalido}`);
  return unicos;
}

const CAMPO_CRON: ReadonlyArray<{ min: number; max: number; rotulo: string }> = [
  { min: 0, max: 59, rotulo: 'minuto' },
  { min: 0, max: 23, rotulo: 'hora' },
  { min: 1, max: 31, rotulo: 'dia do mês' },
  { min: 1, max: 12, rotulo: 'mês' },
  { min: 0, max: 7, rotulo: 'dia da semana' },
];

function validarParteCron(parte: string, min: number, max: number): boolean {
  const [base, passo, sobra] = parte.split('/');
  if (sobra !== undefined) return false;
  if (passo !== undefined && !/^[1-9]\d*$/.test(passo)) return false;
  if (base === '*') return true;
  const dentro = (v: string) => /^\d+$/.test(v) && Number(v) >= min && Number(v) <= max;
  const [ini, fim, resto] = base.split('-');
  if (resto !== undefined) return false;
  if (fim === undefined) return dentro(ini);
  return dentro(ini) && dentro(fim) && Number(ini) <= Number(fim);
}

/** Valida expressão cron de 5 campos (minuto hora dia-do-mês mês dia-da-semana). */
export function validarCron(expressao: string): string {
  const limpa = expressao.trim().replace(/\s+/g, ' ');
  const campos = limpa.split(' ');
  if (campos.length !== 5) {
    throw new ErroDeRegra('A recorrência deve ter 5 campos: minuto hora dia mês dia-da-semana.');
  }
  campos.forEach((campo, i) => {
    const def = CAMPO_CRON[i];
    const ok = campo.split(',').every((p) => validarParteCron(p, def.min, def.max));
    if (!ok) throw new ErroDeRegra(`Valor inválido no campo "${def.rotulo}" da recorrência: ${campo}`);
  });
  return limpa;
}

export const RECORRENCIAS_PRONTAS: ReadonlyArray<{ valor: string; rotulo: string }> = [
  { valor: '0 8 * * *', rotulo: 'Todo dia às 08:00' },
  { valor: '0 8 * * 1', rotulo: 'Toda segunda-feira às 08:00' },
  { valor: '0 8 1 * *', rotulo: 'Dia 1 de cada mês às 08:00' },
];

export interface EntradaRelatorioAgendado {
  nome: string;
  tipo: string;
  cron: string;
  destinatarios: string;
  formato: string;
}

export interface RelatorioAgendadoValidado {
  nome: string;
  tipo: string;
  cron: string;
  destinatarios: string[];
  formato: FormatoRelatorio;
}

export function validarRelatorioAgendado(e: EntradaRelatorioAgendado): RelatorioAgendadoValidado {
  const nome = validarNome(e.nome);
  if (!e.tipo.trim()) throw new ErroDeRegra('Escolha o tipo de relatório.');
  const formato = FORMATOS_RELATORIO.find((f) => f === e.formato);
  if (!formato) throw new ErroDeRegra('Formato inválido. Use PDF, Excel ou CSV.');
  return {
    nome,
    tipo: e.tipo.trim(),
    cron: validarCron(e.cron),
    destinatarios: validarDestinatarios(e.destinatarios),
    formato,
  };
}

export interface EntradaRelatorioSalvo {
  nome: string;
  descricao: string;
  tipo: string;
  colunas: string[];
}

export function validarRelatorioSalvo(e: EntradaRelatorioSalvo) {
  const nome = validarNome(e.nome);
  const tipo = TIPOS_RELATORIO_SALVO.find((t) => t === e.tipo);
  if (!tipo) throw new ErroDeRegra('Tipo de relatório inválido.');
  const colunas = [...new Set(e.colunas)];
  if (colunas.length === 0) throw new ErroDeRegra('Selecione ao menos uma coluna.');
  return { nome, descricao: validarDescricao(e.descricao), tipo, colunas };
}

/** Data/hora local (datetime-local, "AAAA-MM-DDTHH:mm") para ISO; falha em valor vazio/inválido. */
export function datetimeLocalParaIso(valor: string): string {
  if (!valor) throw new ErroDeRegra('Informe a data e a hora do envio.');
  const data = new Date(valor);
  if (Number.isNaN(data.getTime())) throw new ErroDeRegra('Data e hora inválidas.');
  return data.toISOString();
}

export interface EntradaEmailMassa {
  templateId: string;
  idsEmpresas: string[];
  quando: string;
}

/** `agora` injetável para teste. */
export function validarEmailEmMassa(e: EntradaEmailMassa, agora: Date = new Date()) {
  if (!e.templateId) throw new ErroDeRegra('Escolha um modelo de e-mail.');
  const ids = [...new Set(e.idsEmpresas)]; // o banco insere uma interação por item, inclusive repetido
  if (ids.length === 0) throw new ErroDeRegra('Selecione ao menos uma empresa.');
  if (ids.length > LIMITES.empresasEmMassa) {
    throw new ErroDeRegra(`No máximo ${LIMITES.empresasEmMassa} empresas por agendamento.`);
  }
  const iso = datetimeLocalParaIso(e.quando);
  const diff = new Date(iso).getTime() - agora.getTime();
  if (diff < LIMITES.antecedenciaMinimaMs) throw new ErroDeRegra('O envio deve ser agendado para o futuro.');
  if (diff > LIMITES.antecedenciaMaximaMs) throw new ErroDeRegra('O envio pode ser agendado para até 1 ano à frente.');
  return { templateId: e.templateId, idsEmpresas: ids, quandoIso: iso };
}

export interface EntradaReativacao {
  nome: string;
  dias: string | number;
}

export function validarReativacao(e: EntradaReativacao) {
  const nome = validarNome(e.nome, 'O nome da campanha');
  const dias = typeof e.dias === 'number' ? e.dias : Number(e.dias);
  if (!Number.isInteger(dias) || dias < 1 || dias > LIMITES.diasReativacaoMax) {
    throw new ErroDeRegra(`Informe os dias sem contato (inteiro de 1 a ${LIMITES.diasReativacaoMax}).`);
  }
  return { nome, dias };
}

/* ---------- Importação ---------- */

export interface AnaliseCsv {
  cabecalho: string[];
  totalLinhas: number;
}

function separadorCsv(linha: string): ',' | ';' | '\t' {
  const conta = (c: string) => linha.split(c).length - 1;
  const [pv, vg, tab] = [conta(';'), conta(','), conta('\t')];
  if (tab > pv && tab > vg) return '\t';
  return pv > vg ? ';' : ',';
}

/** Divide registros respeitando aspas (inclusive quebras de linha dentro de aspas). */
function dividirRegistros(texto: string, sep: string): string[][] {
  const registros: string[][] = [];
  let campo = '';
  let linha: string[] = [];
  let aspas = false;
  const fechaLinha = () => {
    linha.push(campo);
    campo = '';
    if (linha.some((c) => c.trim() !== '')) registros.push(linha);
    linha = [];
  };
  for (let i = 0; i < texto.length; i += 1) {
    const c = texto[i];
    if (aspas) {
      if (c === '"' && texto[i + 1] === '"') { campo += '"'; i += 1; } else if (c === '"') aspas = false;
      else campo += c;
    } else if (c === '"') aspas = true;
    else if (c === sep) { linha.push(campo); campo = ''; }
    else if (c === '\n') fechaLinha();
    else if (c !== '\r') campo += c;
  }
  fechaLinha();
  return registros;
}

/** Lê o cabeçalho e conta as linhas de dados de um CSV (a primeira linha é o cabeçalho). */
export function analisarCsv(texto: string): AnaliseCsv {
  const semBom = texto.charCodeAt(0) === 0xfeff ? texto.slice(1) : texto;
  const primeiraLinha = semBom.split('\n', 1)[0] ?? '';
  const registros = dividirRegistros(semBom, separadorCsv(primeiraLinha));
  if (registros.length === 0) throw new ErroDeRegra('O arquivo está vazio.');
  const cabecalho = registros[0].map((c) => c.trim()).filter(Boolean);
  if (cabecalho.length === 0) throw new ErroDeRegra('Não foi possível ler o cabeçalho do arquivo.');
  if (new Set(cabecalho.map((c) => c.toLowerCase())).size !== cabecalho.length) {
    throw new ErroDeRegra('O cabeçalho tem colunas com nome repetido.');
  }
  return { cabecalho, totalLinhas: registros.length - 1 };
}

const normalizar = (s: string) => s.trim().toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '');

/** Sugere o campo do sistema para cada coluna do arquivo (por chave ou rótulo iguais). */
export function sugerirMapeamento(
  cabecalho: string[],
  campos: ReadonlyArray<{ key: string; label: string }>,
): Record<string, string> {
  const mapa: Record<string, string> = {};
  const usados = new Set<string>();
  for (const coluna of cabecalho) {
    const n = normalizar(coluna);
    const campo = campos.find((c) => !usados.has(c.key) && (normalizar(c.key) === n || normalizar(c.label) === n));
    if (campo) {
      mapa[coluna] = campo.key;
      usados.add(campo.key);
    }
  }
  return mapa;
}

export interface EntradaImportacao {
  nome: string;
  entidade: string;
  arquivo: string;
  totalLinhas: number;
  mapeamento: Record<string, string>;
}

export function validarImportacao(e: EntradaImportacao) {
  const nome = validarNome(e.nome, 'O nome da importação');
  const entidade = ENTIDADES_IMPORTACAO.find((x) => x === e.entidade);
  if (!entidade) throw new ErroDeRegra('Tipo de dado inválido para importação.');
  if (!e.arquivo.trim()) throw new ErroDeRegra('Escolha o arquivo CSV.');
  if (!Number.isInteger(e.totalLinhas) || e.totalLinhas < 1) {
    throw new ErroDeRegra('O arquivo não tem linhas de dados.');
  }
  if (e.totalLinhas > LIMITES.linhasImportacao) {
    throw new ErroDeRegra(`O arquivo passa do limite de ${LIMITES.linhasImportacao.toLocaleString('pt-BR')} linhas.`);
  }
  const pares = Object.entries(e.mapeamento).filter(([, campo]) => campo !== '');
  if (pares.length === 0) throw new ErroDeRegra('Mapeie ao menos uma coluna do arquivo para um campo.');
  const campos = pares.map(([, campo]) => campo);
  if (new Set(campos).size !== campos.length) {
    throw new ErroDeRegra('Dois campos do arquivo estão mapeados para o mesmo campo do sistema.');
  }
  return {
    nome,
    entidade,
    arquivo: e.arquivo.trim(),
    totalLinhas: e.totalLinhas,
    mapeamento: Object.fromEntries(pares),
  };
}
