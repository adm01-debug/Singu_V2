#!/usr/bin/env node
/**
 * check-edge-contracts.mjs — trava de CI: nenhuma edge function que lê corpo de
 * requisição pode ficar sem validação de payload.
 *
 * Por que existe: o sistema tem mais de 120 edge functions e novas entram toda
 * semana. Sem uma trava, uma função nova sobe lendo `body.algo` direto, sem
 * schema — e payload torto vira 500 em produção em vez de 422 com a lista de
 * campos. Este script olha o código de verdade (não o nome do arquivo) e falha
 * quando acha endpoint que lê corpo e não valida.
 *
 * Como classifica cada função (index.ts + módulos irmãos da mesma pasta):
 *   - lê corpo:  `guardBody(`, `req.json()`, `request.json()`
 *   - valida:    importa `_shared/validate.ts` (validate/validateAll),
 *                importa `_shared/zod-contract.ts` (parseContract),
 *                ou declara schema Zod (`z.object(`, `.safeParse(`)
 *
 * Isenções ficam em `scripts/edge-contracts-allowlist.json`, cada uma com
 * motivo escrito. Isenção sem motivo também falha.
 *
 * Uso:  node scripts/check-edge-contracts.mjs [--root .] [--json]
 * Saída: 0 = tudo coberto; 1 = há endpoint sem validação ou isenção inválida.
 */
import { readFileSync, readdirSync, statSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const LE_CORPO = [
  /\bguardBody\s*\(/,
  /\breq\s*\.\s*json\s*\(/,
  /\brequest\s*\.\s*json\s*\(/,
];

const VALIDA = [
  /_shared\/validate\.ts/,
  /_shared\/zod-contract\.ts/,
  /\bvalidateAll\s*\(/,
  /\bparseContract\s*\(/,
  /\bz\s*\.\s*object\s*\(/,
  /\.safeParse\s*\(/,
];

/** Lê os .ts da pasta da função (index.ts e irmãos), ignorando testes. */
export function lerFontes(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir)
    .filter((f) => f.endsWith('.ts') && !/_test\.ts$|\.test\.ts$/.test(f))
    .map((f) => ({ arquivo: f, texto: readFileSync(join(dir, f), 'utf8') }));
}

/** Classifica uma função a partir das suas fontes. */
export function classificar(nome, fontes) {
  const texto = fontes.map((f) => f.texto).join('\n');
  const leCorpo = LE_CORPO.some((re) => re.test(texto));
  const valida = VALIDA.some((re) => re.test(texto));
  return { nome, leCorpo, valida, arquivos: fontes.map((f) => f.arquivo) };
}

/** Lê a allowlist; devolve { isentos: Map<nome, motivo>, erros: string[] }. */
export function lerAllowlist(caminho) {
  const isentos = new Map();
  const erros = [];
  if (!existsSync(caminho)) return { isentos, erros };
  let bruto;
  try {
    bruto = JSON.parse(readFileSync(caminho, 'utf8'));
  } catch (e) {
    return { isentos, erros: [`allowlist ilegível: ${e.message}`] };
  }
  const itens = Array.isArray(bruto?.isentos) ? bruto.isentos : [];
  for (const item of itens) {
    if (!item?.nome) {
      erros.push('item da allowlist sem "nome"');
      continue;
    }
    const motivo = typeof item.motivo === 'string' ? item.motivo.trim() : '';
    if (motivo.length < 20) {
      erros.push(`isenção de "${item.nome}" sem motivo escrito (mínimo 20 caracteres)`);
      continue;
    }
    isentos.set(item.nome, motivo);
  }
  return { isentos, erros };
}

/** Varre todas as funções e devolve o relatório. */
export function auditar(root) {
  const base = join(root, 'supabase', 'functions');
  const nomes = readdirSync(base)
    .filter((n) => n !== '_shared' && statSync(join(base, n)).isDirectory())
    .filter((n) => existsSync(join(base, n, 'index.ts')))
    .sort();

  const { isentos, erros } = lerAllowlist(join(root, 'scripts', 'edge-contracts-allowlist.json'));
  const funcoes = nomes.map((n) => classificar(n, lerFontes(join(base, n))));

  const semValidacao = funcoes.filter((f) => f.leCorpo && !f.valida && !isentos.has(f.nome));
  const isentosOciosos = [...isentos.keys()].filter((n) => {
    const f = funcoes.find((x) => x.nome === n);
    return !f || !f.leCorpo || f.valida;
  });

  return {
    total: funcoes.length,
    comCorpo: funcoes.filter((f) => f.leCorpo).length,
    validados: funcoes.filter((f) => f.leCorpo && f.valida).length,
    semValidacao: semValidacao.map((f) => f.nome),
    isentos: [...isentos.keys()],
    isentosOciosos,
    errosAllowlist: erros,
  };
}

function main(argv) {
  const rootIdx = argv.indexOf('--root');
  const root = rootIdx >= 0 ? argv[rootIdx + 1] : '.';
  const rel = auditar(root);

  if (argv.includes('--json')) {
    console.log(JSON.stringify(rel, null, 2));
  } else {
    console.log(`Edge functions: ${rel.total} | leem corpo: ${rel.comCorpo} | com validação: ${rel.validados} | isentas: ${rel.isentos.length}`);
    for (const nome of rel.semValidacao) {
      console.error(`FALHA  ${nome}: lê corpo de requisição e não valida o payload.`);
    }
    for (const erro of rel.errosAllowlist) {
      console.error(`FALHA  allowlist: ${erro}`);
    }
    for (const nome of rel.isentosOciosos) {
      console.error(`FALHA  allowlist: isenção de "${nome}" não é mais necessária — remova a entrada.`);
    }
  }

  const falhou = rel.semValidacao.length > 0 || rel.errosAllowlist.length > 0 || rel.isentosOciosos.length > 0;
  if (falhou) {
    console.error('\nCorrija validando o payload (validateAll + jsonValidationError, ou parseContract com schema Zod) ou registrando a isenção com motivo em scripts/edge-contracts-allowlist.json.');
  }
  return falhou ? 1 : 0;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  process.exit(main(process.argv.slice(2)));
}

export { main };
