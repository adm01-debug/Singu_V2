/**
 * payload.ts — Contrato de entrada do `lux-webhook`, versionado.
 *
 * Quem chama este endpoint é o fluxo externo do n8n, que não sobe junto com o
 * sistema. Por isso o contrato é versionado em vez de ser simplesmente
 * apertado:
 *
 *  - **v1 (padrão)**: o que a função sempre aceitou. Só exige `luxRecordId`
 *    e, quando falta, devolve exatamente o mesmo 400 de antes
 *    (`{"error":"luxRecordId is required"}`). Integrador parado no v1 não vê
 *    diferença nenhuma. Está anunciado como em descontinuação (cabeçalhos
 *    `Deprecation`/`Warning`); a data de corte é decisão de negócio.
 *  - **v2**: contrato de verdade — `luxRecordId` precisa ser UUID, `status` só
 *    aceita os valores que o frontend sabe exibir
 *    (`src/hooks/useLuxIntelligence.ts:70`), blocos de enriquecimento precisam
 *    ter o tipo certo e `stakeholders` tem teto explícito de 50 em vez de ser
 *    cortado em silêncio. Falha devolve 422 com a lista de campos.
 *
 * O chamador escolhe a versão com `x-contract-version: v2` (ou `?contract=v2`).
 */
import { z } from "npm:zod@3.23.8";
import { parseContract } from "../_shared/zod-contract.ts";
import type { ResolvedVersion, VersionPolicy } from "../_shared/contract-version.ts";

export const POLITICA_CONTRATO: VersionPolicy = {
  supported: ["v1", "v2"],
  // Padrão continua no v1: publicar o v2 não pode mudar quem não pediu v2.
  padrao: "v1",
  depreciadas: { v1: { substituta: "v2" } },
};

/** Valores de `status` que o frontend sabe renderizar. */
export const STATUS_LUX = ["pending", "processing", "completed", "error"] as const;

const Stakeholder = z.object({
  name: z.string().max(200).optional(),
  first_name: z.string().max(100).optional(),
  last_name: z.string().max(100).optional(),
  role_title: z.string().max(200).optional(),
  email: z.string().max(254).optional(),
  phone: z.string().max(50).optional(),
  linkedin: z.string().max(500).optional(),
}).passthrough();

/** Contrato v2 — o que o endpoint passa a exigir de quem pede `v2`. */
export const SchemaV2 = z.object({
  luxRecordId: z.string().uuid(),
  status: z.enum(STATUS_LUX).optional(),
  socialProfiles: z.union([z.record(z.unknown()), z.array(z.unknown())]).optional(),
  socialAnalysis: z.record(z.unknown()).optional(),
  fiscalData: z.record(z.unknown()).optional(),
  stakeholders: z.array(Stakeholder).max(50).optional(),
  audienceAnalysis: z.record(z.unknown()).optional(),
  personalProfile: z.record(z.unknown()).optional(),
  aiReport: z.string().optional(),
  aiSummary: z.string().optional(),
  fieldsUpdated: z.array(z.string()).optional(),
  n8nExecutionId: z.string().max(200).optional(),
  errorMessage: z.string().max(2000).optional(),
  entityUpdates: z.record(z.unknown()).optional(),
}).passthrough();

export type PayloadLux = z.infer<typeof SchemaV2> & Record<string, unknown>;

/**
 * Contrato v1 — a checagem herdada, preservada campo a campo.
 * `!luxRecordId` recusa ausente, string vazia, 0 e false, igual a antes.
 */
function validarV1(
  body: unknown,
  cors: Record<string, string>,
): { data: PayloadLux } | Response {
  const payload = (body ?? {}) as Record<string, unknown>;
  if (!payload.luxRecordId) {
    return new Response(JSON.stringify({ error: "luxRecordId is required" }), {
      status: 400,
      headers: { ...cors, "Content-Type": "application/json" },
    });
  }
  return { data: payload as PayloadLux };
}

/**
 * validarPayloadLux — aplica o contrato da versão resolvida.
 * Devolve `{ data }` quando aceito, ou a `Response` de recusa já montada
 * (400 herdado no v1, 422 padronizado no v2).
 */
export function validarPayloadLux(
  ver: ResolvedVersion,
  body: unknown,
  req: Request,
  cors: Record<string, string>,
): { data: PayloadLux } | Response {
  if (ver.version === "v1") return validarV1(body, cors);
  const parsed = parseContract(SchemaV2, body, req);
  if (parsed instanceof Response) return parsed;
  return { data: parsed.data as PayloadLux };
}
