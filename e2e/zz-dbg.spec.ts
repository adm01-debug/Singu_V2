import { test } from '@playwright/test';
import { loginWithTestUser, requireWritableEnvironment } from './support/auth';

const BASE = process.env.E2E_BASE_URL || 'http://localhost:8080';

test('dbg CRUD rapport com captura', async ({ page }) => {
  requireWritableEnvironment();
  const ev: string[] = [];
  page.on('console', (m) => {
    const t = m.text();
    if (/CircuitBreaker|Circuit breaker|Call failed|external-db/i.test(t)) ev.push(`[${m.type()}] ${t.slice(0,500)}`);
  });
  page.on('response', async (r) => {
    if (r.url().includes('external-data') && r.status() >= 400) {
      ev.push(`[HTTP ${r.status()}] ${(await r.text().catch(()=>'')).slice(0,400)}`);
    }
  });
  page.on('requestfailed', (r) => {
    if (r.url().includes('external-data')) ev.push(`[FAILED] ${r.url()} ${r.failure()?.errorText}`);
  });
  await loginWithTestUser(page);
  await page.goto(`${BASE}/contatos`);
  await page.getByRole('button', { name: /novo contato/i }).click();
  const ts = Date.now();
  const firstName = `Rapport ${ts}`;
  await page.getByLabel(/nome/i).first().fill(firstName);
  await page.getByLabel(/sobrenome/i).fill('Test');
  await page.getByRole("tab", { name: /detalhes/i }).click();
  await page.getByPlaceholder(/Futebol, Tênis, Viagens/).fill('Futebol, Leitura');
  await page.getByPlaceholder(/Tecnologia, Inovação, Vinhos/).fill('IA, Tecnologia');
  await page.getByRole('button', { name: /salvar|criar/i }).click();
  await page.waitForTimeout(9000);
  process.stdout.write('\n[zz-dbg]\n' + ev.join('\n') + '\n[body] ' + (await page.locator('body').innerText()).slice(0,1200).replace(/\n+/g,'|') + '\n===fim===\n');
  await page.waitForTimeout(200);
});
