import { test } from '@playwright/test';
import { loginWithTestUser } from './support/auth';
import { openContactsTable, requireContactRows } from './support/contacts';

test('sonda seed', async ({ page }) => {
  console.log('SEED_ENV=' + process.env.E2E_SEED_CONTATO);
  await loginWithTestUser(page);
  await openContactsTable(page);
  console.log('ROWS_ANTES=' + await page.locator('tbody tr').count());
  await requireContactRows(page);
  console.log('ROWS_DEPOIS=' + await page.locator('tbody tr').count());
  console.log('DLG=' + await page.getByRole('dialog').count());
  console.log('SKIP=' + test.info().status);
});
