import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { ehFalhaDeConfirmacao, pausarExecucoes } from "./index.ts";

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
