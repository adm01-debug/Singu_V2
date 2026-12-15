import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';

export interface DealRow {
  user_id: string;
  valor: number | null;
  status: string | null;
}

<<<<<<< HEAD
/**
 * Vocabulário real de `public.deals.status`, lido da constraint `deals_status_check`:
 * aberto | negociando | proposta | ganho | perdido | arquivado.
 *
 * Não confundir com o enum `deal_status` (aberto|ganho|perdido|cancelado|suspenso):
 * esse pertence a `_dormant.deals`, outra geração do modelo de negócio — vazia,
 * arquivada e sem escritor. `suspenso` e `cancelado` não existem na tabela viva.
 */
export const STATUS_EM_JOGO = ['aberto', 'negociando', 'proposta'] as const;
export const STATUS_GANHO = 'ganho';
export const STATUS_ENCERRADO = ['perdido', 'arquivado'] as const;

/** Negócio ainda em jogo: conta no pipeline. */
export function emAberto(d: Pick<DealRow, 'status'>): boolean {
  return (STATUS_EM_JOGO as readonly string[]).includes(d.status ?? '');
=======
/** Negócio ainda em jogo: conta no pipeline. */
export function emAberto(d: Pick<DealRow, 'status'>): boolean {
  return d.status === 'aberto' || d.status === 'suspenso';
>>>>>>> 818007355 (fix(time): painel do time somava negocios por colunas que nao existem)
}

/** Negócio fechado com sucesso. */
export function ganho(d: Pick<DealRow, 'status'>): boolean {
<<<<<<< HEAD
  return d.status === STATUS_GANHO;
}

/** Negócio fora do jogo: não entra nem no pipeline nem no ganho. */
export function encerrado(d: Pick<DealRow, 'status'>): boolean {
  return (STATUS_ENCERRADO as readonly string[]).includes(d.status ?? '');
=======
  return d.status === 'ganho';
>>>>>>> 818007355 (fix(time): painel do time somava negocios por colunas que nao existem)
}

export function somarValor(lista: ReadonlyArray<Pick<DealRow, 'valor'>>): number {
  return lista.reduce((soma, d) => soma + (Number(d.valor) || 0), 0);
}

export interface TeamMemberStats {
  id: string;
  name: string;
  role: string;
  contacts_count: number;
  interactions_this_month: number;
  deals_count: number;
  pipeline_value: number;
  won_deals_value: number;
  is_on_vacation: boolean;
}

export function useTeamDashboard() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['team-dashboard', user?.id],
    enabled: !!user,
    queryFn: async () => {
      if (!user) return { members: [] as TeamMemberStats[], isManager: false };

      const { data: allMembers } = await supabase
        .from('sales_team_members')
        .select('id, name, role, user_id, manager_id, vacation_end')
        .order('name')
        .limit(200);

      if (!allMembers?.length) return { members: [] as TeamMemberStats[], isManager: false };

      const currentMember = allMembers.find(m => m.user_id === user.id);
      if (!currentMember) return { members: [] as TeamMemberStats[], isManager: false };

      // Check reports
      let teamMembers = allMembers.filter(m => m.manager_id === currentMember.id || m.user_id === user.id);

      if (teamMembers.length <= 1) {
        // Check if admin
        const { data: isAdmin } = await supabase.rpc('has_role', { _user_id: user.id, _role: 'admin' });
        if (!isAdmin) return { members: [] as TeamMemberStats[], isManager: false };
        teamMembers = allMembers;
      }

      // Enrich with counts — 3 batched queries total instead of 3N individual queries
      const monthAgo = new Date(); monthAgo.setMonth(monthAgo.getMonth() - 1);
      const uids = teamMembers.map(m => m.user_id).filter((id): id is string => Boolean(id));

      const [{ data: allContacts }, { data: allInteractions }, { data: allDeals }] = await Promise.all([
        uids.length > 0 ? supabase.from('contacts').select('user_id').in('user_id', uids).limit(50000) : Promise.resolve({ data: [] }),
        uids.length > 0 ? supabase.from('interactions').select('user_id').in('user_id', uids).gte('created_at', monthAgo.toISOString()).limit(50000) : Promise.resolve({ data: [] }),
        // public.deals existe e está nos tipos gerados: as colunas são `valor` e `status`
<<<<<<< HEAD
        // (text, com CHECK em aberto|negociando|proposta|ganho|perdido|arquivado). O `as never`
        // antigo apagava a checagem de tipo e a query pedia `value, stage`, que não existem — o
        // PostgREST devolvia 400 e o painel do time mostrava 0 negócios e R$ 0 para todo mundo.
=======
        // (enum deal_status: aberto | ganho | perdido | cancelado | suspenso). O `as never` antigo
        // apagava a checagem de tipo e a query pedia `value, stage`, que não existem — o PostgREST
        // devolvia 400 e o painel do time mostrava 0 negócios e R$ 0 para todo mundo.
>>>>>>> 818007355 (fix(time): painel do time somava negocios por colunas que nao existem)
        uids.length > 0 ? supabase.from('deals').select('user_id, valor, status').in('user_id', uids).limit(5000) : Promise.resolve({ data: [] }),
      ]);

      const contactCountMap = new Map<string, number>();
      for (const r of allContacts || []) contactCountMap.set(r.user_id, (contactCountMap.get(r.user_id) || 0) + 1);

      const interactionCountMap = new Map<string, number>();
      for (const r of allInteractions || []) interactionCountMap.set(r.user_id ?? '', (interactionCountMap.get(r.user_id ?? '') || 0) + 1);

      const dealsByUid = new Map<string, DealRow[]>();
      for (const d of (allDeals as DealRow[] | null) ?? []) {
        const list = dealsByUid.get(d.user_id) || [];
        list.push(d);
        dealsByUid.set(d.user_id, list);
      }

      const enriched = teamMembers.map((m) => {
        const uid = m.user_id;
        const isOnVacation = !!(m.vacation_end && new Date(m.vacation_end) > new Date());
        if (!uid) {
          return { id: m.id, name: m.name, role: m.role || 'vendedor', contacts_count: 0, interactions_this_month: 0, deals_count: 0, pipeline_value: 0, won_deals_value: 0, is_on_vacation: isOnVacation };
        }
        const dealList = dealsByUid.get(uid) || [];
        return {
          id: m.id, name: m.name, role: m.role || 'vendedor',
          contacts_count: contactCountMap.get(uid) || 0,
          interactions_this_month: interactionCountMap.get(uid) || 0,
          deals_count: dealList.length,
          pipeline_value: somarValor(dealList.filter(emAberto)),
          won_deals_value: somarValor(dealList.filter(ganho)),
          is_on_vacation: isOnVacation,
        };
      });

      return { members: enriched, isManager: true };
    },
    staleTime: 5 * 60_000,
    refetchOnWindowFocus: false,
  });
}
