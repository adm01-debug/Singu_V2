/**
 * Canal de WhatsApp dos avisos internos (colaboradores da Promo Brindes).
 *
 * Decisao do dono (14/12/2026): mensagem aos colaboradores sai pelo Zapp Web V2,
 * tanto para o contato quanto para grupo de trabalho. O Zapp e preferido sempre
 * que `ZAPP_API_URL` + `ZAPP_API_KEY` existirem: mesma rota do contrato que o
 * Lalamove ja consome (`POST /messages/send-text`, `Authorization: Bearer`) e o
 * numero aceita telefone sem `+` ou o JID de grupo `<digitos>@g.us`.
 *
 * Enquanto o secret do Zapp nao estiver publicado no projeto, o envio continua
 * no Evolution: trocar a ponte antes do destino existir deixaria o colaborador
 * sem o aviso. Sem nenhum dos dois o canal e `null` — quem chama falha fechado,
 * sem reservar o lembrete.
 */
import { fetchWithTimeout } from "./fetch-utils.ts";

type EnvReader = (name: string) => string | undefined;

export interface WhatsAppProvider {
  readonly name: "zapp" | "evolution";
  send(number: string, text: string): Promise<Response>;
}

/**
 * Base HTTP utilizavel como provedor: so http/https, sem credencial embutida,
 * query ou hash. URL invalida devolve `null` em vez de virar requisicao torta.
 */
export function parseProviderBase(raw: string | undefined): string | null {
  if (!raw) return null;
  try {
    const parsed = new URL(raw);
    if (!["http:", "https:"].includes(parsed.protocol)) return null;
    if (parsed.username || parsed.password || parsed.search || parsed.hash) return null;
    let base = raw;
    while (base.endsWith("/")) base = base.slice(0, -1);
    return base;
  } catch {
    return null;
  }
}

/**
 * Destino do WhatsApp em E.164 sem `+`, que e o que o Zapp exige.
 *
 * Numero nacional de 10/11 digitos (DDD + numero) ganha o `55`; numero que ja
 * vem com pais passa intacto. O Evolution aceitava o nacional cru, entao sem
 * isso o colaborador cadastrado em formato nacional deixaria de receber.
 * JID de grupo (`<digitos>@g.us`) nao e telefone: passa intacto.
 */
export function normalizeWhatsAppNumber(number: string): string {
  const raw = (number ?? "").trim();
  if (/@/.test(raw)) return raw;
  const digits = raw.replace(/\D/g, "");
  return digits.length === 10 || digits.length === 11 ? `55${digits}` : digits;
}

export function whatsappProviderFromEnv(
  env: EnvReader = (name) => Deno.env.get(name),
): WhatsAppProvider | null {
  const zappBase = parseProviderBase(env("ZAPP_API_URL"));
  const zappKey = env("ZAPP_API_KEY");
  if (zappBase && zappKey) {
    return {
      name: "zapp",
      send: (number, text) =>
        fetchWithTimeout(`${zappBase}/messages/send-text`, {
          method: "POST",
          headers: { "Content-Type": "application/json", Authorization: `Bearer ${zappKey}` },
          body: JSON.stringify({ number: normalizeWhatsAppNumber(number), text }),
        }),
    };
  }

  const evolutionBase = parseProviderBase(env("EVOLUTION_API_URL"));
  const evolutionKey = env("EVOLUTION_API_KEY");
  if (evolutionBase && evolutionKey) {
    const instance = env("EVOLUTION_INSTANCE_NAME") || "main";
    return {
      name: "evolution",
      send: (number, text) =>
        fetchWithTimeout(`${evolutionBase}/message/sendText/${encodeURIComponent(instance)}`, {
          method: "POST",
          headers: { "Content-Type": "application/json", apikey: evolutionKey },
          body: JSON.stringify({ number: normalizeWhatsAppNumber(number), text }),
        }),
    };
  }

  return null;
}
