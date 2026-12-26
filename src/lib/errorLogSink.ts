import { getLogContext, isPreviewLocal } from '@/lib/logger';
import { supabase } from '@/integrations/supabase/client';
import { sanitizarUrl } from '@/lib/urlSegura';

/**
 * Grava o erro em public.error_logs. Injetado no logger via setErrorSink()
 * porque o logger é folha do grafo — se ele importasse o client, o ciclo
 * client -> resilientFetch -> logger -> client quebrava o carregamento (TDZ).
 */
export async function persistErrorToDatabase(
  message: string,
  severity: 'info' | 'warning' | 'error' | 'critical',
  args: unknown[]
): Promise<void> {
  const { requestId, userId } = getLogContext();
  if (!userId) return;
  if (isPreviewLocal()) return;
  try {
    const errorObj = args.find(a => a instanceof Error) as Error | undefined;
    // Converte para string para garantir compatibilidade com o tipo Json do Supabase
    const contextStr = JSON.stringify(args.filter(a => !(a instanceof Error)));

    await supabase.from('error_logs').insert([{
      message,
      severity,
      stack: errorObj?.stack || null,
      url: typeof window !== 'undefined' ? sanitizarUrl(window.location.href) : null,
      user_agent: typeof navigator !== 'undefined' ? navigator.userAgent : null,
      user_id: userId,
      context: {
        rid: requestId,
        // Mesmo valor enviado às edge functions em x-trace-id.
        traceId: requestId,
        extra: contextStr,
        timestamp: new Date().toISOString()
      }
    }]);
  } catch (err) {
    // Falha silenciosa no logger para evitar loop infinito
    if (import.meta.env.DEV) console.error('[Logger] Falha ao persistir erro no banco:', err);
  }
}
