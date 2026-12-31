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
const LOGIN_TOKEN_TIMEOUT = 15_000;
const LOGIN_BACKOFF_MS = 5_000;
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

interface SupabaseSession {
  access_token?: string;
  user?: { id?: string };
}

/**
 * Tokens da sessão gravada pelo primeiro login do run.
 *
 * A limpeza pós-jornada fala com o PostgREST usando o JWT do próprio usuário
 * de teste (as policies de `contacts` exigem `auth.uid()`): nada de
 * service_role no CI.
 */
export function readSessionToken(): { accessToken?: string; userId?: string; supabaseUrl?: string } {
  const items = readSession()?.origins?.find((origin) => origin.localStorage.length > 0)?.localStorage ?? [];
  const chave = items.find((item) => item.name.startsWith('sb-') && item.name.endsWith('-auth-token'));
  if (!chave) return {};
  try {
    const bruto = JSON.parse(chave.value) as SupabaseSession;
    return {
      accessToken: bruto.access_token,
      userId: bruto.user?.id,
      supabaseUrl: process.env.VITE_SUPABASE_URL,
    };
  } catch {
    return {};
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
/**
 * O webkit aborta o reload com "Frame load interrupted" quando o app dispara um
 * redirecionamento client-side (RequireAuth) durante o load — não é falha de
 * sessão, mas derrubava specs inteiros. Espera só o DOM e repete uma vez.
 */
async function reloadSemInterrupcao(page: Page): Promise<void> {
  for (let attempt = 1; attempt <= 2; attempt += 1) {
    try {
      await page.reload({ waitUntil: 'domcontentloaded', timeout: 30_000 });
      return;
    } catch (error) {
      const mensagem = error instanceof Error ? error.message : String(error);
      if (attempt === 2 || !/Frame load interrupted|Navigation interrupted/i.test(mensagem)) throw error;
    }
  }
}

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
  await reloadSemInterrupcao(page);

  try {
    await waitForAuthenticatedUrl(page, 15_000);
    return true;
  } catch {
    dropSession();
    return false;
  }
}

/** Rota para onde o RequireAuth devolve quem não tem sessão válida. */
export const AUTH_ROUTE = /\/auth(?:[?#]|$)/;

/**
 * Navega para uma rota protegida já autenticado.
 *
 * Com um único worker no CI, um teste que perde a sessão (storage limpo,
 * sign-out, token não renovado) derruba todos os seguintes como "element(s) not
 * found": o RequireAuth manda para /auth e o teste espera um elemento de uma
 * tela que nunca monta. Aqui, cair em /auth dispara um novo login e repete a
 * navegação uma única vez.
 */
export async function gotoAuthenticated(page: Page, path: string): Promise<void> {
  await page.goto(path);
  if (!AUTH_ROUTE.test(new URL(page.url()).pathname)) return;
  dropSession();
  await loginWithTestUser(page);
  await page.goto(path);
  await expect(page).not.toHaveURL(AUTH_ROUTE, { timeout: 45_000 });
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
    // O prazo é curto porque a causa real é o gateway recusando a rajada
    // (502/504) e não o tempo do login: esperar 30s aqui só atrasa os 98
    // testes.
    const tokenResponse = page
      .waitForResponse((response) => response.url().includes('/auth/v1/token'), { timeout: LOGIN_TOKEN_TIMEOUT })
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
    // Recuar antes de repetir: o login que falhou por 429/502/504 precisa que a
    // rajada diminua, e repetir na hora é justamente o que o gateway está
    // recusando.
    if (attempt < LOGIN_ATTEMPTS) {
      // Sem condicao observavel: a espera existe para a rajada contra o gateway diminuir.
      // eslint-disable-next-line sonarjs/no-fixed-wait-in-tests
      await page.waitForTimeout(LOGIN_BACKOFF_MS * attempt);
    }
  }

  throw new Error(
    `login não concluiu após ${LOGIN_ATTEMPTS} tentativas (url atual: ${page.url()}` +
      (feedback ? `; última resposta: ${feedback}` : '; nenhum aviso na tela') +
      ')',
  );
}
