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
    // O card de contato nao e um <article>: e um <Card> (div) que envolve um
    // Link para /contatos/<id> (ContactCardWithContext.tsx:189 e :331). O
    // seletor antigo nunca casava com nada e o teste morria por timeout.
    await page.locator('a[href^="/contatos/"]').first().click();
    
    // Wait for Ficha 360 to load
    await expect(page.getByText(/Ficha 360/)).toBeVisible({ timeout: 15_000 });
    
    // O botao de edicao do card "Rapport & Dados Pessoais" e um icone com
    // aria-label="Editar" (DadosPessoaisCard.tsx:262-263). O filtro por texto
    // casava com o botao "Editar" do cabecalho da pagina, que abre outra coisa.
    // A Ficha 360 abre na aba "Resumo"; o card pessoal vive na aba "Dados"
    // (Ficha360.tsx:532). Sem trocar de aba o card nem e montado.
    await page.getByRole('tab', { name: /^Dados$/ }).click();
    // O contato da jornada nao tem dados pessoais, entao o card abre no estado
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