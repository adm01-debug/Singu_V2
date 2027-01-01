import * as Sentry from '@sentry/react';
import type { Breadcrumb, ErrorEvent } from '@sentry/react';
import { beforeBreadcrumbSeguro, beforeSendSeguro, nomesParaMascarar, type OpcoesFiltro } from '@/lib/sentryScrub';

type SentryEstatico = typeof Sentry;

let iniciado = false;
let clienteAtivo: Pick<SentryEstatico, 'init' | 'captureException'> | null = null;

function opcoesAtivas(): OpcoesFiltro {
  const nomes = nomesParaMascarar();
  return nomes.length ? { nomes } : {};
}

/**
 * Inicia o aviso de erro no Sentry somente quando a DSN vem de variável de ambiente.
 * Sem DSN não inicia nada e a tela funciona normalmente.
 * Dados pessoais nunca são enviados; sessão e performance ficam desligadas.
 */
export function initSentry(dsn: string | undefined = import.meta.env.VITE_SENTRY_DSN): boolean {
  if (iniciado) return true;
  const limpa = typeof dsn === 'string' ? dsn.trim() : '';
  if (!limpa) return false;
  return iniciarCom(limpa, Sentry);
}

/** Inicialização com cliente injetável (testes usam um fake, sem rede). */
export function iniciarCom(dsn: string, cliente: Pick<SentryEstatico, 'init' | 'captureException'>): boolean {
  const limpa = typeof dsn === 'string' ? dsn.trim() : '';
  if (!limpa) return false;

  cliente.init({
    dsn: limpa,
    sendDefaultPii: false,
    tracesSampleRate: 0,
    replaysSessionSampleRate: 0,
    replaysOnErrorSampleRate: 0,
    beforeSend: (evento: ErrorEvent) => beforeSendSeguro(evento, opcoesAtivas()),
    beforeBreadcrumb: (pao: Breadcrumb) => beforeBreadcrumbSeguro(pao, opcoesAtivas()),
  });
  iniciado = true;
  clienteAtivo = cliente;
  return true;
}

/** Só para testes: permite reinicializar entre casos. */
export function resetSentryParaTestes(): void {
  iniciado = false;
  clienteAtivo = null;
}

/** Avisa o Sentry de um erro já capturado pelo sistema (não envia se não houver DSN). */
export function avisarSentry(error: Error, contexto?: Record<string, unknown>): void {
  if (!iniciado || !clienteAtivo) return;
  try {
    clienteAtivo.captureException(error, contexto ? { extra: contexto } : undefined);
  } catch {
    /* aviso de erro nunca pode derrubar a tela */
  }
}

export function sentryAtivo(): boolean {
  return iniciado;
}