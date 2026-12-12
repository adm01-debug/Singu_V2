/**
 * `rapport_score_history`: o histórico de rapport por contato. A tabela existia com RLS, CHECK
 * de 0 a 100 no score e `is_current` com default `true`, lida por
 * `generate_rapport_suggestions` (`WHERE is_current = true`, caindo para 50) e pela view
 * `vw_rapport_points`, que já aparece na tela. Nada escrevia nela — por isso todo contato
 * mostrava rapport 50.
 *
 * Três regras que o banco não garante:
 *
 *  1. `is_current` tem default `true` e nenhum trigger desliga o anterior. Duas linhas
 *     vigentes fariam o `SELECT ... INTO` da função pegar uma ao acaso (não há LIMIT nem
 *     ORDER BY no corpo dela). O escritor desliga as anteriores antes de inserir.
 *  2. `rapport_score` não é derivado dos quatro sub-níveis, então seria possível gravar um
 *     total que contradiz as partes (confiança 90, conforto 90 e total 10). Aqui o total é
 *     sempre a média dos quatro — a pessoa informa as partes, não o resumo.
 *  3. `rapport_level` é `character varying` sem CHECK, mas a view `vw_rapport_points` só
 *     entende quatro valores e cai em "❤️ Construir" para qualquer outro. A faixa abaixo
 *     produz exatamente esses quatro.
 */
import { z } from 'zod';
import { NIVEIS_RAPPORT, type NivelRapport } from '@/types/relacionamento';

export const SUB_NIVEIS = ['trust', 'comfort', 'engagement', 'understanding'] as const;
export type SubNivelRapport = (typeof SUB_NIVEIS)[number];

export const ROTULO_SUB_NIVEL: Record<SubNivelRapport, string> = {
  trust: 'Confiança',
  comfort: 'Conforto na conversa',
  engagement: 'Engajamento',
  understanding: 'Entendimento mútuo',
};

export const ROTULO_NIVEL_RAPPORT: Record<NivelRapport, string> = {
  excellent: 'Excelente',
  good: 'Bom',
  developing: 'Desenvolvendo',
  weak: 'Fraco',
};

export const registroDeRapportSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  rapport_score: z.coerce.number().nullable(),
  rapport_level: z.string().nullable(),
  trust_level: z.coerce.number().nullable(),
  comfort_level: z.coerce.number().nullable(),
  engagement_level: z.coerce.number().nullable(),
  mutual_understanding: z.coerce.number().nullable(),
  positive_indicators: z.array(z.string()).nullable(),
  negative_indicators: z.array(z.string()).nullable(),
  improvement_suggestions: z.array(z.string()).nullable(),
  assessed_at: z.string().nullable(),
  is_current: z.boolean().nullable(),
});
export type RegistroDeRapport = z.infer<typeof registroDeRapportSchema>;

export interface SubNiveisRapport {
  trust: number;
  comfort: number;
  engagement: number;
  understanding: number;
}

/** O total é a média das quatro partes, nunca um número digitado à parte. */
export function scoreDeRapport(sub: SubNiveisRapport): number {
  return Math.round((sub.trust + sub.comfort + sub.engagement + sub.understanding) / 4);
}

/**
 * Faixa que produz os quatro valores que `vw_rapport_points` sabe traduzir.
 * Qualquer outro texto cairia no rótulo genérico "❤️ Construir" da view.
 */
export function nivelDeRapport(score: number): NivelRapport {
  if (score >= 80) return 'excellent';
  if (score >= 60) return 'good';
  if (score >= 40) return 'developing';
  return 'weak';
}

/** Zero nas quatro partes é formulário em branco, não rapport nulo medido. */
export function subNiveisPreenchidos(sub: SubNiveisRapport): boolean {
  return sub.trust + sub.comfort + sub.engagement + sub.understanding > 0;
}

export { NIVEIS_RAPPORT };
export type { NivelRapport };
