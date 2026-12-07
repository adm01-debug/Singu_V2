import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { comparar, lerBaseline } from "./check-orphan-modules.mjs";

describe("check-orphan-modules", () => {
  it("baseline versionado e uma lista de caminhos", () => {
    const baseline = lerBaseline();
    assert.ok(Array.isArray(baseline));
    assert.ok(baseline.every((item) => typeof item === "string" && item.startsWith("src/")));
  });

  it("acusa modulo novo sem importador", () => {
    const { novos } = comparar(["src/a.ts", "src/b.ts"], ["src/a.ts"]);
    assert.deepEqual(novos, ["src/b.ts"]);
  });

  it("nao acusa quando o orfao antigo ganhou consumidor", () => {
    const { novos, resolvidos } = comparar(["src/a.ts"], ["src/a.ts", "src/b.ts"]);
    assert.deepEqual(novos, []);
    assert.deepEqual(resolvidos, ["src/b.ts"]);
  });

  it("baseline vazio aceita o estado atual como primeiro snapshot", () => {
    assert.deepEqual(comparar(["src/a.ts"], []).novos, ["src/a.ts"]);
  });
});
