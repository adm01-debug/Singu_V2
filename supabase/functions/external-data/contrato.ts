/**
 * contrato.ts — Contrato do envelope aceito pelo gateway `external-data`.
 *
 * Fica fora do index.ts de proposito: o handler ja esta no teto de 400 linhas
 * do repositorio, e o contrato e a parte que muda quando o frontend passa a
 * mandar um campo novo.
 */
import { validateAll, type Schema } from "../_shared/validate.ts";
import { jsonValidationError } from "../_shared/contract-error.ts";

/**
 * Campos genericos do envelope aceitos por qualquer acao. Todos opcionais: a
 * obrigatoriedade e por acao e ja e cobrada adiante (ex.: `table` em acoes de
 * tabela, `functionName` em `rpc`, `id`/`version` em `update_with_version`).
 * Tipos conferidos aqui batem com o que `src/lib/externalData.ts` envia.
 * `order`, `range` e `search` ficam de fora de proposito: aceitam mais de um
 * formato (objeto ou lista) e ja sao lidos de forma defensiva adiante.
 */
export const ENVELOPE_EXTERNAL_DATA: Schema = {
  action: { type: 'string', maxLength: 64 },
  table: { type: 'string', maxLength: 128 },
  functionName: { type: 'string', maxLength: 128 },
  id: { type: 'string', maxLength: 128 },
  version: { type: 'integer', min: 0 },
  column: { type: 'string', maxLength: 128 },
  columns: { type: 'array', maxItems: 200 },
  select: { type: 'string', maxLength: 4000 },
  countMethod: { type: 'string', maxLength: 16 },
  params: { type: 'object' },
  record: { type: 'object' },
  updates: { type: 'object' },
  filters: { type: 'array', maxItems: 100 },
};


/**
 * validarEnvelope — confere o TIPO dos campos genericos antes de qualquer
 * despacho. Sem isto, `action: 123` virava `undefined` e caia em 'select'
 * silenciosamente: payload torto era reinterpretado em vez de recusado, e o
 * erro so aparecia (como 500) depois de ja ter custado acesso ao banco externo.
 * As regras por acao — tabela permitida, RPC permitida, posse do registro —
 * seguem sendo cobradas adiante, no proprio handler.
 *
 * Devolve o corpo quando o envelope passa, ou a resposta 422 ja montada.
 */
export function validarEnvelope(body: unknown, req: Request): Record<string, unknown> | Response {
  const envelope = validateAll(body, ENVELOPE_EXTERNAL_DATA);
  if (!envelope.ok) return jsonValidationError(envelope.fields, req);
  return (body ?? {}) as Record<string, unknown>;
}
