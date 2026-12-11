/**
 * Escritor e leitor de `rapport_score_history`, que tinha dois leitores no banco
 * (`generate_rapport_suggestions` e a view `vw_rapport_points`) e nenhum escritor — motivo
 * pelo qual todo contato aparecia com rapport 50, o padrão da função.
 *
 * O total e o nível são derivados das quatro partes (ver `src/types/rapport.ts`), e as
 * avaliações anteriores são desligadas antes de inserir a nova, porque `is_current` tem
 * default `true` e nenhum trigger cuida disso.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import {
  atualizarRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  nivelDeRapport,
  registroDeRapportSchema,
  scoreDeRapport,
  type RegistroDeRapport,
  type SubNiveisRapport,
} from '@/types/rapport';

const CHAVE = 'historico-rapport';

export function useRapportVigente(contatoId: string) {
  return useQuery<RegistroDeRapport | null>({
    queryKey: [CHAVE, 'vigente', contatoId],
    enabled: Boolean(contatoId),
    queryFn: async () => {
      const linhas = await lerRelacionamento('rapport_score_history', {
        filtros: [
          { coluna: 'contact_id', valor: contatoId },
          { coluna: 'is_current', valor: true },
        ],
        ordenarPor: 'assessed_at',
        limite: 1,
      });
      if (linhas.length === 0) return null;
      return registroDeRapportSchema.parse(linhas[0]);
    },
  });
}

export function useHistoricoRapport(contatoId: string, limite = 10) {
  return useQuery<RegistroDeRapport[]>({
    queryKey: [CHAVE, 'lista', contatoId, limite],
    enabled: Boolean(contatoId),
    queryFn: async () => {
      const linhas = await lerRelacionamento('rapport_score_history', {
        filtros: [{ coluna: 'contact_id', valor: contatoId }],
        ordenarPor: 'assessed_at',
        limite,
      });
      return z.array(registroDeRapportSchema).parse(linhas);
    },
  });
}

export interface NovaAvaliacaoDeRapport {
  contatoId: string;
  subNiveis: SubNiveisRapport;
  indicadoresPositivos: string[];
  indicadoresNegativos: string[];
  sugestoesDeMelhoria: string[];
}

export function useSalvarAvaliacaoDeRapport() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: NovaAvaliacaoDeRapport): Promise<RegistroDeRapport> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const score = scoreDeRapport(entrada.subNiveis);

      const vigentes = await lerRelacionamento('rapport_score_history', {
        colunas: 'id',
        filtros: [
          { coluna: 'contact_id', valor: entrada.contatoId },
          { coluna: 'is_current', valor: true },
        ],
      });
      for (const linha of z.array(z.object({ id: z.string() })).parse(vigentes)) {
        await atualizarRelacionamento('rapport_score_history', linha.id, { is_current: false });
      }

      const criado = await inserirRelacionamento('rapport_score_history', {
        contact_id: entrada.contatoId,
        user_id: user.id,
        rapport_score: score,
        rapport_level: nivelDeRapport(score),
        trust_level: entrada.subNiveis.trust,
        comfort_level: entrada.subNiveis.comfort,
        engagement_level: entrada.subNiveis.engagement,
        mutual_understanding: entrada.subNiveis.understanding,
        positive_indicators: entrada.indicadoresPositivos,
        negative_indicators: entrada.indicadoresNegativos,
        improvement_suggestions: entrada.sugestoesDeMelhoria,
        assessed_at: new Date().toISOString(),
        is_current: true,
      });
      return registroDeRapportSchema.parse(criado);
    },
    onSuccess: (registro) => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
      // `generate_rapport_suggestions` (useSugestoesRapport) e a view `vw_rapport_points`
      // (useRapportPoints) leem daqui: sem invalidar as duas, o cartão de sugestões segue
      // mostrando o padrão 50 até a próxima navegação.
      void queryClient.invalidateQueries({ queryKey: ['rapport-sugestoes', registro.contact_id] });
      void queryClient.invalidateQueries({ queryKey: ['rapport-points', registro.contact_id] });
      void queryClient.invalidateQueries({ queryKey: ['communication-dashboard'] });
    },
  });
}
