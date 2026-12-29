import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { createRequire } from 'node:module';
import childProcess from 'node:child_process';

const require = createRequire(import.meta.url);
const { main } = require('./lint-providers.cjs');

function repoFalso(fonte) {
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'providers-'));
  fs.mkdirSync(path.join(raiz, 'src'));
  fs.writeFileSync(path.join(raiz, 'src', 'App.tsx'), fonte);
  return raiz;
}

const VALIDO = `
export default function App() {
  return (
    <BrowserRouter>
      <QueryClientProvider>
        <AuthProvider>
          <NavigationStackProvider>
            <EasterEggsProvider><Rota /></EasterEggsProvider>
          </NavigationStackProvider>
        </AuthProvider>
      </QueryClientProvider>
    </BrowserRouter>
  );
}`;

const INVALIDO = `
export default function App() {
  return (
    <NavigationStackProvider>
      <AuthProvider><Rota /></AuthProvider>
    </NavigationStackProvider>
  );
}`;

test('aprova arvore com providers na ordem correta', () => {
  const raiz = repoFalso(VALIDO);
  assert.equal(main([ '--root', raiz]), 0);
});

// Regressao 26/12: sem --root o script usava `path.join(__dirname, '..')` como raiz.
// Num checkout comum isso coincide com o cwd; num checkout que mora dentro de outro
// projeto (worktree de agente) nao coincide, e toda PR falhava em
// "App.tsx nao encontrado". A raiz tem de ser o cwd de `npm run`.
// Fixture: <tmp>/fora/scripts/lint-providers.cjs rodando com cwd=<tmp>/fora/work.
// O src/App.tsx so existe em cwd. __dirname/.. = <tmp>/fora, sem src.
test('sem --root usa o cwd, nao o diretorio pai do script', () => {
  const fora = fs.mkdtempSync(path.join(os.tmpdir(), 'providers-cwd-'));
  const work = path.join(fora, 'work');
  fs.mkdirSync(path.join(work, 'src'), { recursive: true });
  fs.writeFileSync(path.join(work, 'src', 'App.tsx'), VALIDO);
  fs.mkdirSync(path.join(fora, 'scripts'));
  fs.copyFileSync(new URL('./lint-providers.cjs', import.meta.url),
    path.join(fora, 'scripts', 'lint-providers.cjs'));

  const saida = childProcess.spawnSync(process.execPath, [path.join(fora, 'scripts', 'lint-providers.cjs')],
    { cwd: work, encoding: 'utf8' });
  assert.equal(saida.status, 0, saida.stderr + saida.stdout);
});

test('reprova NavigationStackProvider fora do AuthProvider', () => {
  const raiz = repoFalso(INVALIDO);
  assert.equal(main([ '--root', raiz]), 1);
});

test('reprova quando nenhum provider obrigatorio aparece na arvore', () => {
  const raiz = repoFalso('export default function App() { return <Rota />; }');
  assert.equal(main([ '--root', raiz]), 1);
});

// Regressao 26/12: sem --root o script usava `path.join(__dirname, '..')` como raiz.
// Num checkout comum isso coincide com o cwd; num checkout que mora dentro de outro
// projeto (worktree de agente) nao coincide, e toda PR falhava em
// "App.tsx nao encontrado". A raiz tem de ser o cwd de `npm run`.
// Fixture: <tmp>/fora/scripts/lint-providers.cjs rodando com cwd=<tmp>/fora/work.
// O src/App.tsx so existe em cwd. __dirname/.. = <tmp>/fora, sem src.
test('sem --root usa o cwd, nao o diretorio pai do script', () => {
  const fora = fs.mkdtempSync(path.join(os.tmpdir(), 'providers-cwd-'));
  const work = path.join(fora, 'work');
  fs.mkdirSync(path.join(work, 'src'), { recursive: true });
  fs.writeFileSync(path.join(work, 'src', 'App.tsx'), VALIDO);
  fs.mkdirSync(path.join(fora, 'scripts'));
  fs.copyFileSync(new URL('./lint-providers.cjs', import.meta.url),
    path.join(fora, 'scripts', 'lint-providers.cjs'));

  const saida = childProcess.spawnSync(process.execPath, [path.join(fora, 'scripts', 'lint-providers.cjs')],
    { cwd: work, encoding: 'utf8' });
  assert.equal(saida.status, 0, saida.stderr + saida.stdout);
});
