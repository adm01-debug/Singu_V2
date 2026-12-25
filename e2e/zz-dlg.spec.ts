import { test, expect } from '@playwright/test';
import { loginWithTestUser } from './support/auth';
import { openContactsTable } from './support/contacts';

test('sonda modal', async ({ page }) => {
  await loginWithTestUser(page);
  await openContactsTable(page);
  const dlg = page.getByRole('dialog');
  console.log('ANTES_DLG=' + await dlg.count() + ' URL=' + page.url());
  const linhas = page.locator('tbody tr');
  console.log('ROWS=' + await linhas.count());
  const primeiro = linhas.first();
  console.log('LINHA_LINKS=' + await primeiro.locator('a').count());
  for (let i = 0; i < await primeiro.locator('a').count(); i++) {
    const a = primeiro.locator('a').nth(i);
    console.log(`  LINK${i} href=${await a.getAttribute('href')} txt=${(await a.innerText()).slice(0,40).replace(/\n/g,'|')}`);
  }
  const btn = await primeiro.locator('button').count();
  console.log('LINHA_BOTOES=' + btn);
  for (let i = 0; i < Math.min(btn,8); i++) {
    console.log(`  BTN${i} label=${await primeiro.locator('button').nth(i).getAttribute('aria-label')} txt=${(await primeiro.locator('button').nth(i).innerText()).slice(0,25).replace(/\n/g,'|')}`);
  }
  const alvo = primeiro.locator('a[href^="/contatos/"]').first();
  console.log('ALVO_EXISTE=' + await alvo.count());
  await alvo.click();
  await page.waitForTimeout(2500);
  console.log('DEPOIS_URL=' + page.url() + ' DLG=' + await dlg.count());
});
