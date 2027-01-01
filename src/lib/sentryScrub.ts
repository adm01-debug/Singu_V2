/**
 * Filtro de dados pessoais para o aviso de erro (Sentry).
 *
 * Tudo que sai para o Sentry passa antes por `filtrarEvento`/`filtrarBreadcrumb`.
 * Se o filtro lançar exceção, o evento inteiro é descartado (nunca sai "meio filtrado").
 */
import type { Breadcrumb, ErrorEvent } from '@sentry/react';

export const MARCADOR = '[removido]';

type Registro = Record<string, unknown>;

const RE_EMAIL = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/g;
const RE_CNPJ = /\b\d{2}\.?\d{3}\.?\d{3}\/?\d{4}-?\d{2}\b/g;
// CPF (11 dígitos, com ou sem pontuação) e telefone fixo/celular são mascarados pelo
// bloco de dígitos abaixo: 8 a 14 caracteres contínuos, ou o mesmo com pontos/traços/espaços.
const RE_DIGITOS = /\d{8,14}\b/g;
// Sequência numérica separada (ex.: 529.982.247-25, (11) 98888-7777, +55 11 99999-8888).
const RE_SEQUENCIA_NUMERICA = /(?:\+?55[\s.-]?)?\(?\d{2,3}\)?[\s.-]?\d{4,5}[\s.-]?\d{4}\b/g;
// Número curto solto que não faz parte de um trecho maior (ex.: "cpf 52998224725" ou "12345678901").
const RE_SEQUENCIA_LONGA = /\d{8,14}/g;

// Chaves cujo valor nunca sai (inteira ou parcialmente) para o aviso de erro.
const CHAVES_PROIBIDAS = new Set([
  'user', 'user_id', 'email', 'e-mail', 'phone', 'telefone', 'celular', 'whatsapp',
  'cpf', 'cnpj', 'documento', 'doc', 'nome', 'name', 'full_name', 'fullname', 'first_name',
  'last_name', 'apelido', 'nascimento', 'data_nascimento', 'birth', 'nome_completo',
  'password', 'senha', 'token', 'access_token', 'refresh_token', 'authorization', 'cookie',
  'headers', 'body', 'request_body', 'payload', 'endereco', 'address', 'cep', 'rua',
  'religiao', 'hobbies', 'linkedin', 'sexo', 'cargo', 'family_info', 'tem_filhos', 'ip',
  'ip_address',
]);
const SUFIXOS_PROIBIDOS = new Set([
  'nome', 'nome_completo', 'full_name', 'name', 'apelido', 'email', 'telefone', 'celular',
  'cpf', 'cnpj', 'documento', 'nascimento', 'religiao', 'endereco', 'linkedin', 'hobbies',
  'sexo', 'cargo', 'authorization', 'cookie', 'token', 'senha', 'password',
]);
const CHAVES_HEADER_SENSIVEL = /authorization|cookie|set-cookie|token|apikey|api-key|secret/i;

export interface OpcoesFiltro {
  /** Nomes reais de pessoas/contatos carregados pela tela (opcional). */
  nomes?: string[];
  /** Campo do objeto que carrega o nome da pessoa (ex.: "nome_completo"). */
  campoNome?: string;
}

function chaveProibida(chave: string): boolean {
  const minuscula = chave.toLowerCase();
  if (CHAVES_PROIBIDAS.has(minuscula)) return true;
  const partes = minuscula.split('_');
  while (partes.length && partes[partes.length - 1] === '') partes.pop();
  return partes.length > 0 && SUFIXOS_PROIBIDOS.has(partes[partes.length - 1]);
}

function escapar(valor: string): string {
  return valor.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function mascararNome(texto: string, nome: string): string {
  const limpo = nome.trim();
  if (limpo.length < 3) return texto;
  return texto.replace(new RegExp(escapar(limpo), 'gi'), MARCADOR);
}

/** Mascara e-mail, telefone (com/sem pontuação e +55), CPF, CNPJ e nomes conhecidos. */
export function mascararTexto(texto: string, opcoes: OpcoesFiltro = {}): string {
  if (!texto) return texto;
  let saida = texto
    .replace(RE_EMAIL, MARCADOR)
    .replace(RE_CNPJ, MARCADOR)
    .replace(RE_SEQUENCIA_NUMERICA, MARCADOR)
    .replace(RE_SEQUENCIA_LONGA, MARCADOR);
  for (const nome of opcoes.nomes ?? []) saida = mascararNome(saida, nome);
  return saida;
}

function mascararDesconhecido(valor: unknown, opcoes: OpcoesFiltro, vistos: WeakSet<object>): unknown {
  if (valor == null) return valor;
  if (typeof valor === 'string') return mascararTexto(valor, opcoes);
  if (typeof valor !== 'object') return valor;
  if (vistos.has(valor)) return '[circular]';
  vistos.add(valor);
  if (Array.isArray(valor)) {
    return valor.map((item) => mascararDesconhecido(item, opcoes, vistos));
  }
  const saida: Registro = {};
  for (const [chave, conteudo] of Object.entries(valor as Registro)) {
    if (chaveProibida(chave) || (opcoes.campoNome && chave === opcoes.campoNome)) {
      saida[chave] = MARCADOR;
      continue;
    }
    saida[chave] = mascararDesconhecido(conteudo, opcoes, vistos);
  }
  return saida;
}

function mascararUrl(url: string, opcoes: OpcoesFiltro): string {
  let base = url;
  let origem = '';
  let caminho = url;
  let busca = '';
  try {
    const u = new URL(url, 'https://local.invalido');
    base = `${u.origin}${u.pathname}`;
    origem = u.origin;
    caminho = u.pathname;
    busca = u.search.replace(/^\?/, '');
  } catch {
    const [semFragmento] = url.split('#', 1);
    const i = semFragmento.indexOf('?');
    base = i >= 0 ? semFragmento.slice(0, i) : semFragmento;
    caminho = base;
    busca = i >= 0 ? semFragmento.slice(i + 1) : '';
  }
  const partesCaminho = caminho
    .split('/')
    .map((parte) => (/^\d{6,}$/.test(parte) ? MARCADOR : mascararTexto(parte, opcoes)))
    .join('/');
  const query = busca
    .split('&')
    .filter(Boolean)
    .map((par) => {
      const [chave, ...resto] = par.split('=');
      let nome = chave;
      let valor = resto.join('=');
      try {
        nome = decodeURIComponent(chave);
        valor = decodeURIComponent(valor);
      } catch {
        /* caractere malformado: máscara usa o texto cru */
      }
      const valorLimpo = chaveProibida(nome) ? MARCADOR : mascararTexto(valor, opcoes);
      return `${nome}=${valorLimpo}`;
    })
    .join('&');
  const prefixo = origem || (base.startsWith(partesCaminho) ? '' : base.slice(0, base.length - caminho.length));
  const sufixo = query ? `?${query}` : '';
  return `${prefixo}${partesCaminho}${sufixo}`;
}

function limparHeaders(headers: Registro, opcoes: OpcoesFiltro): Registro {
  const saida: Registro = {};
  for (const [chave, valor] of Object.entries(headers)) {
    saida[chave] = CHAVES_HEADER_SENSIVEL.test(chave)
      ? MARCADOR
      : mascararDesconhecido(valor, opcoes, new WeakSet());
  }
  return saida;
}

/** Filtra um pão-de-pão (beforeBreadcrumb). */
export function filtrarBreadcrumb(breadcrumb: Breadcrumb, opcoes: OpcoesFiltro = {}): Breadcrumb {
  if (!breadcrumb || typeof breadcrumb !== 'object') return breadcrumb;
  const saida: Breadcrumb = { ...breadcrumb };
  if (typeof saida.message === 'string') saida.message = mascararTexto(saida.message, opcoes);
  if (typeof saida.data !== 'undefined') {
    saida.data = mascararDesconhecido(saida.data, opcoes, new WeakSet()) as Breadcrumb['data'];
  }
  return saida;
}

function filtrarExcecoes(excecoes: ErrorEvent['exception'], opcoes: OpcoesFiltro): ErrorEvent['exception'] {
  if (!excecoes || !Array.isArray(excecoes.values)) return excecoes;
  return {
    ...excecoes,
    values: excecoes.values.map((v) => ({
      ...v,
      value: typeof v.value === 'string' ? mascararTexto(v.value, opcoes) : v.value,
      stacktrace: v.stacktrace
        ? (mascararDesconhecido(v.stacktrace, opcoes, new WeakSet()) as typeof v.stacktrace)
        : v.stacktrace,
    })),
  };
}

function filtrarPedido(pedido: ErrorEvent['request'], opcoes: OpcoesFiltro): ErrorEvent['request'] {
  if (!pedido) return pedido;
  const copia: Registro = { ...(pedido as unknown as Registro) };
  if (typeof pedido.url === 'string') copia.url = mascararUrl(pedido.url, opcoes);
  const headers = copia.headers;
  if (headers && typeof headers === 'object') {
    copia.headers = limparHeaders(headers as Registro, opcoes);
  }
  if (pedido.cookies) copia.cookies = MARCADOR;
  if (typeof pedido.data !== 'undefined') copia.data = MARCADOR;
  if (typeof pedido.query_string !== 'undefined') {
    copia.query_string = typeof pedido.query_string === 'string'
      ? mascararTexto(pedido.query_string, opcoes)
      : mascararDesconhecido(pedido.query_string, opcoes, new WeakSet());
  }
  return copia as unknown as ErrorEvent['request'];
}

function filtrarTags(tags: ErrorEvent['tags'], opcoes: OpcoesFiltro): ErrorEvent['tags'] {
  if (!tags || typeof tags !== 'object') return tags;
  const limpas: Registro = {};
  for (const [k, v] of Object.entries(tags as Registro)) {
    limpas[k] = chaveProibida(k) ? MARCADOR : mascararTexto(String(v), opcoes);
  }
  return limpas as unknown as ErrorEvent['tags'];
}

/**
 * Filtra um evento do Sentry (beforeSend). Lança exceção se algo inesperado acontecer —
 * quem chama descarta o evento inteiro nesse caso.
 */
export function filtrarEvento(evento: ErrorEvent, opcoes: OpcoesFiltro = {}): ErrorEvent {
  if (!evento || typeof evento !== 'object') return evento;
  const vistos = new WeakSet<object>();
  const saida: ErrorEvent = { ...evento };

  for (const campo of ['message', 'transaction', 'release', 'environment', 'server_name'] as const) {
    const valor = saida[campo];
    if (typeof valor === 'string') saida[campo] = mascararTexto(valor, opcoes);
  }
  if (saida.logentry && typeof saida.logentry === 'object') {
    saida.logentry = {
      ...saida.logentry,
      message: mascararTexto(String(saida.logentry.message ?? ''), opcoes),
    };
  }
  if (saida.exception) saida.exception = filtrarExcecoes(saida.exception, opcoes);
  if (Array.isArray(saida.breadcrumbs)) {
    saida.breadcrumbs = (saida.breadcrumbs as Breadcrumb[]).map((b) => filtrarBreadcrumb(b, opcoes));
  }
  if (saida.request) saida.request = filtrarPedido(saida.request, opcoes);
  if (saida.user) saida.user = MARCADOR as unknown as ErrorEvent['user'];
  if (Array.isArray(saida.fingerprint)) {
    saida.fingerprint = saida.fingerprint.map((f) => mascararTexto(String(f), opcoes));
  }
  if (saida.tags) saida.tags = filtrarTags(saida.tags, opcoes);
  if (saida.contexts && typeof saida.contexts === 'object') {
    saida.contexts = mascararDesconhecido(saida.contexts, opcoes, vistos) as ErrorEvent['contexts'];
  }
  if (saida.extra && typeof saida.extra === 'object') {
    saida.extra = mascararDesconhecido(saida.extra, opcoes, vistos) as ErrorEvent['extra'];
  }
  return saida;
}

/** beforeSend do Sentry: se o filtro lançar, devolve null (descarta o evento). */
export function beforeSendSeguro(evento: ErrorEvent | null, opcoes: OpcoesFiltro = {}): ErrorEvent | null {
  if (!evento) return evento;
  try {
    return filtrarEvento(evento, opcoes);
  } catch {
    return null;
  }
}

/** beforeBreadcrumb do Sentry: se o filtro lançar, devolve null (descarta o pão). */
export function beforeBreadcrumbSeguro(breadcrumb: Breadcrumb, opcoes: OpcoesFiltro = {}): Breadcrumb | null {
  try {
    return filtrarBreadcrumb(breadcrumb, opcoes);
  } catch {
    return null;
  }
}

/** Coleta nomes de pessoas carregados pela tela (sem duplicar) para mascarar nos avisos. */
export function nomesParaMascarar(): string[] {
  const bruto = (globalThis as { __SINGU_NOMES_PARA_MASCARAR__?: unknown }).__SINGU_NOMES_PARA_MASCARAR__;
  if (!Array.isArray(bruto)) return [];
  const vistos = new Set<string>();
  const saida: string[] = [];
  for (const item of bruto) {
    const nome = typeof item === 'string' ? item.trim() : '';
    if (nome.length >= 3 && !vistos.has(nome.toLowerCase())) {
      vistos.add(nome.toLowerCase());
      saida.push(nome);
    }
  }
  return saida;
}