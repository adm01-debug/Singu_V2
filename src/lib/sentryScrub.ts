/**
 * Filtro de dados pessoais para o aviso de erro (Sentry).
 *
 * Tudo que sai para o Sentry passa antes por `filtrarEvento`/`filtrarBreadcrumb`.
 * Texto livre pode trazer nome de pessoa: só sai o que tem formato técnico (`sentryTextoLivre`).
 * Se o filtro lançar exceção, o evento inteiro é descartado (nunca sai "meio filtrado").
 */
import type { Breadcrumb, ErrorEvent } from '@sentry/react';
import { limparCaminho, limparSeletor, mensagemTecnica } from '@/lib/sentryTextoLivre';

export const MARCADOR = '[removido]';

type Registro = Record<string, unknown>;

// E-mail: letra/número + @ + domínio com ponto. O {1,64} evita o backtracking super-linear.
const RE_EMAIL = /[A-Za-z0-9._%+-]{1,64}@[A-Za-z0-9-]{1,63}(?:\.[A-Za-z0-9-]{1,63}){1,3}/g;
// Número solto com 8 a 14 dígitos (CPF, CNPJ, telefone sem pontuação, cartão, protocolo).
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

/**
 * Mascara sequências numéricas com pontuação: junta grupos vizinhos separados só
 * por pontuação/espaço, tira os separadores e só esconde quando sobram de 8 a 14
 * dígitos (telefone, CPF, CNPJ, cartão). Um grupo curto como "2-3" ou "2026-01" fica.
 */
function mascararTelefones(texto: string): string {
  // Scanner de números compostos: grupos de dígitos separados por [.()-/ e espaço].
  // Qualquer outro caractere (letra, ",", ":", "+" no meio) fecha o número.
  // Um número pode ter até 4 trechos (ex.: DDD + 9 + 8888 + 7777); no fim, só se
  // esconde quando a soma dos trechos consumidos fica entre 8 e 14 dígitos.
  const n = texto.length;
  const ehDigito = (c: string): boolean => c >= '0' && c <= '9';
  const ehSeparador = (c: string): boolean => ' \t\n\r()./-'.includes(c);
  const lerTrecho = (pos: number) => {
    let j = pos;
    let digitos = 0;
    let fim = pos;
    while (j < n && j - pos < 40) {
      if (ehDigito(texto[j])) { digitos += 1; j += 1; fim = j; continue; }
      if (!ehSeparador(texto[j])) break;
      let k = j;
      while (k < n && ehSeparador(texto[k]) && k - pos < 40) k += 1;
      if (k < n && ehDigito(texto[k])) j = k;
      else break;
    }
    return { fim, j, digitos };
  };
  const consumir = (inicio: number): { texto: string; proximo: number } => {
    const primeiro = lerTrecho(inicio);
    if (primeiro.digitos === 0) return { texto: texto[inicio], proximo: inicio + 1 };
    // O primeiro trecho sozinho já é um número válido (CPF, CNPJ, telefone fixo)?
    if (primeiro.digitos >= 8 && primeiro.digitos <= 14) {
      return { texto: MARCADOR + texto.slice(primeiro.fim, primeiro.j), proximo: primeiro.j };
    }
    // Senão tenta o composto: primeiro trecho + até 3 trechos seguintes (DDD "(11)",
    // nono dígito "9", sufixo). O trecho seguinte entra na máscara enquanto a soma
    // couber em 14; o que não couber fica de fora (e pode formar o número seguinte).
    const trechos: { fim: number; digitos: number }[] = [primeiro];
    let total = primeiro.digitos;
    let ultimoFim = primeiro.fim;
    let j = primeiro.j;
    let esperandoDdd = true;
    while (j < n && trechos.length < 4) {
      let k = j;
      while (k < n && ehSeparador(texto[k]) && k - inicio < 80) k += 1;
      if (k >= n || !ehDigito(texto[k])) break;
      const t = lerTrecho(k);
      if (t.digitos === 0) break;
      if (esperandoDdd && t.digitos === 2) {
        esperandoDdd = false;
        let kk = t.j;
        while (kk < n && ehSeparador(texto[kk]) && kk - inicio < 80) kk += 1;
        if (kk < n && ehDigito(texto[kk])) {
          const prox = lerTrecho(kk);
          if (prox.digitos > 0 && total + t.digitos + prox.digitos <= 14) {
            trechos.push(t);
            total += t.digitos;
            ultimoFim = t.fim;
            j = t.j;
            continue;
          }
        }
        break;
      }
      if (total + t.digitos > 14) break;
      trechos.push(t);
      total += t.digitos;
      ultimoFim = t.fim;
      j = t.j;
      if (total >= 8) break;
    }
    if (total < 8 || total > 14) return { texto: texto[inicio], proximo: inicio + 1 };
    return { texto: MARCADOR + texto.slice(ultimoFim, j), proximo: j };
  };  let saida = '';
  let i = 0;
  while (i < n) {
    const c = texto[i];
    if (!ehDigito(c)) { saida += c; i += 1; continue; }
    const comMais = i > 0 && texto[i - 1] === '+' && (i === 1 || !ehDigito(texto[i - 2]));
    const r = consumir(i);
    if (comMais && r.texto.startsWith(MARCADOR)) saida = saida.slice(0, -1);
    saida += r.texto;
    i = r.proximo;
  }
  return saida;
}
/** Mascara e-mail, telefone (com/sem pontuação e +55), CPF, CNPJ e nomes conhecidos. */
export function mascararTexto(texto: string, opcoes: OpcoesFiltro = {}): string {
  if (!texto) return texto;
  let saida = mascararTelefones(texto.replace(RE_EMAIL, MARCADOR));
  saida = saida.replace(RE_SEQUENCIA_LONGA, MARCADOR);
  for (const nome of opcoes.nomes ?? []) saida = mascararNome(saida, nome);
  return saida;
}
/** Texto livre só sai quando é mensagem técnica conhecida; o resto vira o marcador. */
function textoSeguro(texto: string, opcoes: OpcoesFiltro): string {
  return !texto || mensagemTecnica(texto) ? mascararTexto(texto, opcoes) : MARCADOR;
}

function mascararDesconhecido(
  valor: unknown,
  opcoes: OpcoesFiltro,
  vistos: WeakSet<object>,
  texto: (valor: string, opcoes: OpcoesFiltro) => string = mascararTexto,
): unknown {
  if (valor == null) return valor;
  if (typeof valor === 'string') return texto(valor, opcoes);
  if (typeof valor === 'number' && Math.abs(valor) >= 1e7) return MARCADOR;
  if (typeof valor !== 'object') return valor;
  if (vistos.has(valor)) return '[circular]';
  vistos.add(valor);
  if (Array.isArray(valor)) {
    return valor.map((item) => mascararDesconhecido(item, opcoes, vistos, texto));
  }
  const saida: Registro = {};
  for (const [chave, conteudo] of Object.entries(valor as Registro)) {
    if (chaveProibida(chave) || (opcoes.campoNome && chave === opcoes.campoNome)) {
      saida[chave] = MARCADOR;
      continue;
    }
    saida[chave] = mascararDesconhecido(conteudo, opcoes, vistos, texto);
  }
  return saida;
}

function mascararUrl(url: string, opcoes: OpcoesFiltro): string {
  return limparCaminho(url, MARCADOR, (parte) => mascararTexto(parte, opcoes));
}

function limparHeaders(headers: Registro, opcoes: OpcoesFiltro): Registro {
  const saida: Registro = {};
  for (const [chave, valor] of Object.entries(headers)) {
    if (CHAVES_HEADER_SENSIVEL.test(chave)) saida[chave] = MARCADOR;
    else if (chave.toLowerCase() === 'referer') saida[chave] = mascararUrl(String(valor), opcoes);
    else saida[chave] = mascararDesconhecido(valor, opcoes, new WeakSet());
  }
  return saida;
}

/** Campos da trilha que saem: o resto (argumentos de console, corpo) vira o marcador. */
function filtrarDadosDaTrilha(dados: Registro, opcoes: OpcoesFiltro): Registro {
  const saida: Registro = {};
  for (const [chave, valor] of Object.entries(dados)) {
    if (['url', 'from', 'to'].includes(chave) && typeof valor === 'string') saida[chave] = mascararUrl(valor, opcoes);
    else if (chave === 'method' || chave === 'status_code') saida[chave] = valor;
    else saida[chave] = MARCADOR;
  }
  return saida;
}

/** Filtra um pão-de-pão (beforeBreadcrumb). */
export function filtrarBreadcrumb(breadcrumb: Breadcrumb, opcoes: OpcoesFiltro = {}): Breadcrumb {
  if (!breadcrumb || typeof breadcrumb !== 'object') return breadcrumb;
  const saida: Breadcrumb = { ...breadcrumb };
  if (typeof saida.message === 'string') {
    saida.message = saida.category?.startsWith('ui.')
      ? mascararTexto(limparSeletor(saida.message, MARCADOR), opcoes)
      : textoSeguro(saida.message, opcoes);
  }
  if (saida.data) saida.data = filtrarDadosDaTrilha(saida.data as Registro, opcoes);
  return saida;
}

/** Na pilha, o arquivo pode ser o endereço da página: sai sem a consulta. */
function filtrarPilha(pilha: unknown, opcoes: OpcoesFiltro): unknown {
  const limpa = mascararDesconhecido(pilha, opcoes, new WeakSet()) as { frames?: Registro[] };
  for (const quadro of limpa.frames ?? []) {
    for (const campo of ['filename', 'abs_path']) {
      const valor = quadro[campo];
      if (typeof valor === 'string') quadro[campo] = mascararUrl(valor, opcoes);
    }
  }
  return limpa;
}

/** Dados extras: os campos que o sistema preenche ficam; texto livre passa por `textoSeguro`. */
function filtrarExtra(extra: Registro, opcoes: OpcoesFiltro): Registro {
  const vistos = new WeakSet<object>([extra]);
  const saida: Registro = {};
  for (const [chave, valor] of Object.entries(extra)) {
    if (chaveProibida(chave)) saida[chave] = MARCADOR;
    else if (typeof valor === 'string' && (chave === 'url' || chave === 'route' || chave === 'filename')) {
      saida[chave] = mascararUrl(valor, opcoes);
    } else if (typeof valor === 'string' && ['componentStack', 'source', 'type', 'metric', 'rating'].includes(chave)) {
      saida[chave] = mascararTexto(valor, opcoes);
    } else if (Array.isArray(valor) && (chave === 'queryKey' || chave === 'mutationKey')) {
      // O 1º item da chave é o nome da consulta no código; os demais podem trazer a busca digitada.
      saida[chave] = valor.map((item, i) => (i === 0 && typeof item === 'string' && /^[a-z][a-z0-9_-]{0,40}$/.test(item)
        ? item
        : mascararDesconhecido(item, opcoes, vistos, textoSeguro)));
    } else saida[chave] = mascararDesconhecido(valor, opcoes, vistos, textoSeguro);
  }
  return saida;
}

function filtrarExcecoes(excecoes: ErrorEvent['exception'], opcoes: OpcoesFiltro): ErrorEvent['exception'] {
  if (!excecoes || !Array.isArray(excecoes.values)) return excecoes;
  return {
    ...excecoes,
    values: excecoes.values.map((v) => ({
      ...v,
      value: typeof v.value === 'string' ? textoSeguro(v.value, opcoes) : v.value,
      stacktrace: v.stacktrace
        ? (filtrarPilha(v.stacktrace, opcoes) as typeof v.stacktrace)
        : v.stacktrace,
    })),
  };
}

function filtrarPedido(pedido: ErrorEvent['request'], opcoes: OpcoesFiltro): ErrorEvent['request'] {
  if (!pedido) return pedido;
  const copia: Registro = { ...(pedido as Registro) };
  if (typeof pedido.url === 'string') copia.url = mascararUrl(pedido.url, opcoes);
  const headers = copia.headers;
  if (headers && typeof headers === 'object') {
    copia.headers = limparHeaders(headers as Registro, opcoes);
  }
  if (pedido.cookies) copia.cookies = MARCADOR;
  if (typeof pedido.data !== 'undefined') copia.data = MARCADOR;
  if (typeof pedido.query_string !== 'undefined') copia.query_string = MARCADOR;
  return copia as ErrorEvent['request'];
}

function filtrarTags(tags: ErrorEvent['tags'], opcoes: OpcoesFiltro): ErrorEvent['tags'] {
  if (!tags || typeof tags !== 'object') return tags;
  const limpas: Registro = {};
  for (const [k, v] of Object.entries(tags as Registro)) {
    limpas[k] = chaveProibida(k) ? MARCADOR : mascararTexto(String(v), opcoes);
  }
  return limpas as ErrorEvent['tags'];
}

/**
 * Filtra um evento do Sentry (beforeSend). Lança exceção se algo inesperado acontecer —
 * quem chama descarta o evento inteiro nesse caso.
 */
export function filtrarEvento(evento: ErrorEvent, opcoes: OpcoesFiltro = {}): ErrorEvent {
  if (!evento || typeof evento !== 'object') return evento;
  const saida: ErrorEvent = { ...evento };

  if (typeof saida.message === 'string') saida.message = textoSeguro(saida.message, opcoes);
  for (const campo of ['transaction', 'release', 'environment', 'server_name'] as const) {
    const valor = saida[campo];
    if (typeof valor === 'string') saida[campo] = mascararTexto(valor, opcoes);
  }
  if (saida.logentry && typeof saida.logentry === 'object') {
    saida.logentry = {
      ...saida.logentry,
      message: textoSeguro(String(saida.logentry.message ?? ''), opcoes),
    };
  }
  if (saida.exception) saida.exception = filtrarExcecoes(saida.exception, opcoes);
  if (Array.isArray(saida.breadcrumbs)) {
    saida.breadcrumbs = (saida.breadcrumbs as Breadcrumb[]).map((b) => filtrarBreadcrumb(b, opcoes));
  }
  if (saida.request) saida.request = filtrarPedido(saida.request, opcoes);
  if (saida.user) saida.user = { id: MARCADOR, email: MARCADOR, username: MARCADOR, ip_address: MARCADOR };
  if (Array.isArray(saida.fingerprint)) {
    saida.fingerprint = saida.fingerprint.map((f) => mascararTexto(String(f), opcoes));
  }
  if (saida.tags) saida.tags = filtrarTags(saida.tags, opcoes);
  if (saida.contexts && typeof saida.contexts === 'object') {
    // O contexto `trace` só tem identificadores hexadecimais do SDK; mascarar os quebraria.
    const { trace, ...demais } = saida.contexts;
    const limpos = mascararDesconhecido(demais, opcoes, new WeakSet()) as ErrorEvent['contexts'];
    saida.contexts = trace ? { ...limpos, trace } : limpos;
  }
  if (saida.extra && typeof saida.extra === 'object') {
    saida.extra = filtrarExtra(saida.extra as Registro, opcoes) as ErrorEvent['extra'];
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