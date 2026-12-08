import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { canAccessRoute, ROUTE_PERMISSIONS } from '@/lib/routePermissions';

const comPermissao = (permitidas: string[]) => (p: string) => permitidas.includes(p);

describe('canAccessRoute', () => {
  it('libera rota fora do mapa de permissoes', () => {
    expect(canAccessRoute('/contatos', comPermissao([]), ['vendedor'], false)).toBe(true);
  });

  it('bloqueia quem nao tem papel nenhum (SEG-010: era fail-open)', () => {
    expect(canAccessRoute('/configuracoes', comPermissao([]), [], false)).toBe(false);
  });

  it('libera enquanto o RBAC carrega', () => {
    expect(canAccessRoute('/configuracoes', comPermissao([]), ['vendedor'], true)).toBe(true);
  });

  it('libera quando a consulta de RBAC falhou, inclusive sem papel', () => {
    expect(canAccessRoute('/configuracoes', comPermissao([]), [], false, true)).toBe(true);
    expect(canAccessRoute('/configuracoes', comPermissao([]), ['vendedor'], false, true)).toBe(true);
  });

  it('rota fora do mapa continua liberada mesmo sem papel', () => {
    expect(canAccessRoute('/contatos', comPermissao([]), [], false)).toBe(true);
  });

  it('bloqueia rota gateada sem a permissao exigida', () => {
    expect(canAccessRoute('/configuracoes', comPermissao(['view_analytics']), ['vendedor'], false)).toBe(false);
  });

  it('libera rota gateada com a permissao exigida', () => {
    expect(canAccessRoute('/configuracoes', comPermissao(['view_settings']), ['vendedor'], false)).toBe(true);
  });

  it('todas as chaves do mapa sao rotas absolutas', () => {
    for (const rota of Object.keys(ROUTE_PERMISSIONS)) expect(rota.startsWith('/')).toBe(true);
  });

  it('toda rota gateada no router esta no mapa, com a mesma permissao', () => {
    const router = readFileSync(resolve(__dirname, '../../app/AppRoutes.tsx'), 'utf8');
    const gateadas = [...router.matchAll(/<Route\s+path="([^"]+)"[^\n]*/g)]
      .map(([linha, rota]) => [rota, linha.match(/<RequirePermission permission="([^"]+)"/)?.[1]] as const)
      .filter((par): par is readonly [string, string] => Boolean(par[1]));

    expect(gateadas.length).toBeGreaterThan(0);
    for (const [rota, permissao] of gateadas) {
      expect(ROUTE_PERMISSIONS[rota], `rota ${rota} gateada no router mas fora do ROUTE_PERMISSIONS`).toBe(permissao);
    }
  });

  it('toda rota do mapa existe no router', () => {
    const router = readFileSync(resolve(__dirname, '../../app/AppRoutes.tsx'), 'utf8');
    for (const rota of Object.keys(ROUTE_PERMISSIONS)) {
      expect(router.includes(`path="${rota}"`), `ROUTE_PERMISSIONS cita ${rota}, ausente no router`).toBe(true);
    }
  });
});

describe('canAccessRoute - rotas sob o guarda Admin', () => {
  const never = () => false;
  const always = () => true;

  it('esconde /rodizio de quem nao e admin', () => {
    expect(canAccessRoute('/rodizio', never, ['vendedor'], false)).toBe(false);
    expect(canAccessRoute('/rodizio', always, [], false)).toBe(false);
  });

  it('mostra /rodizio para admin', () => {
    expect(canAccessRoute('/rodizio', never, ['admin'], false)).toBe(true);
  });

  it('nao decide enquanto o RBAC carrega', () => {
    expect(canAccessRoute('/rodizio', never, [], true)).toBe(true);
    expect(canAccessRoute('/rodizio', never, [], false, true)).toBe(true);
  });
});
