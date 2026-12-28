import { useLayoutEffect } from 'react';
import { setRequestId } from '@/lib/logger';
import { newTraceId, setCurrentTraceId } from '@/lib/requestId';

/**
 * Um trace por rota, para ligar error_logs aos logs das edge functions.
 * Layout effect: precisa valer antes dos efeitos da página, que disparam as buscas.
 */
export function useTraceDaRota(pathname: string): void {
  useLayoutEffect(() => {
    const traceId = newTraceId();
    setRequestId(traceId);
    setCurrentTraceId(traceId);
  }, [pathname]);
}
