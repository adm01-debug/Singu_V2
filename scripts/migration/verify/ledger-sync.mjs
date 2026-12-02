#!/usr/bin/env node
// Guarda de sincronia do ledger de migrations.
//
// Compara as versoes dos arquivos em supabase/migrations/ com as linhas de
// supabase_migrations.schema_migrations no banco apontado pelas variaveis PG*.
// Sai com 1 se houver divergencia em qualquer direcao:
//   - versao no banco sem arquivo no repo  -> "supabase db push"/Preview quebram
//   - arquivo no repo sem versao no banco  -> "db push" tentaria reaplicar DDL/DML
// Sem PGHOST, apenas avisa e sai 0 (mesma convencao de tests/rls/run.sh).
import { execFileSync } from 'node:child_process';
import { readdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

if (!process.env.PGHOST) {
  console.log('::warning::PGHOST nao definido — pulando guarda de ledger');
  process.exit(0);
}

const raiz = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');
const arquivos = readdirSync(`${raiz}/supabase/migrations`).filter((f) => f.endsWith('.sql'));
const noRepo = new Set(arquivos.map((f) => f.split('_')[0]));

const saida = execFileSync('psql', [
  '-X', '-q', '-At', '-v', 'ON_ERROR_STOP=1',
  '-c', 'SELECT version FROM supabase_migrations.schema_migrations ORDER BY version',
], { encoding: 'utf8' });
const noBanco = new Set(saida.split('\n').map((l) => l.trim()).filter(Boolean));

const soNoBanco = [...noBanco].filter((v) => !noRepo.has(v)).sort();
const soNoRepo = [...noRepo].filter((v) => !noBanco.has(v)).sort();

console.log(`arquivos: ${noRepo.size} — linhas no ledger: ${noBanco.size}`);
if (soNoBanco.length) {
  console.log(`::error::${soNoBanco.length} versao(oes) no ledger sem arquivo no repositorio:`);
  for (const v of soNoBanco) console.log(`  • ${v}`);
}
if (soNoRepo.length) {
  console.log(`::error::${soNoRepo.length} migration(s) no repositorio fora do ledger:`);
  for (const v of soNoRepo) console.log(`  • ${v}`);
  console.log('Reconcilie com: supabase migration repair --status applied <versao>');
}
if (soNoBanco.length || soNoRepo.length) process.exit(1);
console.log('✅ ledger e repositorio batem');
