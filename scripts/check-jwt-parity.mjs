#!/usr/bin/env node
/**
 * Guarda de paridade: `supabase/config.toml` (verify_jwt) x `NO_JWT_FUNCTIONS`
 * de `scripts/migration/functions/deploy-all.sh` (F/S7, B/R13b).
 *
 * As duas listas dizem a mesma coisa por caminhos diferentes: uma e lida pelo
 * `supabase functions deploy`, a outra pelos scripts de deploy. Quando divergem,
 * a funcao sobe publica por um caminho e protegida pelo outro — e o sintoma so
 * aparece em producao. Esta guarda falha antes do merge.
 *
 * Uso: node scripts/check-jwt-parity.mjs [--root <raiz-do-repo>]   (padrao: diretorio atual)
 * Exit: 0 = listas identicas · 1 = divergencia · 2 = uso/ambiente invalido.
 */
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const CONFIG = "supabase/config.toml";
const DEPLOY = "scripts/migration/functions/deploy-all.sh";

/**
 * Nomes de funcao declarados com `verify_jwt = false` no config.toml.
 * `funcoesDeclaradas` devolve TODOS os `[functions.X]`, para distinguir
 * "protegida explicitamente (verify_jwt = true)" de "esquecida no arquivo".
 */
export function funcoesSemJwtNoConfig(toml) {
  return new Set(
    [...lerBlocos(toml)].filter(([, valor]) => valor === false).map(([nome]) => nome),
  );
}

export function funcoesDeclaradas(toml) {
  return new Set(lerBlocos(toml).keys());
}

/** Map nome -> valor de verify_jwt dentro de cada `[functions.nome]`. */
function lerBlocos(toml) {
  const blocos = new Map();
  let atual = null;
  for (const linha of toml.split("\n")) {
    const cabecalho = linha.match(/^\s*\[functions\.([^\]]+)\]\s*$/);
    if (cabecalho) {
      atual = cabecalho[1].trim();
      continue;
    }
    if (/^\s*#/.test(linha)) continue;
    const ver = linha.match(/^\s*verify_jwt\s*=\s*(true|false)\s*(#.*)?$/);
    if (atual && ver) blocos.set(atual, ver[1] === "true");
  }
  return blocos;
}

/** Itens do array bash `NO_JWT_FUNCTIONS=( ... )` do deploy-all.sh. */
export function funcoesSemJwtNoDeploy(sh) {
  const inicio = sh.search(/^NO_JWT_FUNCTIONS=\(/m);
  if (inicio === -1) throw new Error("NO_JWT_FUNCTIONS=( ... ) nao encontrado em " + DEPLOY);
  const corpo = sh.slice(sh.indexOf("(", inicio) + 1);
  const fim = corpo.indexOf(")");
  if (fim === -1) throw new Error("array NO_JWT_FUNCTIONS sem fechamento em " + DEPLOY);
  return new Set(
    corpo.slice(0, fim)
      .split("\n")
      .map((l) => l.replace(/#.*$/, "").trim())
      .join(" ")
      .split(/\s+/)
      .filter(Boolean),
  );
}

export function comparar(config, deploy) {
  return {
    somenteNoConfig: [...config].filter((n) => !deploy.has(n)).sort(),
    somenteNoDeploy: [...deploy].filter((n) => !config.has(n)).sort(),
  };
}

/** Funcoes com index.ts locais; usada pelo teste para exigir que a lista cubra o disco. */
export function funcoesDoDisco(root) {
  const dir = join(root, "supabase/functions");
  return new Set(
    readdirSync(dir).filter((n) => {
      if (n.startsWith("_") || n === "tests") return false;
      try {
        return statSync(join(dir, n, "index.ts")).isFile();
      } catch {
        return false;
      }
    }),
  );
}

function main(argv) {
  const iRoot = argv.indexOf("--root");
  const root = resolve(iRoot !== -1 && argv[iRoot + 1] ? argv[iRoot + 1] : process.cwd());
  let config, deploy;
  try {
    config = funcoesSemJwtNoConfig(readFileSync(join(root, CONFIG), "utf8"));
    deploy = funcoesSemJwtNoDeploy(readFileSync(join(root, DEPLOY), "utf8"));
  } catch (e) {
    console.error(`check-jwt-parity: ${e.message}`);
    return 2;
  }

  const { somenteNoConfig, somenteNoDeploy } = comparar(config, deploy);
  // Sem bloco [functions.X] o `supabase functions deploy` nao recebe o
  // --no-verify-jwt: a funcao sobe protegida. Com a lista local certa isso e o
  // comportamento desejado (verify_jwt padrao = true), entao so reprova quem
  // aparece em NO_JWT_FUNCTIONS sem bloco — ja coberto por somenteNoConfig.

  let falhou = false;
  if (somenteNoConfig.length) {
    falhou = true;
    console.error(`x em ${CONFIG} mas nao em NO_JWT_FUNCTIONS: ${somenteNoConfig.join(", ")}`);
  }
  if (somenteNoDeploy.length) {
    falhou = true;
    console.error(`x em NO_JWT_FUNCTIONS mas nao em ${CONFIG}: ${somenteNoDeploy.join(", ")}`);
  }  if (falhou) {
    console.error(`   ${CONFIG} e ${DEPLOY} precisam listar exatamente as mesmas funcoes.`);
    return 1;
  }
  console.log(`ok ${config.size} funcoes com verify_jwt = false, listas identicas em ${CONFIG} e ${DEPLOY}`);
  return 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  process.exit(main(process.argv.slice(2)));
}
