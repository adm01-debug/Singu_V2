// FLX-16 / N-6 / AQ-4: a politica de IP/geo do validate-access rodava so com
// `ip`/`country` enviados pelo cliente, que sao opcionais. O usuario bloqueado
// simplesmente omitia o campo e entrava; com o IP preenchido, o fail-open do
// frontend (validate-access indisponivel) tambem abria a conta. O servidor
// passa a derivar o IP do request e a recusar fail-closed quando a politica
// esta ligada e nenhum IP chegou.

export type CidadeGeolocalizada = {
  country: string | null;
  city: string | null;
};

/** cf-connecting-ip primeiro: o cliente consegue forjar o inicio do X-Forwarded-For. */
export function ipDoRequest(headers: Headers, remoteAddr?: string | null): string | null {
  const cf = headers.get("cf-connecting-ip")?.trim();
  if (cf) return cf;
  const xff = headers.get("x-forwarded-for");
  if (xff) {
    for (const parte of xff.split(",")) {
      const ip = parte.trim();
      if (ip) return ip;
    }
  }
  const realIp = headers.get("x-real-ip")?.trim();
  if (realIp) return realIp;
  const addr = remoteAddr?.trim();
  return addr ? addr : null;
}

/** Geolocaliza pelo header que o edge runtime ja injeta (`0` = desconhecido). */
export function geolocalizacaoDoRequest(headers: Headers): CidadeGeolocalizada {
  const pais = (headers.get("cf-ipcountry") ?? headers.get("x-sb-country"))?.trim().toUpperCase();
  const cidade = headers.get("x-sb-city")?.trim();
  return {
    country: pais && /^[A-Z]{2}$/.test(pais) ? pais : null,
    city: cidade && cidade.length <= 100 ? cidade : null,
  };
}

export type ConfiguracaoAcesso = {
  enable_ip_restriction?: boolean | null;
  enable_geo_blocking?: boolean | null;
};

export type ResultadoAcesso =
  | { allowed: true; reason?: string }
  | { allowed: false; reason: "ip_blocked" | "geo_blocked" | "ip_indisponivel" | "geo_indisponivel" };

/**
 * Decide acesso. Fail-closed de proposito: politica ligada e dado ausente
 * recusa, porque o dado ausente e justamente o que o atacante controlaria.
 */
export function avaliarAcesso(
  config: ConfiguracaoAcesso,
  entrada: { ip: string | null; country: string | null },
  whitelist: readonly string[],
  paisesPermitidos: readonly string[],
): ResultadoAcesso {
  if (config.enable_ip_restriction) {
    if (!entrada.ip) return { allowed: false, reason: "ip_indisponivel" };
    // IPv6 pode estar salvo em maiusculas e chegar em minusculas, como na withAuth.
    const ip = entrada.ip.toLowerCase();
    if (whitelist.length > 0 && !whitelist.some((liberado) => liberado.toLowerCase() === ip)) {
      return { allowed: false, reason: "ip_blocked" };
    }
  }
  if (config.enable_geo_blocking) {
    if (!entrada.country) return { allowed: false, reason: "geo_indisponivel" };
    if (paisesPermitidos.length > 0 && !paisesPermitidos.includes(entrada.country)) {
      return { allowed: false, reason: "geo_blocked" };
    }
  }
  return { allowed: true };
}

export const MENSAGENS_RECUSA: Record<
  "ip_blocked" | "geo_blocked" | "ip_indisponivel" | "geo_indisponivel",
  string
> = {
  ip_blocked: "Acesso negado: este endereco de IP nao esta liberado nesta conta.",
  geo_blocked: "Acesso negado: acesso fora dos paises liberados nesta conta.",
  ip_indisponivel: "Nao foi possivel identificar seu endereco de IP para validar a politica de acesso.",
  geo_indisponivel: "Nao foi possivel identificar seu pais para validar a politica de acesso.",
};
