// VEND-024: envio do documento para assinatura.
//
// O que faltava: useDocumentTemplates.ts só fazia INSERT em document_signatures e
// avisava "Documento enviado para assinatura" sem nenhum envio. O signatário não
// recebia nada e o remetente achava que o documento havia saído.
//
// Esta function entrega o link público `/signature/:token` por e-mail usando a
// mesma edge de e-mail transacional (Resend) do resto do sistema, e só registra
// `sent_at` quando o provedor confirma. O status continua 'pending': quem marca
// 'viewed' é o get-signature quando o signatário abre o link.
import { createClient } from "npm:@supabase/supabase-js@2";
import { handleCorsAndMethod, withAuth, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { validate } from "../_shared/validate.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Mesma origem canônica de produção usada em send-survey e _shared/auth.ts. */
function appUrl(): string {
  const raw = Deno.env.get("APP_PUBLIC_URL") || "https://singu-v2.vercel.app";
  let fim = raw.length;
  while (fim > 0 && raw[fim - 1] === "/") fim--;
  return raw.slice(0, fim);
}

export function montarMensagemAssinatura(signerName: string | null, link: string): { assunto: string; corpo: string } {
  const nome = signerName?.trim();
  const saudacao = nome ? `Olá, ${nome}!` : "Olá!";
  return {
    assunto: "Documento para assinatura",
    corpo: `${saudacao}\n\nSegue o documento que precisa da sua assinatura.\n\nÉ só abrir o link, conferir o conteúdo e assinar:\n${link}\n\nSe você não esperava este documento, ignore esta mensagem.`,
  };
}

Deno.serve(async (req) => {
  const guard = handleCorsAndMethod(req);
  if (guard) return guard;

  const userId = await withAuth(req);
  if (userId instanceof Response) return userId;

  const { body: raw, error: bodyError } = await guardBody(req, 8 * 1024);
  if (bodyError) return bodyError;

  const v = validate(raw as Record<string, unknown>, {
    signatureId: { type: "string", required: true, maxLength: 64, pattern: UUID },
  });
  if (!v.ok) return jsonError(v.error, 400, req);
  const { signatureId } = v.data as { signatureId: string };

  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  if (!serviceKey || !supabaseUrl) {
    console.error("SUPABASE_URL ou SUPABASE_SERVICE_ROLE_KEY ausente");
    return jsonError("Server misconfigured", 500, req);
  }
  const admin = createClient(supabaseUrl, serviceKey);

  // Dono vem do JWT verificado, nunca do corpo: com a service role o RLS não se aplica.
  const { data: assinatura, error: erroAssinatura } = await admin
    .from("document_signatures")
    .select("id, user_id, signer_name, signer_email, signature_token, status, expires_at, sent_at")
    .eq("id", signatureId)
    .eq("user_id", userId)
    .maybeSingle();

  if (erroAssinatura) {
    console.error("send-signature-email: falha ao carregar assinatura:", erroAssinatura.message);
    return jsonError("Falha ao carregar a assinatura", 500, req);
  }
  if (!assinatura) return jsonError("Assinatura não encontrada", 404, req);
  if (assinatura.status === "signed" || assinatura.status === "rejected" || assinatura.status === "cancelled") {
    return jsonError(`Assinatura já está em '${assinatura.status}'`, 409, req);
  }
  if (assinatura.expires_at && new Date(assinatura.expires_at) <= new Date()) {
    return jsonError("Assinatura expirada", 409, req);
  }
  const destino = (assinatura.signer_email || "").trim();
  if (!destino) return jsonError("Assinatura sem e-mail do signatário", 422, req);
  if (!assinatura.signature_token) return jsonError("Assinatura sem token de acesso", 422, req);

  const link = `${appUrl()}/signature/${assinatura.signature_token}`;
  const { assunto, corpo } = montarMensagemAssinatura(assinatura.signer_name, link);

  // Reenviar o mesmo documento não duplica o e-mail (Resend dedupa por chave em 24 h).
  const { data: entrega, error: erroEnvio } = await admin.functions.invoke<{ ok: boolean; messageId: string }>(
    "send-transactional-email",
    {
      body: {
        templateName: "assinatura",
        recipientEmail: destino,
        idempotencyKey: `assinatura-${assinatura.id}-${new Date().toISOString().slice(0, 10)}`,
        templateData: { subject: assunto, body: corpo },
      },
    },
  );
  if (erroEnvio || entrega?.ok !== true) {
    console.error("send-signature-email: e-mail não confirmado pelo provedor:", erroEnvio?.message ?? "resposta sem ok");
    return jsonError("O provedor de e-mail não confirmou o envio", 502, req);
  }

  const enviadoEm = new Date().toISOString();
  const { error: erroUpdate } = await admin
    .from("document_signatures")
    .update({ sent_at: enviadoEm, updated_at: enviadoEm })
    .eq("id", assinatura.id)
    .eq("user_id", userId);

  if (erroUpdate) {
    // A mensagem saiu; só o registro falhou. Avisar em vez de fingir sucesso.
    console.error("send-signature-email: enviado, mas falhou marcar sent_at:", erroUpdate.message);
    return jsonError("O documento foi enviado, mas não foi possível registrar o envio", 500, req);
  }

  return jsonOk({ ok: true, sentAt: enviadoEm, link }, req);
});
