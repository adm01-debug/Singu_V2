/**
 * contract-error.ts — Formato único de resposta para falha de validação de payload.
 *
 * Toda edge function que recusa um corpo de requisição por contrato devolve
 * HTTP 422 com SEMPRE o mesmo envelope:
 *
 *   {
 *     "error":   "VALIDATION_FAILED",   // compatível com jsonError/jsonConflict
 *     "code":    "VALIDATION_FAILED",
 *     "message": "Payload inválido: 2 campos recusados (titulo, nota).",
 *     "fields":  [ { "field": "titulo", "code": "required", "message": "..." } ]
 *   }
 *
 * Por que 422 e não 400: 400 continua reservado para corpo ilegível
 * (`guardBody` → "Invalid JSON body") e 413 para payload grande demais. 422
 * passa a significar "JSON válido, contrato recusado", o que deixa o cliente
 * distinguir erro de transporte de erro de contrato sem ler o corpo.
 *
 * O campo `error` repete o `code` de propósito: o frontend já reconhece erros
 * estruturados pelo campo `error` (ver `jsonConflict` → "CONCURRENT_EDIT").
 */
import { resolveCors } from "./auth.ts";

/** Códigos de recusa por campo. Estável: faz parte do contrato público. */
export type FieldIssueCode =
  | "required"
  | "empty"
  | "invalid_type"
  | "too_short"
  | "too_long"
  | "out_of_range"
  | "invalid_format"
  | "invalid_enum"
  | "too_many_items"
  | "unknown_field";

export interface FieldIssue {
  /** Caminho do campo. Aninhado usa ponto: "contato.email". Item de lista usa índice: "itens.0.id". */
  field: string;
  code: FieldIssueCode;
  message: string;
}

export const VALIDATION_FAILED = "VALIDATION_FAILED";
export const UNSUPPORTED_CONTRACT_VERSION = "UNSUPPORTED_CONTRACT_VERSION";

/** Envelope devolvido no corpo da resposta 422. */
export interface ContractErrorBody {
  error: string;
  code: string;
  message: string;
  fields: FieldIssue[];
  traceId?: string;
}

/** Monta a frase de resumo a partir dos campos recusados. */
export function summarizeIssues(fields: FieldIssue[]): string {
  if (fields.length === 0) return "Payload inválido.";
  const nomes = fields.map((f) => f.field).join(", ");
  if (fields.length === 1) return `Payload inválido: campo recusado (${nomes}).`;
  return `Payload inválido: ${fields.length} campos recusados (${nomes}).`;
}

/**
 * jsonValidationError — resposta 422 padronizada.
 *
 * @param fields  Lista completa de campos recusados (nunca só o primeiro).
 * @param req     Requisição original, para CORS com origem restrita.
 * @param opts    `message` sobrescreve o resumo; `traceId` para correlacionar log.
 */
export function jsonValidationError(
  fields: FieldIssue[],
  req?: Request,
  opts?: { message?: string; traceId?: string; code?: string; status?: number },
): Response {
  const body: ContractErrorBody = {
    error: opts?.code ?? VALIDATION_FAILED,
    code: opts?.code ?? VALIDATION_FAILED,
    message: opts?.message ?? summarizeIssues(fields),
    fields,
  };
  if (opts?.traceId) body.traceId = opts.traceId;
  return new Response(JSON.stringify(body), {
    status: opts?.status ?? 422,
    headers: { ...resolveCors(req), "Content-Type": "application/json" },
  });
}

/**
 * issue — atalho para montar um FieldIssue com mensagem em português.
 * Mantém as mensagens consistentes entre o validador próprio e o Zod.
 */
export function issue(field: string, code: FieldIssueCode, detail?: string): FieldIssue {
  return { field, code, message: detail ?? defaultMessage(field, code) };
}

const MENSAGENS: Record<FieldIssueCode, (f: string) => string> = {
  required: (f) => `O campo '${f}' é obrigatório.`,
  empty: (f) => `O campo '${f}' não pode ficar vazio.`,
  invalid_type: (f) => `O campo '${f}' está com o tipo errado.`,
  too_short: (f) => `O campo '${f}' é curto demais.`,
  too_long: (f) => `O campo '${f}' é longo demais.`,
  out_of_range: (f) => `O campo '${f}' está fora do intervalo permitido.`,
  invalid_format: (f) => `O campo '${f}' está em formato inválido.`,
  invalid_enum: (f) => `O campo '${f}' recebeu um valor não previsto.`,
  too_many_items: (f) => `O campo '${f}' tem itens demais.`,
  unknown_field: (f) => `O campo '${f}' não é aceito por este contrato.`,
};

export function defaultMessage(field: string, code: FieldIssueCode): string {
  return MENSAGENS[code](field);
}
