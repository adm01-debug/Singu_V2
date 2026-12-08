import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { getPageTitle } from '@/components/layout/pageTitles';

/**
 * UX-001: toda rota autenticada tem de renderizar o shell (AppLayout) — pela
 * rota-pai `<AppShell />` em AppRoutes.tsx ou pela própria página.
 *
 * E só por um dos dois: dois AppLayout = dois SidebarProvider, duas sidebars e
 * dois NotificationCenter. É esta asserção que deixa seguro mover uma página
 * para dentro da rota-pai depois de tirar o wrapper dela.
 */
const RAIZ = process.cwd();

/** Públicas de propósito (mesma lista de rotas-protegidas.test.ts). */
const ROTAS_PUBLICAS = new Set([
  '/auth', '/survey/:token', '/lp/:slug', '/f/:slug', '/lm/:slug', '/dr/:token',
  '/signature/:token', '/status', '/design-system', '/reset-password', '/sso/callback', '*',
]);

/** Autenticadas que ficam sem shell de propósito. */
const SEM_SHELL_PROPOSITAL = new Set([
  '/onboarding',      // wizard de tela cheia (min-h-screen, sem navegação)
  '/relatorio/:id',   // view de impressão (@media print)
  '/whatsapp',        // só <Navigate>, não renderiza página
  '/embed/dashboard/:id', // iframe externo: shell dentro do embed seria recursivo
]);

function paginaDaRota(elemento: string, mapaLazy: Record<string, string>): string | null {
  if (elemento.includes('<Index ')) return 'src/pages/Index.tsx';
  // FX-1: alias legado que s? redireciona para a rota can?nica (que tem shell).
  if (elemento.includes('<Ficha360LegacyRedirect')) return 'src/pages/Ficha360.tsx';
  const exports = [...elemento.matchAll(/<P\.(\w+)/g)].map((m) => m[1]);
  for (const nome of exports.reverse()) {
    const modulo = mapaLazy[nome];
    if (!modulo) continue;
    const base = modulo.replace('@/', 'src/');
    for (const ext of ['.tsx', '.ts']) {
      if (existsSync(join(RAIZ, base + ext))) return base + ext;
    }
  }
  return null;
}

interface Rota { path: string; elemento: string; noShell: boolean; pagina: string | null }

function lerRotas(): Rota[] {
  const lazy = readFileSync(join(RAIZ, 'src/app/lazyPages.tsx'), 'utf-8');
  const mapaLazy: Record<string, string> = {};
  for (const m of lazy.matchAll(/export const (\w+)\s*=\s*lazy\(\(\)\s*=>\s*import\(["']([^"']+)["']/g)) {
    mapaLazy[m[1]] = m[2];
  }

  // Junta <Route ... /> quebrado em v?rias linhas (ex.: alias do FX-1) em uma linha s?.
  const bruto = readFileSync(join(RAIZ, 'src/app/AppRoutes.tsx'), 'utf-8').split('\n');
  const arquivo: string[] = [];
  for (const linha of bruto) {
    const anterior = arquivo[arquivo.length - 1];
    if (anterior !== undefined && anterior.trim().startsWith('<Route') && !anterior.includes('/>')) {
      arquivo[arquivo.length - 1] = `${anterior.trim()} ${linha.trim()}`;
      continue;
    }
    arquivo.push(linha);
  }
  const abre = arquivo.findIndex((l) => l.includes('<Route element={<AppShell />}>'));
  expect(abre, 'rota-pai <AppShell /> não encontrada em AppRoutes.tsx').toBeGreaterThan(-1);
  const fecha = arquivo.findIndex((l, i) => i > abre && l.trim() === '</Route>');
  expect(fecha, 'fechamento da rota-pai não encontrado').toBeGreaterThan(abre);

  const rotas: Rota[] = [];
  arquivo.forEach((linha, i) => {
    const m = /<Route\s+path="([^"]+)"\s+element=\{(.*)$/.exec(linha.trim());
    if (!m) return;
    rotas.push({
      path: m[1],
      elemento: m[2],
      noShell: i > abre && i < fecha,
      pagina: paginaDaRota(m[2], mapaLazy),
    });
  });
  return rotas;
}

const rotas = lerRotas();
const autenticadas = rotas.filter((r) => !ROTAS_PUBLICAS.has(r.path));
const temShellPropria = (r: Rota) =>
  !!r.pagina && readFileSync(join(RAIZ, r.pagina), 'utf-8').includes('<AppLayout');

describe('AppRoutes: shell das rotas autenticadas', () => {
  it('encontra as rotas e resolve a página de cada uma', () => {
    expect(autenticadas.length).toBeGreaterThan(100);
    const semPagina = autenticadas
      .filter((r) => !r.pagina && !SEM_SHELL_PROPOSITAL.has(r.path))
      .map((r) => r.path);
    expect(semPagina).toEqual([]);
  });

  it('nenhuma rota autenticada fica sem shell', () => {
    const semShell = autenticadas
      .filter((r) => !r.noShell && !temShellPropria(r))
      .map((r) => r.path);
    expect(semShell.sort()).toEqual([...SEM_SHELL_PROPOSITAL].sort());
  });

  it('nenhuma rota da rota-pai tem AppLayout também na página (shell duplicado)', () => {
    const duplicadas = rotas.filter((r) => r.noShell && temShellPropria(r)).map((r) => r.path);
    expect(duplicadas).toEqual([]);
  });

  it('toda rota da rota-pai tem título — senão o breadcrumb mostra "Página"', () => {
    const semTitulo = rotas
      .filter((r) => r.noShell)
      .filter((r) => getPageTitle(r.path.replace(/:\w+/g, 'x')) === 'Página')
      .map((r) => r.path);
    expect(semTitulo).toEqual([]);
  });
});
