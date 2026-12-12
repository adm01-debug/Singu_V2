/**
 * O DISC do próprio vendedor, que mora em `user_disc_profile` — tabela com os quatro scores
 * de 0 a 100, perfil primário e secundário, método e `is_current`, criada com RLS e CHECKs e
 * sem nenhum leitor ou escritor no código.
 *
 * O que existe hoje é uma letra só, guardada dentro de `profiles.nlp_profile.discProfile` pela
 * aba "Meu PNL" (`SalespersonProfileSettings`), e é dela que sai o `salespersonDISC` que a
 * análise de compatibilidade do contato consome (ContactBehavioralTab.tsx:428). Uma letra não
 * diz o quanto: um vendedor 80/20/10/10 e outro 35/34/33/30 são os dois "D", e a distância
 * entre eles e o contato não é a mesma.
 *
 * Por isso o cartão grava nos dois lugares: os scores na tabela e a letra derivada de volta no
 * `nlp_profile`, num merge que preserva `vakProfile` e `metaprograms`. Sem isso, a
 * compatibilidade que já funciona passaria a ler um perfil desatualizado.
 *
 * Atenção ao vocabulário: `user_disc_profile.assessment_method` tem CHECK PRÓPRIO, diferente
 * do de `disc_assessments.method` (conferido em pg_constraint, 2026-12-09). Reusar
 * `METODOS_DISC` de `relacionamento.ts` violaria a restrição.
 */
import { z } from 'zod';
import { PERFIS_DISC, type PerfilDisc } from '@/types/relacionamento';

/** CHECK `user_disc_profile_assessment_method_check`. */
export const METODOS_DISC_VENDEDOR = [
  'questionnaire', 'self_reported', 'manager_assigned', 'imported',
] as const;
export type MetodoDiscVendedor = (typeof METODOS_DISC_VENDEDOR)[number];

export const ROTULO_METODO_VENDEDOR: Record<MetodoDiscVendedor, string> = {
  questionnaire: 'Questionário',
  self_reported: 'Autoavaliação',
  manager_assigned: 'Definido pela liderança',
  imported: 'Importado',
};

export const SCORE_MINIMO = 0;
export const SCORE_MAXIMO = 100;

export const meuPerfilDiscSchema = z.object({
  id: z.string(),
  user_id: z.string(),
  d_score: z.coerce.number(),
  i_score: z.coerce.number(),
  s_score: z.coerce.number(),
  c_score: z.coerce.number(),
  primary_profile: z.string().nullable(),
  secondary_profile: z.string().nullable(),
  assessment_method: z.string().nullable(),
  assessed_at: z.string().nullable(),
  is_current: z.boolean().nullable(),
  created_at: z.string().nullable(),
});
export type MeuPerfilDisc = z.infer<typeof meuPerfilDiscSchema>;

export interface ScoresDisc {
  d: number;
  i: number;
  s: number;
  c: number;
}

export function scoresParaRegistro(scores: ScoresDisc): Record<PerfilDisc, number> {
  return { D: scores.d, I: scores.i, S: scores.s, C: scores.c };
}

/**
 * Distância entre dois perfis DISC medidos, de 0 (idênticos) a 100.
 *
 * É a média das quatro diferenças absolutas, normalizada — a conta que só é possível com os
 * scores, e que a letra sozinha não permite. Não substitui a análise de compatibilidade que já
 * existe (`NeuroCompatibilityAnalysis`, que compara letra com letra): mostra o quanto, ao lado
 * do qual. Quando o vendedor ainda não tem scores, devolve null em vez de 0 — não ter medida
 * não é ser idêntico.
 */
export function distanciaEntrePerfis(
  vendedor: ScoresDisc | null,
  contato: ScoresDisc | null,
): number | null {
  if (!vendedor || !contato) return null;
  const soma =
    Math.abs(vendedor.d - contato.d) +
    Math.abs(vendedor.i - contato.i) +
    Math.abs(vendedor.s - contato.s) +
    Math.abs(vendedor.c - contato.c);
  return Math.round(soma / 4);
}

/** Rótulo honesto da distância, para não transformar número em promessa. */
export function leituraDaDistancia(distancia: number | null): string | null {
  if (distancia === null) return null;
  if (distancia <= 15) return 'Perfis muito parecidos: o risco é concordar e não avançar.';
  if (distancia <= 35) return 'Perfis próximos: a conversa tende a fluir.';
  if (distancia <= 60) return 'Perfis diferentes: adapte o ritmo e o nível de detalhe.';
  return 'Perfis opostos: combine o formato antes de entrar no conteúdo.';
}

/** Os quatro scores precisam somar algo: tudo zero não é medição, é formulário em branco. */
export function scoresEstaoPreenchidos(scores: ScoresDisc): boolean {
  return scores.d + scores.i + scores.s + scores.c > 0;
}

export { PERFIS_DISC };
export type { PerfilDisc };
