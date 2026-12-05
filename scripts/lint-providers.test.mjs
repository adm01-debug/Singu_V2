import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { createRequire } from 'node:module';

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

test('reprova NavigationStackProvider fora do AuthProvider', () => {
  const raiz = repoFalso(INVALIDO);
  assert.equal(main([ '--root', raiz]), 1);
});

test('reprova quando nenhum provider obrigatorio aparece na arvore', () => {
  const raiz = repoFalso('export default function App() { return <Rota />; }');
  assert.equal(main([ '--root', raiz]), 1);
});
