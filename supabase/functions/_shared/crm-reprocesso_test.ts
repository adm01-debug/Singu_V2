import { assertEquals } from "jsr:@std/assert@1";
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import { processarFilaReprocessoCrm } from "./crm-reprocesso.ts";

/** Cliente Supabase falso: só o que o consumidor da fila usa. */
function fakeDb(opts: {
  item: { retry_count: number; max_retries: number };
  contactId?: string | null;
  rpcError?: string;
  reservado?: boolean;
}) {
  const updates: Record<string, unknown>[] = [];
  const rpcs: unknown[] = [];
  const from = (table: string) => {
    let update: Record<string, unknown> | null = null;
    const linha = () => {
      if (table === "crm_automation_logs") {
        return { user_id: "u1", contact_id: opts.contactId === undefined ? "c1" : opts.contactId };
      }
      return { id: "c1" };
    };
    const api = {
      select: () => api,
      eq: () => api,
      in: () => api,
      lte: () => api,
      order: () => api,
      limit: () => api,
      update: (dados: Record<string, unknown>) => {
        update = dados;
        updates.push(dados);
        return api;
      },
      maybeSingle: () => Promise.resolve({ data: linha(), error: null }),
      then: (ok: (v: unknown) => unknown) => {
        const data = update
          ? (opts.reservado === false ? [] : [{ id: "q1" }])
          : [{ id: "q1", log_id: "l1", ...opts.item }];
        return Promise.resolve({ data, error: null }).then(ok);
      },
    };
    return api;
  };
  const rpc = (_nome: string, args: unknown) => {
    rpcs.push(args);
    return Promise.resolve({ error: opts.rpcError ? { message: opts.rpcError } : null });
  };
  return { db: { from, rpc } as unknown as SupabaseClient, updates, rpcs };
}

Deno.test("reprocessa o contato da execução e marca sucesso", async () => {
  const { db, updates, rpcs } = fakeDb({ item: { retry_count: 0, max_retries: 3 } });
  const resumo = await processarFilaReprocessoCrm(db);
  assertEquals(resumo, { processados: 1, sucesso: 1, falha: 0 });
  assertEquals(rpcs, [{ p_contact_id: "c1" }]);
  assertEquals(updates[0].status, "retrying");
  assertEquals(updates[1], { status: "success", last_error: null });
});

Deno.test("falha volta para a fila e vira failed na última tentativa", async () => {
  for (const [retry_count, status] of [[0, "pending"], [2, "failed"]] as const) {
    const { db, updates } = fakeDb({ item: { retry_count, max_retries: 3 }, rpcError: "boom" });
    const resumo = await processarFilaReprocessoCrm(db);
    assertEquals(resumo.falha, 1);
    assertEquals(updates[1], { status, last_error: "boom" });
  }
});

Deno.test("sem contato não chama o cálculo", async () => {
  const { db, updates, rpcs } = fakeDb({ item: { retry_count: 0, max_retries: 3 }, contactId: null });
  await processarFilaReprocessoCrm(db);
  assertEquals(rpcs, []);
  assertEquals(updates[1].last_error, "Execução sem contato vinculado");
});

Deno.test("item reservado por outra invocação é ignorado", async () => {
  const { db, rpcs } = fakeDb({ item: { retry_count: 0, max_retries: 3 }, reservado: false });
  const resumo = await processarFilaReprocessoCrm(db);
  assertEquals(resumo.processados, 0);
  assertEquals(rpcs, []);
});
