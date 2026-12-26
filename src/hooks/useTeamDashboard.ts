import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { chamarRpcRelacionamento } from '@/lib/relacionamentoDb';
import { useAuth } from './useAuth';

export interface DealRow {
  user_id: string;
  valor: number | null;
  status: string | null;
}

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
}

/** Negócio fechado com sucesso. */
export function ganho(d: Pick<DealRow, 'status'>): boolean {
  return d.status === STATUS_GANHO;
}

/** Negócio fora do jogo: não entra nem no pipeline nem no ganho. */
export function encerrado(d: Pick<DealRow, 'status'>): boolean {
  return (STATUS_ENCERRADO as readonly string[]).includes(d.status ?? '');
}

export function somarValor(lista: ReadonlyArray<Pick<DealRow, 'valor'>>): number {
  return lista.reduce((soma, d) => soma + (Number(d.valor) || 0), 0);
}

export interface TeamMemberStats {
  id: string;
  name: string;
  interactions_this_month: number;
  deals_count: number;
  pipeline_value: number;
  won_deals_value: number;
}

/**
 * O que a RLS atual deixa cada papel ver:
 * - `gestor` (papel manager): negócios e interações de todo mundo (policies `*_gestor_select`);
 * - `admin-sem-gestor`: admin lê perfis e papéis, mas não a atividade dos outros;
 * - `nenhum`: só os próprios dados, então não há painel de time.
 */
export type AcessoPainel = 'gestor' | 'admin-sem-gestor' | 'nenhum';

export interface PainelDoTime {
  acesso: AcessoPainel;
  members: TeamMemberStats[];
}

const PAGINA = 1000;

const colegasSchema = z.array(z.object({ id: z.string(), nome: z.string() }));

/** O PostgREST corta cada resposta em 1000 linhas: sem paginar, o total sai menor sem erro. */
async function lerTudo<T>(
  pagina: (de: number, ate: number) => PromiseLike<{ data: T[] | null; error: unknown }>,
): Promise<T[]> {
  const linhas: T[] = [];
  for (let de = 0; ; de += PAGINA) {
    const { data, error } = await pagina(de, de + PAGINA - 1);
    if (error) throw error;
    linhas.push(...(data ?? []));
    if ((data?.length ?? 0) < PAGINA) return linhas;
  }
}

async function temPapel(userId: string, papel: 'admin' | 'manager'): Promise<boolean> {
  const { data, error } = await supabase.rpc('has_role', { _user_id: userId, _role: papel });
  if (error) throw error;
  return !!data;
}

export function useTeamDashboard() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['team-dashboard', user?.id],
    enabled: !!user,
    queryFn: async (): Promise<PainelDoTime> => {
      if (!user) return { acesso: 'nenhum', members: [] };

      const [isAdmin, isGestor] = await Promise.all([temPapel(user.id, 'admin'), temPapel(user.id, 'manager')]);
      if (!isGestor) return { acesso: isAdmin ? 'admin-sem-gestor' : 'nenhum', members: [] };

      // A equipe são os perfis ativos. `profiles` só mostra o próprio perfil a quem não é admin,
      // por isso os colegas vêm da RPC `fn_listar_colegas` (id e nome, sem o próprio chamador).
      const [colegas, eu, papeis] = await Promise.all([
        chamarRpcRelacionamento('fn_listar_colegas'),
        supabase.from('profiles').select('full_name').eq('id', user.id).maybeSingle(),
        // Só admin lê os papéis dos outros.
        isAdmin ? supabase.from('user_roles').select('user_id').limit(PAGINA) : Promise.resolve(null),
      ]);
      if (eu.error) throw eu.error;
      if (papeis?.error) throw papeis.error;

      const equipe = [...colegasSchema.parse(colegas ?? []), { id: user.id, nome: eu.data?.full_name || 'Sem nome' }]
        .sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR'));
      const uids = equipe.map((m) => m.id);

      const monthAgo = new Date(); monthAgo.setMonth(monthAgo.getMonth() - 1);
      const [interacoes, deals] = await Promise.all([
        lerTudo<{ user_id: string | null }>((de, ate) => supabase.from('interactions').select('user_id')
          .in('user_id', uids).gte('created_at', monthAgo.toISOString()).order('id').range(de, ate)),
        lerTudo<DealRow>((de, ate) => supabase.from('deals').select('user_id, valor, status')
          .in('user_id', uids).order('id').range(de, ate)),
      ]);

      const interactionCountMap = new Map<string, number>();
      for (const r of interacoes) interactionCountMap.set(r.user_id ?? '', (interactionCountMap.get(r.user_id ?? '') || 0) + 1);

      const dealsByUid = new Map<string, DealRow[]>();
      for (const d of deals) {
        const list = dealsByUid.get(d.user_id) || [];
        list.push(d);
        dealsByUid.set(d.user_id, list);
      }

      // Com os papéis em mãos, conta sem papel e sem nenhuma atividade não faz parte do time.
      const comPapel = papeis ? new Set((papeis.data ?? []).map((p) => p.user_id)) : null;
      const members = equipe
        .filter((m) => !comPapel || comPapel.has(m.id) || interactionCountMap.has(m.id) || dealsByUid.has(m.id))
        .map((m) => {
          const dealList = dealsByUid.get(m.id) || [];
          return {
            id: m.id,
            name: m.nome,
            interactions_this_month: interactionCountMap.get(m.id) || 0,
            deals_count: dealList.length,
            pipeline_value: somarValor(dealList.filter(emAberto)),
            won_deals_value: somarValor(dealList.filter(ganho)),
          };
        });

      return { acesso: 'gestor', members };
    },
    staleTime: 5 * 60_000,
    refetchOnWindowFocus: false,
  });
}
