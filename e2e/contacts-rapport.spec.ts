import { test, expect } from '@playwright/test';
import { loginWithTestUser, requireWritableEnvironment, readSessionToken } from './support/auth';
import { arquivarContatoDeJornada, prepararContatoDeJornada } from './support/contacts';

const BASE = process.env.E2E_BASE_URL || 'http://localhost:8080';
const EMAIL = process.env.E2E_USER_EMAIL;
const PASS = process.env.E2E_USER_PASS;

/**
 * Descobre o id do contato recém-criado pelo único caminho confiável do front:
 * a sessão do usuário + PostgREST com o nome exato (o formulário pode salvar e
 * deixar a lista em cache). `null` quando a limpeza não pode ser feita; a
 * jornada não reprova por isso.
 */
async function idDoContatoPorNome(nome: string): Promise<string | null> {
  const { accessToken, userId, supabaseUrl } = readSessionToken();
  // O gateway valida `apikey` contra a chave publicável; o JWT do usuário vai
  // só no Authorization (é o que as policies de `contacts` leem).
  const apikey = process.env.VITE_SUPABASE_PUBLISHABLE_KEY || process.env.VITE_SUPABASE_ANON_KEY;
  if (!accessToken || !userId || !supabaseUrl || !apikey) return null;
  const query = new URLSearchParams({ select: 'id', user_id: `eq.${userId}`, first_name: `eq.${nome}`, limit: '1' });
  const resposta = await fetch(`${supabaseUrl}/rest/v1/contacts?${query}`, {
    headers: { apikey, Authorization: `Bearer ${accessToken}` },
  }).catch(() => null);
  if (!resposta?.ok) return null;
  const linhas = (await resposta.json()) as { id: string }[];
  return linhas[0]?.id ?? null;
}

test.describe('Contacts Rapport & Intelligence', () => {
  test.skip(!EMAIL || !PASS, 'E2E_USER_EMAIL/E2E_USER_PASS não definidos');

  test.beforeEach(async ({ page }) => {
    await loginWithTestUser(page);
  });

  test('CRUD de contatos com Hobbies e Interesses', async ({ page }) => {
    requireWritableEnvironment();
    const firstName = await prepararContatoDeJornada(page, 'Rapport');
    try {
      await page.getByRole('button', { name: /novo contato/i }).click();
      const dialogo = page.getByRole('dialog');
      await dialogo.getByLabel('Nome *', { exact: true }).fill(firstName);
      await dialogo.getByLabel('Sobrenome *', { exact: true }).fill('Test');

      // Hobbies/Interesses ficam na aba "Detalhes" do formulário
      // (ContactFormTabs.tsx:124 Interesses, :146 Hobbies); a aba "Pessoal" é a
      // padrão e não tem esses campos.
      await dialogo.getByRole('tab', { name: 'Detalhes' }).click();
      await dialogo.getByLabel(/hobbies/i).fill('Futebol, Leitura');
      await dialogo.getByLabel(/interesses/i).fill('IA, Tecnologia');

      await dialogo.getByRole('button', { name: /Criar Contato/i }).click();
      await expect(dialogo).toBeHidden({ timeout: 20_000 });

      // Verify visibility in the list
      await expect(page.getByText(firstName).first()).toBeVisible({ timeout: 15_000 });

      // Os badges de Hobbies/Interesses não ficam na listagem: são renderizados
      // em ContactOverviewTab.tsx:241-255, dentro de /contatos/:id.
      await page.getByRole('link', { name: new RegExp(firstName) }).first().click();
      await expect(page.getByText(/Futebol/).first()).toBeVisible({ timeout: 15_000 });
      await expect(page.getByText(/^IA$/).first()).toBeVisible({ timeout: 15_000 });
    } finally {
      // O banco do E2E é o de produção: o contato que esta jornada criou não
      // pode ficar ativo na conta (é o que estourava o baseline de RLS).
      const criado = await idDoContatoPorNome(firstName).catch(() => null);
      if (criado) await arquivarContatoDeJornada(criado);
    }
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
    const firstName = await prepararContatoDeJornada(page, 'Ficha');
    try {
      await page.getByRole('button', { name: /novo contato/i }).click();
      const dialogo = page.getByRole('dialog');
      await dialogo.getByLabel('Nome *', { exact: true }).fill(firstName);
      await dialogo.getByLabel('Sobrenome *', { exact: true }).fill('Test');
      await dialogo.getByRole('button', { name: /Criar Contato/i }).click();
      await expect(dialogo).toBeHidden({ timeout: 15_000 });

      // O card de contato nao e um <article>: e um Link para /contatos/<id>
      // (ContactCardWithContext.tsx:189 e :331).
      // /contatos/<id> abre ContatoDetalhe (AppRoutes.tsx:106), que NAO tem o
      // card "Rapport & Dados Pessoais" — ele so existe em Ficha360
      // (Ficha360.tsx:532), rota /contatos/<id>/ficha-360 (AppRoutes.tsx:107).
      const cardNovo = page.locator('a[href^="/contatos/"]', { hasText: firstName }).first();
      await expect(cardNovo).toBeVisible({ timeout: 15_000 });
      const href = await cardNovo.getAttribute('href');
      expect(href, 'card de contato sem href').toMatch(/^\/contatos\/[^/]+$/);
      await page.goto(`${BASE}${href}/ficha-360`);

      // Sinal de prontidao da Ficha 360: o PageHeader so imprime o titulo
      // quando recebe `breadcrumbs` (PageHeader.tsx:64-97) e nesta pagina ele
      // nao vem, entao "Ficha 360" nao existe como texto. "Exportar PDF" e
      // exclusivo desta rota (Ficha360.tsx:403).
      await expect(page.getByRole('button', { name: /Exportar PDF/i })).toBeVisible({ timeout: 15_000 });

      // O contato novo nao tem dados pessoais, entao o card abre no estado
      // vazio. Ele expoe "Adicionar dados" (DadosPessoaisCard.tsx), que liga o
      // modo de edicao; sem ela o campo do conjuge nem existe no DOM.
      await page.getByRole('button', { name: /Adicionar dados/i }).click();
      await page.getByPlaceholder(/nome do cônjuge/i).fill('Maria Test');
      await page.getByRole('button', { name: /^Salvar$/i }).click();

      await expect(page.getByText('Maria Test')).toBeVisible();

      // Check history
      await page.locator('button').filter({ has: page.locator('svg.lucide-history') }).click();
      await expect(page.getByText(/Histórico Familiar/i)).toBeVisible();
    } finally {
      const criado = await idDoContatoPorNome(firstName).catch(() => null);
      if (criado) await arquivarContatoDeJornada(criado);
    }
  });
});