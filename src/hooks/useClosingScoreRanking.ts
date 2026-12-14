import { useMemo } from 'react';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';

export type ProbabilityFilter = 'all' | 'high' | 'medium' | 'low' | 'very_low';
export type PeriodFilter = '7d' | '30d' | '90d' | 'all';
export type Probability = 'high' | 'medium' | 'low' | 'very_low';
export type ScoreTrend = 'up' | 'down' | 'stable';

interface RankingItem {
  contact: {
    id: string;
    first_name: string;
    last_name: string;
    avatar_url: string | null;
  };
  score: number;
  probability: Probability;
  trend: ScoreTrend;
  interactionCount: number;
  lastInteractionDays: number | null;
  topStrength: string;
  mainWeakness: string;
  nextAction: string;
}

/** Janela de análise da tendência: comparar as duas metades do período. */
const JANELA_TENDENCIA_DIAS = 30;

/** Score mínimo para considerar a interação recente como sustentação do engajamento. */
const SCORE_ENGAJADO = 50;

/**
 * Ponto fraco em ordem de gravidade: primeiro o que derruba a conversão,
 * depois o que só diminui o ritmo.
 */
export function calcularPontoFraco(entrada: {
  lastInteractionDays: number | null;
  sentimento: string;
  score: number;
  tendencia: 'up' | 'down' | 'stable';
}): string {
  if (entrada.lastInteractionDays === null) return 'Sem interações registradas';
  if (entrada.lastInteractionDays > 60) return 'Contato esfriou (mais de 60 dias sem interação)';
  if (entrada.sentimento === 'negative') return 'Sentimento negativo na última interação';
  if (entrada.tendencia === 'down') return 'Engajamento em queda';
  if (entrada.lastInteractionDays > 30) return 'Mais de 30 dias sem interação';
  if (entrada.score < SCORE_ENGAJADO) return 'Score de relacionamento abaixo do mínimo';
  return 'Nenhuma';
}

export function calcularTendencia(
  recentes: number,
  anteriores: number,
): 'up' | 'down' | 'stable' {
  if (recentes > anteriores) return 'up';
  if (recentes < anteriores) return 'down';
  return 'stable';
}

export function getScoreProbability(score: number): 'high' | 'medium' | 'low' | 'very_low' {
  if (score >= 70) return 'high';
  if (score >= 45) return 'medium';
  if (score >= 20) return 'low';
  return 'very_low';
}

export function useClosingScoreRanking(probabilityFilter: ProbabilityFilter = 'all', _periodFilter: PeriodFilter = '30d') {
  const { user } = useAuth();

  // probabilityFilter excluded from queryKey — filtering is pure client-side derivation.
  // All filter values are served from a single cached response.
  const { data, isLoading: loading, refetch, isFetching: refreshing } = useQuery({
    queryKey: ['closing-score-ranking', user?.id],
    queryFn: async () => {
      if (!user) return { rankings: [], stats: defaultStats() };

      const { data: contacts } = await supabase
        .from('contacts')
        .select('id, first_name, last_name, avatar_url, relationship_score, sentiment')
        .eq('user_id', user.id)
        .not('relationship_score', 'is', null)
        .order('relationship_score', { ascending: false })
        .limit(50);

      if (!contacts || contacts.length === 0) return { rankings: [], stats: defaultStats() };

      // Uma única consulta para toda a carteira: sem isso os campos de interação
      // eram constantes (trend 'stable', interactionCount 0, lastInteractionDays null).
      const contactIds = contacts.map(c => c.id);
      const { data: interactions } = await supabase
        .from('interactions')
        .select('contact_id, created_at, data_interacao, sentiment')
        .in('contact_id', contactIds)
        .order('created_at', { ascending: false });

      const limiteTendencia = Date.now() - JANELA_TENDENCIA_DIAS * 24 * 60 * 60 * 1000;
      type Interacao = { at: number; sentiment: string | null; recente: boolean };
      const porContato = new Map<string, Interacao[]>();
      for (const i of interactions ?? []) {
        if (!i.contact_id) continue;
        const at = new Date(i.created_at ?? i.data_interacao ?? 0).getTime();
        if (!Number.isFinite(at)) continue;
        const lista = porContato.get(i.contact_id) ?? [];
        lista.push({ at, sentiment: i.sentiment, recente: at >= limiteTendencia });
        porContato.set(i.contact_id, lista);
      }

      const agora = Date.now();
      const rankings: RankingItem[] = contacts.map(c => {
        const score = c.relationship_score || 0;
        const probability = getScoreProbability(score);
        const doContato = (porContato.get(c.id) ?? []).sort((a, b) => b.at - a.at);
        const ultima = doContato[0];
        const lastInteractionDays = ultima ? Math.max(0, Math.floor((agora - ultima.at) / 86_400_000)) : null;
        const trend = calcularTendencia(
          doContato.filter(i => i.recente).length,
          doContato.filter(i => !i.recente).length,
        );
        const sentimento = ultima?.sentiment ?? c.sentiment ?? 'neutral';
        const mainWeakness = calcularPontoFraco({ lastInteractionDays, sentimento, score, tendencia: trend });
        return {
          contact: { id: c.id, first_name: c.first_name ?? '', last_name: c.last_name ?? '', avatar_url: c.avatar_url },
          score,
          probability,
          trend,
          interactionCount: doContato.length,
          lastInteractionDays,
          topStrength: sentimento === 'positive'
            ? 'Sentimento positivo'
            : doContato.length > 1
              ? `Relacionamento ativo (${doContato.length} interações)`
              : 'Engajamento ativo',
          mainWeakness,
          nextAction: mainWeakness !== 'Nenhuma'
            ? 'Retomar contato e resolver o ponto fraco'
            : score >= 70
              ? 'Momento de fechar'
              : 'Aumentar engajamento',
        };
      });

      const stats = {
        totalContacts: rankings.length,
        averageScore: Math.round(rankings.reduce((s, r) => s + r.score, 0) / (rankings.length || 1)),
        highProbability: rankings.filter(r => r.probability === 'high').length,
        mediumProbability: rankings.filter(r => r.probability === 'medium').length,
        lowProbability: rankings.filter(r => r.probability === 'low').length,
        veryLowProbability: rankings.filter(r => r.probability === 'very_low').length,
      };

      return { rankings, stats };
    },
    enabled: !!user,
    staleTime: 5 * 60 * 1000,
  });

  const filteredRankings = useMemo(() => {
    const all = data?.rankings ?? [];
    return probabilityFilter === 'all' ? all : all.filter(r => r.probability === probabilityFilter);
  }, [data?.rankings, probabilityFilter]);

  return {
    rankings: filteredRankings,
    loading,
    refreshing,
    stats: data?.stats || defaultStats(),
    refresh: () => { refetch(); },
  };
}

function defaultStats() {
  return { totalContacts: 0, averageScore: 0, highProbability: 0, mediumProbability: 0, lowProbability: 0, veryLowProbability: 0 };
}
