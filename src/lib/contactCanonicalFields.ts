/**
 * Colunas canônicas de public.contacts (migration 20261206235500):
 * interesses → `interests_array` (a antiga `interests` é obsoleta, só espelho no banco).
 */
export function canonicalInterestsPatch<T extends { interests?: string[] }>(
  data: T,
): Omit<T, 'interests'> & { interests_array?: string[] } {
  const { interests, ...rest } = data;
  return interests === undefined ? rest : { ...rest, interests_array: interests };
}
