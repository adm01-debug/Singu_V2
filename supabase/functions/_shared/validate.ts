/**
 * Lightweight request body validation for Edge Functions.
 * No external dependencies — keeps cold-start times low.
 *
 * Usage:
 *   const result = validate(body, {
 *     title: { type: 'string', required: true, maxLength: 200 },
 *     score: { type: 'integer', required: true, min: 0, max: 10 },
 *   });
 *   if (!result.ok) return jsonError(result.error, 400);
 *
 * Para o envelope 422 padronizado (código + mensagem + lista de campos), use
 * `validateAll`, que percorre TODOS os campos em vez de parar no primeiro erro:
 *
 *   const result = validateAll(body, schema);
 *   if (!result.ok) return jsonValidationError(result.fields, req);
 */
import { defaultMessage, type FieldIssue, type FieldIssueCode } from "./contract-error.ts";

export type FieldRule =
  | { type: 'string'; required?: boolean; minLength?: number; maxLength?: number; pattern?: RegExp; trim?: boolean }
  | { type: 'integer'; required?: boolean; min?: number; max?: number }
  | { type: 'number'; required?: boolean; min?: number; max?: number }
  | { type: 'boolean'; required?: boolean }
  | { type: 'array'; required?: boolean; maxItems?: number }
  | { type: 'object'; required?: boolean };

export type Schema = Record<string, FieldRule>;

export type ValidateResult<T = Record<string, unknown>> =
  | { ok: true; data: T }
  | { ok: false; error: string };

/** Resultado estruturado: devolve todos os campos recusados de uma vez. */
export type ValidateAllResult<T = Record<string, unknown>> =
  | { ok: true; data: T }
  | { ok: false; fields: FieldIssue[] };

/** Mensagem herdada (inglês) devolvida por `validate`, mais o código do contrato. */
interface FieldFailure {
  code: FieldIssueCode;
  /** Texto exato que `validate` sempre devolveu — mantido para não quebrar chamadores. */
  legacy: string;
  /** Detalhe em português para o envelope 422; ausente usa a mensagem padrão do código. */
  detail?: string;
}

const BODY_NOT_OBJECT = 'Request body must be a JSON object';

function isPlainObject(body: unknown): body is Record<string, unknown> {
  return typeof body === 'object' && body !== null && !Array.isArray(body);
}

function fail(code: FieldIssueCode, legacy: string, detail?: string): FieldFailure {
  return { code, legacy, detail };
}

/**
 * Checa um campo isolado. Devolve `{ value }` quando aceito, `{ skip: true }`
 * quando ausente e opcional, ou `{ failure }` quando recusado.
 */
function checkField(
  field: string,
  rule: FieldRule,
  raw: unknown,
): { value: unknown } | { skip: true } | { failure: FieldFailure } {
  const missing = raw === undefined || raw === null || raw === '';
  if (missing) {
    if (rule.required) {
      return { failure: fail('required', `Field '${field}' is required`) };
    }
    return { skip: true };
  }

  if (rule.type === 'string') {
    if (typeof raw !== 'string') {
      return { failure: fail('invalid_type', `Field '${field}' must be a string`, `O campo '${field}' deve ser um texto.`) };
    }
    const val = rule.trim !== false ? raw.trim() : raw;
    // A whitespace-only string is functionally empty — reject it as missing for required fields
    if (val.length === 0 && rule.required) {
      return { failure: fail('empty', `Field '${field}' is required`) };
    }
    if (rule.minLength !== undefined && val.length < rule.minLength) {
      return { failure: fail('too_short', `Field '${field}' must be at least ${rule.minLength} characters`, `O campo '${field}' deve ter ao menos ${rule.minLength} caracteres.`) };
    }
    if (rule.maxLength !== undefined && val.length > rule.maxLength) {
      return { failure: fail('too_long', `Field '${field}' must be at most ${rule.maxLength} characters`, `O campo '${field}' deve ter no máximo ${rule.maxLength} caracteres.`) };
    }
    if (rule.pattern && !rule.pattern.test(val)) {
      return { failure: fail('invalid_format', `Field '${field}' has an invalid format`) };
    }
    return { value: val };
  }

  if (rule.type === 'integer') {
    // Require a proper JSON number — reject strings that happen to coerce to integers
    if (typeof raw !== 'number' || !Number.isInteger(raw)) {
      return { failure: fail('invalid_type', `Field '${field}' must be an integer`, `O campo '${field}' deve ser um número inteiro.`) };
    }
    return checkRange(field, raw, rule.min, rule.max);
  }

  if (rule.type === 'number') {
    if (typeof raw !== 'number' || isNaN(raw)) {
      return { failure: fail('invalid_type', `Field '${field}' must be a number`, `O campo '${field}' deve ser um número.`) };
    }
    return checkRange(field, raw, rule.min, rule.max);
  }

  if (rule.type === 'boolean') {
    if (typeof raw !== 'boolean') {
      return { failure: fail('invalid_type', `Field '${field}' must be a boolean`, `O campo '${field}' deve ser verdadeiro ou falso.`) };
    }
    return { value: raw };
  }

  if (rule.type === 'array') {
    if (!Array.isArray(raw)) {
      return { failure: fail('invalid_type', `Field '${field}' must be an array`, `O campo '${field}' deve ser uma lista.`) };
    }
    if (rule.maxItems !== undefined && raw.length > rule.maxItems) {
      return { failure: fail('too_many_items', `Field '${field}' must have at most ${rule.maxItems} items`, `O campo '${field}' aceita no máximo ${rule.maxItems} itens.`) };
    }
    return { value: raw };
  }

  // rule.type === 'object'
  if (typeof raw !== 'object' || Array.isArray(raw)) {
    return { failure: fail('invalid_type', `Field '${field}' must be an object`, `O campo '${field}' deve ser um objeto.`) };
  }
  return { value: raw };
}

function checkRange(
  field: string,
  raw: number,
  min?: number,
  max?: number,
): { value: unknown } | { failure: FieldFailure } {
  if (min !== undefined && raw < min) {
    return { failure: fail('out_of_range', `Field '${field}' must be >= ${min}`, `O campo '${field}' deve ser maior ou igual a ${min}.`) };
  }
  if (max !== undefined && raw > max) {
    return { failure: fail('out_of_range', `Field '${field}' must be <= ${max}`, `O campo '${field}' deve ser menor ou igual a ${max}.`) };
  }
  return { value: raw };
}

export function validate<T extends Record<string, unknown>>(
  body: unknown,
  schema: Schema,
): ValidateResult<T> {
  if (!isPlainObject(body)) return { ok: false, error: BODY_NOT_OBJECT };

  const out: Record<string, unknown> = {};
  for (const [field, rule] of Object.entries(schema)) {
    const res = checkField(field, rule, body[field]);
    if ('failure' in res) return { ok: false, error: res.failure.legacy };
    if ('value' in res) out[field] = res.value;
  }
  return { ok: true, data: out as T };
}

/**
 * validateAll — mesma checagem de `validate`, porém sem parada no primeiro erro.
 * Devolve a lista completa de campos recusados, pronta para `jsonValidationError`.
 */
export function validateAll<T extends Record<string, unknown>>(
  body: unknown,
  schema: Schema,
): ValidateAllResult<T> {
  if (!isPlainObject(body)) {
    return {
      ok: false,
      fields: [{ field: '_body', code: 'invalid_type', message: 'O corpo da requisição deve ser um objeto JSON.' }],
    };
  }

  const out: Record<string, unknown> = {};
  const fields: FieldIssue[] = [];
  for (const [field, rule] of Object.entries(schema)) {
    const res = checkField(field, rule, body[field]);
    if ('failure' in res) {
      fields.push({
        field,
        code: res.failure.code,
        message: res.failure.detail ?? defaultMessage(field, res.failure.code),
      });
      continue;
    }
    if ('value' in res) out[field] = res.value;
  }
  if (fields.length > 0) return { ok: false, fields };
  return { ok: true, data: out as T };
}
