#!/usr/bin/env node
/**
 * Ratchet de m?dulos ?rf?os: impede que o n?mero de m?dulos sem importador cres?a.
 *
 * Uso: node scripts/check-orphan-modules.mjs [--root <repo>] [--update]
 * Exit: 0 = dentro do teto ? 1 = acima do teto ou ?rf?o novo ? 2 = uso/ambiente inv?lido.
 *
 * O baseline guarda a lista exata de ?rf?os aceitos hoje. Remover um ?rf?o nunca quebra o gate
 * (a lista encolhe no pr?ximo --update); criar um novo quebra, para a decis?o ser consciente.
 */
import { execFileSync } from "node:child_process";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const AQUI = dirname(fileURLToPath(import.meta.url));
const BASELINE = join(AQUI, "orphan-modules-baseline.json");

/** L? o baseline: lista de caminhos relativos ? raiz do repo. */
export function lerBaseline(caminho = BASELINE) {
  if (!existsSync(caminho)) return [];
  const dados = JSON.parse(readFileSync(caminho, "utf8"));
  return Array.isArray(dados.orfos) ? dados.orfos : [];
}

/** Compara o estado atual com o baseline. */
export function comparar(atuais, baseline) {
  const aceitos = new Set(baseline);
  const novos = atuais.filter((caminho) => !aceitos.has(caminho));
  return { novos, resolvidos: baseline.filter((caminho) => !atuais.includes(caminho)) };
}

/** Executa o dependency-cruiser e devolve os caminhos marcados como no-orphans. */
export function listarOrfaos(root) {
  let saida = "";
  try {
    saida = execFileSync("npx", ["depcruise", "src", "--config", ".dependency-cruiser.cjs", "--output-type", "err"], {
      cwd: root,
      encoding: "utf8",
      stdio: ["ignore", "pipe", "pipe"],
    });
  } catch (erro) {
    saida = `${erro.stdout ?? ""}${erro.stderr ?? ""}`;
    if (erro.status === 2 || /not found|Cannot find module/.test(saida)) {
      throw new Error(`dependency-cruiser indispon?vel: ${saida.trim().split("\n").slice(-1)[0]}`);
    }
  }
  return saida
    .split("\n")
    .map((linha) => linha.match(/warn no-orphans:\s*(.+)$/))
    .filter(Boolean)
    .map((m) => m[1].trim())
    .sort();
}

function main(argv) {
  const iRoot = argv.indexOf("--root");
  const root = resolve(iRoot >= 0 ? argv[iRoot + 1] : process.cwd());
  if (!existsSync(join(root, ".dependency-cruiser.cjs"))) {
    console.error(`? check-orphan-modules: .dependency-cruiser.cjs n?o existe em ${root}`);
    return 2;
  }
  const atuais = listarOrfaos(root);
  if (argv.includes("--update")) {
    writeFileSync(BASELINE, `${JSON.stringify({ atualizadoEm: new Date().toISOString().slice(0, 10), orfos: atuais }, null, 2)}\n`);
    console.log(`? check-orphan-modules: baseline atualizado com ${atuais.length} ?rf?o(s)`);
    return 0;
  }
  const baseline = lerBaseline();
  const { novos, resolvidos } = comparar(atuais, baseline);
  if (resolvidos.length > 0) {
    console.log(`? ${resolvidos.length} ?rf?o(s) do baseline ganharam consumidor: rode --update para travar o ganho.`);
  }
  if (novos.length > 0) {
    console.error("? check-orphan-modules: m?dulo(s) novo(s) sem importador (conecte ou justifique no baseline):");
    for (const caminho of novos) console.error(`  - ${caminho}`);
    return 1;
  }
  console.log(`? check-orphan-modules: ${atuais.length} ?rf?o(s), nenhum novo (baseline ${baseline.length})`);
  return 0;
}

if (import.meta.url === `file://${process.argv[1]}` || process.argv[1]?.endsWith("check-orphan-modules.mjs")) {
  process.exitCode = main(process.argv.slice(2));
}
