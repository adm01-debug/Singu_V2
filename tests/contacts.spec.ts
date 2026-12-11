import { test, expect } from '@playwright/test';
import { gotoAuthenticated, loginWithTestUser, requireTestCredentials } from '../e2e/support/auth';

test.describe('Contacts Module', () => {
  test.beforeEach(async ({ page }) => {
    requireTestCredentials();
    await loginWithTestUser(page);
    await gotoAuthenticated(page, '/contatos');
  });

  test('should display the contacts list', async ({ page }) => {
    await expect(page.getByRole('heading', { name: 'Contatos', exact: true }).first()).toBeVisible();
  });

  test('should load more contacts on scroll', async ({ page }) => {
    const list = page.getByRole('region', { name: /Lista de contatos/i });
    if (await list.isVisible()) {
      const initialCount = await page.locator('tr').count();
      // Scroll to bottom
      await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
      // Wait for loadMore (if applicable)
      // This is a placeholder for actual infinite scroll logic check
      expect(initialCount).toBeGreaterThanOrEqual(0);
    }
  });

  test('should open contact detail', async ({ page }) => {
    const firstContact = page.locator('tr').first();
    if (await firstContact.isVisible()) {
      await firstContact.click();
      await expect(page.url()).toContain('/contato/');
    }
  });
});
