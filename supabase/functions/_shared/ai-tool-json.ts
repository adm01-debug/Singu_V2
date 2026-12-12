// EF-13: JSON de tool call de IA não é contrato — o modelo pode devolver argumentos
// truncados, com vírgula sobrando ou texto antes/depois do objeto. `JSON.parse` cru
// transforma isso em 500 genérico e some com a causa. Aqui o valor vem tipado ou a
// função falha com mensagem própria, que o catch de cada edge devolve como erro de IA.
export class AiToolJsonError extends Error {
  readonly amostra: string;

  constructor(motivo: string, amostra: string) {
    const trecho = amostra.length > 200 ? `${amostra.slice(0, 200)}…` : amostra;
    super(`Resposta da IA em formato inválido (${motivo}): ${trecho}`);
    this.name = "AiToolJsonError";
    this.amostra = amostra;
  }
}

/** Extrai o objeto JSON dos argumentos de uma tool call; lança AiToolJsonError quando inválido. */
export function parseToolArguments<T>(raw: unknown): T {
  if (typeof raw !== "string" || raw.trim() === "") {
    throw new AiToolJsonError("argumentos vazios", typeof raw === "string" ? raw : String(raw));
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(raw);
  } catch (erro) {
    throw new AiToolJsonError(erro instanceof Error ? erro.message : String(erro), raw);
  }
  if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
    throw new AiToolJsonError("esperado objeto", raw);
  }
  return parsed as T;
}
