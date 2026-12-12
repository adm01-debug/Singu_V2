import { useQuery } from '@tanstack/react-query';
import { startOfWeek, endOfWeek, subWeeks } from 'date-fns';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import type { TopCompany } from './dashboard/topCompanies';

/**
 * FRON-003: os KPIs e o sparkline de interações do Dashboard eram calculados
 * sobre a página de 50 interações que a tela carrega (useInteractions PAGE_SIZE=50),
 * então saíam subcontados contra as ~10 mil interações do banco. As contagens
 * abaixo são `count` no servidor (head: true), sem RPC e sem migration.
 */
export interface InteractionTotals {
  thisWeek: number;
  lastWeek: number;
  sparkline: number[];
}

export interface DashboardInteractionTotals {
  totals: InteractionTotals | null;
  topCompanies: TopCompany[] | null;
}

const JANELAS = 7;

/** Teto de contatos lidos da view de 360° para o ranking de empresas. */
export const LIMITE_CONTATOS_VIEW = 500;

type ContatoView = {
  contact_id: string | null;
  company_id: string | null;
  company_name: string | null;
  interaction_count: number | null;
  relationship_score: number | null;
};

/** Mesma ordem de `calcularTopCompanies`, agora sobre a contagem real por contato. */
export function agregarTopCompanies(linhas: ContatoView[], limite = 5): TopCompany[] {
  const acumulado = new Map<string, { nome: string; contatos: number; interacoes: number; soma: number; comScore: number }>();

  for (const linha of linhas) {
    if (!linha.company_id || !linha.contact_id) continue;
    const atual = acumulado.get(linha.company_id) ?? {
      nome: (linha.company_name ?? '').trim() || 'Empresa sem nome',
      contatos: 0,
      interacoes: 0,
      soma: 0,
      comScore: 0,
    };
    atual.contatos += 1;
    atual.interacoes += linha.interaction_count ?? 0;
    if (typeof linha.relationship_score === 'number') {
      atual.soma += linha.relationship_score;
      atual.comScore += 1;
    }
    acumulado.set(linha.company_id, atual);
  }

  return [...acumulado.entries()]
    .map(([id, dados]) => ({
      id,
      name: dados.nome,
      contactCount: dados.contatos,
      interactionCount: dados.interacoes,
      averageScore: dados.comScore > 0 ? Math.round(dados.soma / dados.comScore) : 0,
      // A view não traz o instante da última interação; nulo em vez de inventar data.
      lastInteraction: null,
    }))
    .sort((a, b) =>
      b.interactionCount - a.interactionCount ||
      b.contactCount - a.contactCount ||
      b.averageScore - a.averageScore)
    .slice(0, limite);
}

export function useDashboardInteractionTotals() {
  const { user } = useAuth();

  const { data, isLoading } = useQuery({
    queryKey: ['dashboard-interaction-totals', user?.id],
    enabled: !!user,
    staleTime: 60_000,
    refetchOnWindowFocus: false,
    queryFn: async (): Promise<DashboardInteractionTotals> => {
      const agora = new Date();
      const inicioSemana = startOfWeek(agora, { weekStartsOn: 1 });
      const fimSemana = endOfWeek(agora, { weekStartsOn: 1 });

      const contagens = await Promise.all(
        Array.from({ length: JANELAS }, (_, indice) => {
          const deslocamento = JANELAS - 1 - indice;
          return supabase
            .from('interactions')
            .select('id', { count: 'exact', head: true })
            .eq('user_id', user!.id)
            .gte('created_at', subWeeks(inicioSemana, deslocamento).toISOString())
            .lte('created_at', subWeeks(fimSemana, deslocamento).toISOString());
        }),
      );

      if (contagens.some(resultado => resultado.error)) {
        return { totals: null, topCompanies: null };
      }

      const sparkline = contagens.map(resultado => resultado.count ?? 0);
      const totals: InteractionTotals = {
        thisWeek: sparkline[sparkline.length - 1] ?? 0,
        lastWeek: sparkline[sparkline.length - 2] ?? 0,
        sparkline,
      };

      const { data: contatos, error: erroContatos } = await supabase
        .from('vw_singu_contact_360')
        .select('contact_id, company_id, company_name, interaction_count, relationship_score')
        .eq('user_id', user!.id)
        .not('company_id', 'is', null)
        .order('interaction_count', { ascending: false })
        .limit(LIMITE_CONTATOS_VIEW);

      return {
        totals,
        topCompanies: erroContatos ? null : agregarTopCompanies(contatos ?? []),
      };
    },
  });

  return { totals: data?.totals ?? null, topCompanies: data?.topCompanies ?? null, loading: isLoading };
}
