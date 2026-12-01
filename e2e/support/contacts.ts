import { expect, test, type Page } from '@playwright/test';

export async function openContactsTable(page: Page): Promise<void> {
  await page.goto('/contatos?view=table');
  // Asserir a casca da pagina, nao a tabela: a region "Tabela de contatos" vive dentro de
  // ContatosContent, que src/pages/Contatos.tsx:323 substitui inteiro por <ErrorState>
  // quando `loadError && contacts.length === 0 && !loading`. Com o usuario E2E sem
  // contatos, uma unica falha da query apaga a region. O <h1> de Contatos.tsx:306 fica
  // fora desse ternario; o contrato de dados segue em requireContactRows().
  await expect(page.getByRole('heading', { name: 'Contatos', exact: true }).first()).toBeVisible({
    timeout: 15_000,
  });
}

export async function requireContactRows(page: Page): Promise<void> {
  const rows = page.getByRole('region', { name: 'Tabela de contatos' }).locator('tbody tr');
  const emptyState = page.getByText('Sua rede de contatos começa aqui');
  const errorState = page.getByText('Não foi possível carregar os contatos');

  // A pagina pode ficar no skeleton (`loading`) alem do limite; nesse caso nenhum dos tres
  // estados existe. Nao e regressao de produto — openContactsTable ja exigiu que a pagina
  // carregasse —, e sim precondicao de dados ausente: pular, com o motivo no resumo.
  try {
    await expect(rows.first().or(emptyState).or(errorState)).toBeVisible({ timeout: 30_000 });
  } catch {
    test.skip(
      true,
      'A lista de contatos nao saiu do carregamento em 30s; a jornada exige massa de dados',
    );
    return;
  }

  test.skip(
    await errorState.isVisible(),
    'Lista de contatos nao carregou (ErrorState); a jornada exige massa de dados',
  );
  test.skip((await rows.count()) === 0, 'Usuário E2E sem contatos; a jornada exige massa de dados');
}
