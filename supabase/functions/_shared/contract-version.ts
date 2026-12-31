/**
 * contract-version.ts — Versionamento de contrato (v1/v2) para webhooks.
 *
 * Problema que resolve: um webhook é chamado por sistema de terceiro que não
 * sobe junto com a gente. Mudar o payload aceito quebra o integrador no ar.
 * Com este módulo o endpoint declara quais versões aceita, qual assume quando
 * o chamador não diz nada (compatibilidade retroativa) e qual está em
 * descontinuação — e a resposta carrega os cabeçalhos que avisam disso.
 *
 * Ordem de resolução (primeira que existir vence):
 *   1. cabeçalho `x-contract-version: v2`
 *   2. query `?contract=v2` ou `?v=2`
 *   3. último segmento do caminho, quando for `/v1`, `/v2`...
 *   4. `padrao` da política — nunca a mais nova, senão um integrador parado
 *      no v1 passa a receber v2 sem pedir.
 *
 * Uso:
 *   const ver = resolveContractVersion(req, POLITICA);
 *   if (ver instanceof Response) return ver;            // 400 versão não suportada
 *   const schema = ver.version === "v2" ? SchemaV2 : SchemaV1;
 *   ...
 *   return withVersionHeaders(jsonOk(dados, req), ver);
 */
import {
  UNSUPPORTED_CONTRACT_VERSION,
  jsonValidationError,
} from "./contract-error.ts";

export interface DeprecationInfo {
  /**
   * Data ISO (AAAA-MM-DD) em que a versão deixa de ser aceita. Opcional de
   * propósito: anunciar a descontinuação não depende de já ter data fechada —
   * a data é decisão de negócio (quando cada integrador consegue migrar).
   * Sem data, sai `Deprecation`/`Warning` e não sai `Sunset`.
   */
  sunset?: string;
  /** Versão que o integrador deve passar a usar. */
  substituta: string;
}

export interface VersionPolicy {
  /** Versões aceitas, da mais antiga para a mais nova. */
  supported: readonly string[];
  /** Versão assumida quando o chamador não declara nenhuma. */
  padrao: string;
  /** Versões ainda aceitas, porém em descontinuação. */
  depreciadas?: Readonly<Record<string, DeprecationInfo>>;
}

export interface ResolvedVersion {
  version: string;
  /** Como o chamador pediu a versão — útil no log quando um integrador some. */
  origem: "header" | "query" | "path" | "padrao";
  /** Cabeçalhos a anexar na resposta (vazio quando a versão não está depreciada). */
  headers: Record<string, string>;
}

const PADRAO_VERSAO = /^v?(\d+)$/i;

/** Normaliza "2", "v2", "V2" → "v2". Devolve null se não for versão. */
export function normalizeVersion(raw: string | null | undefined): string | null {
  if (!raw) return null;
  const m = PADRAO_VERSAO.exec(raw.trim());
  return m ? `v${m[1]}` : null;
}

function lerPedido(req: Request): { bruto: string | null; origem: ResolvedVersion["origem"] } {
  const header = req.headers.get("x-contract-version");
  if (header) return { bruto: header, origem: "header" };
  let url: URL;
  try {
    url = new URL(req.url);
  } catch {
    return { bruto: null, origem: "padrao" };
  }
  const query = url.searchParams.get("contract") ?? url.searchParams.get("v");
  if (query) return { bruto: query, origem: "query" };
  const ultimo = url.pathname.split("/").filter(Boolean).pop();
  if (ultimo && PADRAO_VERSAO.test(ultimo)) return { bruto: ultimo, origem: "path" };
  return { bruto: null, origem: "padrao" };
}

/** Cabeçalhos de descontinuação (Deprecation/Sunset/Warning). */
export function deprecationHeaders(
  version: string,
  info: DeprecationInfo,
): Record<string, string> {
  const prazo = info.sunset ? ` em ${info.sunset}` : "";
  const headers: Record<string, string> = {
    "Deprecation": "true",
    "Warning": `299 - "Contrato ${version} sera descontinuado${prazo}; migre para ${info.substituta}."`,
    "X-Contract-Version": version,
    "X-Contract-Successor": info.substituta,
  };
  if (info.sunset) {
    const sunset = new Date(`${info.sunset}T00:00:00Z`);
    if (!isNaN(sunset.getTime())) headers["Sunset"] = sunset.toUTCString();
  }
  return headers;
}

/**
 * resolveContractVersion — decide a versão de contrato da requisição.
 * Devolve `Response` 400 (mesmo envelope do 422, com código próprio) quando o
 * chamador pede uma versão que o endpoint não aceita.
 */
export function resolveContractVersion(
  req: Request,
  policy: VersionPolicy,
): ResolvedVersion | Response {
  const { bruto, origem } = lerPedido(req);
  if (bruto === null) {
    return montar(policy.padrao, "padrao", policy);
  }
  const version = normalizeVersion(bruto);
  if (version === null || !policy.supported.includes(version)) {
    return jsonValidationError(
      [{
        field: "x-contract-version",
        code: "invalid_enum",
        message: `Versao de contrato '${bruto}' nao suportada. Aceitas: ${policy.supported.join(", ")}.`,
      }],
      req,
      {
        code: UNSUPPORTED_CONTRACT_VERSION,
        status: 400,
        message: `Versao de contrato nao suportada. Aceitas: ${policy.supported.join(", ")}.`,
      },
    );
  }
  return montar(version, origem, policy);
}

function montar(
  version: string,
  origem: ResolvedVersion["origem"],
  policy: VersionPolicy,
): ResolvedVersion {
  const info = policy.depreciadas?.[version];
  return {
    version,
    origem,
    headers: info ? deprecationHeaders(version, info) : { "X-Contract-Version": version },
  };
}

/** Anexa os cabeçalhos de versão a uma resposta já montada, sem recriar o corpo. */
export function withVersionHeaders(res: Response, ver: ResolvedVersion): Response {
  const headers = new Headers(res.headers);
  for (const [k, v] of Object.entries(ver.headers)) headers.set(k, v);
  return new Response(res.body, { status: res.status, statusText: res.statusText, headers });
}
