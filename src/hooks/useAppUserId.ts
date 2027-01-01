import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';

/**
 * Resolve o `users.id` (inteiro) do usuário autenticado no Supabase Auth (uuid).
 *
 * As RPCs do rodízio (`rodizio_bloquear_cliente`, `rodizio_aprovar_bloqueio`,
 * `rodizio_reverter_execucao`, etc.) esperam um `*_id` inteiro referenciando
 * `users.id` — não o uuid do `auth.users`.
 *
 * A resolução é pelo e-mail do login, que é a fonte da verdade da equipe
 * (`users` é a lista de colaboradores internos). A ponte própria
 * `profiles.equipe_user_id` é consultada como fallback, para o caso em que o
 * e-mail do app diverge do e-mail cadastrado em `users` (ex.: `comercial02@`
 * é o Henrique, cadastrado como `henrique.silva@`). `profiles.bitrix_user_id`
 * fica só como dado histórico, sem ser lida aqui.
 *
 * `users` tem SELECT liberado para `authenticated` (26 linhas de equipe), então
 * a busca por e-mail funciona para qualquer usuário logado; `profiles` tem
 * SELECT do próprio registro. Um e-mail ambíguo (case-insensitive) prefere o
 * registro ativo.
 */
export function useAppUserId() {
  const { user } = useAuth();
  const email = user?.email ?? null;

  return useQuery({
    queryKey: ['app-user-id', user?.id, email],
    queryFn: async (): Promise<number | null> => {
      if (!user?.id) return null;

      if (email) {
        const { data: porEmail } = await supabase
          .from('users')
          .select('id')
          .ilike('email', email)
          .eq('is_active', true)
          .limit(1)
          .maybeSingle();
        if (porEmail && typeof porEmail.id === 'number') return porEmail.id;

        // e-mail inativo ainda identifica a pessoa (histórico de carteira)
        const { data: inativo } = await supabase
          .from('users')
          .select('id')
          .ilike('email', email)
          .limit(1)
          .maybeSingle();
        if (inativo && typeof inativo.id === 'number') return inativo.id;
      }

      // Ponte própria: vínculo login -> ficha da equipe.
      const { data, error } = await supabase
        .from('profiles')
        .select('equipe_user_id')
        .eq('id', user.id)
        .maybeSingle();
      if (error) return null;
      const equipeUserId = (data as Record<string, unknown> | null)?.equipe_user_id;
      return typeof equipeUserId === 'number' ? equipeUserId : null;
    },
    enabled: !!user?.id,
    staleTime: 10 * 60_000,
    refetchOnWindowFocus: false,
  });
}
