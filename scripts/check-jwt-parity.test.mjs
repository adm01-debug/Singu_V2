/**
 * Tests for scripts/check-jwt-parity.mjs (F/S7, B/R13b).
 * Roda contra fixtures temporarias para nao depender do repo real.
 *
 * Run with: node --test scripts/check-jwt-parity.test.mjs
 */
import test from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, writeFileSync, rmSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import {
  comparar,
  funcoesDoDisco,
  funcoesSemJwtNoConfig,
  funcoesSemJwtNoDeploy,
} from "./check-jwt-parity.mjs";

const REPO_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const SCRIPT = join(REPO_ROOT, "scripts/check-jwt-parity.mjs");
const FUNCOES_REAIS = funcoesDoDisco(REPO_ROOT);

function rodar(fixture) {
  const dir = mkdtempSync(join(tmpdir(), "jwt-parity-"));
  try {
    for (const [rel, content] of Object.entries(fixture)) {
      const full = join(dir, rel);
      mkdirSync(dirname(full), { recursive: true });
      writeFileSync(full, content, "utf8");
    }
    const res = spawnSync("node", [SCRIPT], { cwd: dir, encoding: "utf8" });
    return { code: res.status, stdout: res.stdout, stderr: res.stderr };
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

const TOML = (nomes) => nomes.map((n) => `[functions.${n}]\nverify_jwt = false\n`).join("\n");
const SH = (nomes) => `NO_JWT_FUNCTIONS=(\n  ${nomes.join(" ")}\n)\n`;
const FUNCOES = Object.fromEntries(
  ["a", "b"].map((n) => [`supabase/functions/${n}/index.ts`, "export {};\n"]),
);

test("listas iguais passam (exit 0)", () => {
  const r = rodar({
    "supabase/config.toml": TOML(["a", "b"]),
    "scripts/migration/functions/deploy-all.sh": SH(["a", "b"]),
    ...FUNCOES,
  });
  assert.equal(r.code, 0, r.stderr);
  assert.match(r.stdout, /listas identicas/);
});

test("funcao publica no config sem estar no deploy reprova", () => {
  const r = rodar({
    "supabase/config.toml": TOML(["a", "b"]),
    "scripts/migration/functions/deploy-all.sh": SH(["a"]),
    ...FUNCOES,
  });
  assert.equal(r.code, 1);
  assert.match(r.stderr, /em supabase\/config\.toml mas nao em NO_JWT_FUNCTIONS: b/);
});

test("funcao publica no deploy sem estar no config reprova", () => {
  const r = rodar({
    "supabase/config.toml": TOML(["a"]),
    "scripts/migration/functions/deploy-all.sh": SH(["a", "b"]),
    ...FUNCOES,
  });
  assert.equal(r.code, 1);
  assert.match(r.stderr, /nao em supabase\/config\.toml: b/);
});

test("verify_jwt = true no config nao entra na lista de publicas", () => {
  const config = funcoesSemJwtNoConfig("[functions.a]\nverify_jwt = false\n[functions.b]\nverify_jwt = true\n");
  assert.deepEqual([...config], ["a"]);
});

test("linha comentada com verify_jwt = false e ignorada", () => {
  const config = funcoesSemJwtNoConfig("[functions.a]\n# verify_jwt = false\n");
  assert.equal(config.size, 0);
});

test("comentario dentro do array do deploy nao vira nome de funcao", () => {
  const nomes = funcoesSemJwtNoDeploy("NO_JWT_FUNCTIONS=(\n  a  # webhook\n  b\n)\n");
  assert.deepEqual([...nomes].sort(), ["a", "b"]);
});

test("deploy-all.sh sem NO_JWT_FUNCTIONS e erro de ambiente (exit 2)", () => {
  const r = rodar({
    "supabase/config.toml": TOML(["a"]),
    "scripts/migration/functions/deploy-all.sh": "# vazio\n",
    ...FUNCOES,
  });
  assert.equal(r.code, 2);
});

test("comparar separa os dois lados", () => {
  const r = comparar(new Set(["a", "x"]), new Set(["a", "y"]));
  assert.deepEqual(r.somenteNoConfig, ["x"]);
  assert.deepEqual(r.somenteNoDeploy, ["y"]);
});

test("repo real: config.toml e deploy-all.sh estao em paridade", () => {
  const config = funcoesSemJwtNoConfig(readFileSync(join(REPO_ROOT, "supabase/config.toml"), "utf8"));
  const deploy = funcoesSemJwtNoDeploy(
    readFileSync(join(REPO_ROOT, "scripts/migration/functions/deploy-all.sh"), "utf8"),
  );
  assert.deepEqual(comparar(config, deploy), { somenteNoConfig: [], somenteNoDeploy: [] });
  for (const nome of deploy) {
    assert.ok(FUNCOES_REAIS.has(nome), `${nome} esta na lista de deploy mas nao tem index.ts`);
  }
  assert.ok(config.size > 0);
});
