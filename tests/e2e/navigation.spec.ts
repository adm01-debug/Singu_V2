import { test, expect } from '@playwright/test';
import { loginWithTestUser, requireTestCredentials } from '../../e2e/support/auth';

/**
 * E2E tests for Auth flow: login, navigation, and logout.
 */
test.describe('Autenticação e Navegação E2E', () => {
  test('deve redirecionar usuário não autenticado para /auth', async ({ page }) => {
    await page.goto('/');
    await expect(page).toHaveURL(/\/auth/);
    await expect(page.getByRole('heading', { name: 'SINGU', exact: true }).first()).toBeVisible();
    await expect(page.getByRole('button', { name: 'Entrar', exact: true })).toBeVisible();
  });

  test('deve alternar entre Login e Cadastro no formulário', async ({ page }) => {
    await page.goto('/auth');

    await expect(page.getByRole('heading', { name: 'Entrar', exact: true })).toBeVisible();

    await page.getByRole('button', { name: 'Criar conta', exact: true }).click();
    await expect(page.getByRole('heading', { name: 'Criar conta', exact: true })).toBeVisible();
    await expect(page.locator('label[for="firstName"]')).toBeVisible();

    await page.getByRole('button', { name: 'Entrar', exact: true }).click();
    await expect(page.getByRole('heading', { name: 'Entrar', exact: true })).toBeVisible();
  });

  test('deve validar campos obrigatórios no login', async ({ page }) => {
    await page.goto('/auth');
    // O form desabilita o submit enquanto o modo de auth carrega; clicar antes
    // do render completo não dispara validação nenhuma.
    await page.getByRole('heading', { name: 'Entrar', exact: true }).waitFor({ timeout: 15_000 });
    await page.click('button[type="submit"]');
    
    await expect(page.locator('text=Email inválido')).toBeVisible({ timeout: 15_000 });
    // SEG-004 subiu o minimo de 6 para 12 na politica de senha forte, que vale
    // para criar/trocar senha. No login a mensagem e "Informe sua senha"; o
    // regex aceita as duas para nao quebrar de novo se a politica mudar.
    await expect(page.getByText(/Senha deve ter no mínimo \d+ caracteres|Informe sua senha/)).toBeVisible({ timeout: 15_000 });
  });

  test('deve permitir navegação entre páginas protegidas após login', async ({ page }) => {
    requireTestCredentials();
    await loginWithTestUser(page);

    // Check main navigation elements
    const sidebar = page.getByRole('navigation', { name: 'Menu principal' });
    await expect(sidebar).toBeVisible({ timeout: 30_000 });
    
    // Test navigation to Contacts
    await sidebar.locator('a[href="/contatos"]').click();
    await expect(page).toHaveURL(/\/contatos/);
    await expect(page.getByRole('heading', { name: /Contatos/i }).first()).toBeVisible({ timeout: 15_000 });
    
    // Test navigation to Companies
    await sidebar.locator('a[href="/empresas"]').click();
    await expect(page).toHaveURL(/\/empresas/);
    await expect(page.getByRole('heading', { name: /Empresas/i }).first()).toBeVisible({ timeout: 15_000 });
    
    // Test logout via user menu
    await page.click('button[aria-label="Menu do usuário"]');
    await page.getByRole('menuitem', { name: 'Sair' }).click();
    
    // Should redirect back to auth
    await expect(page).toHaveURL(/\/auth/);
  });
});

test.describe('Páginas Públicas E2E', () => {
  test('deve carregar a página de Status sem autenticação', async ({ page }) => {
    await page.goto('/status');
    await expect(page.getByRole('heading', { name: 'Status do Sistema' })).toBeVisible();
    await expect(page.getByText('SINGU CRM — Monitoramento de Saúde do Sistema')).toBeVisible();
  });

  test('deve carregar o Design System sem autenticação', async ({ page }) => {
    await page.goto('/design-system');
    await expect(page.getByRole('main', { name: 'Nexus Design System' })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Tokens Nexus que comandam a identidade' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Primary action' })).toBeVisible();
  });

  test('deve mostrar 404 para landing page inexistente', async ({ page }) => {
    await page.goto('/lp/non-existent-slug-12345');
    // A landing só decide o 404 depois da consulta ao banco; sem prazo próprio
    // o expect padrão (5s) expira antes do card aparecer.
    await expect(page.getByRole('heading', { name: 'Página não encontrada' }))
      .toBeVisible({ timeout: 20_000 });
  });
});
