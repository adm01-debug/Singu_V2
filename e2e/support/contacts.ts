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
  const esperaLinha = () =>
    rows
      .first()
      .waitFor({ state: 'visible', timeout: 15_000 })
      .then(() => true)
      .catch(() => false);
  let temLinhas = await esperaLinha();
  // E2E_SEED_CONTATO=1 (só no CI, aprovado pelo dono em 23/12): o usuário de
  // teste sem nenhum contato ganha um, uma única vez, pela própria tela.
  if (!temLinhas && process.env.E2E_SEED_CONTATO === '1') {
    await criarContatoSemente(page);
    await openContactsTable(page);
    temLinhas = await esperaLinha();
  }
  test.skip(!temLinhas, 'Usuário E2E sem contatos; a jornada exige massa de dados');
}

async function sementeJaExiste(page: Page): Promise<boolean> {
  // A semente tem nome fixo, então basta procurá-la na própria tela: se o
  // texto aparece na lista, ela já foi criada em alguma run anterior.
  // A busca é assíncrona no servidor: depois do fill a lista pode ainda mostrar
  // as linhas antigas e, ao limpar, a linha da semente só aparece no fim. Por
  // isso procura também sem busca e confirma pelo nome completo.
  const procura = async () => {
    const busca = page.getByPlaceholder('Buscar...').first();
    if (await busca.isVisible().catch(() => false)) await busca.fill('Contato E2E');
    const achou = await page
      .locator('tbody tr', { hasText: 'Contato E2E' })
      .first()
      .waitFor({ state: 'visible', timeout: 10_000 })
      .then(() => true)
      .catch(() => false);
    if (await busca.isVisible().catch(() => false)) {
      await busca.fill('');
      await page.waitForLoadState('networkidle').catch(() => {});
    }
    return achou;
  };
  if (await procura()) return true;
  // Segunda chance: o filtro pode não ter aplicado. Varre a lista atual.
  return page
    .locator('tbody tr', { hasText: 'Contato E2E' })
    .first()
    .isVisible()
    .catch(() => false);
}

async function criarContatoSemente(page: Page): Promise<void> {
  // Sem esta guarda, cada run que não acha contato criava outro igual. Como o
  // banco do teste é o de produção, os duplicados ficavam para sempre e
  // estouravam o baseline de exposição RLS (contacts 6 -> 7 e subindo).
  if (await sementeJaExiste(page).catch(() => false)) return;
  await page.getByRole('button', { name: 'Novo Contato' }).first().click();
  const dialogo = page.getByRole('dialog');
  await dialogo.getByLabel('Nome *', { exact: true }).fill('Contato E2E');
  await dialogo.getByLabel('Sobrenome *', { exact: true }).fill('Jornada Logada');
  await dialogo.getByRole('button', { name: 'Criar Contato' }).click();
  await expect(dialogo).toBeHidden({ timeout: 15_000 });
}
