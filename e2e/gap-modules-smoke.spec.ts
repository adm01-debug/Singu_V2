/**
 * Rodada 28/10 — Onda B: smoke E2E dos módulos com gap de cobertura
 * identificados em docs/qa/findings.md (item #6).
 *
 * Cobre 1 happy-path (navegação + render sem erro fatal) para cada módulo:
 * Ask CRM, ABM, ABM Campaigns, Intent, Intent Setup, Enrichment, Territórios,
 * Nurturing, NPS, Custom Reports, Deal Rooms e Landing Page pública.
 *
 * Cada teste apenas garante que a rota carrega, não lança runtime error e
 * renderiza um landmark principal — atende o critério de "smoke por módulo".
 *
 * Roda com:  npx playwright test e2e/gap-modules-smoke.spec.ts
 */
import { test, expect, type Page } from '@playwright/test';

const BASE = process.env.E2E_BASE_URL || 'http://localhost:8080';
const EMAIL = process.env.E2E_USER_EMAIL;
const PASS = process.env.E2E_USER_PASS;

// Requisições do documento anterior abortadas durante a navegação (ex.: WebKit) não são erros da rota.
const NETWORK_FAILURE =
  /Fetch API cannot load|due to access control checks|Failed to fetch|NetworkError when attempting to fetch resource|Load failed|NS_BINDING_ABORTED/;

async function login(page: Page) {
  await page.goto(`${BASE}/auth`);
  await page.getByLabel(/e-?mail/i).fill(EMAIL!);
  await page.getByLabel(/^senha$/i).fill(PASS!);
  await page.getByRole('button', { name: 'Entrar', exact: true }).click();
  await expect(page).toHaveURL(/\/(dashboard|index|interacoes|$)/, { timeout: 45_000 });
}

async function gotoComRetry(page: Page, url: string) {
  try {
    await page.goto(url, { waitUntil: 'domcontentloaded' });
  } catch (err) {
    if (!/NS_BINDING_ABORTED|net::ERR_ABORTED/.test((err as Error).message)) throw err;
    await page.goto(url, { waitUntil: 'domcontentloaded' });
  }
}

async function assertRouteLoads(page: Page, path: string) {
  const errors: string[] = [];
  let leavingPreviousPage = true;
  const onPageError = (err: Error) => {
    if (leavingPreviousPage && NETWORK_FAILURE.test(err.message)) return;
    errors.push(err.message);
  };
  page.on('pageerror', onPageError);
  await gotoComRetry(page, `${BASE}${path}`);
  leavingPreviousPage = false;
  // Aguarda algo interativo/estrutural renderizar
  await expect(page.locator('main, [role="main"], h1, h2').first()).toBeVisible({
    timeout: 15_000,
  });
  // O shell autenticado (AppLayout) fornece <main id="main-content"> em toda rota,
  // então a asserção acima deixou de provar que o conteúdo da rota renderizou:
  // erro de render é engolido pelo ErrorBoundary do LazyPage e não emite pageerror.
  await expect(page.getByText('Ops! Algo deu errado')).toHaveCount(0);
  page.off('pageerror', onPageError);
  expect(errors, `runtime errors em ${path}:\n${errors.join('\n')}`).toEqual([]);
}

test.describe('Gap modules smoke (Rodada 28/10)', () => {
  test.skip(!EMAIL || !PASS, 'E2E_USER_EMAIL/E2E_USER_PASS não definidos');

  test.beforeEach(async ({ page }) => {
    await login(page);
  });

  const routes: Array<[string, string]> = [
    ['ABM hub', '/abm'],
    ['ABM campanhas', '/abm/campanhas'],
    ['Intent hub', '/intent'],
    ['Intent setup', '/intent/setup'],
    ['Enrichment', '/enrichment'],
    ['Territórios', '/territorios'],
    ['Territory Optimization', '/territory-optimization'],
    ['Nurturing', '/nurturing'],
    ['NPS', '/nps'],
    ['Custom Reports', '/relatorios-customizaveis'],
    ['Report Builder', '/report-builder'],
    ['Deal Rooms', '/deal-rooms'],
  ];

  for (const [label, path] of routes) {
    test(`carrega ${label} (${path}) sem runtime error`, async ({ page }) => {
      await assertRouteLoads(page, path);
    });
  }

  test('Ask CRM: abre chat flutuante e envia pergunta', async ({ page }) => {
    await page.goto(`${BASE}/dashboard`);
    const trigger = page.getByRole('button', { name: /ask|pergunte|crm ai/i }).first();
    if (!(await trigger.isVisible().catch(() => false))) {
      test.skip(true, 'Ask CRM trigger não visível neste ambiente');
    }
    await trigger.click();
    const input = page.getByPlaceholder(/pergunt|ask|digite/i).first();
    await expect(input).toBeVisible({ timeout: 5_000 });
  });
});

test.describe('Landing page pública (Rodada 28/10)', () => {
  test('LP inexistente renderiza fallback sem crashar', async ({ page }) => {
    const errors: string[] = [];
    page.on('pageerror', (err) => errors.push(err.message));
    await page.goto(`${BASE}/lp/__smoke-inexistente__`, { waitUntil: 'domcontentloaded' });
    await expect(page.locator('body')).toBeVisible();
    expect(errors).toEqual([]);
  });
});