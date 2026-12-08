import { expect, test, type Page } from '@playwright/test';

const EMAIL = process.env.E2E_USER_EMAIL;
const PASS = process.env.E2E_USER_PASS;

export function requireTestCredentials(): void {
  test.skip(!EMAIL || !PASS, 'E2E_USER_EMAIL/E2E_USER_PASS não definidos');
}

export function requireWritableEnvironment(): void {
  test.skip(
    process.env.E2E_ALLOW_WRITES !== '1',
    'Jornada grava dados; defina E2E_ALLOW_WRITES=1 somente em ambiente descartável',
  );
}

/**
 * Espera a URL pós-login sair de /auth.
 *
 * Uma única asserção de URL logo após o clique perde a corrida com o
 * RequireAuth (src/hooks/useAuth.tsx:379-381): no primeiro render o contexto de
 * auth ainda está `loading`, `user` é null e o redirect para /auth acontece
 * antes de o listener SIGNED_IN rodar. Por isso o prazo é longo.
 */
export const AUTHENTICATED_URL = /\/(dashboard|index|interacoes|$)/;

export async function waitForAuthenticatedUrl(page: Page, timeout = 45_000): Promise<void> {
  await expect(page).toHaveURL(AUTHENTICATED_URL, { timeout });
}

export async function loginWithTestUser(page: Page): Promise<void> {
  await page.goto('/auth');
  await page.getByLabel(/e-?mail/i).fill(EMAIL!);
  await page.getByLabel(/^senha$/i).fill(PASS!);
  await page.getByRole('button', { name: 'Entrar', exact: true }).click();
  await waitForAuthenticatedUrl(page);
}
