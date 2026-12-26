import { expect, test, type Page } from '@playwright/test';
import { loginWithTestUser } from './auth';

/**
 * Zera os circuit breakers de `src/lib/externalData.ts`.
 *
 * Eles sao estado de modulo do bundle e sobrevivem de um spec para o outro no
 * mesmo browser (`workers: 1` no CI). Quando um spec acumula 3 falhas 5xx do
 * banco, o breaker passa a lancar `CircuitOpenError` por 30s e todos os specs
 * seguintes falham sem nem chamar a rede — foi assim que
 * `contato-carnegie.spec.ts` caiu depois de `contacts-rapport.spec.ts`.
 *
 * Sem o canal `window.__SINGU_E2E__` (build sem VITE_E2E_HOOKS=1) isto e no-op:
 * o teste segue, apenas sem a protecao.
 */
export async function resetCircuitBreakers(page: Page): Promise<void> {
  // addInitScript roda antes de qualquer script da pagina no proximo load, o
  // que cobre a primeira navegacao (contexto ainda sem origem) e o reload que
  // o RequireAuth provoca. O handler e removido logo depois de disparar para
  // nao ressuscitar o breaker em recarregamentos posteriores do mesmo teste.
  const handler = () => {
    const hook = (window as unknown as { __SINGU_E2E__?: { resetExternalDataCircuitBreakers?: () => void } })
      .__SINGU_E2E__;
    hook?.resetExternalDataCircuitBreakers?.();
  };
  await page.addInitScript(handler).catch(() => undefined);
  await page.evaluate(handler).catch(() => undefined);
}

export async function openContactsTable(page: Page): Promise<void> {
  // Sinal de prontidao da lista e o campo de busca da pagina: a tabela e o
  // EmptyState dependem do layout salvo e de haver (ou nao) massa de dados.
  // O snapshot de falha da run mostrou a pagina montada ("0 de 0 pessoas",
  // campo "Buscar...") sem nenhum dos dois — esperar por eles reprovava a
  // navegacao, nao a jornada.
  await resetCircuitBreakers(page);
  const buscaVisivel = () =>
    page.getByPlaceholder('Buscar...').first().isVisible().catch(() => false);

  for (let attempt = 1; attempt <= 2; attempt += 1) {
    await page.goto('/contatos?view=table');
    await resetCircuitBreakers(page);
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
    await criarContatoSemente(page);
    await openContactsTable(page);
    temLinhas = await esperaLinha();
  }
  test.skip(!temLinhas, 'Usuário E2E sem contatos; a jornada exige massa de dados');
}

async function sementeJaExiste(page: Page): Promise<boolean> {
  // Lista vazia = semente não existe, sem precisar procurar. Sem este corte a
  // função esperava 10s por uma linha que nunca vem (a semente é justamente o
  // que falta) e, somado às demais esperas, estourava o timeout de 90s do spec
  // contato-carnegie.spec.ts.
  if (await page.locator('tbody tr').first().isVisible().catch(() => false) === false) return false;
  // A semente tem nome fixo, então basta procurá-la na própria tela: se o
  // texto aparece na lista, ela já foi criada em alguma run anterior.
  const busca = page.getByPlaceholder('Buscar...').first();
  if (!(await busca.isVisible().catch(() => false))) return false;
  await busca.fill('Contato E2E');
  const achou = await page
    .locator('tbody tr', { hasText: 'Contato E2E' })
    .first()
    .waitFor({ state: 'visible', timeout: 10_000 })
    .then(() => true)
    .catch(() => false);
  // Devolve a lista ao estado original: a semente e criada logo depois e o
  // filtro "Contato E2E" poderia esconder o botao de novo contato em telas
  // onde a busca fica visivel.
  await busca.fill('').catch(() => undefined);
  return achou;
}

async function criarContatoSemente(page: Page): Promise<void> {
  // Sem esta guarda, cada run que não acha contato criava outro igual. Como o
  // banco do teste é o de produção, os duplicados ficavam para sempre e
  // estouravam o baseline de exposição RLS (contacts 6 -> 7 e subindo).
  if (await sementeJaExiste(page).catch(() => false)) return;
  await page.getByRole('button', { name: 'Novo Contato' }).first().click();
  const dialogo = page.getByRole('dialog');
  await dialogo.getByLabel('Nome *', { exact: true }).fill('Contato E2E');
  await dialogo.getByLabel('Sobrenome *', { exact: true }).fill('Jornada Logada');
  await dialogo.getByRole('button', { name: 'Criar Contato' }).click();
  // O app engole a falha de gravação em um toast destrutivo e mantém o
  // diálogo aberto; sem ler o toast o teste só diz "esperava hidden" e
  // esconde o motivo (403, timeout, validação).
  // O projeto convive com dois toasters (sonner e o radix de use-toast). O
  // useContacts usa o radix, por isso o seletor precisa cobrir os dois: com
  // apenas [data-sonner-toast] o helper nunca achava a mensagem e reportava o
  // subtítulo do diálogo ("Preencha os dados do contato"), escondendo a causa.
  const falha = page
    .locator(
      '[data-sonner-toast][data-type="error"], [data-sonner-toast].destructive, [aria-label="Notifications"] li',
    )
    .first();
  const gravou = await expect(dialogo)
    .toBeHidden({ timeout: 15_000 })
    .then(() => true)
    .catch(() => false);
  if (!gravou) {
    const motivo = await falha.innerText({ timeout: 2_000 }).catch(async () => {
      const texto = await dialogo.innerText().catch(() => '');
      return texto.replace(/\s+/g, ' ').slice(0, 600) || 'diálogo segue aberto sem mensagem visível';
    });
    throw new Error(`Criar Contato não gravou: ${motivo.replace(/\s+/g, ' ').slice(0, 600)}`);
  }
}
