import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { type Campanha, type Deps, limiteDaExecucao, processarCampanha } from "./envio.ts";
import type { ResendEmail } from "../_shared/resend.ts";

const DONO = "11111111-1111-4111-8111-111111111111";
const AGORA = new Date("2026-12-26T12:00:00.000Z");
type Linha = Record<string, unknown>;

const valor = (linha: Linha, coluna: string): unknown => {
  const [campo, chave] = coluna.split("->>");
  const v = chave ? (linha[campo] as Linha | null)?.[chave] : linha[campo];
  return v === undefined ? null : v;
};

const passa = (linha: Linha, coluna: string, filtro: string): boolean => {
  const [op, ...resto] = filtro.split(".");
  const esperado = resto.join(".");
  const atual = valor(linha, coluna);
  if (op === "eq") return String(atual) === esperado;
  if (op === "is") return atual === null;
  if (op === "lt") return atual !== null && String(atual) < esperado;
  if (op === "in") return esperado.slice(1, -1).split(",").map((s) => s.replace(/^"|"$/g, "")).includes(String(atual));
  throw new Error("filtro não suportado: " + filtro);
};

/** PostgREST em memória: o suficiente para os filtros que o worker usa. */
function banco(tabelas: Record<string, Linha[]>) {
  const fetchFalso = async (input: string | URL | Request, init?: RequestInit) => {
    const req = new Request(input, init);
    const url = new URL(req.url);
    // O corpo é lido antes do filtro: filtrar e gravar precisam ser um passo só, como no Postgres.
    const novo = req.method === "PATCH" ? await req.json() : null;
    let linhas = (tabelas[url.pathname.split("/").pop()!] ?? []).filter((linha) =>
      [...url.searchParams].every(([k, v]) => ["select", "order", "limit", "offset"].includes(k) || passa(linha, k, v)));
    if (req.method === "HEAD") return new Response(null, { headers: { "content-range": `*/${linhas.length}` } });
    if (novo) {
      linhas.forEach((l) => Object.assign(l, novo));
    } else {
      const de = Number(url.searchParams.get("offset") ?? 0);
      linhas = linhas.slice(de, de + Number(url.searchParams.get("limit") ?? 1000));
    }
    return Response.json(structuredClone(linhas));
  };
  return createClient("https://banco.falso", "chave", { auth: { persistSession: false }, global: { fetch: fetchFalso } });
}

const campanha: Campanha = { id: "camp", user_id: DONO, subject: "Oferta", content_html: "<html><body><p>Oi</p></body></html>", content_text: "Oi" };

function cenario(n: number, extras: Record<string, Linha[]> = {}) {
  const tabelas: Record<string, Linha[]> = {
    email_campaigns: [{ id: "camp", status: "sending" }],
    contacts: Array.from({ length: n }, (_, i) => ({ id: `ct${i}`, user_id: DONO, email: `p${i}@exemplo.com`, deleted_at: null })),
    campaign_recipients: Array.from({ length: n }, (_, i) => ({
      id: `r${i}`, campaign_id: "camp", contact_id: `ct${i}`, email: `p${i}@exemplo.com`, status: "pending", metadata: {},
    })),
    crm_consent_audit_logs: [],
    ...extras,
  };
  const enviados: ResendEmail[] = [];
  const deps: Deps = {
    db: banco(tabelas),
    enviar: (e) => { enviados.push(e); return Promise.resolve({ ok: true as const, id: "re_" + enviados.length }); },
    appUrl: "https://app.exemplo",
    descadastroUrl: "https://api.exemplo/functions/v1/sequence-track",
    agora: () => AGORA,
    pausa: () => Promise.resolve(),
  };
  const destino = () => tabelas.campaign_recipients;
  return { tabelas, deps, enviados, destino };
}

Deno.test("envia os pendentes, grava o status e encerra a campanha", async () => {
  const { deps, enviados, destino, tabelas } = cenario(2);
  const r = await processarCampanha(deps, campanha, 50);
  assertEquals([r.sent, r.pending, r.status], [2, 0, "sent"]);
  assertEquals(destino().map((d) => d.status), ["sent", "sent"]);
  assertEquals(tabelas.email_campaigns[0].total_sent, 2);
  assertEquals(tabelas.email_campaigns[0].sent_at, AGORA.toISOString());
  assertEquals(enviados[0].idempotencyKey, "campaign-recipient/r0");
  assertEquals(enviados[0].headers?.["List-Unsubscribe"], "<https://api.exemplo/functions/v1/sequence-track?a=unsubscribe&t=r0>");
  assert(enviados[0].html.includes('href="https://app.exemplo/descadastro.html#r0">Descadastrar</a></p></body>'));
});

Deno.test("respeita o limite por execução e deixa o resto na fila", async () => {
  const { deps, enviados, tabelas } = cenario(3);
  const r = await processarCampanha(deps, campanha, 2);
  assertEquals([enviados.length, r.pending, r.status], [2, 1, "sending"]);
  assertEquals(tabelas.email_campaigns[0].status, "sending");
  assertEquals([limiteDaExecucao(undefined), limiteDaExecucao("9999"), limiteDaExecucao("7")], [50, 100, 7]);
});

Deno.test("duas execuções simultâneas não enviam duas vezes", async () => {
  const { deps, enviados } = cenario(5);
  await Promise.all([processarCampanha(deps, campanha, 50), processarCampanha(deps, campanha, 50)]);
  assertEquals(enviados.map((e) => e.to).sort(), ["p0", "p1", "p2", "p3", "p4"].map((p) => `${p}@exemplo.com`));
});

Deno.test("descadastro, devolução, contato alheio e arquivado ficam de fora", async () => {
  const { deps, enviados, destino, tabelas } = cenario(5);
  tabelas.crm_consent_audit_logs.push(
    { contact_id: "ct0", consent_type: "marketing_email", status: "revoked", metadata: {}, created_at: "2026-12-01" },
    // Autorizou de novo depois de revogar: recebe.
    { contact_id: "ct4", consent_type: "marketing_email", status: "revoked", metadata: {}, created_at: "2026-11-01" },
    { contact_id: "ct4", consent_type: "marketing_email", status: "granted", metadata: {}, created_at: "2026-12-01" },
  );
  tabelas.campaign_recipients.push({ id: "velho", campaign_id: "outra", contact_id: "x", email: "p1@exemplo.com", status: "bounced" });
  tabelas.contacts[2].user_id = "outro-dono";
  tabelas.contacts[3].deleted_at = "2026-12-01";
  const r = await processarCampanha(deps, campanha, 50);
  assertEquals(enviados.map((e) => e.to), ["p4@exemplo.com"]);
  assertEquals([r.sent, r.suppressed, r.status], [1, 4, "sent"]);
  assertEquals(destino()[0].bounce_reason, "Não enviado: consentimento revogado");
  assertEquals(destino()[0].status, "failed");
});

Deno.test("falha transitória volta para a fila e desiste na terceira tentativa", async () => {
  const { deps, destino } = cenario(1);
  deps.enviar = () => Promise.resolve({ ok: false, status: 500, error: "Resend 500" });
  for (const esperado of ["pending", "pending", "failed"]) {
    await processarCampanha(deps, campanha, 50);
    assertEquals(destino()[0].status, esperado);
  }
});

Deno.test("recusa da conta interrompe o lote sem queimar destinatários", async () => {
  const { deps, destino } = cenario(3);
  let chamadas = 0;
  deps.enviar = () => { chamadas++; return Promise.resolve({ ok: false, status: 401, error: "Resend 401" }); };
  const r = await processarCampanha(deps, campanha, 50);
  assertEquals([chamadas, r.error, r.pending, r.status], [1, "Resend 401", 3, "sending"]);
  assertEquals(destino()[0].metadata, {});
});

Deno.test("recusa do provedor por mais de um dia não queima o destinatário", async () => {
  const { deps, destino } = cenario(1);
  const enviar = deps.enviar;
  deps.enviar = () => Promise.resolve({ ok: false, status: 429, error: "Resend 429" });
  await processarCampanha(deps, campanha, 50);
  deps.enviar = enviar;
  deps.agora = () => new Date("2026-12-28T12:00:00.000Z");
  const r = await processarCampanha(deps, campanha, 50);
  assertEquals([r.sent, destino()[0].status], [1, "sent"]);
});

Deno.test("revogação em outro cadastro do mesmo e-mail vale; autorização alheia não", async () => {
  const { deps, enviados, destino, tabelas } = cenario(2);
  tabelas.contacts.push({ id: "irmao", user_id: DONO, email: "p0@exemplo.com", deleted_at: null });
  tabelas.crm_consent_audit_logs.push(
    { contact_id: "irmao", consent_type: "marketing_email", status: "revoked", metadata: {}, created_at: "2026-12-01" },
    { contact_id: "ct1", consent_type: "marketing_email", status: "revoked", metadata: {}, created_at: "2026-11-01" },
    { contact_id: "alheio", consent_type: "marketing_email", status: "granted", metadata: { email: "p1@exemplo.com" }, created_at: "2026-12-01" },
  );
  const r = await processarCampanha(deps, campanha, 50);
  assertEquals([enviados.length, r.suppressed], [0, 2]);
  assertEquals(destino().map((d) => d.bounce_reason), Array(2).fill("Não enviado: consentimento revogado"));
});

Deno.test("reserva abandonada é retomada; passada a janela do provedor, não reenvia", async () => {
  const { deps, enviados, destino } = cenario(3);
  const reserva = (claim_at: string) => ({ claim: "morto", claim_at, primeira_tentativa: claim_at, tentativas: 1 });
  destino()[0].metadata = reserva("2026-12-26T11:00:00.000Z"); // abandonada há 1 h: retoma
  destino()[1].metadata = reserva("2026-12-26T11:59:00.000Z"); // em andamento: não toca
  destino()[2].metadata = reserva("2026-12-24T12:00:00.000Z"); // 48 h: a idempotência já venceu
  await processarCampanha(deps, campanha, 50);
  assertEquals(enviados.map((e) => e.to), ["p0@exemplo.com"]);
  assertEquals(destino().map((d) => d.status), ["sent", "pending", "failed"]);
});
