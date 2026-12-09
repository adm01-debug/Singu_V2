/**
 * Compartilhamento de contato: `user_contacts_link`, que existia com RLS, CHECK de permissão e
 * UNIQUE, e nenhum leitor ou escritor no código.
 *
 * A medição em 09/12/2026 mostrou que a tabela não servia para nada como estava:
 *
 *  - nenhuma das 12 policies de `contacts` consultava o vínculo, então compartilhar não daria
 *    acesso a ninguém;
 *  - a única policy da própria tabela exigia `user_id = auth.uid()` **no WITH CHECK**, então
 *    nem era possível criar vínculo para outra pessoa;
 *  - e o dono não conseguia ver com quem havia compartilhado, porque o filtro era por
 *    `user_id`, não por `shared_by`.
 *
 * As três policies e a função de lista de colegas estão em
 * `supabase/migrations/20261209170000_habilita_compartilhamento_de_contato.sql`, NÃO aplicada em
 * produção — é decisão do dono, porque muda quem vê o que. Até lá estes hooks respondem 42501, e
 * a tela diz isso em vez de dar a entender que o colega recebeu acesso.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import {
  chamarRpcRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
  removerRelacionamento,
} from '@/lib/relacionamentoDb';

const CHAVE = 'compartilhar-contato';

/** CHECK `user_contacts_link_permission_check`. */
export const PERMISSOES_COMPARTILHAMENTO = ['view', 'edit', 'admin'] as const;
export type PermissaoCompartilhamento = (typeof PERMISSOES_COMPARTILHAMENTO)[number];

export const ROTULO_PERMISSAO: Record<PermissaoCompartilhamento, string> = {
  view: 'Somente ver',
  edit: 'Ver e editar',
  admin: 'Ver, editar e compartilhar',
};

export const DESCRICAO_PERMISSAO: Record<PermissaoCompartilhamento, string> = {
  view: 'Abre o contato e o histórico, sem alterar nada.',
  edit: 'Pode alterar os dados do contato.',
  admin: 'Rótulo da tabela; não concede papel nenhum no sistema, só este contato.',
};

export const vinculoSchema = z.object({
  id: z.string(),
  user_id: z.string(),
  contact_id: z.string(),
  permission: z.string(),
  shared_by: z.string().nullable(),
  created_at: z.string().nullable(),
});
export type VinculoDeContato = z.infer<typeof vinculoSchema>;

export const colegaSchema = z.object({ id: z.string(), nome: z.string() });
export type Colega = z.infer<typeof colegaSchema>;

/** Com quem este contato já está compartilhado. */
export function useVinculosDoContato(contatoId: string) {
  return useQuery<VinculoDeContato[]>({
    queryKey: [CHAVE, contatoId],
    enabled: Boolean(contatoId),
    retry: false,
    queryFn: async () => {
      const linhas = await lerRelacionamento('user_contacts_link', {
        filtros: [{ coluna: 'contact_id', valor: contatoId }],
        ordenarPor: 'created_at',
      });
      return z.array(vinculoSchema).parse(linhas);
    },
  });
}

/**
 * `fn_listar_colegas` devolve só id e nome, de propósito: `profiles` deixa o usuário comum ver
 * apenas o próprio registro, e abrir uma policy de SELECT ali exporia `email`, porque RLS é por
 * linha e não por coluna.
 */
export function useColegas() {
  return useQuery<Colega[]>({
    queryKey: [CHAVE, 'colegas'],
    retry: false,
    staleTime: 5 * 60 * 1000,
    queryFn: async () => {
      const dados = await chamarRpcRelacionamento('fn_listar_colegas');
      return z.array(colegaSchema).parse(dados ?? []);
    },
  });
}

export function useCompartilharContato() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: {
      contatoId: string;
      colegaId: string;
      permissao: PermissaoCompartilhamento;
    }): Promise<VinculoDeContato> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      if (entrada.colegaId === user.id) {
        throw new Error('Este contato já é seu: não há o que compartilhar.');
      }
      const criado = await inserirRelacionamento('user_contacts_link', {
        user_id: entrada.colegaId,
        contact_id: entrada.contatoId,
        permission: entrada.permissao,
        shared_by: user.id,
      });
      return vinculoSchema.parse(criado);
    },
    onSuccess: (vinculo) => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE, vinculo.contact_id] });
    },
  });
}

/** Revogar é apagar o vínculo: a tabela não tem coluna de "revogado em". */
export function useRevogarCompartilhamento(contatoId: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (vinculoId: string): Promise<void> => {
      await removerRelacionamento('user_contacts_link', vinculoId);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE, contatoId] });
    },
  });
}
