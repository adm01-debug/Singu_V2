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
  if (!accessToken || !userId || !supabaseUrl) return null;
  const query = new URLSearchParams({ select: 'id', user_id: `eq.${userId}`, first_name: `eq.${nome}`, limit: '1' });
  const resposta = await fetch(`${supabaseUrl}/rest/v1/contacts?${query}`, {
    headers: { apikey: accessToken, Authorization: `Bearer ${accessToken}` },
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

      await page.getByLabel(/nome/i).first().fill(firstName);
      await page.getByLabel(/sobrenome/i).fill('Test');

      // Fill Hobbies and Interests
      await page.getByLabel(/hobbies/i).fill('Futebol, Leitura');
      await page.getByLabel(/interesses/i).fill('IA, Tecnologia');

      await page.getByRole('button', { name: /salvar|criar/i }).click();

      // Verify visibility in the list
      await expect(page.getByText(firstName)).toBeVisible({ timeout: 10_000 });

      // Check for badges
      await expect(page.getByText(/Futebol/)).toBeVisible();
      await expect(page.getByText(/IA/)).toBeVisible();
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
    await page.goto(`${BASE}/contatos`);
    // Click on the first contact
    await page.locator('article').first().click();
    
    // Wait for Ficha 360 to load
    await expect(page.getByText(/Ficha 360/)).toBeVisible({ timeout: 15_000 });
    
    // Find the family card and edit
    const editBtn = page.locator('button').filter({ hasText: /edit/i }).first();
    await editBtn.click();
    
    await page.getByPlaceholder(/nome do cônjuge/i).fill('Maria Test');
    await page.getByRole('button', { name: /salvar/i }).first().click();
    
    await expect(page.getByText('Maria Test')).toBeVisible();
    
    // Check history
    await page.locator('button').filter({ has: page.locator('svg.lucide-history') }).click();
    await expect(page.getByText(/Histórico Familiar/i)).toBeVisible();
  });
});