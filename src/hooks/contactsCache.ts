import { hashKey, type QueryClient, type QueryKey } from '@tanstack/react-query';

export const PAGE_SIZE = 50;
/** Teto aceito pela edge `external-data`; o fetchAll precisa caber no limite dela de 100 req/min. */
export const FETCH_ALL_PAGE_SIZE = 500;

/** Listas de contatos com outra chave não recebem a gravação local: vencem e recarregam ao montar. */
export function vencerOutrasListas(queryClient: QueryClient, queryKey: QueryKey) {
  return queryClient.invalidateQueries({
    queryKey: ['contacts'],
    refetchType: 'none',
    predicate: query => query.queryHash !== hashKey(queryKey),
  });
}
