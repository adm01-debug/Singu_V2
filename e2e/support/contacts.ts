import { expect, test, type Page } from '@playwright/test';
import { loginWithTestUser } from './auth';

export async function openContactsTable(page: Page): Promise<void> {
  // A tabela e o estado vazio convivem no modo Tabela (ContatosContent): com 0
  // contatos o `region` da tabela existe e o EmptyState "Sua rede de contatos
  // começa aqui" aparece junto. Por isso a espera e por visibilidade de
  // qualquer um dos dois — `locator.or()` + toBeVisible cairia em strict mode.
  const tabelaVisivel = () =>
    page.getByRole('region', { name: 'Tabela de contatos' }).first().isVisible().catch(() => false);
  const vazioVisivel = () =>
    page.getByText('Sua rede de contatos começa aqui').first().isVisible().catch(() => false);

  for (let attempt = 1; attempt <= 2; attempt += 1) {
    await page.goto('/contatos?view=table');
    try {
      await expect
        .poll(async () => (await tabelaVisivel()) || (await vazioVisivel()), { timeout: 15_000 })
        .toBe(true);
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
  // openContactsTable ja esperou a lista: aqui basta contar as linhas e pular
  // quando o usuario E2E nao tem massa de dados.
  const rows = page.getByRole('region', { name: 'Tabela de contatos' }).locator('tbody tr');
  test.skip((await rows.count()) === 0, 'Usuário E2E sem contatos; a jornada exige massa de dados');
}
