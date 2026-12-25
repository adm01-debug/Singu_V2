import { test } from '@playwright/test';
import { loginWithTestUser, requireTestCredentials } from './support/auth';

test('diag criar contato', async ({ page }) => {
  test.setTimeout(240_000);
  const logs: string[] = [];
  page.on('console', m => logs.push(`[${m.type()}] ${m.text().slice(0,300)}`));
  page.on('pageerror', e => logs.push(`[pageerror] ${e.message.slice(0,300)}`));
  page.on('response', async r => {
    const u = r.url();
    if (u.includes('external-data') || (u.includes('/rest/v1/contacts') && r.request().method() !== 'GET')) {
      logs.push(`[RESP ${r.status()}] ${u.slice(0,70)} :: ${(await r.text().catch(()=>'')).slice(0,300)}`);
    }
  });
  requireTestCredentials();
  await loginWithTestUser(page);
  await page.goto('/contatos');
  await page.waitForTimeout(5000);
  logs.push('LINHAS=' + await page.locator('tbody tr').count());
  await page.getByRole('button', { name: 'Novo Contato' }).first().click();
  const d = page.getByRole('dialog');
  await d.getByLabel('Nome *', { exact: true }).fill('Contato E2E');
  await d.getByLabel('Sobrenome *', { exact: true }).fill('Jornada Logada');
  await d.getByRole('button', { name: 'Criar Contato' }).click();
  await page.waitForTimeout(12000);
  console.log('DIALOG_ABERTO=', await d.isVisible());
  console.log('TEXTOS=', JSON.stringify((await page.locator('body').innerText()).replace(/\s+/g,' ').slice(0,1200)));
  console.log('LOGS=', JSON.stringify(logs.slice(-30), null, 1));
});
