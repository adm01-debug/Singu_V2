import { test, expect } from '@playwright/test';
import { loginWithTestUser } from './support/auth';

test('probe', async ({ page }) => {
  await loginWithTestUser(page);
  const erros: string[] = [];
  page.on('console', (m) => { if (m.type() === 'error') erros.push(m.text().slice(0, 200)); });
  page.on('pageerror', (e) => erros.push('PAGEERROR ' + e.message.slice(0, 200)));
  await page.goto('http://localhost:8080/contatos');
  await page.getByRole('button', { name: /novo contato/i }).first().click();
  const d = page.getByRole('dialog');
  console.log('DIALOG_VISIBLE=' + await d.isVisible().catch(() => false));
  console.log('LABELS=' + JSON.stringify(await d.locator('label').allInnerTexts()));
  console.log('TABS=' + JSON.stringify(await d.getByRole('tab').allInnerTexts()));
  const btn = d.getByRole('button', { name: /Criar Contato/i });
  console.log('BTN_COUNT=' + await btn.count());
  console.log('ERROS=' + JSON.stringify(erros.slice(0, 5)));
});
