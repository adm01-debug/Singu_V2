import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { CLAIM_PREFIX_MINUTES, claimDueRows, releaseClaim } from "./queue-claim.ts";

type Row = { id: string; next_action_at: string | null; status: string };

/**
 * Cliente falso com o CAS do Postgres: cada filtro compara com o estado ATUAL da
 * linha, nao com o snapshot que o chamador recebeu no select.
 * `updates` guarda o patch aplicado em cada linha, na ordem.
 */
function fakeClient(rows: Row[]) {
  const updates: Array<{ id: string; patch: Record<string, unknown> }> = [];

  const apply = (patch: Record<string, unknown>, filters: Record<string, unknown>) => {
    const row = rows.find((r) =>
      Object.entries(filters).every(([key, value]) => (r as unknown as Record<string, unknown>)[key] === value)
    );
    if (!row) return { data: null, error: null };
    Object.assign(row, patch);
    updates.push({ id: row.id, patch });
    return { data: { id: row.id }, error: null };
  };

  const builder = (patch: Record<string, unknown>) => {
    const filters: Record<string, unknown> = {};
    const chain: Record<string, unknown> = {};
    chain.eq = (key: string, value: unknown) => { filters[key] = value; return chain; };
    chain.is = (key: string, value: unknown) => { filters[key] = value; return chain; };
    chain.select = () => ({ maybeSingle: () => Promise.resolve(apply(patch, filters)) });
    // `await builder` sem `.select()` executa o update, como no supabase-js.
    chain.then = (resolve: (v: unknown) => unknown) => Promise.resolve(apply(patch, filters)).then(resolve);
    return chain;
  };

  return {
    updates,
    client: { from: () => ({ update: (patch: Record<string, unknown>) => builder(patch) }) },
  };
}

const vencida = "2026-01-01T00:00:00.000Z";
const novaRow = (id: string): Row => ({ id, next_action_at: vencida, status: "active" });

Deno.test("EF-6: duas execucoes concorrentes nao pegam a mesma linha", async () => {
  const rows = [novaRow("a"), novaRow("b")];
  const fake = fakeClient(rows);
  const supabase = fake.client as never;
  // Cada execucao le o proprio snapshot no select.
  const snapshot1 = structuredClone(rows);
  const snapshot2 = structuredClone(rows);

  assertEquals((await claimDueRows(supabase, "fila", snapshot1)).length, 2);
  assertEquals((await claimDueRows(supabase, "fila", snapshot2)).length, 0);
});

Deno.test("EF-6: claim empurra next_action_at para a janela de prefixo", async () => {
  const rows = [novaRow("a")];
  const fake = fakeClient(rows);
  const antes = Date.now();
  const claimed = await claimDueRows(fake.client as never, "fila", structuredClone(rows));

  const alvo = new Date(claimed[0].next_action_at!).getTime();
  assert(alvo >= antes + (CLAIM_PREFIX_MINUTES - 1) * 60_000, "claim deve empurrar o vencimento");
  assertEquals(rows[0].next_action_at, claimed[0].next_action_at);
});

Deno.test("EF-6: release devolve o claim apenas de quem ficou pendente", async () => {
  const rows = [novaRow("a"), novaRow("b")];
  const fake = fakeClient(rows);
  const claimed = await claimDueRows(fake.client as never, "fila", structuredClone(rows));
  fake.updates.length = 0;

  await releaseClaim(fake.client as never, "fila", claimed, new Set(["a"]));

  assertEquals(fake.updates.length, 1, "so a linha pendente e reescrita");
  assertEquals(fake.updates[0].id, "b");
  assertEquals(rows[1].next_action_at, claimed[1].next_action_at);
  assert(rows[0].next_action_at !== vencida, "linha concluida mantem o claim");
});
