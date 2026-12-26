import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';

type Linha = Record<string, unknown>;

const banco = vi.hoisted(() => ({
  linhas: {} as Record<string, Record<string, unknown> | null>,
  gravacoes: [] as Array<{ tabela: string; op: string; valores: Record<string, unknown> }>,
}));

vi.mock('@supabase/supabase-js', () => ({
  createClient: () => ({
    from: (tabela: string) => {
      let inserido = false;
      const consulta = {
        select: () => consulta,
        eq: () => consulta,
        insert: (valores: Linha) => {
          inserido = true;
          banco.gravacoes.push({ tabela, op: 'insert', valores });
          return consulta;
        },
        update: (valores: Linha) => {
          banco.gravacoes.push({ tabela, op: 'update', valores });
          return consulta;
        },
        maybeSingle: async () => ({ data: banco.linhas[tabela] ?? null, error: null }),
        single: async () => ({ data: inserido ? { id: 'disp-novo' } : banco.linhas[tabela], error: null }),
        then: (resolver: (r: { error: null }) => unknown) => resolver({ error: null }),
      };
      return consulta;
    },
  }),
}));
vi.mock('../../supabase/functions/_shared/auth.ts', () => ({
  handleCorsAndMethod: () => null,
  withAuth: async () => 'user-1',
  guardBody: async (req: Request) => ({ body: await req.json(), error: null }),
  jsonOk: (corpo: unknown) => Response.json(corpo),
  jsonError: (mensagem: string, status: number) => Response.json({ error: mensagem }, { status }),
}));
vi.mock('../../supabase/functions/_shared/rate-limit.ts', () => ({
  rateLimit: () => ({ checkAsync: async () => null }),
}));

// A edge fixa zod 3 (`npm:zod@3.23.8`); o alias do vitest cairia no zod 4 do app.
vi.mock('zod', () => vi.importActual('zod/v3'));

let handler: (req: Request) => Promise<Response>;

beforeAll(async () => {
  vi.stubGlobal('Deno', {
    env: { get: () => 'x' },
    serve: (h: (req: Request) => Promise<Response>) => { handler = h; },
  });
  await import('../../supabase/functions/detect-new-device/index.ts');
});

const entrar = async () => {
  const resposta = await handler(new Request('https://edge.test/detect-new-device', {
    method: 'POST',
    body: JSON.stringify({ fingerprint: 'fp-1', device_name: 'Chrome em Windows', browser: 'Chrome', os: 'Windows' }),
  }));
  return resposta.json();
};
const gravadas = (tabela: string) => banco.gravacoes.filter((g) => g.tabela === tabela);

describe('detect-new-device', () => {
  beforeEach(() => {
    banco.linhas = {};
    banco.gravacoes.length = 0;
  });

  it('aparelho novo: registra o evento e avisa no app (sem preferência salva)', async () => {
    expect(await entrar()).toEqual({ is_new: true, is_trusted: false });
    expect(gravadas('device_login_notifications')[0].valores).toMatchObject({
      user_id: 'user-1', device_id: 'disp-novo', event_type: 'new_device', channel: 'in_app',
    });
    expect(gravadas('notifications')).toHaveLength(1);
    expect(gravadas('notifications')[0].valores).toMatchObject({ user_id: 'user-1', type: 'warning' });
  });

  it('aparelho novo com o aviso desligado: registra o evento e não avisa', async () => {
    banco.linhas.access_security_settings = { notify_new_device: false };
    await entrar();
    expect(gravadas('device_login_notifications')[0].valores).toMatchObject({ event_type: 'new_device', channel: null });
    expect(gravadas('notifications')).toHaveLength(0);
  });

  it('aparelho revogado que volta: tira a marca, registra o evento e avisa', async () => {
    banco.linhas.user_known_devices = { id: 'disp-1', is_trusted: true, is_revoked: true, login_count: 3 };
    await entrar();
    expect(gravadas('user_known_devices')).toHaveLength(1);
    expect(gravadas('user_known_devices')[0]).toMatchObject({
      op: 'update', valores: { is_revoked: false, revoked_at: null, is_trusted: false, login_count: 4 },
    });
    expect(gravadas('device_login_notifications')[0].valores).toMatchObject({ event_type: 'revoked_device_attempt' });
    expect(gravadas('notifications')[0].valores).toMatchObject({ title: 'Dispositivo revogado voltou a entrar' });
  });

  it('aparelho conhecido: atualiza o último acesso e a contagem, sem aviso', async () => {
    banco.linhas.user_known_devices = { id: 'disp-1', is_trusted: true, login_count: 3 };
    expect(await entrar()).toEqual({ is_new: false, is_trusted: true });
    expect(gravadas('user_known_devices')[0].valores).toMatchObject({ login_count: 4, last_seen_at: expect.any(String) });
    expect(gravadas('notifications')).toHaveLength(0);
    expect(gravadas('device_login_notifications')).toHaveLength(0);
  });
});
