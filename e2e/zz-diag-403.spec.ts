import { test, expect } from '@playwright/test';

test('diag 403 criação de contato', async ({ page }) => {
  const respostas: string[] = [];
  page.on('response', async (r) => {
    if (r.url().includes('/functions/v1/external-data')) {
      let body = '';
      try { body = (await r.text()).slice(0, 300); } catch { body = '<sem corpo>'; }
      respostas.push(`${r.status()} ${r.request().postData()?.slice(0, 120)} => ${body}`);
    }
  });

  await page.goto('/auth');
  await page.evaluate(() => window.localStorage.removeItem('auth_rate_limit_v1'));
  await page.getByLabel(/e-?mail/i).fill(process.env.E2E_USER_EMAIL!);
  await page.getByLabel(/^senha$/i).fill(process.env.E2E_USER_PASS!);
  await page.getByRole('button', { name: 'Entrar', exact: true }).click();
  await expect(page).not.toHaveURL(/\/auth/, { timeout: 60000 });

  await page.goto('/contatos?view=table');
  await page.waitForTimeout(6000);
  await page.getByRole('button', { name: /novo contato/i }).first().click();
  await page.waitForTimeout(1500);
  await page.getByLabel(/nome/i).first().fill('Diag403');
  await page.getByRole('button', { name: /criar contato/i }).first().click();
  await page.waitForTimeout(9000);

  // eslint-disable-next-line no-console
  console.log('=== RESPOSTAS ===\n' + respostas.join('\n'));
  const visivel = await page.locator('[role="dialog"][data-state="open"]').count();
  console.log('=== DIALOGO ABERTO:', visivel);
  const erros = await page.locator('[role="dialog"] [role="alert"], [role="dialog"] .text-destructive, [role="dialog"] [id$="-form-item-message"]').allInnerTexts();
  console.log('=== ERROS NO FORM:', JSON.stringify(erros));
  const abas = await page.locator('[role="dialog"] [role="tab"]').allInnerTexts();
  console.log('=== ABAS:', JSON.stringify(abas));
  const inputs = await page.locator('[role="dialog"] input').evaluateAll((els) => els.map((e) => ({ n: e.getAttribute('name'), id: e.id, v: (e as HTMLInputElement).value?.slice(0,20), tipo: e.type })));
  console.log('=== INPUTS:', JSON.stringify(inputs));
});
