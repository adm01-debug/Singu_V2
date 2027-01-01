/**
 * Filtro de dados pessoais para o aviso de erro (Sentry).
 *
 * Tudo que sai para o Sentry passa antes por `filtrarEvento`/`filtrarBreadcrumb`.
 * Se o filtro lançar exceção, o evento inteiro é descartado (nunca sai "meio filtrado").
 */

export const MARCADOR = '[removido]';

const RE_EMAIL = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/g;
const RE_CNPJ = /\b\d{2}\.?\d{3}\.?\d{3}\/?\d{4}-?\d{2}\b/g;
const RE_CPF = /\b\d{3}\.?\d{3}\.?\d{3}-?\d{2}\b/g;
const RE_TELEFONE = /(?:\+?55[\s.-]?)?(?:\(?\d{2}\)?[\s.-]?)?(?:9\d{4}|\d{4})[\s.-]?\d{4}\b/g;

const CHAVES_PROIBIDAS = /^(user|user_id|email|e-?mail|phone|telefone|celular|whatsapp|cpf|cnpj|documento|doc|nome|name|full_?name|first_?name|last_?name|apelido|nascimento|data_nascimento|birth|nome_?completo|full_?name|name|password|senha|token|access_token|refresh_token|authorization|cookie|headers|body|request_?body|payload|endereco|address|cep|rua|religiao|hobbies|linkedin|sexo|cargo|family_?info|tem_filhos|ip|ip_address)$/i;

const SUFIXO_NOME = /(^|_)(nome|nome_?completo|full_?name|name|apelido|email|telefone|celular|cpf|cnpj|documento|nascimento|religiao|endereco|linkedin|hobbies|sexo|cargo|authorization|cookie|token|senha|password)$/i;

const CHAVES_HEADER_SENSIVEL = /authorization|cookie|set-cookie|token|apikey|api-key|secret/i;

export interface OpcoesFiltro {
  /** Nomes reais de pessoas/contatos carregados pela tela (opcional). */
  nomes?: string[];
  /** Campo do objeto que carrega o nome da pessoa (ex.: "nome_completo"). */
  campoNome?: string;
}

function escapar(valor: string): string {
  return valor.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** Mascara e-mail, telefone (com/sem pontuação e +55), CPF, CNPJ e nomes conhecidos. */
export function mascararTexto(texto: string, opcoes: OpcoesFiltro = {}): string {
  if (!texto) return texto;
  let saida = texto
    .replace(RE_EMAIL, MARCADOR)
    .replace(RE_CNPJ, MARCADOR)
    .replace(RE_CPF, MARCADOR)
    .replace(RE_TELEFONE, MARCADOR);
  for (const nome of opcoes.nomes ?? []) {
    const limpo = nome?.trim();
    if (limpo && limpo.length >= 3) {
      saida = saida.replace(new RegExp(escapar(limpo), 'gi'), MARCADOR);
    }
  }
  return saida;
}

function mascararDesconhecido(valor: unknown, opcoes: OpcoesFiltro, vistos: WeakSet<object>): unknown {
  if (valor == null) return valor;
  if (typeof valor === 'string') return mascararTexto(valor, opcoes);
  if (typeof valor !== 'object') return valor;
  if (vistos.has(valor as object)) return '[circular]';
  vistos.add(valor as object);
  if (Array.isArray(valor)) {
    return valor.map((item) => mascararDesconhecido(item, opcoes, vistos));
  }
  const obj = valor as Record<string, unknown>;
  const saida: Record<string, unknown> = {};
  for (const [chave, conteudo] of Object.entries(obj)) {
    if (CHAVES_PROIBIDAS.test(chave) || SUFIXO_NOME.test(chave) || (opcoes.campoNome && chave === opcoes.campoNome)) {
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
    const u = new URL(url, 'http://local.invalido');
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
      return `${chave}=${CHAVES_PROIBIDAS.test(decodeURIComponent(chave)) ? MARCADOR : mascararTexto(decodeURIComponent(resto.join('=')), opcoes)}`;
    })
    .join('&');
  const prefixo = origem || (base.startsWith(partesCaminho) ? '' : base.slice(0, base.length - caminho.length));
  return `${prefixo}${partesCaminho}${query ? `?${query}` : ''}`;
}

function limparHeaders(headers: Record<string, unknown>, opcoes: OpcoesFiltro): Record<string, unknown> {
  const saida: Record<string, unknown> = {};
  for (const [chave, valor] of Object.entries(headers)) {
    saida[chave] = CHAVES_HEADER_SENSIVEL.test(chave)
      ? MARCADOR
      : mascararDesconhecido(valor, opcoes, new WeakSet());
  }
  return saida;
}

/** Filtra um pão de pão (beforeBreadcrumb). */
export function filtrarBreadcrumb<T extends Record<string, any>>(breadcrumb: T, opcoes: OpcoesFiltro = {}): T {
  if (!breadcrumb || typeof breadcrumb !== 'object') return breadcrumb;
  const saida: Record<string, any> = { ...breadcrumb };
  if (typeof saida.message === 'string') saida.message = mascararTexto(saida.message, opcoes);
  if (typeof saida.url === 'string' || typeof saida.url === 'object') saida.url = typeof saida.url === 'string' ? mascararUrl(saida.url, opcoes) : saida.url;
  if (saida.data !== undefined) saida.data = mascararDesconhecido(saida.data, opcoes, new WeakSet());
  return saida as T;
}

/**
 * Filtra um evento do Sentry (beforeSend). Lança exceção se algo inesperado acontecer —
 * quem chama descarta o evento inteiro nesse caso.
 */
export function filtrarEvento<T extends Record<string, any>>(evento: T, opcoes: OpcoesFiltro = {}): T {
  if (!evento || typeof evento !== 'object') return evento;
  const vistos = new WeakSet<object>();
  const saida: Record<string, any> = { ...evento };

  for (const campo of ['message', 'transaction', 'release', 'environment', 'server_name'] as const) {
    if (typeof saida[campo] === 'string') saida[campo] = mascararTexto(saida[campo], opcoes);
  }
  if (saida.logentry && typeof saida.logentry === 'object') {
    saida.logentry = { ...saida.logentry, message: mascararTexto(String(saida.logentry.message ?? ''), opcoes) };
  }

  if (Array.isArray(saida.exception?.values)) {
    saida.exception = {
      ...saida.exception,
      values: saida.exception.values.map((v: Record<string, any>) => ({
        ...v,
        value: typeof v.value === 'string' ? mascararTexto(v.value, opcoes) : v.value,
        stacktrace: v.stacktrace ? mascararDesconhecido(v.stacktrace, opcoes, new WeakSet()) : v.stacktrace,
      })),
    };
  }

  if (Array.isArray(saida.breadcrumbs)) {
    saida.breadcrumbs = saida.breadcrumbs.map((b: Record<string, any>) => filtrarBreadcrumb(b, opcoes));
  }

  if (Array.isArray(saida.request?.url)) {
    saida.request = { ...saida.request, url: saida.request.url.map((u: string) => mascararUrl(u, opcoes)) };
  } else if (typeof saida.request?.url === 'string') {
    saida.request = { ...saida.request, url: mascararUrl(saida.request.url, opcoes) };
  }

  if (saida.request?.headers) saida.request = { ...saida.request, headers: limparHeaders(saida.request.headers, opcoes) };
  if (saida.request?.cookies) saida.request = { ...saida.request, cookies: MARCADOR };
  if (saida.request?.data !== undefined) saida.request = { ...saida.request, data: MARCADOR };
  if (saida.request?.query_string !== undefined) {
    saida.request = { ...saida.request, query_string: mascararTexto(String(saida.request.query_string), opcoes) };
  }

  if (saida.user) saida.user = MARCADOR;
  if (Array.isArray(saida.fingerprint)) saida.fingerprint = saida.fingerprint.map((f: string) => mascararTexto(String(f), opcoes));

  if (saida.tags && typeof saida.tags === 'object') {
    const tags: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(saida.tags)) {
      tags[k] = CHAVES_PROIBIDAS.test(k) ? MARCADOR : mascararTexto(String(v), opcoes);
    }
    saida.tags = tags;
  }
  if (saida.contexts && typeof saida.contexts === 'object') saida.contexts = mascararDesconhecido(saida.contexts, opcoes, vistos);
  if (saida.extra && typeof saida.extra === 'object') saida.extra = mascararDesconhecido(saida.extra, opcoes, vistos);

  return saida as T;
}

/** beforeSend do Sentry: se o filtro lançar, devolve null (descarta o evento). */
export function beforeSendSeguro(evento: Record<string, any> | null, opcoes: OpcoesFiltro = {}): Record<string, any> | null {
  if (!evento) return evento;
  try {
    return filtrarEvento(evento, opcoes);
  } catch {
    return null;
  }
}

/** beforeBreadcrumb do Sentry: se o filtro lançar, devolve null (descarta o pão). */
export function beforeBreadcrumbSeguro(breadcrumb: Record<string, any>, opcoes: OpcoesFiltro = {}): Record<string, any> | null {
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
