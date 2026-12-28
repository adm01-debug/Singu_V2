/**
 * A edge roda com service_role (ignora RLS) e aceitava userId do corpo e
 * checkAll=true de qualquer JWT: um vendedor via template e contact_id de todos.
 * O contrato agora: o vendedor comum continua vendo o PROPRIO (a tela de
 * Configuracoes depende disso) e so o agendador varre a base inteira.
 *
 * Roda com:
 *   deno test --allow-net --allow-env --allow-run --allow-read \
 *     supabase/functions/template-success-notifications/posse_test.ts
 */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

const DONO = "11111111-1111-4111-8111-111111111111";
const OUTRO_USUARIO = "22222222-2222-4222-8222-222222222222";

/** Backend falso: usuario comum (sem papel admin) e nenhuma tabela tem linha. */
function backend(consultas: string[]) {
  return (req: Request) => {
    const url = new URL(req.url);
    // Politica de IP/pais (SEGU-063), consultada pela withAuth: nao e leitura do handler.
    if (url.pathname === "/rest/v1/access_security_settings") return Response.json([]);
    consultas.push(`${url.pathname}${url.search}`);
    return Response.json([]);
  };
}

Deno.test("recusa com 403 a varredura de todos os usuarios pedida por JWT", async () => {
  const consultas: string[] = [];
  await withHandler("template-success-notifications", backend(consultas), async (submit) => {
    const resposta = await submit({ checkAll: true }, { Authorization: "Bearer sessao" });
    const corpo = await resposta.json();
    assertEquals(resposta.status, 403);
    assertEquals(corpo.error, "Apenas o agendador pode varrer todos os usuarios");
    assertEquals(consultas, []);
  });
});

Deno.test("usuario comum ve o proprio: ignora o userId do corpo e usa o do JWT", async () => {
  const consultas: string[] = [];
  await withHandler("template-success-notifications", backend(consultas), async (submit) => {
    const resposta = await submit({ userId: OUTRO_USUARIO }, { Authorization: "Bearer sessao" });
    await resposta.json();
    assertEquals(resposta.status, 200);
    assertEquals(consultas.length, 1);
    assertEquals(new URL(`http://x${consultas[0]}`).searchParams.get("id"), `eq.${DONO}`);
  });
});
