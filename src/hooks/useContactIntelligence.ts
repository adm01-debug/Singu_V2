import { useQuery } from '@tanstack/react-query';
import { callExternalRpc } from '@/lib/externalData';
import { useAuth } from '@/hooks/useAuth';

/**
 * Contrato real de `get_contact_intelligence(p_contact_id, p_user_id)`.
 *
 * A função devolve um jsonb com as últimas linhas de cada tabela de análise
 * comportamental (`disc_analysis_history`, `eq_analysis_history`,
 * `cognitive_bias_history`, `metaprogram_analysis`, `emotional_states_history`) e as
 * coleções abertas (`hidden_objections`, `insights`, `client_values`,
 * `decision_criteria`). A interface anterior esperava score de relacionamento,
 * engajamento, churn, canal e horário — campos que a RPC nunca devolveu, por isso o
 * widget caía no vazio e o badge de DISC recebia um objeto no lugar de texto (FNC-016).
 */

export interface DiscSnapshot {
  primary: string | null;
  secondary: string | null;
  blend: string | null;
  scores: { d: number | null; i: number | null; s: number | null; c: number | null };
  summary: string | null;
  analyzedAt: string | null;
}

export interface EqSnapshot {
  score: number | null;
  level: string | null;
  summary: string | null;
  analyzedAt: string | null;
}

export interface BiasSnapshot {
  dominant: string[];
  summary: string | null;
  analyzedAt: string | null;
}

export interface MetaprogramSnapshot {
  toward: number | null;
  awayFrom: number | null;
  internal: number | null;
  external: number | null;
  options: number | null;
  procedures: number | null;
  general: number | null;
  specific: number | null;
  createdAt: string | null;
}

export interface EmotionalSnapshot {
  state: string | null;
  confidence: number | null;
  trigger: string | null;
  createdAt: string | null;
}

export interface HiddenObjectionSnapshot {
  type: string | null;
  severity: string | null;
  probability: number | null;
  realObjection: string | null;
  suggestedProbe: string | null;
}

export interface InsightSnapshot {
  title: string | null;
  description: string | null;
  category: string | null;
  confidence: number | null;
  actionSuggestion: string | null;
}

export interface ValueSnapshot {
  name: string | null;
  category: string | null;
  importance: number | null;
}

export interface ContactIntelligence {
  disc: DiscSnapshot | null;
  eq: EqSnapshot | null;
  biases: BiasSnapshot | null;
  metaprograms: MetaprogramSnapshot | null;
  emotionalState: EmotionalSnapshot | null;
  hiddenObjections: HiddenObjectionSnapshot[];
  insights: InsightSnapshot[];
  values: ValueSnapshot[];
  /** Última análise registrada, entre todas as seções. */
  analyzedAt: string | null;
  hasAnyData: boolean;
  /**
   * Campos usados por `leadScoring`, `churnRisk`, `nextStepLogic` e `forecastSimulation`.
   * A RPC não os devolve hoje; ficam `null` para que o cálculo trate como não medido,
   * e continuam existindo para a simulação da Ficha 360 poder sobrescrevê-los.
   */
  sentiment: string | null;
  best_channel: string | null;
  best_time: string | null;
  /** Campos livres que a Ficha 360 consulta sem contrato fixo (hoje: `email`). */
  [key: string]: unknown;
}

type RawRow = Record<string, unknown> | null;

interface RawIntelligence {
  disc_profile?: RawRow;
  eq_profile?: RawRow;
  cognitive_biases?: RawRow;
  metaprograms?: RawRow;
  emotional_state?: RawRow;
  hidden_objections?: RawRow[] | null;
  active_insights?: RawRow[] | null;
  values?: RawRow[] | null;
  decision_criteria?: RawRow[] | null;
}

function text(row: RawRow, key: string): string | null {
  const value = row?.[key];
  return typeof value === 'string' && value.trim() ? value : null;
}

function num(row: RawRow, key: string): number | null {
  const value = row?.[key];
  if (typeof value === 'number' && Number.isFinite(value)) return value;
  if (typeof value === 'string' && value.trim() && Number.isFinite(Number(value))) return Number(value);
  return null;
}

function textArray(row: RawRow, key: string): string[] {
  const value = row?.[key];
  return Array.isArray(value) ? value.filter((item): item is string => typeof item === 'string') : [];
}

function rows(value: RawRow[] | null | undefined): RawRow[] {
  return Array.isArray(value) ? value.filter((item): item is Record<string, unknown> => !!item && typeof item === 'object') : [];
}

export function normalizeContactIntelligence(raw: RawIntelligence | null | undefined): ContactIntelligence {
  const discRow = raw?.disc_profile ?? null;
  const eqRow = raw?.eq_profile ?? null;
  const biasRow = raw?.cognitive_biases ?? null;
  const metaRow = raw?.metaprograms ?? null;
  const emotionalRow = raw?.emotional_state ?? null;

  const disc: DiscSnapshot | null = discRow
    ? {
        primary: text(discRow, 'primary_profile'),
        secondary: text(discRow, 'secondary_profile'),
        blend: text(discRow, 'blend_profile'),
        scores: {
          d: num(discRow, 'dominance_score'),
          i: num(discRow, 'influence_score'),
          s: num(discRow, 'steadiness_score'),
          c: num(discRow, 'conscientiousness_score'),
        },
        summary: text(discRow, 'profile_summary'),
        analyzedAt: text(discRow, 'analyzed_at'),
      }
    : null;

  const eq: EqSnapshot | null = eqRow
    ? {
        score: num(eqRow, 'overall_score'),
        level: text(eqRow, 'overall_level'),
        summary: text(eqRow, 'profile_summary'),
        analyzedAt: text(eqRow, 'analyzed_at'),
      }
    : null;

  const biases: BiasSnapshot | null = biasRow
    ? {
        dominant: textArray(biasRow, 'dominant_biases'),
        summary: text(biasRow, 'profile_summary'),
        analyzedAt: text(biasRow, 'analyzed_at'),
      }
    : null;

  const metaprograms: MetaprogramSnapshot | null = metaRow
    ? {
        toward: num(metaRow, 'toward_score'),
        awayFrom: num(metaRow, 'away_from_score'),
        internal: num(metaRow, 'internal_score'),
        external: num(metaRow, 'external_score'),
        options: num(metaRow, 'options_score'),
        procedures: num(metaRow, 'procedures_score'),
        general: num(metaRow, 'general_score'),
        specific: num(metaRow, 'specific_score'),
        createdAt: text(metaRow, 'created_at'),
      }
    : null;

  const emotionalState: EmotionalSnapshot | null = emotionalRow
    ? {
        state: text(emotionalRow, 'emotional_state'),
        confidence: num(emotionalRow, 'confidence'),
        trigger: text(emotionalRow, 'trigger'),
        createdAt: text(emotionalRow, 'created_at'),
      }
    : null;

  const hiddenObjections = rows(raw?.hidden_objections).map(row => ({
    type: text(row, 'objection_type'),
    severity: text(row, 'severity'),
    probability: num(row, 'probability'),
    realObjection: text(row, 'possible_real_objection'),
    suggestedProbe: text(row, 'suggested_probe'),
  }));

  const insights = rows(raw?.active_insights).map(row => ({
    title: text(row, 'title'),
    description: text(row, 'description'),
    category: text(row, 'category'),
    confidence: num(row, 'confidence'),
    actionSuggestion: text(row, 'action_suggestion'),
  }));

  const values = rows(raw?.values).map(row => ({
    name: text(row, 'value_name'),
    category: text(row, 'category'),
    importance: num(row, 'importance'),
  }));

  const timestamps = [
    disc?.analyzedAt,
    eq?.analyzedAt,
    biases?.analyzedAt,
    metaprograms?.createdAt,
    emotionalState?.createdAt,
  ].filter((value): value is string => !!value).sort();

  return {
    disc,
    eq,
    biases,
    metaprograms,
    emotionalState,
    hiddenObjections,
    insights,
    values,
    analyzedAt: timestamps.length ? timestamps[timestamps.length - 1] : null,
    hasAnyData: Boolean(
      disc || eq || biases || metaprograms || emotionalState
      || hiddenObjections.length || insights.length || values.length,
    ),
    sentiment: null,
    best_channel: null,
    best_time: null,
  };
}

export function useContactIntelligence(contactId: string, enabled = true) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['contact-intelligence', contactId],
    queryFn: async () => {
      if (!user) return null;
      const { data, error } = await callExternalRpc<RawIntelligence>('get_contact_intelligence', {
        p_contact_id: contactId,
        p_user_id: user.id,
      });
      if (error) throw error;
      const payload = Array.isArray(data) ? (data[0] as RawIntelligence | undefined) : data;
      return normalizeContactIntelligence(payload ?? null);
    },
    enabled: enabled && !!contactId && !!user,
    staleTime: 5 * 60_000,
  });
}
