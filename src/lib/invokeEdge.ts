import type { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';

/**
 * `functions.invoke` com a resposta conferida por schema Zod: formato inesperado vira
 * erro visível, em vez de número em branco ou errado na tela.
 */
export async function invokeEdge<T>(nome: string, body: Record<string, unknown>, schema: z.ZodType<T>): Promise<T> {
  const { data, error } = await supabase.functions.invoke(nome, { body });
  if (error) throw error;
  const erroDaEdge = (data as { error?: unknown } | null)?.error;
  if (typeof erroDaEdge === 'string') throw new Error(erroDaEdge);

  const resposta = schema.safeParse(data);
  if (!resposta.success) {
    // Só o caminho dos campos vai para o log: a resposta pode ter dado pessoal.
    logger.error(`[invokeEdge] resposta inesperada de ${nome}`, { campos: resposta.error.issues.map(i => i.path.join('.')) });
    throw new Error('O servidor devolveu uma resposta inesperada. Tente novamente em alguns minutos.');
  }
  return resposta.data;
}
