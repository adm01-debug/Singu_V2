import { test } from '@playwright/test';
import { loginWithTestUser } from './support/auth';
import { openContactsTable } from './support/contacts';

test('sonda seed passo a passo', async ({ page }) => {
  await loginWithTestUser(page);
  await openContactsTable(page);
  await page.getByRole('button', { name: 'Novo Contato' }).first().click();
  const dlg = page.getByRole('dialog');
  await dlg.getByLabel('Nome *', { exact: true }).fill('Contato E2E');
  await dlg.getByLabel('Sobrenome *', { exact: true }).fill('Jornada Logada');
  console.log('PRE_PREENCHIDO nome=' + await dlg.getByLabel('Nome *', { exact: true }).inputValue());
  console.log('PRE_PREENCHIDO sob=' + await dlg.getByLabel('Sobrenome *', { exact: true }).inputValue());
  const btns = await dlg.locator('button').allInnerTexts();
  console.log('BTNS=' + JSON.stringify(btns));
  await dlg.getByRole('button', { name: 'Criar Contato' }).click();
  await page.waitForTimeout(4000);
  console.log('DLG_APOS=' + await page.getByRole('dialog').count());
  console.log('URL=' + page.url());
  const toasts = await page.locator('[role="status"], [data-sonner-toast]').allInnerTexts().catch(()=>[]);
  console.log('TOASTS=' + JSON.stringify(toasts).slice(0,300));
});
