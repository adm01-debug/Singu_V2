/**
 * E2E — Deal Room público (/dr/:token) — INFR-299.
 *
 * O link de compartilhamento é a única porta do Deal Room acessível sem login
 * (src/app/AppRoutes.tsx:93 — rota fora do RequireAuth). Este spec cobre o
 * contrato do visitante anônimo:
 *  1. token inexistente → mensagem de indisponível/expirado e permanece em /dr/:token
 *     (não redireciona para /auth);
 *  2. link desativado/expirado (share_enabled=false → RPC devolve null) → não expõe
 *     nenhum dado do room e não tenta marcar milestone nem comentar;
 *  3. link válido → exibe plano de ação, equipe, documentos e conversa; a visualização
 *     é registrada via edge function deal-room-buyer-view;
 *  4. link válido → comprador marca milestone e envia comentário usando o nome
 *     informado em "Como prefere ser identificado?" (persistido em dr_buyer_label).
 *
 * Não grava dados em produção: os casos 2–4 interceptam as RPCs/edge no navegador
 * (page.route); o caso 1 usa a RPC pública real com um token inexistente, que é
 * somente leitura.
 *
 * Roda com:
 *   npx playwright test e2e/deal-room-publico.spec.ts
 *
 * Não exige E2E_USER_EMAIL/E2E_USER_PASS — o visitante é anônimo.
 */
import { test, expect, type Page, type Request } from '@playwright/test';

const BASE = process.env.E2E_BASE_URL || 'http://localhost:8080';

const TOKEN_INEXISTENTE = 'e2e-token-inexistente-000000000000';
const TOKEN_VALIDO = 'e2e-token-publico-valido';
const TOKEN_DESABILITADO = 'e2e-token-desabilitado';

const ROOM_VALIDO = {
  room: {
    id: 'room-e2e-1',
    title: 'Aquisição E2E Alfa',
    description: 'Due diligence da operação Alfa.',
    deal_name: 'Negócio Alfa',
    deal_value: 1500000,
    status: 'active',
    target_close_date: '2026-12-31',
    created_at: '2026-12-01T12:00:00.000Z',
  },
  milestones: [
    {
      id: 'ms-buyer',
      title: 'Validar contratos',
      description: 'Revisar minuta',
      due_date: '2026-12-20',
      status: 'pending',
      owner_side: 'buyer',
      sort_order: 1,
      completed_at: null,
      completed_by_side: null,
    },
    {
      id: 'ms-seller',
      title: 'Enviar balanço auditado',
      description: null,
      due_date: null,
      status: 'pending',
      owner_side: 'seller',
      sort_order: 2,
      completed_at: null,
      completed_by_side: null,
    },
  ],
  stakeholders: [
    { id: 'st-1', name: 'Ana Compradora', role_title: 'CFO', side: 'buyer', influence: 'high' },
    { id: 'st-2', name: 'Bruno Vendedor', role_title: 'CEO', side: 'seller', influence: 'high' },
  ],
  documents: [
    {
      id: 'doc-1',
      title: 'NDA assinado.pdf',
      file_path: 'room/nda.pdf',
      file_type: 'application/pdf',
      file_size: 204800,
      uploaded_by_side: 'seller',
    },
  ],
  comments: [
    {
      id: 'cmt-1',
      author_side: 'seller',
      author_label: 'Bruno Vendedor',
      body: 'Bem-vindos ao deal room.',
      created_at: '2026-12-10T15:00:00.000Z',
    },
  ],
  activities: [],
};

type Chamada = { body: Record<string, unknown> | null };

function corpoJson(req: Request): Record<string, unknown> | null {
  try {
    return req.postDataJSON() as Record<string, unknown>;
  } catch {
    return null;
  }
}

const CORS = { 'access-control-allow-origin': '*', 'content-type': 'application/json' };

/**
 * Intercepta o backend público do Deal Room no navegador. Devolve os arrays de
 * chamadas, que são preenchidos à medida que a página as dispara.
 */
async function mockDealRoom(page: Page, rpcBody: unknown) {
  const chamadas = {
    views: [] as Chamada[],
    toggles: [] as Chamada[],
    comments: [] as Chamada[],
  };

  await page.route('**/rest/v1/rpc/get_deal_room_by_token*', (route) =>
    route.fulfill({ status: 200, headers: CORS, body: JSON.stringify(rpcBody) }),
  );
  await page.route('**/functions/v1/deal-room-buyer-view*', (route) => {
    chamadas.views.push({ body: corpoJson(route.request()) });
    return route.fulfill({
      status: 200,
      headers: CORS,
      body: JSON.stringify({ recorded: rpcBody !== null }),
    });
  });
  await page.route('**/rest/v1/rpc/buyer_toggle_milestone*', (route) => {
    chamadas.toggles.push({ body: corpoJson(route.request()) });
    return route.fulfill({ status: 200, headers: CORS, body: JSON.stringify(true) });
  });
  await page.route('**/rest/v1/rpc/buyer_add_comment*', (route) => {
    chamadas.comments.push({ body: corpoJson(route.request()) });
    return route.fulfill({ status: 200, headers: CORS, body: JSON.stringify(true) });
  });

  return chamadas;
}

test.describe('Deal Room público — /dr/:token', () => {
  test('token inexistente: visitante anônimo vê link indisponível e não é mandado para o login', async ({ page }) => {
    await mockDealRoom(page, null);
    // O token inexistente precisa passar pela RPC pública real: só o mock acima não serve,
    // então remove a interceptação do get_deal_room_by_token para este caso.
    await page.unroute('**/rest/v1/rpc/get_deal_room_by_token*');

    await page.goto(`${BASE}/dr/${TOKEN_INEXISTENTE}`);

    await expect(page.getByText('Deal room indisponível ou link expirado.')).toBeVisible({ timeout: 20_000 });
    expect(new URL(page.url()).pathname).toBe(`/dr/${TOKEN_INEXISTENTE}`);
    expect(new URL(page.url()).pathname).not.toContain('/auth');
    await expect(page.getByText('Plano de Ação')).toHaveCount(0);
  });

  test('link desativado/expirado: não expõe dados do deal room', async ({ page }) => {
    const chamadas = await mockDealRoom(page, null);

    await page.goto(`${BASE}/dr/${TOKEN_DESABILITADO}`);

    await expect(page.getByText('Deal room indisponível ou link expirado.')).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.room.title)).toHaveCount(0);
    await expect(page.getByText('Plano de Ação')).toHaveCount(0);
    await expect(page.getByText(ROOM_VALIDO.comments[0].body)).toHaveCount(0);
    expect(new URL(page.url()).pathname).toBe(`/dr/${TOKEN_DESABILITADO}`);

    // A página tenta registrar a visualização (a edge decide se grava), mas não é possível
    // marcar milestone nem comentar sem o conteúdo.
    await expect.poll(() => chamadas.views.length).toBe(1);
    expect(chamadas.views[0].body).toMatchObject({ token: TOKEN_DESABILITADO });
    expect(chamadas.toggles).toHaveLength(0);
    expect(chamadas.comments).toHaveLength(0);
  });

  test('link válido: visitante sem login vê conteúdo e a visualização é registrada', async ({ page }) => {
    const chamadas = await mockDealRoom(page, ROOM_VALIDO);

    await page.goto(`${BASE}/dr/${TOKEN_VALIDO}`);

    await expect(page.getByRole('heading', { name: ROOM_VALIDO.room.title })).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.room.description)).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.room.deal_name)).toBeVisible();
    await expect(page.getByText('Plano de Ação')).toBeVisible();
    await expect(page.getByText('Validar contratos')).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.stakeholders[0].name)).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.stakeholders[1].name).first()).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.stakeholders[0].role_title)).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.documents[0].title)).toBeVisible();
    await expect(page.getByText('200 KB')).toBeVisible();
    await expect(page.getByText(ROOM_VALIDO.comments[0].body)).toBeVisible();
    await expect(page.getByText('Vocês', { exact: true }).first()).toBeVisible();
    await expect(page.getByText('Nós', { exact: true }).first()).toBeVisible();

    // O comprador controla o que é do comprador; o que é do vendedor fica bloqueado.
    const checkboxes = page.getByRole('checkbox');
    await expect(checkboxes.nth(0)).toBeEnabled();
    await expect(checkboxes.nth(1)).toBeDisabled();

    // Permanece na rota pública — nada de redirect para /auth.
    expect(new URL(page.url()).pathname).toBe(`/dr/${TOKEN_VALIDO}`);

    await expect.poll(() => chamadas.views.length).toBe(1);
    expect(chamadas.views[0].body).toMatchObject({ token: TOKEN_VALIDO });
  });

  test('link válido: comprador marca milestone e comenta com o nome informado', async ({ page }) => {
    const chamadas = await mockDealRoom(page, ROOM_VALIDO);

    await page.goto(`${BASE}/dr/${TOKEN_VALIDO}`);
    await expect(page.getByRole('heading', { name: ROOM_VALIDO.room.title })).toBeVisible();

    await page.getByPlaceholder('Seu nome').fill('Ana Compradora');

    const checkboxes = page.getByRole('checkbox');
    await expect(checkboxes.nth(0)).toBeEnabled();
    await checkboxes.nth(0).click();

    await expect.poll(() => chamadas.toggles.length).toBe(1);
    expect(chamadas.toggles[0].body).toMatchObject({
      _token: TOKEN_VALIDO,
      _milestone_id: 'ms-buyer',
      _done: true,
      _label: 'Ana Compradora',
    });

    await page.getByPlaceholder('Deixe um comentário...').fill('Minuta aprovada pelo jurídico.');
    await page.getByRole('button', { name: 'Enviar' }).click();

    await expect(page.getByText('Comentário enviado')).toBeVisible();
    await expect.poll(() => chamadas.comments.length).toBe(1);
    expect(chamadas.comments[0].body).toMatchObject({
      _token: TOKEN_VALIDO,
      _body: 'Minuta aprovada pelo jurídico.',
      _label: 'Ana Compradora',
    });
    expect(await page.evaluate(() => localStorage.getItem('dr_buyer_label'))).toBe('Ana Compradora');
  });
});