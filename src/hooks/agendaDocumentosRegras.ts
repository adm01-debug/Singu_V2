import { paraIsoLocal } from '@/hooks/useMeuDia';

/**
 * Regras de negócio da página Agenda e documentos.
 * Espelham o que o banco valida (CHECK, assert_*) e cobrem o que ele não valida.
 */

const INT4_MAX = 2_147_483_647;

// ---------- Compromissos (create_calendar_event) ----------
export const TIPOS_EVENTO = [
  { value: 'meeting', label: 'Reunião' },
  { value: 'call', label: 'Ligação' },
  { value: 'visit', label: 'Visita' },
  { value: 'demo', label: 'Demonstração' },
  { value: 'other', label: 'Outro' },
] as const;

export interface EventoInput {
  titulo: string; inicio: string; fim: string; tipo: string; descricao: string; local: string;
}

/** O banco não valida datas: fim anterior ao início criaria um compromisso com duração negativa. */
export function validarEvento(i: EventoInput): string | null {
  const t = i.titulo.trim();
  if (t.length < 3) return 'Informe o título (ao menos 3 caracteres).';
  if (t.length > 200) return 'O título pode ter no máximo 200 caracteres.';
  if (!TIPOS_EVENTO.some((x) => x.value === i.tipo)) return 'Escolha o tipo do compromisso.';
  const inicio = paraIsoLocal(i.inicio);
  if (!inicio) return 'Escolha a data e a hora de início.';
  if (i.fim) {
    const fim = paraIsoLocal(i.fim);
    if (!fim) return 'A data e a hora de término são inválidas.';
    if (new Date(fim).getTime() <= new Date(inicio).getTime()) return 'O término precisa ser depois do início.';
  }
  if (i.descricao.length > 1000) return 'A descrição pode ter no máximo 1000 caracteres.';
  if (i.local.length > 200) return 'O local pode ter no máximo 200 caracteres.';
  return null;
}

// ---------- Aviso pessoal (create_notification) ----------
export const TIPOS_NOTIFICACAO = [
  { value: 'info', label: 'Informação' },
  { value: 'action_required', label: 'Ação necessária' },
  { value: 'warning', label: 'Atenção' },
  { value: 'success', label: 'Sucesso' },
  { value: 'error', label: 'Erro' },
] as const;

export interface NotificacaoInput { titulo: string; mensagem: string; tipo: string; link: string }

/** O link só pode ser uma rota interna do sistema (começa com uma única barra). */
export function linkInternoValido(link: string): boolean {
  const l = link.trim();
  return l === '' || (l.startsWith('/') && !l.startsWith('//') && !/\s/.test(l));
}

export function validarNotificacao(i: NotificacaoInput): string | null {
  const t = i.titulo.trim();
  if (t.length < 3) return 'Informe o título (ao menos 3 caracteres).';
  if (t.length > 120) return 'O título pode ter no máximo 120 caracteres.';
  if (!TIPOS_NOTIFICACAO.some((x) => x.value === i.tipo)) return 'Escolha o tipo do aviso.';
  if (i.mensagem.length > 500) return 'A mensagem pode ter no máximo 500 caracteres.';
  if (!linkInternoValido(i.link)) return 'O link precisa ser uma página do sistema, por exemplo /meu-dia.';
  if (i.link.trim().length > 300) return 'O link pode ter no máximo 300 caracteres.';
  return null;
}

// ---------- Documentos por link (attach_document / remove_document) ----------
export const TIPOS_ENTIDADE_DOCUMENTO = [
  { value: 'company', label: 'Empresa' },
  { value: 'contact', label: 'Contato' },
] as const;

export const TIPOS_ARQUIVO = [
  { value: 'document', label: 'Documento' },
  { value: 'contract', label: 'Contrato' },
  { value: 'proposal', label: 'Proposta' },
  { value: 'spreadsheet', label: 'Planilha' },
  { value: 'presentation', label: 'Apresentação' },
  { value: 'image', label: 'Imagem' },
  { value: 'other', label: 'Outro' },
] as const;

export interface DocumentoInput {
  tipoEntidade: string; entidadeId: string; nome: string; url: string; tipoArquivo: string; tamanho: string; descricao: string;
}

export function urlHttpsValida(url: string): boolean {
  try {
    const u = new URL(url.trim());
    return u.protocol === 'https:' && u.hostname.includes('.');
  } catch {
    return false;
  }
}

/** Tamanho em bytes digitado pelo usuário; vazio vira undefined; inválido vira null. */
export function parseTamanho(valor: string): number | undefined | null {
  const v = valor.trim();
  if (v === '') return undefined;
  if (!/^\d+$/.test(v)) return null;
  const n = Number(v);
  return n <= INT4_MAX ? n : null;
}

export function validarDocumento(i: DocumentoInput): string | null {
  if (!TIPOS_ENTIDADE_DOCUMENTO.some((x) => x.value === i.tipoEntidade)) return 'Escolha a que o documento pertence.';
  if (!i.entidadeId) return i.tipoEntidade === 'contact' ? 'Escolha o contato do documento.' : 'Escolha a empresa do documento.';
  const nome = i.nome.trim();
  if (nome.length < 1) return 'Informe o nome do arquivo.';
  if (nome.length > 200) return 'O nome pode ter no máximo 200 caracteres.';
  if (!urlHttpsValida(i.url)) return 'Informe o link do arquivo, começando com https://.';
  if (i.url.trim().length > 2000) return 'O link pode ter no máximo 2000 caracteres.';
  if (!TIPOS_ARQUIVO.some((x) => x.value === i.tipoArquivo)) return 'Escolha o tipo do arquivo.';
  if (parseTamanho(i.tamanho) === null) return 'O tamanho deve ser um número inteiro de bytes (até 2 GB).';
  if (i.descricao.length > 500) return 'A descrição pode ter no máximo 500 caracteres.';
  return null;
}

export function formatarTamanho(bytes: number | null | undefined): string {
  if (bytes == null) return '—';
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1).replace('.', ',')} KB`;
  if (bytes < 1024 * 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1).replace('.', ',')} MB`;
  return `${(bytes / (1024 * 1024 * 1024)).toFixed(1).replace('.', ',')} GB`;
}

// ---------- Modelos de mensagem (apply_template) ----------
/** Variáveis que a função do banco realmente substitui no corpo; qualquer outra permanece literal no texto. */
export const VARIAVEIS_SUPORTADAS = ['{{empresa}}', '{{nome}}', '{{nome_completo}}', '{{email}}'] as const;

/** Variáveis {{x}} que sobraram no texto (sem substituição) — o usuário precisa preencher à mão. */
export function variaveisPendentes(texto: string): string[] {
  return Array.from(new Set(texto.match(/\{\{[^{}]+\}\}/g) ?? []));
}

// ---------- Atividade manual (log_activity) ----------
export const TIPOS_ATIVIDADE = [
  { value: 'call_made', label: 'Ligação realizada' },
  { value: 'message_sent', label: 'Mensagem enviada' },
  { value: 'email_sent', label: 'E-mail enviado' },
  { value: 'meeting_scheduled', label: 'Reunião marcada' },
  { value: 'note_added', label: 'Anotação' },
] as const;

export interface AtividadeInput { tipo: string; descricao: string; empresaId: string; contatoId: string }

export function validarAtividade(i: AtividadeInput): string | null {
  if (!TIPOS_ATIVIDADE.some((x) => x.value === i.tipo)) return 'Escolha o tipo da atividade.';
  const d = i.descricao.trim();
  if (d.length < 3) return 'Descreva a atividade (ao menos 3 caracteres).';
  if (d.length > 1000) return 'A descrição pode ter no máximo 1000 caracteres.';
  if (!i.empresaId && !i.contatoId) return 'Escolha a empresa ou o contato da atividade.';
  return null;
}

// ---------- NPS (record_nps_response) ----------
export type CategoriaNps = 'promotor' | 'neutro' | 'detrator';

/** Nota inteira de 0 a 10 (CHECK do banco); texto vazio ou fora da faixa vira null. */
export function parseNota(valor: string): number | null {
  const v = valor.trim();
  if (!/^\d{1,2}$/.test(v)) return null;
  const n = Number(v);
  return n >= 0 && n <= 10 ? n : null;
}

export function categoriaNps(nota: number): CategoriaNps {
  if (nota >= 9) return 'promotor';
  if (nota >= 7) return 'neutro';
  return 'detrator';
}

export function validarNps(i: { nota: string; comentario: string }): string | null {
  if (parseNota(i.nota) === null) return 'A nota precisa ser um número inteiro de 0 a 10.';
  if (i.comentario.length > 1000) return 'O comentário pode ter no máximo 1000 caracteres.';
  return null;
}

// ---------- Custo de IA (estimate_cost) ----------
export const CAMBIO_FIXO_BRL = 5.5;

export function parseTokens(valor: string): number | null {
  const v = valor.trim().replace(/\./g, '');
  if (v === '') return 0;
  if (!/^\d+$/.test(v)) return null;
  const n = Number(v);
  return n <= INT4_MAX ? n : null;
}

export function validarCusto(i: { modelo: string; entrada: string; saida: string }): string | null {
  if (!i.modelo) return 'Escolha o modelo de IA.';
  const e = parseTokens(i.entrada);
  const s = parseTokens(i.saida);
  if (e === null || s === null) return 'Os tokens precisam ser números inteiros (até 2 bilhões).';
  if (e === 0 && s === 0) return 'Informe a quantidade de tokens de entrada ou de saída.';
  return null;
}

export function formatarUsd(v: number): string {
  return v.toLocaleString('en-US', { style: 'currency', currency: 'USD', minimumFractionDigits: 2, maximumFractionDigits: 6 });
}

export function formatarBrl(v: number): string {
  return v.toLocaleString('pt-BR', { style: 'currency', currency: 'BRL', minimumFractionDigits: 2, maximumFractionDigits: 6 });
}
