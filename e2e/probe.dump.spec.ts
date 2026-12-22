import { test } from '@playwright/test';
test('probe dr', async ({ page }) => {
  page.on('console', (m) => console.log('CONSOLE', m.type(), m.text().slice(0, 400)));
  page.on('pageerror', (e) => console.log('PAGEERROR', e.message.slice(0, 400)));
  page.on('requestfailed', (r) => console.log('REQFAIL', r.url().slice(0, 120), r.failure()?.errorText));
  await page.goto('http://localhost:8080/dr/e2e-token-publico-valido');
  await page.waitForTimeout(6000);
  console.log('HTML>>', (await page.content()).replace(/\s+/g, ' ').slice(0, 4000));
});
