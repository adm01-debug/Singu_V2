import { useQuery } from '@tanstack/react-query';
import { useAuth } from '@/hooks/useAuth';
import { z } from 'zod';
import { logger } from '@/lib/logger';
import { supabase } from '@/integrations/supabase/client';
import type { RodizioBloqueio } from '@/types/rodizio';

/**
 * Histórico dos bloqueios do modelo antigo (somente leitura). Desde 06/12/2026 o bloqueio
 * (`rodizio_bloquear_cliente` / `rodizio_aprovar_bloqueio`) foi substituído pelas 20 empresas
 * protegidas por vendedor (`useProtecaoCarteira` em `useMinhaCarteira.ts`); as mutações de bloquear
 * e aprovar saíram daqui porque a proteção faz o que o bloqueio fazia e a aprovação deixou de existir.
 *
 * Origem: substituiu `useHandoffQueue.ts`. O conceito de "handoff SDR → Closer" não
 * existe mais no motor novo; o que existe é bloqueio de cliente (protegendo
 * um cliente contra rotação por um período), com aprovação quando o pedido
 * excede a cota mensal do vendedor.
 *
 * Decisão sobre realtime: o `useHandoffQueue` antigo assinava
 * `postgres_changes` na tabela `handoff_requests` diretamente. Aqui os dados
 * vêm de `vw_rodizio_bloqueios`, uma VIEW — o Supabase Realtime não emite
 * eventos de `postgres_changes` para views (só para tabelas físicas), e a
 * tabela física por trás dela não é conhecida deste módulo (é derivada,
 * possivelmente cruzando `customer_rotation_state` e a lógica de bloqueio).
 * Assinar a tabela errada arriscaria invalidar a cada write não relacionado
 * ou nunca disparar. Optei por **não** manter realtime aqui: os hooks de
 * mutação já invalidam a query ao aprovar/bloquear, e a lista usa
 * `staleTime` curto (30s) com refetch ao focar a aba, o que cobre o caso de
 * uso (poucas dezenas de bloqueios/mês) sem o risco de uma assinatura presa
 * a uma tabela errada.
 */

const BLOQUEIOS_KEY_BASE = ['rodizio-bloqueios'];

export function useRodizioBloqueios() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...BLOQUEIOS_KEY_BASE, user?.id],
    queryFn: async (): Promise<RodizioBloqueio[]> => {
      if (!user) return [];
      const { data, error } = await supabase.from('vw_rodizio_bloqueios')
        .select('*')
        .neq('status', 'NENHUM')
        .order('bloqueado_ate', { ascending: false, nullsFirst: false })
        .limit(500);
      if (error) {
        logger.error('Erro ao carregar bloqueios:', error);
        throw error;
      }
      return (data ?? []).map(row => ({
        ...row,
        customer_id: z.string().parse(row.customer_id),
        status: z.enum(['NENHUM', 'EXPIRADO', 'PENDENTE_APROVACAO', 'ATIVO']).parse(row.status),
      }));
    },
    enabled: !!user,
    staleTime: 30_000,
    refetchOnWindowFocus: true,
  });
}
