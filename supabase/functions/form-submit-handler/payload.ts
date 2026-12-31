/**
 * payload.ts — Contrato de entrada do `form-submit-handler`, versionado.
 *
 * Este endpoint é público: o formulário embutido no site do cliente posta aqui
 * sem autenticação. Trocar o contrato de uma vez derrubaria formulário já
 * publicado em página que ninguém vai reeditar, então ele é versionado:
 *
 *  - **v1 (padrão)**: as duas checagens herdadas (`slug` texto de até 128
 *    caracteres e `data` objeto simples), com os mesmos 400 e as mesmas
 *    mensagens de antes. Formulário antigo continua funcionando igual.
 *    Anunciado como em descontinuação; a data de corte é decisão de negócio.
 *  - **v2**: contrato completo — `slug` com formato de slug, `utms`/`page_url`/
 *    `user_agent` com tipo e tamanho conferidos em vez de coagidos no caminho,
 *    e recusa em 422 com a lista de campos.
 *
 * O honeypot (`_hp` / `website_url`) é tratado ANTES do contrato, de propósito:
 * robô que cai na armadilha recebe 200 e nunca descobre que foi barrado.
 */
import { z } from "npm:zod@3.23.8";
import { parseContract } from "../_shared/zod-contract.ts";
import type { ResolvedVersion, VersionPolicy } from "../_shared/contract-version.ts";

export const POLITICA_CONTRATO: VersionPolicy = {
  supported: ["v1", "v2"],
  padrao: "v1",
  depreciadas: { v1: { substituta: "v2" } },
};

const SLUG = /^[a-z0-9][a-z0-9-_]*$/i;

/** Contrato v2 — o que o endpoint passa a exigir de quem pede `v2`. */
export const SchemaV2 = z.object({
  slug: z.string().min(1).max(128).regex(SLUG, "O campo 'slug' aceita apenas letras, números, hífen e sublinhado."),
  data: z.record(z.unknown()),
  utms: z.record(z.unknown()).optional().default({}),
  page_url: z.string().max(2000).optional(),
  user_agent: z.string().max(500).optional(),
}).passthrough();

export interface PayloadFormulario {
  slug: string;
  data: Record<string, unknown>;
  utms: Record<string, unknown>;
  page_url?: unknown;
  user_agent?: unknown;
}

/** Contrato v1 — as duas checagens herdadas, com as mensagens originais. */
function validarV1(
  body: Record<string, unknown>,
  cors: Record<string, string>,
): { data: PayloadFormulario } | Response {
  const recusa = (error: string) =>
    new Response(JSON.stringify({ error }), {
      status: 400,
      headers: { ...cors, "Content-Type": "application/json" },
    });

  const { slug, data, utms = {}, page_url, user_agent } = body;
  if (!slug || typeof slug !== "string" || slug.length > 128) {
    return recusa("slug required (string ≤128 chars)");
  }
  if (!data || typeof data !== "object" || Array.isArray(data)) {
    return recusa("data must be a plain object");
  }
  return {
    data: {
      slug,
      data: data as Record<string, unknown>,
      utms: (utms ?? {}) as Record<string, unknown>,
      page_url,
      user_agent,
    },
  };
}

/**
 * validarPayloadFormulario — aplica o contrato da versão resolvida.
 * Devolve `{ data }` quando aceito, ou a `Response` de recusa já montada
 * (400 herdado no v1, 422 padronizado no v2).
 */
export function validarPayloadFormulario(
  ver: ResolvedVersion,
  body: Record<string, unknown>,
  req: Request,
  cors: Record<string, string>,
): { data: PayloadFormulario } | Response {
  if (ver.version === "v1") return validarV1(body, cors);
  const parsed = parseContract(SchemaV2, body, req);
  if (parsed instanceof Response) return parsed;
  const { slug, data, utms, page_url, user_agent } = parsed.data;
  return { data: { slug, data, utms: utms ?? {}, page_url, user_agent } };
}
