/**
 * Leitor e escritor de `user_disc_profile` — o DISC do próprio vendedor, com os quatro scores.
 * A tabela existia com RLS, CHECKs e `is_current`, e nenhuma linha do código a tocava.
 *
 * Duas regras que o banco não garante:
 *
 *  1. `is_current` não é mantido por trigger. Gravar uma avaliação nova sem desligar as
 *     anteriores deixaria duas "vigentes", e quem lê com `is_current = true` pegaria uma ao
 *     acaso. Por isso o UPDATE vem antes do INSERT, nessa ordem, e há teste para a ordem.
 *  2. `primary_profile`/`secondary_profile` não são derivados por trigger: vêm da ordem dos
 *     scores, com a mesma função já usada no DISC do contato (`perfisDosScores`).
 *
 * E uma regra de integração: a letra derivada é espelhada em `profiles.nlp_profile.discProfile`,
 * de onde a análise de compatibilidade do contato lê hoje. O espelho é um merge — lê o JSONB,
 * troca só `discProfile` e devolve — para não apagar `vakProfile` nem `metaprograms`, que a aba
 * "Meu PNL" guarda no mesmo campo.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import { supabase } from '@/integrations/supabase/client';
import type { Json } from '@/integrations/supabase/types';
import {
  atualizarRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import { perfisDosScores } from '@/types/relacionamento';
import {
  meuPerfilDiscSchema,
  scoresParaRegistro,
  type MeuPerfilDisc,
  type MetodoDiscVendedor,
  type ScoresDisc,
} from '@/types/discVendedor';

const CHAVE = 'meu-perfil-disc';

/** A avaliação vigente. Null quando o vendedor nunca mediu o próprio perfil. */
export function useMeuPerfilDisc() {
  const { user } = useAuth();
  return useQuery<MeuPerfilDisc | null>({
    queryKey: [CHAVE, user?.id ?? null],
    enabled: Boolean(user?.id),
    queryFn: async () => {
      const linhas = await lerRelacionamento('user_disc_profile', {
        filtros: [
          { coluna: 'user_id', valor: user?.id },
          { coluna: 'is_current', valor: true },
        ],
        ordenarPor: 'assessed_at',
        limite: 1,
      });
      if (linhas.length === 0) return null;
      return meuPerfilDiscSchema.parse(linhas[0]);
    },
  });
}

/** O histórico, para ver se o perfil mudou com o tempo. */
export function useHistoricoMeuPerfilDisc(limite = 5) {
  const { user } = useAuth();
  return useQuery<MeuPerfilDisc[]>({
    queryKey: [CHAVE, 'historico', user?.id ?? null, limite],
    enabled: Boolean(user?.id),
    queryFn: async () => {
      const linhas = await lerRelacionamento('user_disc_profile', {
        filtros: [{ coluna: 'user_id', valor: user?.id }],
        ordenarPor: 'assessed_at',
        limite,
      });
      return z.array(meuPerfilDiscSchema).parse(linhas);
    },
  });
}

export interface NovoMeuPerfilDisc {
  scores: ScoresDisc;
  metodo: MetodoDiscVendedor;
}

const perfilNlpSchema = z
  .object({
    vakProfile: z.unknown().optional(),
    discProfile: z.unknown().optional(),
    metaprograms: z.unknown().optional(),
  })
  .passthrough();

/**
 * Espelha a letra no `profiles.nlp_profile`, preservando o resto do objeto.
 * Falhar aqui não desfaz a avaliação já gravada — o perfil medido é o dado principal, e o
 * espelho é conveniência para a tela de compatibilidade. Por isso o erro sobe como aviso.
 */
async function espelharNoPerfil(userId: string, letra: string): Promise<void> {
  const { data, error } = await supabase
    .from('profiles')
    .select('nlp_profile')
    .eq('id', userId)
    .maybeSingle();
  if (error) throw error;

  const atual = perfilNlpSchema.safeParse(data?.nlp_profile ?? {});
  const base = atual.success ? atual.data : {};
  const { error: erroUpdate } = await supabase
    .from('profiles')
    .update({ nlp_profile: { ...base, discProfile: letra } as unknown as Json })
    .eq('id', userId);
  if (erroUpdate) throw erroUpdate;
}

export function useSalvarMeuPerfilDisc() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: NovoMeuPerfilDisc): Promise<MeuPerfilDisc> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const { primario, secundario } = perfisDosScores(scoresParaRegistro(entrada.scores));

      // 1) desliga as anteriores — o banco não faz isso sozinho
      const vigentes = await lerRelacionamento('user_disc_profile', {
        colunas: 'id',
        filtros: [
          { coluna: 'user_id', valor: user.id },
          { coluna: 'is_current', valor: true },
        ],
      });
      for (const linha of z.array(z.object({ id: z.string() })).parse(vigentes)) {
        await atualizarRelacionamento('user_disc_profile', linha.id, { is_current: false });
      }

      // 2) grava a nova como vigente
      const criado = await inserirRelacionamento('user_disc_profile', {
        user_id: user.id,
        d_score: entrada.scores.d,
        i_score: entrada.scores.i,
        s_score: entrada.scores.s,
        c_score: entrada.scores.c,
        primary_profile: primario,
        secondary_profile: secundario,
        assessment_method: entrada.metodo,
        assessed_at: new Date().toISOString(),
        is_current: true,
      });

      // 3) espelha a letra onde a compatibilidade do contato já lê
      await espelharNoPerfil(user.id, primario);

      return meuPerfilDiscSchema.parse(criado);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
      void queryClient.invalidateQueries({ queryKey: ['salesperson-disc', user?.id] });
      void queryClient.invalidateQueries({ queryKey: ['disc-compatibility'] });
    },
  });
}
