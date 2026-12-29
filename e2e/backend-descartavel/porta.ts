// Porta de entrada do backend descartável dos testes de navegador (só CI).
//
// Roda no espaço de rede do banco descartável, que não tem rede nenhuma: aqui só existem o PostgreSQL, o login
// (GoTrue), a API (PostgREST) e as edge functions deste checkout. O navegador chega por um soquete Unix.
// Nada daqui alcança a produção, nem por erro de configuração.
const SOQUETE = Deno.env.get("SOQUETE")!;
const FUNCOES = "/repo/supabase/functions";
const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "*, authorization, apikey, content-type, x-client-info, prefer, range, accept-profile, content-profile, x-supabase-api-version",
  "access-control-allow-methods": "GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS",
  "access-control-expose-headers": "content-range, x-total-count",
  "access-control-max-age": "3600",
};

const portas = new Map<string, Promise<number>>();
let proxima = 9100;

/** Sobe a função na primeira chamada, cada uma no seu processo, como em produção. */
function subir(nome: string): Promise<number> {
  const pronta = portas.get(nome);
  if (pronta) return pronta;
  const porta = proxima++;
  const p = (async () => {
    new Deno.Command("deno", {
      args: ["run", "--cached-only", "--no-lock", "--node-modules-dir=none", "--allow-all", `${FUNCOES}/${nome}/index.ts`],
      env: { DENO_SERVE_ADDRESS: `tcp:127.0.0.1:${porta}`, SB_FUNCTION: nome },
      stdout: "inherit",
      stderr: "inherit",
    }).spawn();
    for (let i = 0; i < 300; i++) {
      try {
        (await Deno.connect({ hostname: "127.0.0.1", port: porta })).close();
        return porta;
      } catch {
        await new Promise((r) => setTimeout(r, 100));
      }
    }
    throw new Error(`a função ${nome} não subiu em 30 s`);
  })();
  portas.set(nome, p);
  return p;
}

async function repassar(req: Request, destino: string, cors: boolean): Promise<Response> {
  const cabecalhos = new Headers(req.headers);
  cabecalhos.delete("host");
  if (!cabecalhos.has("authorization") && cabecalhos.has("apikey")) {
    cabecalhos.set("authorization", `Bearer ${cabecalhos.get("apikey")}`);
  }
  const corpo = req.method === "GET" || req.method === "HEAD" ? undefined : await req.arrayBuffer();
  const r = await fetch(destino, { method: req.method, headers: cabecalhos, body: corpo, redirect: "manual" });
  const saida = new Headers(r.headers);
  // O fetch já descompactou o corpo.
  saida.delete("content-encoding");
  saida.delete("content-length");
  if (cors) for (const [k, v] of Object.entries(CORS)) saida.set(k, v);
  return new Response(r.body, { status: r.status, headers: saida });
}

/** Tempo real: aceita a inscrição e fica em silêncio. Sem isto o app passa o teste inteiro tentando reconectar. */
function tempoReal(req: Request): Response {
  const { socket, response } = Deno.upgradeWebSocket(req);
  socket.onmessage = (m) => {
    const [entrada, ref, topico] = JSON.parse(String(m.data));
    socket.send(JSON.stringify([entrada, ref, topico, "phx_reply", { status: "ok", response: {} }]));
  };
  return response;
}

async function atender(req: Request): Promise<Response> {
  const url = new URL(req.url);
  if (url.pathname === "/realtime/v1/websocket" && req.headers.get("upgrade") === "websocket") return tempoReal(req);
  const fn = /^\/functions\/v1\/([a-z0-9-]+)(\/.*)?$/.exec(url.pathname);
  try {
    if (url.pathname === "/pronto") return new Response("ok");
    if (fn) {
      try {
        await Deno.stat(`${FUNCOES}/${fn[1]}/index.ts`);
      } catch {
        return Response.json({ code: "NOT_FOUND", message: "Requested function was not found" }, { status: 404, headers: CORS });
      }
      return await repassar(req, `http://127.0.0.1:${await subir(fn[1])}/${fn[1]}${fn[2] ?? ""}${url.search}`, false);
    }
    const servico = /^\/(auth|rest)\/v1(\/.*)?$/.exec(url.pathname);
    if (!servico) return Response.json({ message: `serviço fora do backend descartável: ${url.pathname}` }, { status: 404, headers: CORS });
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
    const base = servico[1] === "auth" ? "http://127.0.0.1:9999" : "http://127.0.0.1:3000";
    return await repassar(req, `${base}${servico[2] ?? "/"}${url.search}`, true);
  } catch (e) {
    console.error(`[porta] ${req.method} ${url.pathname}: ${e instanceof Error ? e.message : e}`);
    return Response.json({ message: "backend descartável indisponível" }, { status: 502, headers: CORS });
  }
}

try {
  Deno.removeSync(SOQUETE);
} catch { /* primeira subida */ }
// As funções falam com o banco pelo mesmo endereço que teriam em produção (SUPABASE_URL), aqui dentro.
Deno.serve({ hostname: "127.0.0.1", port: 8000 }, atender);
// As funções que o app chama ao entrar já sobem aqui: em produção elas também estão quentes.
for (const nome of ["validate-access", "external-data", "detect-new-device", "smart-reminders"]) subir(nome).catch((e) => console.error(`[porta] ${e.message}`));
// eslint-disable-next-line sonarjs/file-permissions -- o contêiner roda como root e a ponte, como o usuário do CI; a pasta é temporária e some com o job
Deno.serve({ path: SOQUETE, onListen: () => Deno.chmodSync(SOQUETE, 0o777) }, atender);
