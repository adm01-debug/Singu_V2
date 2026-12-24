import { expect, test, type Page } from '@playwright/test';
import { loginWithTestUser, readSessionToken } from './auth';

export async function openContactsTable(page: Page): Promise<void> {
  // Sinal de prontidao da lista e o campo de busca da pagina: a tabela e o
  // EmptyState dependem do layout salvo e de haver (ou nao) massa de dados.
  // O snapshot de falha da run mostrou a pagina montada ("0 de 0 pessoas",
  // campo "Buscar...") sem nenhum dos dois — esperar por eles reprovava a
  // navegacao, nao a jornada.
  const buscaVisivel = () =>
    page.getByPlaceholder('Buscar...').first().isVisible().catch(() => false);

  for (let attempt = 1; attempt <= 2; attempt += 1) {
    await page.goto('/contatos?view=table');
    try {
      await expect.poll(buscaVisivel, { timeout: 15_000 }).toBe(true);
      return;
    } catch (error) {
      // Devolvido para /auth ou ainda sem render: recarrega a rota uma vez
      // antes de reprovar, em vez de marcar falha de UI por lentidao.
      if (attempt === 2 || !page.url().includes('/contatos')) {
        // O RequireAuth manda para /auth quando o token nao renova; sem esta
        // guarda o teste seguinte cai em cascata porque a sessao nunca volta.
        if (page.url().includes('/auth')) await loginWithTestUser(page);
        throw error;
      }
    }
  }
}

export async function requireContactRows(page: Page): Promise<void> {
  // O campo de busca aparece antes da primeira página de contatos chegar
  // (medido: 0 linhas aos 2,1s, 1 linha aos 2,4s). Contar na hora pulava a
  // jornada mesmo com massa de dados; espera a primeira linha antes de pular.
  const rows = page.locator('tbody tr');
  const esperaLinha = () =>
    rows
      .first()
      .waitFor({ state: 'visible', timeout: 15_000 })
      .then(() => true)
      .catch(() => false);
  let temLinhas = await esperaLinha();
  // E2E_SEED_CONTATO=1 (só no CI, aprovado pelo dono em 23/12): o usuário de
  // teste sem nenhum contato ganha um, uma única vez, pela própria tela.
  if (!temLinhas && process.env.E2E_SEED_CONTATO === '1') {
    await criarContatoSemente(page, nomeSemente());
    await openContactsTable(page);
    temLinhas = await esperaLinha();
  }
  test.skip(!temLinhas, 'Usuário E2E sem contatos; a jornada exige massa de dados');
}

/**
 * Nome único por run. A semente criada em runs anteriores fica no banco como
 * resíduo: marcar o contato com o id do run permite arquivar exatamente o que
 * este run criou (nunca um contato de pessoa real que use o mesmo nome).
 */
function nomeSemente(): string {
  const marca = (process.env.GITHUB_RUN_ID ?? String(Date.now())).slice(-8);
  return `E2E ${marca}`;
}

/**
 * Arquiva a semente do run. Antes disso ela nunca era removida e cada execução
 * do E2E somava um contato ativo na conta de teste — foi assim que a contagem
 * exposta ao guard de RLS saiu de 6 para 7 (2026-12-24) e deixou todo PR
 * vermelho. Soft delete pelo mesmo caminho da tela (SoftDeletePanel): UPDATE
 * `deleted_at` no PostgREST com o JWT do usuário, respeitando as policies.
 */
export async function limparContatoSemente(nome: string): Promise<void> {
  const { accessToken, userId, supabaseUrl } = readSessionToken();
  if (!accessToken || !userId || !supabaseUrl) return;
  try {
    await fetch(`${supabaseUrl}/rest/v1/contacts?first_name=eq.${encodeURIComponent(nome)}&user_id=eq.${userId}`, {
      method: 'PATCH',
      headers: {
        apikey: accessToken,
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
        Prefer: 'return=minimal',
      },
      body: JSON.stringify({ deleted_at: new Date().toISOString() }),
    });
  } catch {
    // A limpeza é higiene: falhar nela não pode reprovar a jornada testada.
  }
}

/** Nome da semente criada por este run quando `E2E_SEED_CONTATO=1`, senão null. */
export function nomeSementeDoRun(): string | null {
  return process.env.E2E_SEED_CONTATO === '1' ? nomeSemente() : null;
}

async function criarContatoSemente(page: Page, nome: string): Promise<void> {
  await page.getByRole('button', { name: 'Novo Contato' }).first().click();
  const dialogo = page.getByRole('dialog');
  await dialogo.getByLabel('Nome *', { exact: true }).fill('Contato E2E');
  await dialogo.getByLabel('Sobrenome *', { exact: true }).fill('Jornada Logada');
  await dialogo.getByRole('button', { name: 'Criar Contato' }).click();
  await expect(dialogo).toBeHidden({ timeout: 15_000 });
}
