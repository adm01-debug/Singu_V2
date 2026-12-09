/**
 * Vocabulário e validação do motor de relacionamento do contato.
 *
 * Cada lista aqui é a que o banco realmente entende — não é enfeite de tela:
 * `generate_rapport_suggestions` só reage a `pace` 'fast'/'slow' e `tone` 'formal'/'casual';
 * `generate_pre_contact_briefing`, `get_adapted_script` e `suggest_triggers_for_contact` só
 * reagem a `primary_profile` em D/I/S/C; `vw_rapport_points` traduz `rapport_level` em
 * excellent/good/developing/weak. Valor fora dessas listas grava, aparece na tela e o motor
 * ignora — por isso os selects não deixam digitar.
 *
 * Faixas numéricas copiadas dos CHECK de produção (ver migration de paridade): scores DISC e
 * de satisfação 0–100, NPS 0–10, confiança 0–1, importância 1–10.
 */
import { z } from 'zod';

export const PERFIS_DISC = ['D', 'I', 'S', 'C'] as const;
export type PerfilDisc = (typeof PERFIS_DISC)[number];

export const ROTULO_PERFIL_DISC: Record<PerfilDisc, string> = {
  D: 'D — Dominante',
  I: 'I — Influente',
  S: 'S — Estável',
  C: 'C — Conforme',
};

/** Como a avaliação foi obtida (CHECK `disc_assessments_assessment_method_check`). */
export const METODOS_DISC = ['questionnaire', 'ai_analysis', 'manual', 'imported', 'hybrid'] as const;
export type MetodoDisc = (typeof METODOS_DISC)[number];
export const ROTULO_METODO_DISC: Record<MetodoDisc, string> = {
  questionnaire: 'Questionário respondido',
  ai_analysis: 'Análise por IA',
  manual: 'Avaliação do vendedor',
  imported: 'Importada de outra fonte',
  hybrid: 'Mista',
};

/** `moderate`/`neutral`/`medium` são os valores neutros: gravam e o motor não gera dica. */
export const RITMOS = ['fast', 'moderate', 'slow'] as const;
export type Ritmo = (typeof RITMOS)[number];
export const ROTULO_RITMO: Record<Ritmo, string> = {
  fast: 'Rápido — gera dica de objetividade',
  moderate: 'Moderado — sem dica de ritmo',
  slow: 'Devagar — gera dica de dar tempo',
};

export const TONS = ['formal', 'neutral', 'casual'] as const;
export type Tom = (typeof TONS)[number];
export const ROTULO_TOM: Record<Tom, string> = {
  formal: 'Formal — gera dica de linguagem formal',
  neutral: 'Neutro — sem dica de tom',
  casual: 'Descontraído — gera dica de tom leve',
};

export const PREFERENCIAS_DETALHE = ['high', 'medium', 'low'] as const;
export type PreferenciaDetalhe = (typeof PREFERENCIAS_DETALHE)[number];
export const ROTULO_DETALHE: Record<PreferenciaDetalhe, string> = {
  high: 'Quer detalhe',
  medium: 'Tanto faz',
  low: 'Quer o resumo',
};

export const ESTILOS_DECISAO = ['analytical', 'intuitive', 'consensus', 'directive'] as const;
export type EstiloDecisao = (typeof ESTILOS_DECISAO)[number];
export const ROTULO_DECISAO: Record<EstiloDecisao, string> = {
  analytical: 'Analítico',
  intuitive: 'Intuitivo',
  consensus: 'Busca consenso',
  directive: 'Decide sozinho',
};

export const NIVEIS_RAPPORT = ['excellent', 'good', 'developing', 'weak'] as const;
export type NivelRapport = (typeof NIVEIS_RAPPORT)[number];
export const ROTULO_NIVEL_RAPPORT: Record<NivelRapport, string> = {
  excellent: 'Excelente',
  good: 'Bom',
  developing: 'Desenvolvendo',
  weak: 'Fraco',
};

export const VALORES_RAPPORT = ['high', 'medium', 'low'] as const;
export type ValorRapport = (typeof VALORES_RAPPORT)[number];
export const ROTULO_VALOR_RAPPORT: Record<ValorRapport, string> = {
  high: 'Alto',
  medium: 'Médio',
  low: 'Baixo',
};

/** CHECK `contact_values_category_check`. */
export const CATEGORIAS_VALOR = [
  'personal', 'professional', 'financial', 'family', 'health',
  'social', 'achievement', 'security', 'freedom', 'other',
] as const;
export type CategoriaValor = (typeof CATEGORIAS_VALOR)[number];
export const ROTULO_CATEGORIA_VALOR: Record<CategoriaValor, string> = {
  personal: 'Pessoal',
  professional: 'Profissional',
  financial: 'Financeiro',
  family: 'Família',
  health: 'Saúde',
  social: 'Social',
  achievement: 'Realização',
  security: 'Segurança',
  freedom: 'Liberdade',
  other: 'Outro',
};

export const TIPOS_PESQUISA = ['nps', 'csat', 'pos_entrega', 'pos_atendimento', 'periodica'] as const;
export const CANAIS_PESQUISA = ['whatsapp', 'email', 'telefone', 'presencial', 'formulario'] as const;

const texto = z.string().nullable().optional().transform((v) => v ?? null);
const data = z.string().nullable().optional().transform((v) => v ?? null);
const lista = z.array(z.string()).nullable().optional().transform((v) => v ?? null);
const booleano = z.boolean().nullable().optional().transform((v) => v ?? null);
const numero = z.number().nullable().optional().transform((v) => v ?? null);
/** `numeric` do Postgres chega como string no PostgREST. */
const numerico = z.union([z.number(), z.string()]).nullable().optional()
  .transform((v) => (v === null || v === undefined ? null : Number(v)));

export const avaliacaoDiscSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  user_id: texto,
  d_score: z.number(),
  i_score: z.number(),
  s_score: z.number(),
  c_score: z.number(),
  primary_profile: z.string(),
  secondary_profile: texto,
  combined_profile: texto,
  confidence: numerico,
  assessment_method: z.string(),
  interactions_analyzed: numero,
  notes: texto,
  is_current: booleano,
  created_at: data,
});
export type AvaliacaoDisc = z.infer<typeof avaliacaoDiscSchema>;

export const estiloComunicacaoSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  pace: texto,
  tone: texto,
  detail_preference: texto,
  decision_style: texto,
  prefers_data: booleano,
  prefers_stories: booleano,
  prefers_visuals: booleano,
  frequent_words: lista,
  favorite_expressions: lista,
  engagement_triggers: lista,
  disengagement_triggers: lista,
  mirroring_tips: lista,
  confidence_level: numerico,
  analyzed_at: data,
  is_current: booleano,
});
export type EstiloComunicacao = z.infer<typeof estiloComunicacaoSchema>;

export const interesseEmComumSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  interest_category: texto,
  interest_name: texto,
  interest_details: texto,
  source: texto,
  rapport_value: texto,
  times_mentioned: numero,
  last_mentioned_at: data,
  conversation_starters: lista,
  is_active: booleano,
  discovered_at: data,
});
export type InteresseEmComum = z.infer<typeof interesseEmComumSchema>;

export const notaSatisfacaoSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  company_id: texto,
  overall_score: numero,
  product_score: numero,
  service_score: numero,
  support_score: numero,
  nps_score: numero,
  nps_category: texto,
  feedback_text: texto,
  improvement_suggestions: lista,
  survey_type: texto,
  survey_channel: texto,
  collected_at: data,
});
export type NotaSatisfacao = z.infer<typeof notaSatisfacaoSchema>;

export const valorDoContatoSchema = z.object({
  id: z.string(),
  contact_id: z.string(),
  value_name: z.string(),
  category: texto,
  importance: numero,
  evidence: texto,
  confidence: numerico,
  created_at: data,
});
export type ValorDoContato = z.infer<typeof valorDoContatoSchema>;

/** Retorno de `calculate_client_health_score` (TABLE de uma linha). */
export const healthScoreSchema = z.object({
  contact_id: z.string(),
  health_score: z.number(),
  health_status: z.string(),
  components: z.object({
    engagement: numero,
    recency: numero,
    satisfaction: numero,
    growth: numero,
    days_since_contact: numero,
  }),
  risk_alerts: z.array(z.string()),
  opportunities: z.array(z.string()),
});
export type HealthScore = z.infer<typeof healthScoreSchema>;

export const ROTULO_HEALTH: Record<string, string> = {
  excellent: 'Excelente',
  good: 'Bom',
  at_risk: 'Em risco',
  critical: 'Crítico',
};

/** Retorno de `generate_rapport_suggestions`. */
export const sugestaoRapportSchema = z.object({
  contact_id: z.string(),
  rapport_score: z.number(),
  mirroring_tips: z.array(z.string()),
  shared_interests: z.array(z.object({
    category: texto,
    name: texto,
    value: texto,
  })).catch([]),
  conversation_starters: z.array(z.string()),
  topics_to_avoid: z.array(z.string()),
});
export type SugestaoRapport = z.infer<typeof sugestaoRapportSchema>;

/** Retorno de `generate_pre_contact_briefing`. */
export const briefingSchema = z.object({
  briefing_id: z.string(),
  contact_name: texto,
  company_name: texto,
  disc_profile: texto,
  approach_tips: z.array(z.string()),
  rapport_points: z.array(z.string()),
  key_questions: z.array(z.string()),
  anticipated_objections: z.array(z.string()),
  recommended_approach: texto,
});
export type Briefing = z.infer<typeof briefingSchema>;

export const TIPOS_CONTATO_PLANEJADO = ['ligacao', 'reuniao', 'visita', 'whatsapp', 'email'] as const;
export type TipoContatoPlanejado = (typeof TIPOS_CONTATO_PLANEJADO)[number];
export const ROTULO_TIPO_CONTATO: Record<TipoContatoPlanejado, string> = {
  ligacao: 'Ligação',
  reuniao: 'Reunião',
  visita: 'Visita',
  whatsapp: 'WhatsApp',
  email: 'E-mail',
};

/**
 * Regra do NPS, padrão de mercado e o que `vw_satisfaction_trend` espera em `nps_category`:
 * 9–10 promotor, 7–8 neutro, 0–6 detrator. O banco não tem trigger que derive isso, então
 * quem grava precisa derivar — senão a coluna fica nula e a view não classifica.
 */
export function categoriaNps(nota: number | null): 'promoter' | 'passive' | 'detractor' | null {
  if (nota === null || Number.isNaN(nota)) return null;
  if (nota >= 9) return 'promoter';
  if (nota >= 7) return 'passive';
  return 'detractor';
}

export const ROTULO_CATEGORIA_NPS: Record<string, string> = {
  promoter: 'Promotor',
  passive: 'Neutro',
  detractor: 'Detrator',
};

/**
 * Perfil primário e secundário saem da ordem dos quatro scores; `combined_profile` é a dupla.
 * Nenhum trigger faz isso no banco, e é `primary_profile` que o briefing, o script adaptado e
 * a sugestão de gatilhos leem — derivar errado aqui apaga as três funcionalidades.
 * Empate resolve na ordem D, I, S, C (estável e previsível para o vendedor).
 */
export function perfisDosScores(scores: Record<PerfilDisc, number>): {
  primario: PerfilDisc;
  secundario: PerfilDisc;
  combinado: string;
} {
  const ordenados = [...PERFIS_DISC].sort((a, b) => scores[b] - scores[a]);
  const [primario, secundario] = ordenados;
  return { primario, secundario, combinado: `${primario}${secundario}` };
}
