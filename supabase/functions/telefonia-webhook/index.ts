// Recebe o fim de ligacao do PABX/telefonia propria e registra em public.call_logs.
//
// Substitui o ingestao que o webhook do Bitrix24 fazia (removido em #914): o Bitrix mandava
// ONVOXIMPLANTCALLEND/ONEXTERNALCALLFINISH/ONCRMCALLEND e a edge gravava em interactions.
// Aqui a origem e o nosso telefone: o PABX (ou o provedor de voz) posta o evento, a edge
// normaliza, acha o contato pelo telefone e grava em call_logs - a tabela que ja existia
// no schema mas nunca tinha sido alimentada.
//
// Autenticacao: HMAC-SHA256 em x-assinatura + x-timestamp, segredo PABX_WEBHOOK_SECRET.
// Idempotencia: external_id unico (o PABX manda o id da chamada; reenvio nao duplica).

import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";
import { jsonError, jsonOk, scopedCorsHeaders } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { extractTraceId, tracedLogger } from "../_shared/tracing.ts";
import { verifyWebhookHmac } from "../_shared/webhook-signature.ts";

const limiter = rateLimit({
  windowMs: 60_000,
  max: 300,
  message: "Muitas requisicoes de telefonia.",
});

const MAX_IDADE_ASSINATURA_MS = 5 * 60 * 1000;

// O PABX manda segundos ou HH:MM:SS dependendo do modelo; aceitamos os dois.
const DuracaoSchema = z.union([z.number(), z.string()]).optional();

const EventoSchema = z.object({
  external_id: z.string().min(1).max(200),
  phone: z.string().min(8).max(30),
  direction: z.enum(["inbound", "outbound"]),
  status: z.enum(["completed", "missed", "busy", "failed", "no-answer"]),
  started_at: z.string().datetime().optional(),
  duration_seconds: DuracaoSchema,
  audio_url: z.string().url().max(2000).optional().nullable(),
  transcription: z.string().max(100_000).optional().nullable(),
  sentiment: z.enum(["positive", "neutral", "negative"]).optional().nullable(),
  summary: z.string().max(10_000).optional().nullable(),
  user_id: z.string().uuid().optional().nullable(),
  agent_extension: z.string().max(20).optional()
});

function normalizaTelefone(bruto: string): string {
  let d = bruto.replace(/\D/g, "");
  // Celular/fixo brasileiro com DDI: 55 + DDD + numero = 12 ou 13 digitos.
  if (d.startsWith("55") && d.length > 11) d = d.slice(2);
  return d;
}

function paraSegundos(valor: number | string | undefined): number {
  if (valor === undefined) return 0;
  if (typeof valor === "number") return Number.isFinite(valor) && valor > 0 ? Math.round(valor) : 0;
  if (/^\d+$/.test(valor)) return Number(valor);
  const m = valor.match(/^(\d+):(\d{1,2})(?::(\d{1,2}))?$/);
  if (!m) return 0;
  const [, a, b, c] = m;
  return c ? Number(a) * 3600 + Number(b) * 60 + Number(c) : Number(a) * 60 + Number(b);
}

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  if (req.method !== "POST") return jsonError("Metodo nao permitido", 405, req);

  const traceId = extractTraceId(req);
  const log = tracedLogger(traceId, "telefonia-webhook");

  const sourceIp =
    req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ??
    req.headers.get("cf-connecting-ip") ??
    "unknown";
  const limited = await limiter.checkAsync(sourceIp, req);
  if (limited) return limited;

  const secret = Deno.env.get("PABX_WEBHOOK_SECRET");
  if (!secret) {
    log.error("secret_ausente", {});
    return jsonError("Telefonia nao configurada", 503, req);
  }

  const bruto = await req.text();
  if (new TextEncoder().encode(bruto).byteLength > 256 * 1024) {
    return jsonError("Payload excede 256KB", 413, req);
  }

  const timestamp = req.headers.get("x-timestamp") ?? "";
  const assinatura = req.headers.get("x-assinatura") ?? "";
  const externalId = req.headers.get("x-event-id") ?? "";

  if (!timestamp || !assinatura || !externalId) {
    log.error("headers_ausentes", { temTimestamp: !!timestamp, temAssinatura: !!assinatura });
    return jsonError("Assinatura ausente", 401, req);
  }

  const idade = Math.abs(Date.now() - Number(timestamp) * 1000);
  if (!Number.isFinite(idade) || idade > MAX_IDADE_ASSINATURA_MS) {
    log.error("assinatura_expirada", { idade });
    return jsonError("Assinatura expirada", 401, req);
  }

  const ok = await verifyWebhookHmac(secret, timestamp, externalId, bruto, assinatura);
  if (!ok) {
    log.error("assinatura_invalida", { sourceIp });
    return jsonError("Assinatura invalida", 401, req);
  }

  let payload: unknown;
  try {
    payload = JSON.parse(bruto);
  } catch {
    return jsonError("JSON invalido", 400, req);
  }

  const parsed = EventoSchema.safeParse(payload);
  if (!parsed.success) {
    log.error("payload_invalido", { campos: parsed.error.issues.map(function (i) { return i.path.join("/"); }) });
    return jsonError("Payload invalido", 422, req);
  }
  const ev = parsed.data;

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  const telefone = normalizaTelefone(ev.phone);
  if (telefone.length < 10) {
    log.error("telefone_invalido", { phone: ev.phone });
    return jsonError("Telefone invalido", 422, req);
  }

  const { data: contatos, error: erroContato } = await supabase
    .from("contacts")
    .select("id, company_id, user_id, first_name")
    .or(`phone.ilike.%${telefone}%,whatsapp.ilike.%${telefone}%`)
    .limit(1);

  if (erroContato) {
    log.error("busca_contato_falhou", { error: erroContato.message });
    return jsonError("Falha ao buscar contato", 500, req);
  }

  const contato = contatos?.[0] ?? null;
  if (!contato) {
    // Ligacao de numero desconhecido nao e erro: fica registrada sem vinculo para triagem.
    log.info("contato_nao_encontrado", { telefone, externalId: ev.external_id });
  }

  const { data: gravado, error: erroGravacao } = await supabase
    .from("call_logs")
    .upsert({
      user_id: ev.user_id ?? contato?.user_id ?? null,
      contact_id: contato?.id ?? null,
      company_id: contato?.company_id ?? null,
      direction: ev.direction,
      status: ev.status,
      duration_seconds: paraSegundos(ev.duration_seconds),
      audio_url: ev.audio_url ?? null,
      transcription: ev.transcription ?? null,
      sentiment: ev.sentiment ?? null,
      summary: ev.summary ?? null,
      external_id: ev.external_id,
      created_at: ev.started_at ? new Date(ev.started_at).toISOString() : new Date().toISOString(),
    }, { onConflict: "external_id", ignoreDuplicates: true })
    .select("id")
    .maybeSingle();

  if (erroGravacao) {
    // user_id e NOT NULL em call_logs: sem contato e sem user_id nao ha a quem atribuir.
    if (erroGravacao.code === "23502") {
      log.error("sem_titular", { telefone, externalId: ev.external_id });
      return jsonError("Ligacao sem titular: envie user_id ou cadastre o contato", 409, req);
    }
    log.error("gravacao_falhou", { error: erroGravacao.message });
    return jsonError("Falha ao gravar ligacao", 500, req);
  }

  // ignoreDuplicates devolve null quando o external_id ja existia: reenvio do PABX, nao erro.
  if (!gravado) {
    log.info("duplicata_ignorada", { externalId: ev.external_id });
    return jsonOk({ status: "duplicada", external_id: ev.external_id }, req);
  }

  log.info("call_log_gravado", {
    callLogId: gravado.id,
    contactId: contato?.id ?? null,
    duracao: paraSegundos(ev.duration_seconds),
  });

  return jsonOk({
    status: "gravado",
    call_log_id: gravado.id,
    contact_id: contato?.id ?? null,
  }, req);
});
