import { expect, test, type Page } from '@playwright/test';
import { loginWithTestUser, readSessionToken } from './auth';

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
  const esperaLinha = (timeout = 15_000) =>
    rows
      .first()
      .waitFor({ state: 'visible', timeout })
      .then(() => true)
      .catch(() => false);
  // A conta do usuário de QA é higienizada a cada run (ver limparResiduosDeJornada):
  // ficar sem contatos é o estado normal, não uma falha. Espera pouco aqui para
  // não gastar 15s antes de semear.
  let temLinhas = await esperaLinha(5_000);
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
  // A semente tem nome fixo, então basta procurá-la na própria tela: se o
  // texto aparece na lista, ela já foi criada em alguma run anterior.
  // A busca é assíncrona no servidor: depois do fill a lista pode ainda mostrar
  // as linhas antigas. Por isso procura também sem busca e confirma pelo nome
  // completo antes de limpar o filtro.
  const procura = async () => {
    const busca = page.getByPlaceholder('Buscar...').first();
    if (await busca.isVisible().catch(() => false)) await busca.fill('Contato E2E');
    const achou = await page
      .locator('tbody tr', { hasText: 'Contato E2E' })
      .first()
      .waitFor({ state: 'visible', timeout: 10_000 })
      .then(() => true)
      .catch(() => false);
    if (await busca.isVisible().catch(() => false)) {
      await busca.fill('');
      await page.waitForLoadState('networkidle').catch(() => {});
    }
    return achou;
  };
  if (await procura()) return true;
  // Segunda chance: o filtro pode não ter aplicado. Varre a lista atual.
  return page
    .locator('tbody tr', { hasText: 'Contato E2E' })
    .first()
    .isVisible()
    .catch(() => false);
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
  // Quando o insert falha o diálogo continua aberto e o único aviso é o toast.
  // O projeto tem dois toasters: o radix (usado por useContacts) e o sonner.
  // O radix rotula o viewport com aria-label="Notifications"; sem lê-lo, o
  // relato do erro caía no subtítulo fixo do formulário e escondia a causa.
  const erro = page
    .locator(
      '[data-sonner-toast][data-type="error"], [data-sonner-toast].destructive, [aria-label="Notifications"] li'
    )
    .first();
  await expect(dialogo).toBeHidden({ timeout: 15_000 }).catch(async (falha) => {
    const detalhe = await erro.innerText().catch(() => '');
    throw new Error(
      detalhe.trim()
        ? `Falha ao criar o contato semente: ${detalhe.trim()}`
        : `Falha ao criar o contato semente (diálogo não fechou e nenhum toast de erro apareceu). ${falha.message}`
    );
  });
}

/**
 * Contatos que as jornadas criam no banco de teste.
 *
 * O E2E aponta para o Supabase de produção com um usuário de QA dedicado
 * (`qa-rls-baseline`), então cada contato criado por uma jornada soma na conta
 * medida pelo guard de exposição RLS: o baseline de `contacts` diz 6 linhas
 * para `authenticated_sem_role` e, em 2026-12-25, a conta tinha 16 — runs
 * anteriores deixaram 10 resíduos e o guard reprovava todo PR.
 *
 * A regra é a mesma para todos: quem cria apaga. O `finally` da jornada arquiva
 * exatamente o que ela criou (nome único por run, nunca o contato de uma pessoa
 * real) e a limpeza de resíduos arquiva o que morreu em falha ou foi criado
 * antes desta higiene existir, sempre na conta do próprio usuário de teste.
 */
const PREFIXOS_DE_JORNADA = ['Contato E2E', 'Rapport ', 'Ficha '];
const SUFIXO_DE_JORNADA = 'Test';
/**
 * Sobrenome da semente fixa de `requireContactRows` (`Contato E2E`).
 *
 * A semente tem nome fixo e por isso nao termina em "Test": sem reconhece-la
 * aqui, nenhuma higiene a alcancava. Medido em 2026-12-26: 7 copias de
 * "Contato E2E Jornada Logada" ativas na conta do usuario de QA, porque a
 * guarda `sementeJaExiste` depende da lista ja ter carregado e, quando ela
 * falhava, cada run criava mais uma. A regra "quem cria apaga" passa a cobrir
 * as copias extras: a mais antiga fica (e a guarda a reaproveita), o resto e
 * arquivado.
 */
const SEMENTE_FIXA = { first_name: 'Contato E2E', last_name: 'Jornada Logada' };

const higiene = { feita: false };

/**
 * Credenciais do PostgREST para higiene nos contatos de jornada.
 *
 * O gateway do Supabase valida o header `apikey` contra a chave publicável do
 * projeto: mandar o JWT do usuário nesse header devolve 401 "Invalid API key"
 * (medido em 2026-12-25). O usuário vai só no `Authorization`, e é ele que as
 * policies de `contacts` leem via `auth.uid()` — nada de service_role no CI.
 */
function credenciaisPostgrest(): { apikey: string; supabaseUrl: string; headers: Record<string, string> } | null {
  const { accessToken, supabaseUrl } = readSessionToken();
  const apikey = process.env.VITE_SUPABASE_PUBLISHABLE_KEY || process.env.VITE_SUPABASE_ANON_KEY;
  if (!accessToken || !supabaseUrl || !apikey) return null;
  return {
    apikey,
    supabaseUrl,
    headers: {
      apikey,
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
  };
}


/**
 * Descobre o id de um contato do usuário de teste pelo nome exato.
 * `null` quando a limpeza não pode ser feita; a jornada não reprova por isso.
 */
export async function idDoContatoPorNome(nome: string): Promise<string | null> {
  const cred = credenciaisPostgrest();
  const { userId } = readSessionToken();
  if (!cred || !userId) return null;
  const query = new URLSearchParams({
    select: 'id',
    user_id: `eq.${userId}`,
    first_name: `eq.${nome}`,
    limit: '1',
  });
  const resposta = await fetch(`${cred.supabaseUrl}/rest/v1/contacts?${query}`, {
    headers: cred.headers,
  }).catch(() => null);
  if (!resposta?.ok) return null;
  const linhas = (await resposta.json()) as { id: string }[];
  return linhas[0]?.id ?? null;
}

/**
 * Remove um registro criado por jornada de smoke.
 *
 * `contacts` usa soft delete (`deleted_at`) porque é assim que a tela arquiva
 * e o baseline de RLS conta os ativos. `deals` e `tasks` não têm essa coluna
 * (medido em 2026-12-25: `column deals.deleted_at does not exist`), e os
 * registros semeados aqui são efêmeros do próprio teste — DELETE direto.
 */
export async function arquivarRegistroDeJornada(
  tabela: 'contacts' | 'deals' | 'tasks',
  id: string,
): Promise<boolean> {
  const cred = credenciaisPostgrest();
  if (!cred || !id) return false;
  const softDelete = tabela === 'contacts';
  try {
    const resposta = await fetch(`${cred.supabaseUrl}/rest/v1/${tabela}?id=eq.${id}`, {
      method: softDelete ? 'PATCH' : 'DELETE',
      headers: cred.headers,
      body: softDelete ? JSON.stringify({ deleted_at: new Date().toISOString() }) : undefined,
    });
    return resposta.ok;
  } catch {
    return false;
  }
}

/**
 * Cria um deal da jornada de smoke (o pipeline só lista deals do próprio
 * usuário — usePipeline filtra por `user_id`). `null` sem sessão.
 */
export async function semearDealDeJornada(): Promise<{ id: string; titulo: string } | null> {
  const cred = credenciaisPostgrest();
  const { userId } = readSessionToken();
  if (!cred || !userId) return null;
  const titulo = `Smoke Pipeline ${Date.now()}`;
  const resposta = await fetch(`${cred.supabaseUrl}/rest/v1/deals`, {
    method: 'POST',
    headers: { ...cred.headers, Prefer: 'return=representation' },
    body: JSON.stringify({
      user_id: userId,
      titulo,
      valor: 1000,
      pipeline_stage: 'lead',
      status: 'aberto',
    }),
  }).catch(() => null);
  if (!resposta?.ok) return null;
  const [linha] = (await resposta.json()) as { id: string }[];
  return linha ? { id: linha.id, titulo } : null;
}

/** Cria uma tarefa da jornada de smoke da inbox (a Inbox lê `tasks`). */
export async function semearTarefaDeJornada(): Promise<{ id: string; titulo: string } | null> {
  const cred = credenciaisPostgrest();
  const { userId } = readSessionToken();
  if (!cred || !userId) return null;
  const titulo = `Smoke Inbox ${Date.now()}`;
  const resposta = await fetch(`${cred.supabaseUrl}/rest/v1/tasks`, {
    method: 'POST',
    headers: { ...cred.headers, Prefer: 'return=representation' },
    body: JSON.stringify({
      user_id: userId,
      title: titulo,
      due_date: new Date().toISOString().slice(0, 10),
      status: 'pending',
      priority: 'medium',
    }),
  }).catch(() => null);
  if (!resposta?.ok) return null;
  const [linha] = (await resposta.json()) as { id: string }[];
  return linha ? { id: linha.id, titulo } : null;
}

/**
 * Arquiva um contato criado por jornada (soft delete, mesmo caminho da tela:
 * UPDATE de `deleted_at` no PostgREST com o JWT do usuário, respeitando as
 * policies de `contacts`). Sem credenciais de sessão não faz nada: a higiene
 * nunca pode reprovar a jornada que está testando.
 */
export async function arquivarContatoDeJornada(id: string): Promise<boolean> {
  const cred = credenciaisPostgrest();
  if (!cred || !id) return false;
  try {
    const resposta = await fetch(`${cred.supabaseUrl}/rest/v1/contacts?id=eq.${id}`, {
      method: 'PATCH',
      headers: { ...cred.headers, Prefer: 'return=representation' },
      body: JSON.stringify({ deleted_at: new Date().toISOString() }),
    });
    return resposta.ok;
  } catch {
    return false;
  }
}

/**
 * Arquiva os resíduos de runs anteriores na conta do usuário de teste.
 *
 * Antes de listar, cada spec já chamou `loginWithTestUser`, então a sessão do
 * run existe e o JWT é o do próprio usuário de QA — nada de service_role.
 * Roda uma vez por run (a primeira especificação a precisar da lista chama).
 */
export async function limparResiduosDeJornada(): Promise<number> {
  if (higiene.feita) return 0;
  higiene.feita = true;
  const cred = credenciaisPostgrest();
  const { userId } = readSessionToken();
  if (!cred || !userId) return 0;
  try {
    const query = new URLSearchParams({
      select: 'id,first_name,last_name',
      user_id: `eq.${userId}`,
      deleted_at: 'is.null',
      limit: '500',
    });
    const lista = await fetch(`${cred.supabaseUrl}/rest/v1/contacts?${query}`, { headers: cred.headers });
    if (!lista.ok) return 0;
    const contatos = (await lista.json()) as { id: string; first_name: string | null; last_name: string | null }[];
    const candidatos = contatos.filter((c) => {
      const nome = `${c.first_name ?? ''} ${c.last_name ?? ''}`.trim();
      const temPrefixo = PREFIXOS_DE_JORNADA.some((prefixo) => nome.startsWith(prefixo));
      return temPrefixo && (nome.endsWith(SUFIXO_DE_JORNADA) || /^(Ficha|Rapport) \d+ Test$/.test(nome));
    });
    // Semente fixa: mantem a primeira copia (a guarda `sementeJaExiste` a
    // reaproveita) e arquiva as duplicatas que runs anteriores deixaram.
    const copiasDaSemente = contatos.filter(
      (c) => c.first_name === SEMENTE_FIXA.first_name && c.last_name === SEMENTE_FIXA.last_name,
    );
    const residuos = [...candidatos, ...copiasDaSemente.slice(1)];
    if (residuos.length === 0) return 0;
    const ids = residuos.map((c) => `"${c.id}"`).join(',');
    const resposta = await fetch(`${cred.supabaseUrl}/rest/v1/contacts?id=in.(${ids})`, {
      method: 'PATCH',
      headers: { ...cred.headers, Prefer: 'return=representation' },
      body: JSON.stringify({ deleted_at: new Date().toISOString() }),
    });
    return resposta.ok ? residuos.length : 0;
  } catch {
    return 0;
  }
}

/**
 * Jornada que cria contato: arquiva os resíduos de runs anteriores e devolve o
 * nome único do contato que ela vai criar. Use com `try`/`finally`, passando o
 * id criado para `arquivarContatoDeJornada` — a conta do usuário de QA não pode
 * crescer a cada run.
 */
export async function prepararContatoDeJornada(page: Page, prefixo: 'Rapport' | 'Ficha'): Promise<string> {
  await limparResiduosDeJornada();
  // Só serve para provar que a sessão está viva antes da escrita: sem ela o
  // próprio formulário cairia no login no meio da jornada.
  await page.goto('/contatos');
  return `${prefixo} ${Date.now()} Test`;
}

