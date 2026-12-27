/**
 * Centralised API/database error sanitiser.
 *
 * Raw Supabase / Postgres errors expose internal details (table names, column
 * names, constraint names, RLS policy names). This module maps them to safe,
 * user-friendly Portuguese strings before they reach the UI layer.
 */

const POSTGRES_CODE_MAP: Record<string, string> = {
  '23505': 'Registro duplicado. Este item já existe.',
  '23503': 'Operação inválida: referência a registro inexistente.',
  '23502': 'Campo obrigatório não preenchido.',
  '23514': 'Valor inválido para este campo.',
  '22001': 'Texto excede o tamanho máximo permitido.',
  '22P02': 'Formato de dado inválido.',
  '42501': 'Permissão negada para esta operação.',
  '42P01': 'Recurso não encontrado.',
  'PGRST116': 'Nenhum registro encontrado.',
  'PGRST200': 'Relacionamento não encontrado.',
  'PGRST301': 'Acesso não autorizado.',
};

// Patterns that identify internal technical error messages that must not reach users.
const TECHNICAL_PATTERNS = [
  /violates.*constraint/i,
  /duplicate key/i,
  /foreign key/i,
  /null value in column/i,
  /row-level security/i,
  /permission denied for/i,
  /relation .+ does not exist/i,
  /column .+ does not exist/i,
  /syntax error at/i,
  /invalid input syntax for/i,
  /operator does not exist/i,
  /could not serialize/i,
  /deadlock detected/i,
  /pgrst\d+/i,
  /postgrest/i,
  /schema cache/i,
  /edge function error \[\d{3}\]:/i,
  /supabase\.co/i,
  /jwt/i,
  /table ".+" (of relation|doesn't)/i,
];

// ERRCODEs com que as funções do banco recusam uma regra, com texto escrito para o
// usuário (quase sempre começando em minúscula).
const CODIGOS_DE_REGRA = new Set(['22023', '55000', 'P0002']);
// O próprio Postgres usa os mesmos códigos, em inglês; `snake_case` no começo é código interno.
const TEXTO_INTERNO = /(^[a-z0-9]+_[a-z0-9_]+\b)|(\b(cannot|invalid|unrecognized|returned|must|is|not|value)\b)/;

// Recusa de permissão escrita por nós ("Só o gestor...", "entre com o segundo fator") explica o que fazer. A do Postgres e a das
// funções internas vêm em inglês e ficam com o texto genérico.
const EM_PORTUGUES = /[áéíóúâêôãõç]|\b(para|quem|este|esta|gestor|administrador)\b/i;
const recusaNossa = (message: string): boolean =>
  EM_PORTUGUES.test(message) && !TEXTO_INTERNO.test(message) && !TECHNICAL_PATTERNS.some((p) => p.test(message));

const DEFAULT_FALLBACK = 'Ocorreu um erro inesperado. Tente novamente.';

/**
 * IA_I-109: erro de IA precisa dizer que é temporário/falta de crédito.
 * Sem isto, 402/429/503 caíam no genérico "Ocorreu um erro inesperado".
 *
 * Aceita tanto o FunctionsHttpError do supabase-js (que carrega a Response em
 * `context`) quanto qualquer objeto com `status` numérico.
 */
export function parseAiError(e: unknown): string {
  const contexto = (e as { context?: unknown } | null)?.context;
  const status = contexto instanceof Response
    ? contexto.status
    : typeof (e as { status?: unknown } | null)?.status === 'number'
      ? (e as { status: number }).status
      : undefined;

  if (status === 402) return 'Os créditos de IA da conta acabaram. Peça ao administrador para recarregar e tente de novo.';
  if (status === 429) return 'Muitas solicitações de IA em pouco tempo. Tente novamente em alguns minutos.';
  if (status === 503) return 'A IA está indisponível no momento. Tente novamente em alguns minutos.';
  if (status !== undefined && status >= 500) return 'A IA falhou ao responder. Tente novamente em alguns minutos.';
  return parseApiError(e);
}

/**
 * Converts any thrown value into a safe, user-facing Portuguese error message.
 *
 * @param e     The value caught in a catch/onError handler.
 * @param fallback Override the generic fallback message.
 */
export function parseApiError(e: unknown, fallback = DEFAULT_FALLBACK): string {
  if (!e) return fallback;

  // Extract code and message from Supabase PostgrestError-like objects
  let code: string | undefined;
  let message = '';

  if (typeof e === 'object' && e !== null) {
    const obj = e as Record<string, unknown>;
    if (typeof obj.code === 'string') code = obj.code;
    if (typeof obj.message === 'string') message = obj.message;
  } else if (e instanceof Error) {
    message = e.message;
  } else if (typeof e === 'string') {
    message = e;
  }

  if (code === '42501' && recusaNossa(message)) return message;

  // Prefer mapped Postgres error codes
  if (code && POSTGRES_CODE_MAP[code]) return POSTGRES_CODE_MAP[code];

  if (!message) return fallback;

  // Always preserve our own explicit app-level errors (already in Portuguese)
  if (message === 'Não autenticado') return 'Sessão expirada. Faça login novamente.';
  if (message === 'Usuário não autenticado') return 'Sessão expirada. Faça login novamente.';

  // Network errors
  if (message === 'Failed to fetch' || message.startsWith('NetworkError')) {
    return 'Erro de conexão. Verifique sua internet e tente novamente.';
  }

  // If the message matches any technical pattern, suppress it
  if (TECHNICAL_PATTERNS.some((p) => p.test(message))) return fallback;

  if (code && CODIGOS_DE_REGRA.has(code) && message.length < 200 && !TEXTO_INTERNO.test(message)) {
    return message;
  }

  // If the message appears to be in Portuguese (starts with uppercase non-ASCII or common PT chars)
  // and doesn't look technical, surface it as-is
  if (/^[A-ZÁÀÂÃÉÊÍÓÔÕÚÜÇ]/.test(message) && message.length < 200) {
    return message;
  }

  return fallback;
}
