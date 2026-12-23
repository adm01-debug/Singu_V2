/**
 * A edge roda com service_role (ignora RLS) e recebia contactId/queueId do corpo
 * sem conferir dono: qualquer usuario logado lia e sobrescrevia dado alheio.
 *
 * Roda com:
 *   deno test --allow-net --allow-env --allow-run --allow-read \
 *     supabase/functions/sync-social-interests/posse_test.ts
 */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

const OUTRO_USUARIO = "22222222-2222-4222-8222-222222222222";
const CONTATO = "33333333-3333-4333-8333-333333333333";
const FILA = "44444444-4444-4444-8444-444444444444";

Deno.test("recusa com 403 o contato de outro usuario e nao mexe na fila", async () => {
  const escritas: string[] = [];
  await withHandler("sync-social-interests", (req) => {
    const url = new URL(req.url);
    if (req.method !== "GET") {
      escritas.push(`${req.method} ${url.pathname}`);
      return Response.json([], { status: 201 });
    }
    if (url.pathname === "/rest/v1/contacts") return Response.json([{ user_id: OUTRO_USUARIO }]);
    if (url.pathname === "/rest/v1/social_sync_queue") return Response.json([{ contact_id: CONTATO }]);
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ contactId: CONTATO, queueId: FILA }, { Authorization: "Bearer sessao" });
    const corpo = await resposta.json();
    assertEquals(resposta.status, 403);
    assertEquals(corpo.error, "Contato ou fila de outro usuario");
    assertEquals(escritas, []);
  });
});

Deno.test("recusa a fila que aponta para outro contato", async () => {
  const escritas: string[] = [];
  await withHandler("sync-social-interests", (req) => {
    const url = new URL(req.url);
    if (req.method !== "GET") {
      escritas.push(`${req.method} ${url.pathname}`);
      return Response.json([], { status: 201 });
    }
    if (url.pathname === "/rest/v1/contacts") {
      return Response.json([{ user_id: "11111111-1111-4111-8111-111111111111" }]);
    }
    if (url.pathname === "/rest/v1/social_sync_queue") {
      return Response.json([{ contact_id: OUTRO_USUARIO }]);
    }
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ contactId: CONTATO, queueId: FILA }, { Authorization: "Bearer sessao" });
    const corpo = await resposta.json();
    assertEquals(resposta.status, 403);
    assertEquals(corpo.error, "Contato ou fila de outro usuario");
    assertEquals(escritas, []);
  });
});
