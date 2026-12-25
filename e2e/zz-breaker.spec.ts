import { test } from '@playwright/test';
import { loginWithTestUser, requireTestCredentials } from './support/auth';
import { openContactsTable } from './support/contacts';

// Reproduz a ordem do CI: cada spec que usa contatos antes do Carnegie.
test.describe.configure({ mode: 'serial' });
test('A: contacts-rapport antes do carnegie', async ({ page }) => {
  requireTestCredentials();
  const erros: string[] = [];
  page.on('response', async (r) => {
    if (r.url().includes('/functions/v1/external-data') && r.status() >= 400) {
      erros.push(`${r.status()} ${(await r.text().catch(()=>'')).slice(0,200)}`);
    }
  });
  await loginWithTestUser(page);
  await openContactsTable(page);
  await page.waitForTimeout(5000);
  process.stdout.write(`\n[zz-breaker] erros external-data: ${erros.length}\n${erros.join('\n')}\n`);
  const alerta = await page.locator('[role="alert"]').allTextContents();
  process.stdout.write(`[zz-breaker] alertas: ${JSON.stringify(alerta)}\n`);
});
