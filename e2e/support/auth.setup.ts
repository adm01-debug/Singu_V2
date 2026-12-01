import { expect, test as setup } from '@playwright/test';
import { ESTADO_AUTENTICADO } from './auth';

const EMAIL = process.env.E2E_USER_EMAIL;
const PASS = process.env.E2E_USER_PASS;

/**
 * Faz UM login por execucao e guarda o estado em `e2e/.auth/user.json`.
 *
 * Antes daqui cada teste refazia `signInWithPassword` real contra o Supabase de producao
 * com o mesmo usuario E2E: ~13 testes x 3 navegadores = ~39 logins por execucao. Com
 * varias execucoes de CI ao mesmo tempo (`.github/workflows/ci.yml` nao tem `concurrency`),
 * o login passava a travar em `/auth` e derrubava o job inteiro — em PRs que nem tocavam
 * no front. Com o estado reaproveitado sao 1 login por execucao.
 *
 * Se as credenciais nao estiverem no ambiente, grava um estado vazio: os testes que
 * precisam de sessao ja se protegem com `requireTestCredentials()`.
 */
setup('autentica uma vez e guarda o estado', async ({ page }) => {
  if (!EMAIL || !PASS) {
    await page.context().storageState({ path: ESTADO_AUTENTICADO });
    return;
  }

  await page.goto(`${process.env.E2E_BASE_URL ?? ''}/auth`);
  await page.getByLabel(/e-?mail/i).fill(EMAIL);
  await page.getByLabel(/^senha$/i).fill(PASS);
  await page.getByRole('button', { name: 'Entrar', exact: true }).click();

  // Nao afirmar a rota de destino: sem `location.state.from` o app manda para /onboarding
  // (src/pages/Auth.tsx:86-88), que nao casa com /(dashboard|index|$)/. O que importa aqui e
  // o que o storageState realmente captura — a chave de sessao no localStorage, que o
  // GoTrueClient grava antes de resolver o signInWithPassword.
  await expect(page).not.toHaveURL(/\/auth(\?|$)/, { timeout: 30_000 });
  await page.waitForFunction(
    () => Object.keys(localStorage).some((k) => k.startsWith('sb-') && k.endsWith('-auth-token')),
    null,
    { timeout: 15_000 },
  );

  await page.context().storageState({ path: ESTADO_AUTENTICADO });
});
