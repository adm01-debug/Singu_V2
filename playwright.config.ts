import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
  testDir: '.',
  globalTimeout: process.env.CI ? 30 * 60 * 1000 : undefined,
  // As assercoes de pos-login ja esperam 45s (o contexto de auth pode devolver
  // para /auth antes do listener SIGNED_IN). Com o padrao de 30s o proprio
  // beforeEach morria antes, e o job inteiro caia junto.
  timeout: process.env.CI ? 90_000 : 30_000,
  // O `expect` padrao do Playwright e 5s. Em CI a SPA roda contra o Supabase de
  // producao: uma pagina que dispara fetch pos-render (ex.: /contatos) pode
  // levar mais de 5s apenas para montar o heading, e o teste morria por
  // lentidao do backend, nao por regressao de UI. 20s mantem o teste sensivel a
  // quebra real e imune a picos de latencia do banco.
  expect: { timeout: process.env.CI ? 20_000 : 5_000 },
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
  projects: [
    {
      name: 'e2e-chromium',
      testDir: './e2e',
      // Os specs e2e nunca exercitam o modo offline. Com o Service Worker do
      // VitePWA registrado, o fetch sai do worker e NAO e interceptado por
      // page.route: no WebKit a escrita do Deal Room escapa do mock, toma 401
      // do Supabase de producao e o teste falha de forma intermitente.
      use: { ...devices['Desktop Chrome'], serviceWorkers: 'block' },
    },
    {
      name: 'e2e-firefox',
      testDir: './e2e',
      use: { ...devices['Desktop Firefox'], serviceWorkers: 'block' },
    },
    {
      name: 'e2e-webkit',
      testDir: './e2e',
      use: { ...devices['Desktop Safari'], serviceWorkers: 'block' },
    },
    {
      name: 'regression-chromium',
      testDir: './tests',
      testIgnore: ['**/integration/**', '**/security/**', '**/stress/**', '**/load/**', '**/rls/**'],
      use: { ...devices['Desktop Chrome'] },
    },
  ],
  webServer: {
    // O bundle servido pelo preview precisa carregar o canal de diagnostico do
    // E2E (window.__SINGU_E2E__): rebuild deterministico antes de subir o
    // servidor garante que o spec nao dependa de um dist antigo ou de build
    // manual previo.
    // No CI o app é montado contra o backend descartável (scripts/ci/backend-descartavel), nunca contra a produção.
    command: `npm run build${process.env.E2E_BACKEND_DESCARTAVEL === '1' ? ' && node scripts/ci/backend-descartavel/csp.mjs' : ''} && npm run preview -- --host 127.0.0.1 --port 8080`,
    env: { VITE_E2E_HOOKS: '1' },
    url: 'http://localhost:8080',
    timeout: 300_000, // o build entra nesta espera
    reuseExistingServer: !process.env.CI,
  },
});
