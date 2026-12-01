import { defineConfig, devices } from '@playwright/test';
import { ESTADO_AUTENTICADO } from './e2e/support/auth';

export default defineConfig({
  testDir: '.',
  globalTimeout: process.env.CI ? 30 * 60 * 1000 : undefined,
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 1 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: process.env.CI ? [['github'], ['html']] : 'html',
  use: {
    baseURL: 'http://localhost:8080',
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    video: 'on-first-retry',
  },
  // 5s (o padrao) nao cobre o shell autenticado nem o signOut do Supabase sob carga de CI:
  // era onde navigation.spec.ts:42 e :59 estouravam. Os asserts que ja precisavam de mais
  // tempo passavam 15_000 na mao; agora e o padrao.
  expect: { timeout: 15_000 },
  projects: [
    // Faz UM login por execucao e guarda a sessao. Antes, cada teste refazia
    // signInWithPassword real contra o Supabase de producao com o mesmo usuario E2E
    // (~39 logins por execucao), e com varias execucoes de CI ao mesmo tempo o login
    // travava em /auth e derrubava o job de PRs que nem tocavam no front.
    {
      name: 'e2e-setup',
      testDir: './e2e/support',
      testMatch: /auth\.setup\.ts/,
      use: { ...devices['Desktop Chrome'] },
    },
    {
      name: 'e2e-chromium',
      testDir: './e2e',
      testIgnore: ['**/support/**'],
      dependencies: ['e2e-setup'],
      use: { ...devices['Desktop Chrome'], storageState: ESTADO_AUTENTICADO },
    },
    {
      name: 'e2e-firefox',
      testDir: './e2e',
      testIgnore: ['**/support/**'],
      dependencies: ['e2e-setup'],
      use: { ...devices['Desktop Firefox'], storageState: ESTADO_AUTENTICADO },
    },
    {
      name: 'e2e-webkit',
      testDir: './e2e',
      testIgnore: ['**/support/**'],
      dependencies: ['e2e-setup'],
      use: { ...devices['Desktop Safari'], storageState: ESTADO_AUTENTICADO },
    },
    {
      name: 'regression-chromium',
      testDir: './tests',
      testIgnore: ['**/integration/**', '**/security/**', '**/stress/**', '**/load/**', '**/rls/**'],
      dependencies: ['e2e-setup'],
      use: { ...devices['Desktop Chrome'], storageState: ESTADO_AUTENTICADO },
    },
  ],
  webServer: {
    command: 'npm run preview -- --host 127.0.0.1 --port 8080',
    url: 'http://localhost:8080',
    reuseExistingServer: !process.env.CI,
  },
});
