import { createClient } from '@supabase/supabase-js';
import { logger } from '@/lib/logger';

/**
 * Confere a senha atual num cliente descartável, sem persistir sessão: fazer o login no cliente
 * principal trocaria a sessão aberta por outra sem o segundo fator.
 * Devolve o erro do Auth, ou null quando a senha confere.
 */
export async function verificarSenhaAtual(email: string, password: string) {
  const verificador = createClient(
    import.meta.env.VITE_SUPABASE_URL,
    import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY,
    {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
        detectSessionInUrl: false,
        storageKey: 'singu-conferencia-de-senha',
      },
    },
  );
  const { error } = await verificador.auth.signInWithPassword({ email, password });
  if (error) return error;

  // Encerra só a sessão aberta para a conferência.
  const { error: erroSaida } = await verificador.auth.signOut({ scope: 'local' });
  if (erroSaida) logger.warn('Sessão de conferência de senha não foi encerrada', erroSaida);
  return null;
}
