// FRON-016: as preferencias salvas em `notification_preferences` (tela de
// configuracoes) eram ignoradas por smart-notify, check-notifications e
// send-push-notification, entao o usuario recebia push de canal desligado,
// fora do horario permitido e em fim de semana.
//
// Logica pura (sem Deno) para rodar no vitest e no Deno.

export type Urgencia = "critical" | "high" | "normal" | "low";

export interface PreferenciasDeEntrega {
  enabled_channels: string[] | null;
  min_urgency_push: Urgencia | null;
  quiet_hours_start: number | null;
  quiet_hours_end: number | null;
  weekend_silence: boolean | null;
}

const ORDEM: Record<Urgencia, number> = { critical: 3, high: 2, normal: 1, low: 0 };
const ORDEM_VALIDAS = new Set(Object.keys(ORDEM));

function urgenciaValida(valor: unknown): Urgencia {
  const v = String(valor ?? "").toLowerCase();
  return (ORDEM_VALIDAS.has(v) ? v : "normal") as Urgencia;
}

/**
 * Tipo de notificacao -> urgencia. Segue o mesmo mapa da tela de configuracoes:
 * alertas de saude/criticos contam como high e atravessam o silencio noturno,
 * o resto e normal e respeita a janela.
 */
export function urgenciaDoTipo(tipo: string | null | undefined): Urgencia {
  const t = String(tipo ?? "").toLowerCase();
  if (t.includes("critical") || t.includes("critico")) return "critical";
  if (t.includes("alert") || t.includes("alerta") || t.includes("health")) return "high";
  if (t.includes("info")) return "low";
  return "normal";
}

/** Hora local do escritorio (America/Sao_Paulo), independente do fuso do cron. */
function horaLocal(agora: Date): { hora: number; diaDaSemana: number } {
  const formatador = new Intl.DateTimeFormat("en-US", {
    timeZone: "America/Sao_Paulo",
    hour: "numeric",
    hour12: false,
    weekday: "short",
  });
  const partes = formatador.formatToParts(agora);
  const hora = Number(partes.find((p) => p.type === "hour")?.value ?? "0") % 24;
  const dias = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
  const dia = dias.indexOf(partes.find((p) => p.type === "weekday")?.value ?? "");
  return { hora, diaDaSemana: dia < 0 ? agora.getUTCDay() : dia };
}

export type MotivoDoBloqueio =
  | "canal_desligado"
  | "abaixo_da_urgencia_minima"
  | "horario_de_silencio"
  | "fim_de_semana_silenciado";

export type DecisaoDeEntrega = { entregar: true } | { entregar: false; motivo: MotivoDoBloqueio };

/**
 * Decide se o push deste usuario pode sair agora.
 * Sem preferencias cadastradas (linha ausente), entrega — o comportamento padrao
 * nao muda para quem nunca abriu a tela de configuracao.
 */
export function decidirEntregaPush(
  prefs: PreferenciasDeEntrega | null | undefined,
  tipo: string | null | undefined,
  agora: Date = new Date(),
): DecisaoDeEntrega {
  if (!prefs) return { entregar: true };

  const canais = prefs.enabled_channels ?? ["in_app"];
  if (!canais.includes("push")) return { entregar: false, motivo: "canal_desligado" };

  const urgencia = urgenciaDoTipo(tipo);
  const minima = urgenciaValida(prefs.min_urgency_push);
  if (ORDEM[urgencia] < ORDEM[minima]) return { entregar: false, motivo: "abaixo_da_urgencia_minima" };

  // Crítico e high sao acionaveis: atravessam silencio noturno e fim de semana.
  if (ORDEM[urgencia] >= ORDEM.high) return { entregar: true };

  const { hora, diaDaSemana } = horaLocal(agora);
  const inicio = prefs.quiet_hours_start;
  const fim = prefs.quiet_hours_end;
  if (typeof inicio === "number" && typeof fim === "number" && inicio !== fim) {
    const dentro = inicio < fim ? hora >= inicio && hora < fim : hora >= inicio || hora < fim;
    if (dentro) return { entregar: false, motivo: "horario_de_silencio" };
  }
  if (prefs.weekend_silence && (diaDaSemana === 0 || diaDaSemana === 6)) {
    return { entregar: false, motivo: "fim_de_semana_silenciado" };
  }
  return { entregar: true };
}
