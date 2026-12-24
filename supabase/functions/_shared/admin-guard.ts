import { createClient } from "npm:@supabase/supabase-js@2";
import { jsonError, requireCronSecretOrAuth } from "./auth.ts";

/**
 * SEGU-176 — requireCronSecretOrAuth aceita QUALQUER JWT válido. Em edges que
 * rodam com service_role e efeito global (processam execuções/filas de todos os
 * usuários), isso deixa qualquer usuário logado disparar o job do sistema
 * inteiro. Aqui o caminho JWT passa a exigir o papel admin.
 *
 * - x-cron-secret válido  -> { ok: true }                (execução agendada)
 * - JWT de admin          -> { ok: true, userId }        (botão manual)
 * - JWT sem papel admin   -> 403
 * - sem credencial        -> 401 (vem de requireCronSecretOrAuth)
 */
export async function requireCronSecretOrAdmin(
  req: Request,
): Promise<{ ok: true; userId?: string } | Response> {
  const guard = await requireCronSecretOrAuth(req);
  if (guard instanceof Response) return guard;
  // Sem userId = veio pelo x-cron-secret: é o próprio agendador.
  if (!guard.userId) return guard;
  if (await isAdmin(guard.userId)) return guard;
  return jsonError("Apenas administradores podem executar esta rotina", 403, req);
}

/**
 * isAdmin — consulta public.has_role_interno com service_role. has_role é
 * SECURITY INVOKER e só responde sobre o dono do JWT: sob service_role não há
 * claim `sub`, auth.uid() é NULL e ela devolve false para qualquer alvo.
 * has_role_interno é SECURITY DEFINER, tem o ramo para auth.uid() NULL e
 * responde sobre o alvo. Falha de rede ou de RPC devolve false: na dúvida, nega.
 */
export async function isAdmin(userId: string): Promise<boolean> {
  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !serviceKey) {
    console.error("admin-guard: SUPABASE_URL ou SUPABASE_SERVICE_ROLE_KEY ausente");
    return false;
  }
  try {
    // persistSession/autoRefreshToken desligados: cliente de servidor, sem
    // sessao para renovar (e o timer de refresh vazaria no processo da edge).
    const admin = createClient(url, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
    });
    const { data, error } = await admin.rpc("has_role_interno", { _user_id: userId, _role: "admin" });
    if (error) {
      console.error("admin-guard: has_role_interno falhou:", error.message);
      return false;
    }
    return data === true;
  } catch (e) {
    console.error("admin-guard: erro inesperado em has_role_interno:", e instanceof Error ? e.message : String(e));
    return false;
  }
}
