import { test, expect } from '@playwright/test';
import { loginWithTestUser, requireTestCredentials } from './support/auth';

test('dbg CRUD rapport com captura', async ({ page }) => {
  requireTestCredentials();
  const eventos: string[] = [];
  page.on('console', (m) => {
    const t = m.text();
    if (/CircuitBreaker|Circuit breaker|Call failed/i.test(t)) eventos.push(`[${m.type()}] ${t.slice(0,400)}`);
  });
  page.on('response', async (r) => {
    if (r.url().includes('external-data') && r.status() >= 400) {
      eventos.push(`[HTTP ${r.status()}] ${(await r.text().catch(()=>'')).slice(0,300)}`);
    }
  });
  await loginWithTestUser(page);
  await page.goto('/contatos');
  await page.getByRole('button', { name: /novo contato/i }).click();
  const ts = Date.now();
  await page.getByLabel(/nome/i).first().fill(`Rapport ${ts}`);
  await page.getByLabel(/sobrenome/i).fill('Test');
  await page.getByLabel(/hobbies/i).fill('Futebol, Leitura');
  await page.getByLabel(/interesses/i).fill('IA, Tecnologia');
  await page.getByRole('button', { name: /salvar|criar/i }).click();
  await page.waitForTimeout(8000);
  process.stdout.write('\n[zz-dbg]\n' + eventos.join('\n') + '\n===fim===\n');
});
