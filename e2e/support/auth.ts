import { expect, test, type Page } from '@playwright/test';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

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
export const AUTHENTICATED_URL = /\/(dashboard|index|interacoes|onboarding|$)/;

export async function waitForAuthenticatedUrl(page: Page, timeout = 45_000): Promise<void> {
  await expect(page).toHaveURL(AUTHENTICATED_URL, { timeout });
}

type StorageState = {
  origins?: { origin: string; localStorage: { name: string; value: string }[] }[];
};

const LOGIN_ATTEMPTS = 3;
const SESSION_DIR = join(tmpdir(), 'singu-e2e-auth');

const sessionFile = () => join(SESSION_DIR, `storage-${EMAIL ?? 'anon'}.json`);

function readSession(): StorageState | null {
  if (!EMAIL || !existsSync(sessionFile())) return null;
  try {
    return JSON.parse(readFileSync(sessionFile(), 'utf8')) as StorageState;
  } catch {
    dropSession();
    return null;
  }
}

function writeSession(state: unknown): void {
  try {
    mkdirSync(SESSION_DIR, { recursive: true });
    writeFileSync(sessionFile(), JSON.stringify(state), 'utf8');
  } catch {
    // O cache é uma otimização: falhar ao gravar não invalida o teste.
  }
}

function dropSession(): void {
  try {
    rmSync(sessionFile(), { force: true });
  } catch {
    // Nada a fazer: o próximo login simplesmente não encontra o cache.
  }
}

async function readAuthFeedback(page: Page): Promise<string> {
  const toast = page.locator('[data-sonner-toast]').first();
  try {
    return (await toast.innerText({ timeout: 2_000 })).replace(/\s+/g, ' ').trim();
  } catch {
    return '';
  }
}

/**
 * Reaproveita a sessão gravada pelo primeiro login do run.
 *
 * Cada spec chamava o login no beforeEach e o Supabase Auth limita requisições
 * de senha por IP: com 98 testes parte dos logins voltava para /auth sem
 * sessão, e o teste caía no próprio beforeEach. Uma sessão por run elimina a
 * causa. O token entra por localStorage + reload (e não por addInitScript) para
 * não ressuscitar a sessão em testes que fazem logout.
 */
async function loginWithStoredSession(page: Page): Promise<boolean> {
  const items = readSession()?.origins?.find((origin) => origin.localStorage.length > 0)?.localStorage ?? [];
  if (items.length === 0) {
    if (existsSync(sessionFile())) dropSession();
    return false;
  }

  await page.goto('/');
  await page.evaluate((entries) => {
    for (const { name, value } of entries) window.localStorage.setItem(name, value);
  }, items);
  await page.reload();

  try {
    await waitForAuthenticatedUrl(page, 15_000);
    return true;
  } catch {
    dropSession();
    return false;
  }
}

export async function loginWithTestUser(page: Page): Promise<void> {
  if (await loginWithStoredSession(page)) return;

  await page.goto('/auth');
  // src/lib/rateLimiter.ts guarda o lockout em localStorage; uma tentativa
  // anterior no mesmo contexto não pode bloquear a próxima.
  await page.evaluate(() => window.localStorage.removeItem('auth_rate_limit_v1'));
  await page.getByLabel(/e-?mail/i).fill(EMAIL!);

  let feedback = '';
  for (let attempt = 1; attempt <= LOGIN_ATTEMPTS; attempt += 1) {
    if (!page.url().includes('/auth')) {
      await page.goto('/auth');
    }
    // O submit só termina quando o /auth/v1/token responde: sincronizar no
    // payload (e não em sleep) também deixa o código HTTP do erro visível.
    const tokenResponse = page
      .waitForResponse((response) => response.url().includes('/auth/v1/token'), { timeout: 30_000 })
      .catch(() => null);
    await page.getByLabel(/^senha$/i).fill(PASS!);
    await page.getByRole('button', { name: 'Entrar', exact: true }).click();
    const resposta = await tokenResponse;
    try {
      await waitForAuthenticatedUrl(page, 20_000);
      writeSession(await page.context().storageState());
      return;
    } catch {
      const status = resposta ? `http ${resposta.status()}` : 'sem resposta de /auth/v1/token';
      const aviso = await readAuthFeedback(page);
      feedback = aviso ? `${status} — "${aviso}"` : status;
    }
    await expect(page.getByRole('button', { name: 'Entrar', exact: true })).toBeEnabled({ timeout: 15_000 });
  }

  throw new Error(
    `login não concluiu após ${LOGIN_ATTEMPTS} tentativas (url atual: ${page.url()}` +
      (feedback ? `; última resposta: ${feedback}` : '; nenhum aviso na tela') +
      ')',
  );
}
