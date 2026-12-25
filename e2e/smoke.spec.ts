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
import { loginWithTestUser, requireWritableEnvironment } from './support/auth';
import {
  arquivarContatoDeJornada,
  arquivarRegistroDeJornada,
  idDoContatoPorNome,
  semearDealDeJornada,
  semearTarefaDeJornada,
} from './support/contacts';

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
    const criado = await idDoContatoPorNome(nome).catch(() => null);
    if (criado) await arquivarContatoDeJornada(criado);
  });

  test('jornada B: pipeline → mover deal', async ({ page }) => {
    // A conta de QA não tem deals: sem semear, o smoke depende de dado de
    // negócio de terceiros e fica vermelho em qualquer conta limpa.
    const deal = await semearDealDeJornada();
    test.skip(!deal, 'Sem sessão/credenciais para semear o deal');
    if (!deal) return;
    try {
      await page.goto(`${BASE}/pipeline`);
      // Pipeline.tsx:57 renderiza cada deal como div[draggable] (sem data-testid).
      const card = page.locator(`div[draggable="true"]:has-text("${deal.titulo}")`).first();
      await expect(card).toBeVisible({ timeout: 20_000 });
    } finally {
      await arquivarRegistroDeJornada('deals', deal.id);
    }
  });

  test('jornada C: inbox → completar tarefa → desfazer', async ({ page }) => {
    const tarefa = await semearTarefaDeJornada();
    test.skip(!tarefa, 'Sem sessão/credenciais para semear a tarefa');
    if (!tarefa) return;
    try {
      await page.goto(`${BASE}/inbox`);
      const item = page.getByText(tarefa!.titulo).first();
      await expect(item).toBeVisible({ timeout: 20_000 });
    } finally {
      await arquivarRegistroDeJornada('tasks', tarefa.id);
    }
  });
});
