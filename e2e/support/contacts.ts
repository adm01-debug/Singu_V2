import { expect, test, type Page } from '@playwright/test';
import { loginWithTestUser } from './auth';

export async function openContactsTable(page: Page): Promise<void> {
  const table = page.getByRole('region', { name: 'Tabela de contatos' });
  for (let attempt = 1; attempt <= 2; attempt += 1) {
    await page.goto('/contatos?view=table');
    try {
      await expect(table).toBeVisible({ timeout: 15_000 });
      return;
    } catch (error) {
      // Devolvido para /auth ou ainda sem render: recarrega a rota uma vez
      // antes de reprovar, em vez de marcar falha de UI por lentidao.
      if (attempt === 2 || !page.url().includes('/contatos')) {
        // O RequireAuth manda para /auth quando o token nao renova; sem esta
        // guarda o teste seguinte cai em cascata porque a sessao nunca volta.
        if (page.url().includes('/auth')) await loginWithTestUser(page);
        throw error;
      }
    }
  }
}

export async function requireContactRows(page: Page): Promise<void> {
  const rows = page.getByRole('region', { name: 'Tabela de contatos' }).locator('tbody tr');
  const emptyState = page.getByText('Sua rede de contatos começa aqui');
  await expect(rows.first().or(emptyState)).toBeVisible({ timeout: 15_000 });
  test.skip((await rows.count()) === 0, 'Usuário E2E sem contatos; a jornada exige massa de dados');
}
