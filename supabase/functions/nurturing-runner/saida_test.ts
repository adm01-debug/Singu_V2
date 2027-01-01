import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

// Quem disse PARAR não recebe: o passo é pulado, com o motivo, e os outros contatos seguem (migration 20270101210000).
const linha = (id: string) => ({ id, user_id: "u", workflow_id: "w", contact_id: id, current_step: 0, context: { origem: "x" }, next_action_at: "2026-01-01T00:00:00.000Z" });

async function rodar(resposta: () => Response) {
  const enviados: string[] = [];
  const gravados: Record<string, unknown>[] = [];
  let corpo: Record<string, unknown> = {};
  await withHandler("nurturing-runner", async (req) => {
    const url = new URL(req.url);
    const tabela = url.pathname.split("/").pop();
    if (url.pathname.startsWith("/evo/")) {
      enviados.push((await req.json()).number);
      return Response.json({ key: { id: "msg" } });
    }
    if (tabela === "contatos_bloqueados_para_envio") {
      const { p_canal } = await req.json();
      return p_canal === "whatsapp" ? resposta() : Response.json([]);
    }
    if (tabela === "nurturing_executions") {
      if (req.method === "GET") return Response.json([linha("parou"), linha("segue")]);
      const dados = await req.json();
      gravados.push(...(Array.isArray(dados) ? dados : [dados]));
      return Response.json(req.headers.get("accept")?.includes("vnd.pgrst.object") ? { id: "x" } : [{ id: "x" }]);
    }
    if (tabela === "nurturing_workflows") return Response.json([{ id: "w", steps: [{ type: "whatsapp", content: "oi" }, { type: "wait" }] }]);
    if (tabela === "contact_phones") return Response.json([{ contact_id: "parou", numero_normalizado: "5511900000001" }, { contact_id: "segue", numero_normalizado: "5511900000002" }]);
    await req.body?.cancel();
    return Response.json([]);
  }, async (submit) => {
    corpo = await (await submit({}, { "x-cron-secret": "cron-teste" })).json();
  }, false, (base) => ({ EVOLUTION_API_URL: `${base}/evo`, EVOLUTION_API_KEY: "evo-teste" }));
  return { enviados, gravados, corpo };
}

Deno.test("nutrição: quem disse PARAR não recebe, e o passo fica anotado", async () => {
  const { enviados, gravados, corpo } = await rodar(() => Response.json([{ contact_id: "parou", motivo: "saiu_deste_canal" }]));
  assertEquals(enviados, ["5511900000002"]);
  assertEquals((corpo.stats as { advanced: number }).advanced, 2);
  const parou = gravados.find((g) => (g.context as Record<string, unknown>)?.motivo_nao_enviado);
  assertEquals(parou?.context, { origem: "x", passo_nao_enviado: 0, motivo_nao_enviado: "saiu_deste_canal" });
});

Deno.test("nutrição: sem saber quem pode receber, ninguém recebe", async () => {
  const { enviados, gravados } = await rodar(() => Response.json({ message: "fora" }, { status: 500 }));
  assertEquals(enviados, []);
  // só a reserva da vez: ninguém avança, e a próxima rodada tenta de novo
  assertEquals(gravados.flatMap((g) => Object.keys(g)).filter((k) => k !== "next_action_at"), []);
});
