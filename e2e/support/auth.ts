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

/** Onde o projeto `e2e-setup` guarda a sessao reaproveitada pelos demais projetos. */
export const ESTADO_AUTENTICADO = 'e2e/.auth/user.json';

/**
 * Garante uma sessao autenticada na pagina.
 *
 * O projeto `e2e-setup` do playwright.config.ts ja fez o login e os projetos de navegador
 * herdam o `storageState`, entao o caminho normal aqui e so navegar e constatar que a
 * sessao existe — sem bater no Supabase de novo. O login de verdade ficou como fallback,
 * para quem roda um spec isolado sem o projeto de setup.
 */
export async function loginWithTestUser(page: Page): Promise<void> {
  // Mesma origem que os specs usam em `BASE`, senao o login iria para o baseURL do
  // config enquanto os testes navegariam para outro host.
  await page.goto(process.env.E2E_BASE_URL ?? '/');

  // Decidir pela sessao, nao pela URL: o storageState injeta o localStorage antes de
  // qualquer script rodar, enquanto a URL logo apos o `load` e sempre '/' — RequireAuth
  // mostra loader e so navega para /auth depois de getSession() resolver.
  const temSessao = await page.evaluate(() =>
    Object.keys(localStorage).some((k) => k.startsWith('sb-') && k.endsWith('-auth-token')),
  );

  if (!temSessao) {
    await page.goto(`${process.env.E2E_BASE_URL ?? ''}/auth`);
    await page.getByLabel(/e-?mail/i).fill(EMAIL!);
    await page.getByLabel(/^senha$/i).fill(PASS!);
    await page.getByRole('button', { name: 'Entrar', exact: true }).click();
    // Sem `location.state.from`, src/pages/Auth.tsx:86 manda para /onboarding, e
    // src/pages/Onboarding.tsx renderiza o wizard FORA do AppLayout — ou seja, sem o
    // `navigation "Menu principal"` que a barreira abaixo espera (ele existe apenas em
    // AppSidebar.tsx:207 e MobileBottomNav.tsx:152). Sair de /auth e ir para a raiz deixa
    // os dois caminhos, storageState e login real, terminando no mesmo shell.
    await expect(page).not.toHaveURL(/\/auth(\?|$)/, { timeout: 30_000 });
    await page.goto(process.env.E2E_BASE_URL ?? '/');
  }

  // Devolver o controle so com o shell autenticado montado. Sem esta barreira, o boot do
  // app (restaurar sessao + montar AppLayout) era cobrado do orcamento de 30s do teste e
  // estourava num passo sem relacao, mais adiante.
  await expect(page.getByRole('navigation', { name: 'Menu principal' })).toBeVisible({
    timeout: 30_000,
  });
}
