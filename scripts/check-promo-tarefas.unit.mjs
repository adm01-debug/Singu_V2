import assert from 'node:assert/strict';
import path from 'node:path';
import test from 'node:test';
import { conferir } from './check-promo-tarefas.mjs';

// A guarda vendor roda no ci.yml a cada PR; aqui a suite confere que o estado
// versionado continua intacto (lock do vendor-sync x arquivos copiados).
const RAIZ = path.resolve(import.meta.dirname, '..');

test('a copia vendor do promo-tarefas esta intacta', () => {
  assert.deepEqual(conferir(RAIZ), []);
});

test('conferir acusa raiz sem o lock', () => {
  const problemas = conferir(path.join(RAIZ, 'supabase'));
  assert.equal(problemas.length, 1);
  assert.match(problemas[0], /não encontrado/);
});
