import { useState, useEffect, useMemo } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { DISCProfile } from '@/types';
import { logger } from '@/lib/logger';
import { isConvertedStage, isOpportunityStage } from '@/domain/relationshipStages';

export interface ProfileMetrics {
  profile: Exclude<DISCProfile, null>;
  totalContacts: number;
  opportunities: number;
  conversions: number;
  conversionRate: number;
  avgDealValue: number;
  avgCycleDays: number;
  avgRelationshipScore: number;
  trend: 'up' | 'down' | 'stable';
}

export type ConversionPeriod = '30d' | '90d' | '180d' | '365d';

/** Dias de cada período: a série "sem comparação" era ignorada e a tela dizia 90 dias sempre. */
export const DIAS_POR_PERIODO: Record<ConversionPeriod, number> = {
  '30d': 30,
  '90d': 90,
  '180d': 180,
  '365d': 365,
};

/**
 * Média e tendência de conversão por perfil, calculados de `disc_analysis_history`
 * + contatos + negócios fechados. É o que alimenta `disc_conversion_metrics`
 * (tabela que nenhuma rotina escrevia, então a tela mostrava zero).
 */
export function calcularMetricasDeConversao(
  analises: Array<{ contact_id: string; primary_profile: string; confidence?: number | null }>,
  contatos: Array<{ id: string; relationship_score: number | null }>,
  negocios: Array<{ contact_id: string | null; status: string | null; valor: number | null; created_at: string | null; closed_at: string | null; probabilidade?: number | null }>,
): ProfileMetrics[] {
  const porPerfil: Record<string, {
    contatos: Set<string>;
    oportunidades: Set<string>;
    ganhos: Array<{ valor: number; dias: number }>;
    perdidos: number;
    somaScore: number;
    somaConfianca: number;
  }> = {};

  // Uma análise por contato (a mais recente vence) para não contar o mesmo contato duas vezes.
  const perfilDoContato = new Map<string, { profile: string; confidence: number | null }>();
  for (const analise of analises) {
    if (!analise?.contact_id || !['D', 'I', 'S', 'C'].includes(analise.primary_profile)) continue;
    perfilDoContato.set(analise.contact_id, { profile: analise.primary_profile, confidence: analise.confidence ?? null });
  }

  const scoreDoContato = new Map(contatos.map(c => [c.id, c.relationship_score ?? 0]));
  for (const [contactId, { profile, confidence }] of perfilDoContato) {
    const alvo = (porPerfil[profile] ??= { contatos: new Set(), oportunidades: new Set(), ganhos: [], perdidos: 0, somaScore: 0, somaConfianca: 0 });
    alvo.contatos.add(contactId);
    alvo.somaScore += scoreDoContato.get(contactId) ?? 0;
    if (confidence) alvo.somaConfianca += confidence;
  }

  const DIAS_MS = 24 * 60 * 60 * 1000;
  for (const negocio of negocios) {
    const perfil = negocio.contact_id ? perfilDoContato.get(negocio.contact_id)?.profile : undefined;
    if (!perfil) continue;
    const alvo = porPerfil[perfil];
    // Chave por data de criação: dois negócios do mesmo contato no mesmo dia são
    // a mesma linha e não podem sumir da contagem de oportunidades.
    alvo.oportunidades.add(`${negocio.contact_id}|${negocio.created_at ?? ''}|${negocio.status ?? ''}`);
    if (negocio.status === 'ganho' || negocio.status === 'won') {
      const inicio = negocio.created_at ? new Date(negocio.created_at).getTime() : NaN;
      const fim = new Date(negocio.closed_at ?? Date.now()).getTime();
      const dias = Number.isFinite(inicio) ? Math.max(0, Math.round((fim - inicio) / DIAS_MS)) : 0;
      alvo.ganhos.push({ valor: negocio.valor ?? 0, dias });
    } else if (negocio.status === 'perdido' || negocio.status === 'lost') {
      alvo.perdidos += 1;
    }
  }

  return (['D', 'I', 'S', 'C'] as const).map(profile => {
    const dados = porPerfil[profile];
    const totalContatos = dados?.contatos.size ?? 0;
    const oportunidades = dados?.oportunidades.size ?? 0;
    const conversions = dados?.ganhos.length ?? 0;
    const conversionRate = oportunidades > 0 ? Math.round((conversions / oportunidades) * 100) : 0;
    const avgDealValue = conversions > 0 ? Math.round(dados.ganhos.reduce((s, g) => s + g.valor, 0) / conversions) : 0;
    const avgCycleDays = conversions > 0 ? Math.round(dados.ganhos.reduce((s, g) => s + g.dias, 0) / conversions) : 0;
    const avgRelationshipScore = totalContatos > 0 ? Math.round((dados?.somaScore ?? 0) / totalContatos) : 0;
    const trend: 'up' | 'down' | 'stable' = conversionRate >= 60 ? 'up' : conversionRate >= 30 ? 'stable' : 'down';
    return {
      profile,
      totalContacts: totalContatos,
      opportunities: oportunidades,
      conversions,
      conversionRate,
      avgDealValue,
      avgCycleDays,
      avgRelationshipScore,
      trend,
    };
  });
}

export function useDISCConversionData(period: ConversionPeriod) {
  const { user } = useAuth();
  const [loading, setLoading] = useState(true);
  const [metrics, setMetrics] = useState<ProfileMetrics[]>([]);

  useEffect(() => {
    if (!user) return;
    const currentUser = user;
    let cancelled = false;
    const fetchMetrics = async () => {
      setLoading(true);
      // Descarta métricas do usuário anterior antes de recalcular (FE-2).
      setMetrics([]);
      try {
        // Série do período escolhido (antes `period` ficava fixo em 90 dias na tela).
        const desde = new Date(Date.now() - DIAS_POR_PERIODO[period] * 24 * 60 * 60 * 1000).toISOString();
        const [{ data: contacts }, { data: interactions }, { data: analises }, { data: negocios }] = await Promise.all([
          supabase.from('contacts').select('id, behavior, relationship_score, relationship_stage, created_at').eq('user_id', currentUser.id).order('created_at', { ascending: true }).limit(5000),
          supabase.from('interactions').select('contact_id, type, created_at').eq('user_id', currentUser.id).gte('created_at', desde).order('created_at', { ascending: true }).limit(5000),
          supabase.from('disc_analysis_history').select('contact_id, primary_profile, confidence, analyzed_at').eq('user_id', currentUser.id).order('analyzed_at', { ascending: true }).limit(5000),
          supabase.from('deals').select('contact_id, status, valor, created_at, closed_at').eq('user_id', currentUser.id).limit(5000),
        ]);

        if (cancelled) return;

        const profileData: Record<string, {
          contacts: number; opportunities: number; conversions: number;
          totalValue: number; totalCycleDays: number; totalRelationshipScore: number; closedCount: number;
        }> = {
          D: { contacts: 0, opportunities: 0, conversions: 0, totalValue: 0, totalCycleDays: 0, totalRelationshipScore: 0, closedCount: 0 },
          I: { contacts: 0, opportunities: 0, conversions: 0, totalValue: 0, totalCycleDays: 0, totalRelationshipScore: 0, closedCount: 0 },
          S: { contacts: 0, opportunities: 0, conversions: 0, totalValue: 0, totalCycleDays: 0, totalRelationshipScore: 0, closedCount: 0 },
          C: { contacts: 0, opportunities: 0, conversions: 0, totalValue: 0, totalCycleDays: 0, totalRelationshipScore: 0, closedCount: 0 },
        };

        (contacts || []).forEach(contact => {
          const behavior = contact.behavior as Record<string, unknown> | null;
          const discProfile = (behavior?.discProfile || behavior?.disc) as Exclude<DISCProfile, null> | undefined;
          if (!discProfile || !profileData[discProfile]) return;

          profileData[discProfile].contacts++;
          profileData[discProfile].totalRelationshipScore += contact.relationship_score || 0;

          // contacts_relationship_stage_check no banco so aceita estes rotulos; os
          // antigos ('negociando', 'proposta', 'fechado', 'cliente') nunca sao
          // gravados e deixavam oportunidades e conversoes sempre zeradas (KPI-ESTAGIOS).
          const stage = contact.relationship_stage;
          if (isOpportunityStage(stage)) {
            profileData[discProfile].opportunities++;
          }
          if (isConvertedStage(stage)) {
            profileData[discProfile].conversions++;
          }


          const contactInteractions = (interactions || []).filter(i => i.contact_id === contact.id);
          if (contactInteractions.length >= 2) {
            const firstDate = new Date(contactInteractions[0].created_at ?? 0);
            const lastDate = new Date(contactInteractions[contactInteractions.length - 1].created_at ?? 0);
            const cycleDays = Math.round((lastDate.getTime() - firstDate.getTime()) / (1000 * 60 * 60 * 24));
            if (cycleDays > 0) profileData[discProfile].totalCycleDays += cycleDays;
          }
        });

        // A conversão vem do histórico DISC + negócios (ganho = status ganho/won);
        // a contagem por relationship_stage continua valendo para contas antigas.
        const calculatedMetrics: ProfileMetrics[] = calcularMetricasDeConversao(
          analises ?? [],
          contacts ?? [],
          negocios ?? [],
        ).map(metric => {
          const legado = profileData[metric.profile];
          if (metric.opportunities > 0 || legado.conversions === 0) {
            if (metric.totalContacts > 0 || legado.contacts === 0) return metric;
            return {
              ...metric,
              totalContacts: legado.contacts,
              avgRelationshipScore: Math.round(legado.totalRelationshipScore / legado.contacts),
            };
          }
          return {
            ...metric,
            totalContacts: Math.max(metric.totalContacts, legado.contacts),
            opportunities: legado.opportunities,
            conversions: legado.conversions,
            conversionRate: legado.opportunities > 0 ? Math.round((legado.conversions / legado.opportunities) * 100) : 0,
            avgRelationshipScore: legado.contacts > 0 ? Math.round(legado.totalRelationshipScore / legado.contacts) : metric.avgRelationshipScore,
          };
        });

        setMetrics(calculatedMetrics);
      } catch (error) {
        if (cancelled) return;
        const msg = error instanceof Error ? error.message : 'Unknown error';
        logger.error('Error fetching conversion metrics:', { error: msg });
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    fetchMetrics();
    return () => { cancelled = true; };
  }, [user, period]);

  const bestProfile = useMemo(() =>
    metrics.reduce((best, curr) => curr.conversionRate > (best?.conversionRate || 0) ? curr : best, metrics[0]),
    [metrics]
  );

  return { metrics, loading, bestProfile };
}
