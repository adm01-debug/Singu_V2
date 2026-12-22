/**
 * Canal de WhatsApp dos avisos aos colaboradores da Promo Brindes.
 *
 * Decisao do dono (14/12/2026): mensagem para colaborador sai pelo WhatsApp do
 * Zapp Web, tanto para a pessoa quanto para o grupo de trabalho. O Zapp e o dono
 * do WhatsApp; o Singu consome a porta que ele publica e nao fala com a
 * Evolution — nao existe copia do encanamento nem fallback para o canal antigo.
 *
 * Contrato consumido, o mesmo do Supply, Lalamove e Fast_Gravacoes:
 *   POST {ZAPP_MENSAGENS_URL}          header x-cron-secret: {ZAPP_MENSAGENS_SECRET}
 *   body { action: "send", project: "singu", audience, text, request_id, ... }
 *        audience "collaborator" + recipients [{ phone }]
 *        audience "group"        + group_jids ["<digitos>@g.us"]
 *
 * Sem url e segredo o canal e `null` e quem chama falha fechado: trocar a ponte
 * sem destino deixaria o colaborador sem o aviso e o lembrete reservado.
 */
import { fetchWithTimeout } from "./fetch-utils.ts";

type EnvReader = (name: string) => string | undefined;

/** Projeto consumidor na porta do Zapp (`external_send_*` valida este valor). */
const ZAPP_PROJECT = "singu";

/** Segredo curto e ignorado pela porta do Zapp; recusar aqui evita 401 silencioso. */
const MIN_SECRET_LENGTH = 16;

export interface ZappConfig {
  url: string;
  secret: string;
}

export interface WhatsAppProvider {
  readonly name: "zapp";
  /** Telefone nacional/E.164 ou JID de grupo `<digitos>@g.us`. */
  send(target: string, text: string): Promise<Response>;
}

/**
 * Url https utilizavel como porta: sem credencial embutida, query ou hash.
 * Http em claro expoe o segredo e o texto no caminho, entao so e aceito no
 * loopback (handler de teste em 127.0.0.1), nunca num host de rede.
 */
export function parseProviderBase(raw: string | undefined): string | null {
  if (!raw) return null;
  try {
    const parsed = new URL(raw);
    const loopback = parsed.hostname === "127.0.0.1" || parsed.hostname === "localhost" || parsed.hostname === "[::1]";
    if (parsed.protocol !== "https:" && !(loopback && parsed.protocol === "http:")) return null;
    if (parsed.username || parsed.password || parsed.search || parsed.hash) return null;
    let base = raw;
    while (base.endsWith("/")) base = base.slice(0, -1);
    return base;
  } catch {
    return null;
  }
}

/**
 * Destino em E.164 sem `+`, que e o que a porta do Zapp entrega.
 *
 * Numero nacional de 10/11 digitos (DDD + numero) ganha o `55`; numero que ja
 * vem com pais passa intacto. A porta recusa qualquer coisa fora de 12 a 15
 * digitos, entao sem isso o colaborador cadastrado em formato nacional ficaria
 * de fora. JID de grupo nao e telefone: passa intacto.
 */
export function normalizeWhatsAppNumber(number: string): string {
  const raw = (number ?? "").trim();
  if (/@/.test(raw)) return raw;
  const digits = raw.replace(/\D/g, "");
  return digits.length === 10 || digits.length === 11 ? `55${digits}` : digits;
}

/**
 * Corpo no contrato de `external-send-message`. Grupo vai por `group_jids`
 * (JID do WhatsApp, sem cadastro previo) e pessoa por `recipients[].phone`.
 */
export function zappSendBody(
  target: string,
  text: string,
  requestId: string,
): Record<string, unknown> {
  const base = { action: "send", project: ZAPP_PROJECT, text, request_id: requestId };
  return target.trim().endsWith("@g.us")
    ? { ...base, audience: "group", group_jids: [target.trim()] }
    : { ...base, audience: "collaborator", recipients: [{ phone: normalizeWhatsAppNumber(target) }] };
}

/**
 * Url + segredo da porta do Zapp. `ZAPP_MENSAGENS_*` e o nome que o resto do
 * ecossistema usa; `ZAPP_ENVIO_URL`/`EXTERNAL_SEND_SECRET` sao os nomes do
 * arquivo de credenciais, aceitos para o secret publicado servir de qualquer jeito.
 */
export function zappConfigFromEnv(env: EnvReader = (name) => Deno.env.get(name)): ZappConfig | null {
  const pares: Array<[string, string]> = [
    ["ZAPP_MENSAGENS_URL", "ZAPP_MENSAGENS_SECRET"],
    ["ZAPP_ENVIO_URL", "EXTERNAL_SEND_SECRET"],
  ];
  for (const [urlName, secretName] of pares) {
    const url = parseProviderBase(env(urlName));
    const secret = (env(secretName) ?? "").trim();
    if (url !== null && secret.length >= MIN_SECRET_LENGTH) return { url, secret };
  }
  return null;
}

export function whatsappProviderFromEnv(
  env: EnvReader = (name) => Deno.env.get(name),
): WhatsAppProvider | null {
  const config = zappConfigFromEnv(env);
  if (config === null) return null;
  return {
    name: "zapp",
    send: (target, text) =>
      fetchWithTimeout(config.url, {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-cron-secret": config.secret },
        body: JSON.stringify(zappSendBody(target, text, crypto.randomUUID())),
      }),
  };
}
