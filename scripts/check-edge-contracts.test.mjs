/**
 * Testes de scripts/check-edge-contracts.mjs — a trava que impede edge function
 * nova de subir lendo corpo de requisição sem validar payload.
 *
 * Cada caso roda contra uma árvore de arquivos temporária, então o repositório
 * real não é tocado.
 *
 * Rodar: node --test scripts/check-edge-contracts.test.mjs
 */
import test from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const REPO_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const SCRIPT = join(REPO_ROOT, "scripts", "check-edge-contracts.mjs");

function rodar(fixture) {
  const dir = mkdtempSync(join(tmpdir(), "edge-contratos-"));
  try {
    mkdirSync(join(dir, "supabase", "functions"), { recursive: true });
    for (const [rel, content] of Object.entries(fixture)) {
      const full = join(dir, rel);
      mkdirSync(dirname(full), { recursive: true });
      writeFileSync(full, content, "utf8");
    }
    const res = spawnSync("node", [SCRIPT, "--json"], { cwd: dir, encoding: "utf8" });
    return {
      code: res.status,
      relatorio: res.stdout.trim() ? JSON.parse(res.stdout) : null,
      stderr: res.stderr,
    };
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

const SEM_CORPO = `import { requireCronSecret } from "../_shared/auth.ts";
Deno.serve(async (req) => { await requireCronSecret(req); return Response.json({ ok: true }); });`;

const COM_CORPO_SEM_VALIDACAO = `import { guardBody } from "../_shared/auth.ts";
Deno.serve(async (req) => {
  const { body } = await guardBody(req);
  return Response.json({ recebido: body.algo });
});`;

const COM_CORPO_E_VALIDATE = `import { guardBody } from "../_shared/auth.ts";
import { validateAll } from "../_shared/validate.ts";
Deno.serve(async (req) => {
  const { body } = await guardBody(req);
  const r = validateAll(body, { algo: { type: 'string', required: true } });
  return Response.json({ ok: r.ok });
});`;

const COM_CORPO_E_ZOD = `import { z } from "npm:zod@3.23.8";
Deno.serve(async (req) => {
  const body = await req.json();
  const parsed = z.object({ algo: z.string() }).safeParse(body);
  return Response.json({ ok: parsed.success });
});`;

test("aprova função que não lê corpo de requisição", () => {
  const { code, relatorio } = rodar({ "supabase/functions/gatilho-cron/index.ts": SEM_CORPO });
  assert.equal(code, 0);
  assert.equal(relatorio.comCorpo, 0);
  assert.deepEqual(relatorio.semValidacao, []);
});

test("reprova função que lê corpo e não valida", () => {
  const { code, relatorio } = rodar({ "supabase/functions/sem-contrato/index.ts": COM_CORPO_SEM_VALIDACAO });
  assert.equal(code, 1);
  assert.deepEqual(relatorio.semValidacao, ["sem-contrato"]);
});

test("aprova validação pelo validador próprio e pelo Zod", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/com-validate/index.ts": COM_CORPO_E_VALIDATE,
    "supabase/functions/com-zod/index.ts": COM_CORPO_E_ZOD,
  });
  assert.equal(code, 0, relatorio && JSON.stringify(relatorio.semValidacao));
  assert.equal(relatorio.comCorpo, 2);
  assert.equal(relatorio.validados, 2);
});

test("aceita schema declarado em módulo irmão da mesma pasta", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/com-irmao/index.ts": `import { guardBody } from "../_shared/auth.ts";
import { Schema } from "./payload.ts";
Deno.serve(async (req) => { const { body } = await guardBody(req); return Response.json(Schema.safeParse(body)); });`,
    "supabase/functions/com-irmao/payload.ts": `import { z } from "npm:zod@3.23.8";
export const Schema = z.object({ algo: z.string() });`,
  });
  assert.equal(code, 0);
  assert.equal(relatorio.validados, 1);
});

test("não conta schema que só existe no arquivo de teste", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/so-no-teste/index.ts": COM_CORPO_SEM_VALIDACAO,
    "supabase/functions/so-no-teste/index_test.ts": `import { z } from "npm:zod@3.23.8";
const Schema = z.object({ algo: z.string() });`,
  });
  assert.equal(code, 1, "teste com schema não vale como validação do handler");
  assert.deepEqual(relatorio.semValidacao, ["so-no-teste"]);
});

test("isenção com motivo escrito libera a função", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/legado/index.ts": COM_CORPO_SEM_VALIDACAO,
    "scripts/edge-contracts-allowlist.json": JSON.stringify({
      isentos: [{ nome: "legado", motivo: "Proxy que repassa o corpo cru ao Bitrix sem ler campo algum; contrato e do destino." }],
    }),
  });
  assert.equal(code, 0);
  assert.deepEqual(relatorio.semValidacao, []);
  assert.deepEqual(relatorio.isentos, ["legado"]);
});

test("isenção sem motivo escrito falha mesmo assim", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/legado/index.ts": COM_CORPO_SEM_VALIDACAO,
    "scripts/edge-contracts-allowlist.json": JSON.stringify({ isentos: [{ nome: "legado", motivo: "legado" }] }),
  });
  assert.equal(code, 1);
  assert.equal(relatorio.errosAllowlist.length, 1);
  assert.match(relatorio.errosAllowlist[0], /sem motivo escrito/);
});

test("isenção que deixou de ser necessária falha para forçar a limpeza", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/ja-valida/index.ts": COM_CORPO_E_VALIDATE,
    "scripts/edge-contracts-allowlist.json": JSON.stringify({
      isentos: [{ nome: "ja-valida", motivo: "Motivo antigo que ficou para tras depois que a funcao passou a validar." }],
    }),
  });
  assert.equal(code, 1);
  assert.deepEqual(relatorio.isentosOciosos, ["ja-valida"]);
});

test("allowlist ilegível é reportada em vez de ignorada", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/sem-contrato/index.ts": COM_CORPO_SEM_VALIDACAO,
    "scripts/edge-contracts-allowlist.json": "{ isso nao e json",
  });
  assert.equal(code, 1);
  assert.match(relatorio.errosAllowlist[0], /ilegível/);
});

test("pasta _shared e pasta sem index.ts ficam de fora da contagem", () => {
  const { code, relatorio } = rodar({
    "supabase/functions/_shared/auth.ts": "export const x = 1;",
    "supabase/functions/so-doc/README.md": "sem index",
    "supabase/functions/ok/index.ts": SEM_CORPO,
  });
  assert.equal(code, 0);
  assert.equal(relatorio.total, 1);
});

test("o repositório de verdade passa na trava", () => {
  const res = spawnSync("node", [SCRIPT], { cwd: REPO_ROOT, encoding: "utf8" });
  assert.equal(res.status, 0, `${res.stdout}\n${res.stderr}`);
});
