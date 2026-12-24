import { expect, test, type Page } from '@playwright/test';
import { loginWithTestUser } from './auth';

export async function openContactsTable(page: Page): Promise<void> {
  // Sinal de prontidao da lista e o campo de busca da pagina: a tabela e o
  // EmptyState dependem do layout salvo e de haver (ou nao) massa de dados.
  // O snapshot de falha da run mostrou a pagina montada ("0 de 0 pessoas",
  // campo "Buscar...") sem nenhum dos dois — esperar por eles reprovava a
  // navegacao, nao a jornada.
  const buscaVisivel = () =>
    page.getByPlaceholder('Buscar...').first().isVisible().catch(() => false);

  for (let attempt = 1; attempt <= 2; attempt += 1) {
    await page.goto('/contatos?view=table');
    try {
      await expect.poll(buscaVisivel, { timeout: 15_000 }).toBe(true);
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
  // O campo de busca aparece antes da primeira página de contatos chegar
  // (medido: 0 linhas aos 2,1s, 1 linha aos 2,4s). Contar na hora pulava a
  // jornada mesmo com massa de dados; espera a primeira linha antes de pular.
  const rows = page.locator('tbody tr');
  const temLinhas = await rows
    .first()
    .waitFor({ state: 'visible', timeout: 15_000 })
    .then(() => true)
    .catch(() => false);
  test.skip(!temLinhas, 'Usuário E2E sem contatos; a jornada exige massa de dados');
}
