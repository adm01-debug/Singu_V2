import { test, expect } from '@playwright/test';
import { loginWithTestUser, requireTestCredentials } from './support/auth';
import { openContactsTable, requireContactRows } from './support/contacts';

// Jornada só de leitura: o painel de Carnegie da aba Comportamental do contato
// (PR #784) e o atalho "Ver Todos" que abre a aba Carnegie de /insights.
// A jornada encadeia login + lista + semente + linha + aba + /insights e cada
// etapa tem espera própria; com o timeout padrão do projeto a soma estourava.
test.describe.configure({ timeout: 180_000 });
test.describe('Contato: painel de Princípios de Carnegie', () => {
  // A jornada encadeia login, abertura da lista, (eventual) criacao da semente,
  // clique na linha, aba Comportamental e navegacao para /insights?tab=carnegie.
  // Cada etapa tem espera propria de 10-15s e o padrao global de CI (90s) nao
  // cobre a soma quando o Supabase de producao esta lento.
  test.describe.configure({ timeout: 180_000 });

  test.beforeEach(async ({ page }) => {
    requireTestCredentials();
    await loginWithTestUser(page);
    await openContactsTable(page);
  });

  test('aparece na aba Comportamental e o "Ver Todos" abre a aba Carnegie', async ({ page }) => {
    // Registro das chamadas reais ao backend durante a jornada, no log do CI.
    const chamadas: string[] = [];
    page.on('response', (r) => {
      const url = new URL(r.url());
      if (/\/(functions|rest|auth)\/v1\//.test(url.pathname)) chamadas.push(`${r.request().method()} ${r.status()} ${url.host}${url.pathname}`);
    });
    await requireContactRows(page);
    // Fecha o modal de criação, se o seed de contato o deixou aberto: com ele
    // aberto o clique na linha achava um botão de ação (o snapshot de falha
    // mostrava o diálogo "Novo Contato" por cima da lista).
    await page.getByRole('dialog').getByRole('button', { name: 'Close' }).click({ timeout: 5_000 }).catch(() => undefined);
    await expect(page.getByRole('dialog')).toBeHidden({ timeout: 15_000 });
    // `tbody tr` também contém botões de ação: só o link da linha navega.
    await page.locator('tbody tr').first().locator('a[href^="/contatos/"]').first().click();
    await expect(page).toHaveURL(/\/contatos\/[0-9a-f-]{36}/);

    await page.getByRole('tab', { name: 'Comportamental' }).click();
    await expect(page.getByText('Princípios de Carnegie', { exact: true })).toBeVisible({ timeout: 15_000 });
    await expect(page.getByText('Calor Humano').first()).toBeVisible();

    await page.getByRole('link', { name: /Ver Todos/ }).click();
    await expect(page).toHaveURL(/\/insights\?tab=carnegie/);
    await expect(page.getByRole('tab', { name: 'Carnegie' })).toHaveAttribute('aria-selected', 'true');
    const linhas = chamadas.map((c) => '[carnegie]   ' + c).join('\n');
    process.stdout.write(`[carnegie] ${test.info().project.name} ${page.url()} — ${chamadas.length} chamadas:\n${linhas}\n`);
  });
});
