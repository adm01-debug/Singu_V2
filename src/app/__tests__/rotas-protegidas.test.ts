import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

/**
 * UX-002 / REV-017: toda rota autenticada precisa passar por uma guarda.
 * `/eventos` ficou aberta sem `<Protected>` (`AppRoutes.tsx:177`).
 *
 * As rotas abaixo sao publicas de proposito — qualquer outra rota sem
 * `<Protected>`, `<Admin>` ou `<Navigate>` reprova este teste.
 */
const ROTAS_PUBLICAS = new Set([
  '/auth',
  '/survey/:token',
  '/lp/:slug',
  '/f/:slug',
  '/lm/:slug',
  '/dr/:token',
  '/signature/:token',
  '/status',
  '/design-system',
  '/reset-password',
  '/sso/callback',
  '*',
]);

const GUARDAS = ['<Protected', '<Admin', '<Navigate'];

function lerRotas(): Array<{ path: string; element: string }> {
  const arquivo = readFileSync(join(process.cwd(), 'src/app/AppRoutes.tsx'), 'utf-8');
  const rotas: Array<{ path: string; element: string }> = [];
  // Junta <Route ... /> quebrado em v?rias linhas (ex.: alias do FX-1) em uma linha s?.
  const linhas: string[] = [];
  for (const linha of arquivo.split('\n')) {
    const anterior = linhas[linhas.length - 1];
    if (anterior !== undefined && anterior.trim().startsWith('<Route') && !anterior.includes('/>')) {
      linhas[linhas.length - 1] = `${anterior.trim()} ${linha.trim()}`;
      continue;
    }
    linhas.push(linha);
  }
  for (const linha of linhas) {
    const m = /<Route\s+path="([^"]+)"\s+element=\{(.*)$/.exec(linha.trim());
    if (m) rotas.push({ path: m[1], element: m[2] });
  }
  return rotas;
}

describe('AppRoutes: guarda de rota', () => {
  const rotas = lerRotas();

  it('encontra as rotas do arquivo', () => {
    expect(rotas.length).toBeGreaterThan(50);
  });

  it('nenhuma rota autenticada fica sem guarda', () => {
    const semGuarda = rotas
      .filter((r) => !ROTAS_PUBLICAS.has(r.path))
      .filter((r) => !GUARDAS.some((g) => r.element.includes(g)))
      .map((r) => r.path);
    expect(semGuarda).toEqual([]);
  });

  it('/eventos esta protegida', () => {
    const eventos = rotas.find((r) => r.path === '/eventos');
    expect(eventos).toBeDefined();
    expect(eventos?.element).toContain('<Protected');
  });
});
