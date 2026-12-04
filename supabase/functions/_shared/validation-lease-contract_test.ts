import { assert, assertStringIncludes } from "jsr:@std/assert@1";

const MIGRACOES = new URL("../../../supabase/migrations/", import.meta.url);
const MIGRACAO = new URL("20261204100100_claim_validation_batch_motivo_prazo.sql", MIGRACOES);
const ANTERIOR = new URL("20260720000002_ef6_atomic_queue_claim.sql", MIGRACOES);

async function corpo(url: URL): Promise<string> {
  return await Deno.readTextFile(url);
}

Deno.test("claim_validation_batch reivindica itens com lease vencido (EF-10)", async () => {
  const sql = await corpo(MIGRACAO);
  assertStringIncludes(sql, "CREATE OR REPLACE FUNCTION public.claim_validation_batch");
  assertStringIncludes(sql, "pending.status = 'processing'");
  assertStringIncludes(sql, "lease_expires_at <= now()");
  assertStringIncludes(sql, "FOR UPDATE SKIP LOCKED");
  assertStringIncludes(sql, "lease_expires_at = now() + interval '15 minutes'");
  assertStringIncludes(sql, "claim_token = gen_random_uuid()");
});

Deno.test("limite de tentativas encerra o item com motivo observavel", async () => {
  const sql = await corpo(MIGRACAO);
  assertStringIncludes(sql, "attempts >= p_max_attempts");
  assertStringIncludes(sql, "'Prazo da validacao excedido'");
  assertStringIncludes(sql, "GRANT EXECUTE ON FUNCTION public.claim_validation_batch(integer, integer) TO service_role");
});

Deno.test("migracao anterior so aceitava pending (regressao documentada)", async () => {
  const sql = await corpo(ANTERIOR);
  assert(sql.includes("claim_validation_batch"));
  assert(!sql.includes("lease_expires_at <= now()"));
});
