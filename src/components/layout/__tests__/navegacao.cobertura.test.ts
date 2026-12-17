import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { navSections, adminSection, ROTAS_SEM_MENU } from '@/components/layout/navegacao';
import { ADMIN_TOOLS } from '@/components/admin/adminTools';

/**
 * Toda tela que existe precisa ter como ser aberta sem decorar URL: menu lateral,
 * painel administrativo ou um botão na tela que a precede (ROTAS_SEM_MENU).
 */
const ARQUIVO_ROTAS = resolve(__dirname, '../../../app/AppRoutes.tsx');

function rotasDeclaradas(): { caminho: string; admin: boolean }[] {
  const fonte = readFileSync(ARQUIVO_ROTAS, 'utf8');
  const rotas: { caminho: string; admin: boolean }[] = [];
  for (const linha of fonte.split('\n')) {
    const m = /<Route\s+path="([^"]+)"/.exec(linha);
    if (!m) continue;
    const caminho = m[1];
    if (caminho === '*' || caminho.includes(':')) continue;
    const protegida = /<Protected|<Admin|<RequireAuth/.test(linha);
    if (!protegida) continue;
    rotas.push({ caminho, admin: /<Admin/.test(linha) });
  }
  return rotas;
}

const urlsMenu = new Set<string>([
  ...navSections.flatMap((s) => s.items.map((i) => i.url)),
  ...adminSection.items.map((i) => i.url),
  ...ADMIN_TOOLS.map((t) => t.to),
  ...Object.keys(ROTAS_SEM_MENU),
]);

describe('cobertura de navegação', () => {
  const rotas = rotasDeclaradas();

  it('lê as rotas protegidas de AppRoutes.tsx', () => {
    expect(rotas.length).toBeGreaterThan(80);
  });

  it('toda rota protegida tem entrada de navegação ou motivo declarado', () => {
    const semCaminho = rotas.filter((r) => !urlsMenu.has(r.caminho)).map((r) => r.caminho);
    expect(semCaminho).toEqual([]);
  });

  it('não aponta para rota que não existe', () => {
    const existentes = new Set(rotas.map((r) => r.caminho));
    const quebradas = [...urlsMenu].filter((u) => !existentes.has(u));
    expect(quebradas).toEqual([]);
  });

  it('não repete a mesma URL em duas entradas de menu', () => {
    const urls = [
      ...navSections.flatMap((s) => s.items.map((i) => i.url)),
      ...adminSection.items.map((i) => i.url),
    ];
    const repetidas = urls.filter((u, i) => urls.indexOf(u) !== i);
    expect(repetidas).toEqual([]);
  });

  it('o menu do celular sai da mesma lista do desktop', () => {
    const gaveta = readFileSync(resolve(__dirname, '../MobileSidebarDrawer.tsx'), 'utf8');
    expect(gaveta).toContain("from '@/components/layout/navegacao'");
    expect(gaveta).not.toMatch(/const navItems = \[/);
  });
});
