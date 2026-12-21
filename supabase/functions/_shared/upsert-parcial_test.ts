import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { camposAlterados, planejarPatches } from "./upsert-parcial.ts";

// EDGE-033: as rotinas mandavam linhas so com id + o campo alterado para
// upsert(..., { onConflict: "id" }). O Supabase trata isso como INSERT e o
// banco responde 23502 nas NOT NULL sem default.

Deno.test("todo id entra num grupo, sem tocar nas colunas obrigatorias", () => {
  const patches = planejarPatches([
    { id: "r1", status: "sent", sent_at: "2026-01-01" },
    { id: "r2", status: "failed", error_message: "HTTP 400", failed_at: "2026-01-01" },
    { id: "r3", status: "sent", sent_at: "2026-01-01" },
  ]);
  assertEquals(patches.length, 2);
  assertEquals(patches[0].ids, ["r1", "r3"]);
  assertEquals(patches[0].valor, { status: "sent", sent_at: "2026-01-01" });
  assertEquals(patches[1].ids, ["r2"]);
  assertEquals(patches[1].valor, { status: "failed", error_message: "HTTP 400", failed_at: "2026-01-01" });
});

Deno.test("campo opcional indefinido nao entra no update nem separa o grupo", () => {
  const linhas = [
    { id: "a", health_score: 10, lifecycle_stage: "at_risk" },
    { id: "b", health_score: 70, lifecycle_stage: undefined },
  ];
  assertEquals(camposAlterados(linhas[0], ["lifecycle_stage"]), ["health_score", "lifecycle_stage"]);
  assertEquals(camposAlterados(linhas[1], ["lifecycle_stage"]), ["health_score"]);
  const patches = planejarPatches(linhas, ["lifecycle_stage"]);
  assertEquals(patches.length, 2);
  assertEquals("lifecycle_stage" in patches.find((p) => p.ids[0] === "b")!.valor, false);
});

Deno.test("linha sem nenhum campo alem do id e descartada", () => {
  assertEquals(planejarPatches([{ id: "só" }]), []);
});
