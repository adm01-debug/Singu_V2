/**
 * zod-contract.ts — Ponte entre os schemas Zod das edge functions e o envelope
 * 422 padronizado de `contract-error.ts`.
 *
 * As ~45 edges que já usam Zod devolviam cada uma um formato próprio
 * (`error.errors[0].message`, `error.issues`, string solta). Este módulo
 * traduz o `ZodError` para a MESMA lista de campos que `validateAll` produz,
 * de modo que cliente nenhum precise saber se o endpoint validou com Zod ou
 * com o validador próprio.
 *
 * Uso:
 *   const parsed = parseContract(MeuSchema, body, req);
 *   if (parsed instanceof Response) return parsed;   // 422 já montado
 *   const { campo } = parsed.data;
 */
import { z } from "npm:zod@3.23.8";
import {
  defaultMessage,
  type FieldIssue,
  type FieldIssueCode,
  jsonValidationError,
} from "./contract-error.ts";

/** Converte o caminho do Zod em nome de campo: ["itens",0,"id"] → "itens.0.id". */
export function pathToField(path: readonly (string | number)[]): string {
  return path.length === 0 ? "_body" : path.join(".");
}

function codeForTooSmall(issue: z.ZodIssue): FieldIssueCode {
  if (issue.code !== "too_small") return "out_of_range";
  if (issue.type === "string") return issue.minimum === 1 ? "empty" : "too_short";
  if (issue.type === "array") return Number(issue.minimum) === 1 ? "empty" : "too_short";
  return "out_of_range";
}

function codeForTooBig(issue: z.ZodIssue): FieldIssueCode {
  if (issue.code !== "too_big") return "out_of_range";
  if (issue.type === "string") return "too_long";
  if (issue.type === "array") return "too_many_items";
  return "out_of_range";
}

/** Mapeia um `ZodIssue` para o código estável do contrato. */
export function codeForIssue(issue: z.ZodIssue): FieldIssueCode {
  switch (issue.code) {
    case "invalid_type":
      // Zod reporta campo ausente como invalid_type com received "undefined".
      return issue.received === "undefined" || issue.received === "null" ? "required" : "invalid_type";
    case "too_small":
      return codeForTooSmall(issue);
    case "too_big":
      return codeForTooBig(issue);
    case "invalid_enum_value":
    case "invalid_literal":
    case "invalid_union_discriminator":
      return "invalid_enum";
    case "invalid_string":
    case "invalid_date":
    case "invalid_union":
    case "invalid_intersection_types":
    case "invalid_arguments":
    case "invalid_return_type":
      return "invalid_format";
    case "unrecognized_keys":
      return "unknown_field";
    case "not_multiple_of":
    case "not_finite":
      return "out_of_range";
    default:
      return "invalid_format";
  }
}

/**
 * zodIssuesToFields — traduz um `ZodError` na lista de campos do envelope 422.
 * `unrecognized_keys` vira um item por chave desconhecida, e não um item só.
 */
export function zodIssuesToFields(error: z.ZodError): FieldIssue[] {
  const fields: FieldIssue[] = [];
  for (const issue of error.issues) {
    const code = codeForIssue(issue);
    if (issue.code === "unrecognized_keys") {
      const prefixo = issue.path.length === 0 ? "" : `${pathToField(issue.path)}.`;
      for (const chave of issue.keys) {
        fields.push({ field: `${prefixo}${chave}`, code, message: defaultMessage(`${prefixo}${chave}`, code) });
      }
      continue;
    }
    const field = pathToField(issue.path);
    // A mensagem própria do schema (`z.string({ message: "..." })`) ganha da padrão.
    const propria = typeof issue.message === "string" && issue.message.length > 0 && !GENERICAS.has(issue.message);
    fields.push({ field, code, message: propria ? issue.message : defaultMessage(field, code) });
  }
  return fields;
}

/** Mensagens padrão do Zod (inglês) que não devem vazar para o cliente. */
const GENERICAS = new Set([
  "Required",
  "Invalid",
  "Invalid input",
  "Invalid type",
]);

export type ContractParse<T> = { data: T };

/**
 * parseContract — valida `body` contra um schema Zod e devolve 422 padronizado
 * em caso de recusa. Nunca lança.
 */
export function parseContract<T>(
  schema: z.ZodType<T>,
  body: unknown,
  req?: Request,
  opts?: { traceId?: string },
): ContractParse<T> | Response {
  const parsed = schema.safeParse(body);
  if (parsed.success) return { data: parsed.data };
  return jsonValidationError(zodIssuesToFields(parsed.error), req, { traceId: opts?.traceId });
}
