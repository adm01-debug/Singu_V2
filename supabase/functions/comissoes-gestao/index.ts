// REV-002 · proxy service-role para as ações de gestor sobre comissões.
//
// Por que uma edge function, e não RPC direto do front: approve_commission e
// pay_commission NÃO são SECURITY DEFINER e começam com
// `IF auth.uid() IS NOT NULL THEN RAISE EXCEPTION ... insufficient_privilege`,
// ou seja recusam qualquer usuário logado — só rodam por service role. E a RLS
// de public.commissions é self-only nos 4 comandos, sem policy de gestor, então
// listar a equipe pelo PostgREST também é impossível.
//
// O papel do chamador é lido direto de user_roles com o cliente service-role.
// NÃO usar has_role(): o corpo da função devolve false quando auth.uid() é NULL,
// que é exatamente o caso do service role.
import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";
import { guardBody, handleCorsAndMethod, jsonError, jsonOk, withAuth } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";

const limiter = rateLimit({
  windowMs: 60_000,
  max: 60,
  message: "Muitas operações de comissão. Aguarde um minuto.",
});

const PAPEIS_DE_GESTAO = ["admin", "manager"] as const;

const payloadSchema = z.discriminatedUnion("action", [
  z.object({ action: z.literal("list") }),
  z.object({ action: z.literal("approve"), commission_id: z.string().uuid() }),
  z.object({ action: z.literal("pay"), commission_id: z.string().uuid() }),
]);

interface LinhaComissao {
  id: string;
  user_id: string;
  deal_id: string | null;
  deal_value: number;
  commission_pct: number;
  commission_value: number;
  status: string | null;
  approved_at: string | null;
  paid_at: string | null;
  created_at: string | null;
}

Deno.serve(async (req) => {
  const preflight = handleCorsAndMethod(req);
  if (preflight) return preflight;

  const auth = await withAuth(req);
  if (auth instanceof Response) return auth;
  const chamador = auth;

  // Limite por chamador, não por origem: a chave é o uid de quem está logado.
  const limite = await limiter.checkAsync(chamador, req);
  if (limite) return limite;

  const { body, error: bodyError } = await guardBody(req, 8 * 1024);
  if (bodyError) return bodyError;

  const parsed = payloadSchema.safeParse(body);
  if (!parsed.success) {
    return jsonError("Payload inválido para comissões de gestão", 400, req);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  const { data: papeis, error: erroPapel } = await admin
    .from("user_roles")
    .select("role")
    .eq("user_id", chamador)
    .in("role", PAPEIS_DE_GESTAO);

  if (erroPapel) return jsonError("Não foi possível conferir o seu papel", 500, req);
  if (!papeis || papeis.length === 0) {
    return jsonError("Só gestor ou administrador pode ver e liberar comissões da equipe", 403, req);
  }

  const acao = parsed.data;

  if (acao.action === "list") {
    const { data, error } = await admin
      .from("commissions")
      .select("id, user_id, deal_id, deal_value, commission_pct, commission_value, status, approved_at, paid_at, created_at")
      .order("created_at", { ascending: false })
      .limit(500);
    if (error) return jsonError("Não foi possível listar as comissões", 500, req);

    const linhas = (data ?? []) as LinhaComissao[];
    const idsUsuarios = [...new Set(linhas.map((l) => l.user_id))];
    const idsNegocios = [...new Set(linhas.map((l) => l.deal_id).filter((v): v is string => !!v))];

    // Nome e negócio vêm em consultas próprias: `commissions` não tem FK
    // declarada para profiles/deals que o PostgREST possa embutir.
    const nomes = new Map<string, string>();
    if (idsUsuarios.length > 0) {
      const { data: perfis } = await admin.from("profiles").select("id, full_name").in("id", idsUsuarios);
      for (const p of perfis ?? []) nomes.set(p.id as string, (p.full_name as string | null) ?? "");
    }
    const negocios = new Map<string, string>();
    if (idsNegocios.length > 0) {
      const { data: deals } = await admin.from("deals").select("id, titulo").in("id", idsNegocios);
      for (const d of deals ?? []) negocios.set(d.id as string, (d.titulo as string | null) ?? "");
    }

    return jsonOk({
      comissoes: linhas.map((l) => ({
        ...l,
        vendedor: nomes.get(l.user_id) || "(sem nome)",
        negocio: l.deal_id ? negocios.get(l.deal_id) || "(negócio removido)" : null,
      })),
    }, req);
  }

  // approve e pay: as RPCs fazem UPDATE com `AND status = <esperado>` e devolvem
  // FOUND, então `false` significa que a comissão não estava naquela situação —
  // 409, não 500, e com a mensagem que a tela mostra.
  const rpc = acao.action === "approve" ? "approve_commission" : "pay_commission";
  const naoEstava = acao.action === "approve"
    ? "Comissão não estava pendente"
    : "Comissão não estava aprovada";

  const { data, error } = await admin.rpc(rpc, { p_commission_id: acao.commission_id });
  if (error) return jsonError(`Não foi possível ${acao.action === "approve" ? "aprovar" : "pagar"} a comissão`, 500, req);
  if (data !== true) return jsonError(naoEstava, 409, req);

  return jsonOk({ ok: true, action: acao.action, commission_id: acao.commission_id }, req);
});
