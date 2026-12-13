/**
 * Logger centralizado — suprime output em produção no console.
 *
 * Este módulo é folha do grafo de dependências: não importa ninguém do app.
 * A gravação em public.error_logs é injetada por `src/lib/errorReporting.ts`
 * via setErrorSink(). Antes o logger importava o client do Supabase, e como o
 * client importa resilientFetch, que importa este logger, o ciclo criava TDZ:
 * `supabase` era lido indefinido e a persistência falhava em silêncio.
 */

const isDev = import.meta.env.DEV;

/**
 * Verdadeiro quando um build de PRODUCAO esta rodando em localhost — isto e, o preview que
 * os testes E2E sobem (`npm run preview`, playwright.config.ts).
 *
 * Checar `import.meta.env.DEV` nao resolve: o preview e build de producao, entao DEV e false
 * e o guard nao pegaria. Foi assim que o CI gravou 23.831 das 24.022 linhas de
 * public.error_logs no banco de PRODUCAO, contra 193 de origem real — 365 para 1. Com a
 * tabela nesse estado nao se consegue ver a saude do sistema.
 *
 * A condicao exige PROD junto com o hostname local, para nao afetar os testes unitarios:
 * o jsdom do Vitest tambem roda em localhost, mas com PROD = false.
 */
export function isPreviewLocal(): boolean {
  if (!import.meta.env.PROD) return false;
  if (typeof window === 'undefined') return false;
  return /^(localhost|127\.0\.0\.1|\[::1\]|::1)$/.test(window.location.hostname);
}

let _requestId: string | null = null;
let _userId: string | null = null;

/** Set a correlation ID for the current request/operation flow */
export function setRequestId(id: string) {
  _requestId = id;
}

/** Set the current user ID for logging */
export function setLogUser(id: string | null) {
  _userId = id;
}

/** Generate a short unique request ID */
export function generateRequestId(): string {
  return `req_${Date.now().toString(36)}_${Math.random().toString(36).slice(2, 6)}`;
}

/** Tipo do coletor de erros injetado pelo errorReporting (grava em error_logs). */
export type ErrorSink = (
  message: string,
  severity: 'info' | 'warning' | 'error' | 'critical',
  args: unknown[]
) => void | Promise<void>;

let _errorSink: ErrorSink | null = null;

/**
 * Registra o destino dos erros. Chamado uma vez no bootstrap
 * (initGlobalErrorHandlers), que é o único ponto que conhece o client.
 */
export function setErrorSink(sink: ErrorSink | null) {
  _errorSink = sink;
}

/** Contexto de correlação atual, usado pelo coletor ao montar o registro. */
export function getLogContext(): { requestId: string | null; userId: string | null } {
  return { requestId: _requestId, userId: _userId };
}

function formatArgs(level: string, args: unknown[]): unknown[] {
  if (!isDev) return args;
  const meta: Record<string, string> = {
    ts: new Date().toISOString(),
    level,
  };
  if (_requestId) meta.rid = _requestId;
  const requestIdTag = _requestId ? ` [${_requestId}]` : '';
  return [`[${meta.ts}] [${level.toUpperCase()}]${requestIdTag}`, ...args];
}

export const logger = {
  error: (message: string, ...args: unknown[]) => {
    if (isDev) console.error(...formatArgs('error', [message, ...args]));
    void _errorSink?.(message, 'error', args);
  },
  critical: (message: string, ...args: unknown[]) => {
    if (isDev) console.error(...formatArgs('critical', [message, ...args]));
    void _errorSink?.(message, 'critical', args);
  },
  warn: (message: string, ...args: unknown[]) => {
    if (isDev) console.warn(...formatArgs('warn', [message, ...args]));
    // Em prod, persistimos apenas se for aviso importante ou erro
  },
  info: (message: string, ...args: unknown[]) => {
    if (isDev) console.info(...formatArgs('info', [message, ...args]));
  },
  log: (message: string, ...args: unknown[]) => {
    if (isDev) console.log(...formatArgs('log', [message, ...args]));
  },
  group: (label: string) => {
    if (isDev) console.group(label);
  },
  groupEnd: () => {
    if (isDev) console.groupEnd();
  },
  structured: (event: string, data?: Record<string, unknown>) => {
    if (isDev) {
      console.log(JSON.stringify({
        ts: new Date().toISOString(),
        event,
        rid: _requestId,
        ...data,
      }));
    }
  },
} as const;
