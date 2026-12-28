import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { ehFalhaDeConfirmacao, pausarExecucoes } from "./index.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

// MARK-028: o passo de e-mail diz "não confirmado" (com acento) e a pausa comparava
// a grafia sem acento, então a execução voltava a ser retentada a cada tick.

Deno.test("reconhece a falha de confirmacao com e sem acento", () => {
  assertEquals(ehFalhaDeConfirmacao("Envio transacional não confirmado pelo provedor"), true);
  assertEquals(ehFalhaDeConfirmacao("Envio de WhatsApp nao confirmado pelo provedor: timeout"), true);
  assertEquals(ehFalhaDeConfirmacao("EVOLUTION_API_URL/EVOLUTION_API_KEY ausentes: envio de WhatsApp nao confirmado"), true);
});

Deno.test("nao confunde outras falhas com falta de confirmacao", () => {
  assertEquals(ehFalhaDeConfirmacao("Contato sem email"), false);
  assertEquals(ehFalhaDeConfirmacao("send-transactional-email não disponível (NOT_FOUND)"), false);
});

Deno.test("pausa atualiza so status e error_message de cada execucao", async () => {
  const chamadas: Array<{ tabela: string; valores: unknown; id?: string }> = [];
  let idAtual: string | undefined;
  const supabase = {
    from(tabela: string) {
      const registro: { tabela: string; valores: unknown; id?: string } = { tabela, valores: null };
      chamadas.push(registro);
      const construtor = {
        update(valores: unknown) {
          registro.valores = valores;
          return construtor;
        },
        eq(_coluna: string, valor: string) {
          registro.id = valor;
          idAtual = valor;
          return Promise.resolve({ error: null });
        },
      };
      return construtor;
    },
  };

  await pausarExecucoes(supabase as never, [
    { id: "exec-1", status: "paused", error_message: "Envio transacional não confirmado pelo provedor" },
    { id: "exec-2", status: "paused", error_message: "Contato sem telefone para envio no nurturing" },
  ]);

  assertEquals(chamadas.map(c => c.id), ["exec-1", "exec-2"]);
  assertEquals(chamadas.map(c => c.tabela), ["nurturing_executions", "nurturing_executions"]);
  // Nada de user_id/contact_id/current_step: um upsert de linha parcial estouraria as NOT NULL.
  assertEquals(Object.keys(chamadas[0].valores as object).sort(), ["error_message", "status"]);
  assertEquals(idAtual, "exec-2");
});

Deno.test("pausa sem execucoes nao chama o banco", async () => {
  let chamou = false;
  const supabase = { from() { chamou = true; return {} as never; } };
  await pausarExecucoes(supabase as never, []);
  assertEquals(chamou, false);
});

// B18: `whatsapp_sent_step` só era gravado no flush do lote; morrer no meio reenviava a mensagem.
Deno.test("whatsapp: grava o passo enviado antes de seguir o lote e nao reenvia o ja gravado", async () => {
  const eventos: string[] = [];
  const execucao = (id: string, context: Record<string, unknown>) => ({
    id, user_id: "u", workflow_id: "w", contact_id: id, current_step: 0, context,
    next_action_at: "2026-01-01T00:00:00.000Z",
  });
  const linhas = [execucao("e1", {}), execucao("e2", {}), execucao("e3", { whatsapp_sent_step: 0 })];

  await withHandler("nurturing-runner", async (req) => {
    const url = new URL(req.url);
    const tabela = url.pathname.split("/").pop();
    const id = url.searchParams.get("id")?.replace("eq.", "") ?? "";
    if (url.pathname.startsWith("/evo/")) {
      const { number } = await req.json();
      eventos.push(`envia:${number}`);
      return Response.json({ key: { id: `msg-${number}` } });
    }
    if (tabela === "nurturing_executions") {
      if (req.method === "GET") return Response.json(linhas);
      const corpo = await req.json();
      if (req.method === "PATCH" && "context" in corpo) {
        eventos.push(`grava:${id}:${corpo.context.whatsapp_sent_step}`);
      }
      if (req.method === "POST") eventos.push("flush");
      const unico = req.headers.get("accept")?.includes("vnd.pgrst.object");
      return Response.json(unico ? { id } : [{ id }]);
    }
    if (tabela === "nurturing_workflows") {
      return Response.json([{ id: "w", steps: [{ type: "whatsapp", content: "oi" }, { type: "wait" }] }]);
    }
    if (tabela === "contact_phones") {
      return Response.json(linhas.map((l, i) => ({ contact_id: l.contact_id, numero_normalizado: `55119${i + 1}` })));
    }
    await req.body?.cancel();
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals((await res.json()).stats, { processed: 3, advanced: 3, completed: 0, failed: 0 });
  }, false, (base) => ({ EVOLUTION_API_URL: `${base}/evo`, EVOLUTION_API_KEY: "evo-teste" }));

  assertEquals(eventos, ["envia:551191", "grava:e1:0", "envia:551192", "grava:e2:0", "flush"]);
});
