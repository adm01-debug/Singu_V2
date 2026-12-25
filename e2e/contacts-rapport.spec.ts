import { test, expect } from '@playwright/test';
import { loginWithTestUser, requireWritableEnvironment } from './support/auth';

const BASE = process.env.E2E_BASE_URL || 'http://localhost:8080';
const EMAIL = process.env.E2E_USER_EMAIL;
const PASS = process.env.E2E_USER_PASS;

test.describe('Contacts Rapport & Intelligence', () => {
  test.skip(!EMAIL || !PASS, 'E2E_USER_EMAIL/E2E_USER_PASS não definidos');

  test.beforeEach(async ({ page }) => {
    await loginWithTestUser(page);
  });

  test('CRUD de contatos com Hobbies e Interesses', async ({ page }) => {
    requireWritableEnvironment();
    await page.goto(`${BASE}/contatos`);
    await page.getByRole('button', { name: /novo contato/i }).click();
    
    const ts = Date.now();
    const firstName = `Rapport ${ts}`;
    
    await page.getByLabel(/nome/i).first().fill(firstName);
    await page.getByLabel(/sobrenome/i).fill('Test');
    
    // Hobbies e Interesses ficam na aba "Detalhes" (ContactFormTabs.tsx:124 e
    // :146); o formulario abre na aba "Pessoal", entao sem trocar de aba os
    // campos nem existem no DOM.
    const dialogo = page.getByRole('dialog');
    await dialogo.getByRole('tab', { name: /detalhes/i }).click();
    // TagInput (components/ui/tag-input.tsx): digitar e pressionar Enter
    // transforma o texto em badge. Preencher o campo nao cria a tag.
    await dialogo.getByLabel(/hobbies/i).fill('Futebol, Leitura');
    await dialogo.getByLabel(/hobbies/i).press('Enter');
    await dialogo.getByLabel(/interesses/i).fill('IA, Tecnologia');
    await dialogo.getByLabel(/interesses/i).press('Enter');
    
    await page.getByRole('button', { name: /salvar|criar/i }).click();
    
    // O nome aparece duas vezes no card (aria-label do link e o heading), e o
    // strict mode do Playwright reprova por ambiguidade.
    await expect(page.getByText(firstName).first()).toBeVisible({ timeout: 10_000 });
    
    // Check for badges, restrito ao card do contato recem-criado: "Futebol"
    // aparece em todos os contatos criados por runs anteriores, e o strict
    // mode do Playwright reprova por ambiguidade.
    const cardNovo = page.locator('a[href^="/contatos/"]').filter({ hasText: firstName }).first();
    await expect(cardNovo.getByText('Futebol').first()).toBeVisible();
    await expect(cardNovo.getByText('IA').first()).toBeVisible();
  });

  test('Filtro por Hobbies e Interesses', async ({ page }) => {
    await page.goto(`${BASE}/contatos`);

    await page.getByRole('button', { name: /^Hobbies/ }).click();
    const options = page.getByRole('option');
    const hasOption = await options.first().isVisible({ timeout: 10_000 }).catch(() => false);
    test.skip(!hasOption, 'Nenhum contato com hobbies cadastrados para filtrar');

    await options.first().click();

    await expect(page).toHaveURL(/[?&]filters=/);
    await expect(page.getByText('Filtros ativos:')).toBeVisible();
  });

  test('Ficha 360: Edição Inline de Família e Histórico', async ({ page }) => {
    requireWritableEnvironment();
    await page.goto(`${BASE}/contatos`);

    // O card "Rapport & Dados Pessoais" abre no estado vazio (`Adicionar dados`)
    // apenas quando o contato ainda nao tem hobbies nem familia. Abrir o
    // primeiro contato da lista deixava o teste dependente da massa de dados:
    // o contato mais recente ja vinha com hobbies do teste de CRUD e o card
    // entrava direto em modo leitura. Cria um contato novo e limpo.
    const ts = Date.now();
    const nome = `Ficha ${ts}`;
    await page.getByRole('button', { name: /novo contato/i }).click();
    const dialogo = page.getByRole('dialog');
    await dialogo.getByLabel('Nome *', { exact: true }).fill(nome);
    await dialogo.getByLabel('Sobrenome *', { exact: true }).fill('Test');
    await dialogo.getByRole('button', { name: /Criar Contato/i }).click();
    await expect(dialogo).toBeHidden({ timeout: 15_000 });

    // O card de contato nao e um <article>: e um <Card> (div) que envolve um
    // Link para /contatos/<id> (ContactCardWithContext.tsx:189 e :331). O
    // seletor antigo nunca casava com nada e o teste morria por timeout.
    const cardNovo = page.locator('a[href^="/contatos/"]', { hasText: nome }).first();
    await expect(cardNovo).toBeVisible({ timeout: 15_000 });
    const href = await cardNovo.getAttribute('href');
    expect(href, 'card de contato sem href').toMatch(/^\/contatos\/[^/]+$/);

    // /contatos/<id> abre ContatoDetalhe (AppRoutes.tsx:106), que NAO tem o
    // card "Rapport & Dados Pessoais" — ele so existe em Ficha360
    // (Ficha360.tsx:532), rota /contatos/<id>/ficha-360 (AppRoutes.tsx:107).
    await page.goto(`${BASE}${href}/ficha-360`);

    // Sinal de prontidao da Ficha 360. O PageHeader so imprime o titulo quando
    // recebe `breadcrumbs` (PageHeader.tsx:64-97); nesta pagina ele nao vem,
    // entao "Ficha 360" nao existe como texto. A acao "Exportar PDF" e
    // exclusiva desta rota (Ficha360.tsx:403).
    await expect(page.getByRole('button', { name: /Exportar PDF/i })).toBeVisible({ timeout: 15_000 });

    // O contato novo nao tem dados pessoais, entao o card abre no estado
    // vazio. Ele expoe a acao "Adicionar dados" (DadosPessoaisCard.tsx) que
    // liga o modo de edicao; sem ela o campo do conjuge nem existe no DOM.
    await page.getByRole('button', { name: /Adicionar dados/i }).click();

    // O campo "Nome do cônjuge" so existe com o card em modo edicao.
    await page.getByPlaceholder(/nome do cônjuge/i).fill('Maria Test');
    await page.getByRole('button', { name: /salvar/i }).first().click();
    
    await expect(page.getByText('Maria Test')).toBeVisible();
    
    // Check history
    await page.locator('button').filter({ has: page.locator('svg.lucide-history') }).click();
    await expect(page.getByText(/Histórico Familiar/i)).toBeVisible();
  });
});