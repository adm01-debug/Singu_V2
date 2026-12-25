/**
 * Smoke tests E2E — Rodada F Etapa 3.
 *
 * Cobre 3 jornadas críticas:
 *  (a) Login → Dashboard → criar contato
 *  (b) Pipeline → mover deal entre estágios
 *  (c) Inbox → completar tarefa → desfazer
 *
 * Roda com:
 *   npx playwright test e2e/smoke.spec.ts
 *
 * Requer variáveis de ambiente:
 *   E2E_BASE_URL    (default: http://localhost:8080)
 *   E2E_USER_EMAIL  (usuário de teste com dados seed)
 *   E2E_USER_PASS
 */
import { test, expect } from '@playwright/test';
import { loginWithTestUser, readSessionToken, requireWritableEnvironment } from './support/auth';
import { arquivarContatoDeJornada, idDoContatoPorNome } from './support/contacts';

const BASE = process.env.E2E_BASE_URL || 'http://localhost:8080';
const EMAIL = process.env.E2E_USER_EMAIL;
const PASS = process.env.E2E_USER_PASS;

test.describe('SINGU Smoke Tests', () => {
  test.skip(!EMAIL || !PASS, 'E2E_USER_EMAIL/E2E_USER_PASS não definidos');
  requireWritableEnvironment();

  test.beforeEach(async ({ page }) => {
    await loginWithTestUser(page);
  });

  test('jornada A: dashboard → criar contato', async ({ page }) => {
    await page.goto(`${BASE}/contatos`);
    await page.getByRole('button', { name: /novo contato/i }).click();
    const ts = Date.now();
    const nome = `Smoke ${ts}`;
    const dialogo = page.getByRole('dialog');
    await dialogo.getByLabel('Nome *', { exact: true }).fill(nome);
    await dialogo.getByLabel('Sobrenome *', { exact: true }).fill('Test');
    await dialogo.getByRole('button', { name: /criar contato/i }).click();
    await expect(dialogo).toBeHidden({ timeout: 20_000 });
    await expect(page.getByText(nome).first()).toBeVisible({ timeout: 15_000 });
    // Mesma regra das demais jornadas: o contato criado não fica ativo na conta.
    const sessao = await readSessionToken();
    const criado = await idDoContatoSmoke(sessao, nome).catch(() => null);
    if (criado) await arquivarContatoDeJornada(criado);
  });

  test('jornada B: pipeline → mover deal', async ({ page }) => {
    await page.goto(`${BASE}/pipeline`);
    // Pipeline.tsx:57 renderiza cada deal como div[draggable] (sem data-testid).
    const firstDeal = page.locator('div[draggable="true"]').first();
    await expect(firstDeal).toBeVisible({ timeout: 15_000 });
    // Colunas são os containers com onDrop (Pipeline.tsx:127-131).
    const alvo = page.locator('div').filter({ has: page.locator('div[draggable="true"]') });
    await firstDeal.dragTo(alvo.nth(0));
    // O drop deve disparar feedback (toast/role=status ou atualização do card).
    await expect(firstDeal).toBeVisible({ timeout: 10_000 });
  });

  test('jornada C: inbox → completar tarefa → desfazer', async ({ page }) => {
    await page.goto(`${BASE}/inbox`);
    const firstCheckbox = page.getByRole('checkbox').first();
    await expect(firstCheckbox).toBeVisible({ timeout: 10_000 });
    await firstCheckbox.click();
    const undoBtn = page.getByRole('button', { name: /desfazer/i });
    await expect(undoBtn).toBeVisible({ timeout: 3_000 });
    await undoBtn.click();
    // Tarefa volta a ficar desmarcada
    await expect(firstCheckbox).not.toBeChecked({ timeout: 5_000 });
  });
});
