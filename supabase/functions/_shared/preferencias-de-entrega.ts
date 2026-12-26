// FRON-016: as preferencias salvas em `notification_preferences` (tela de
// configuracoes) eram ignoradas por smart-notify, check-notifications e
// send-push-notification, entao o usuario recebia push de canal desligado,
// fora do horario permitido e em fim de semana.
//
// Vale tambem para os avisos por WhatsApp (smart-notify) e por e-mail
// (check-health-alerts e weekly-digest). Mensagem comercial para cliente nao passa por aqui.
//
// Logica pura (sem Deno) para rodar no vitest e no Deno.
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

export type Urgencia = "critical" | "high" | "normal" | "low";
export type CanalDeEntrega = "push" | "email" | "whatsapp";

export interface PreferenciasDeEntrega {
  enabled_channels: string[] | null;
  min_urgency_push: Urgencia | null;
  min_urgency_email?: Urgencia | null;
  quiet_hours_start: number | null;
  quiet_hours_end: number | null;
  weekend_silence: boolean | null;
}

const ORDEM: Record<Urgencia, number> = { critical: 3, high: 2, normal: 1, low: 0 };
const ORDEM_VALIDAS = new Set(Object.keys(ORDEM));

export function urgenciaValida(valor: unknown): Urgencia {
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
 * Decide se o aviso deste usuario pode sair agora pelo canal pedido.
 * Sem preferencias cadastradas (linha ausente), entrega — o comportamento padrao
 * nao muda para quem nunca abriu a tela de configuracao.
 * WhatsApp nao tem urgencia minima na tela: valem o canal e o silencio.
 */
export function decidirEntrega(
  prefs: PreferenciasDeEntrega | null | undefined,
  canal: CanalDeEntrega,
  urgencia: Urgencia,
  agora: Date = new Date(),
): DecisaoDeEntrega {
  if (!prefs) return { entregar: true };

  const canais = prefs.enabled_channels ?? ["in_app"];
  if (!canais.includes(canal)) return { entregar: false, motivo: "canal_desligado" };

  if (canal !== "whatsapp") {
    const minima = urgenciaValida(canal === "push" ? prefs.min_urgency_push : prefs.min_urgency_email);
    if (ORDEM[urgencia] < ORDEM[minima]) return { entregar: false, motivo: "abaixo_da_urgencia_minima" };
  }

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

export function decidirEntregaPush(
  prefs: PreferenciasDeEntrega | null | undefined,
  tipo: string | null | undefined,
  agora: Date = new Date(),
): DecisaoDeEntrega {
  return decidirEntrega(prefs, "push", urgenciaDoTipo(tipo), agora);
}

/**
 * E-mail do resumo semanal agendado. O dia e a hora foram escolhidos pelo proprio
 * usuario na tela do relatorio, entao a urgencia minima e o silencio de fim de semana
 * nao se aplicam. O horario de silencio so adia para uma hora liberada do mesmo dia
 * (o resumo nao sai em outro dia); se nao houver nenhuma, vale a hora escolhida.
 */
export function decidirResumoAgendado(
  prefs: PreferenciasDeEntrega | null | undefined,
  agora: Date = new Date(),
): "enviar" | "adiar" | "so_no_app" {
  const ajustadas = prefs ? { ...prefs, min_urgency_email: "low" as const, weekend_silence: false } : prefs;
  const decisao = decidirEntrega(ajustadas, "email", "normal", agora);
  if (decisao.entregar) return "enviar";
  if (decisao.motivo === "canal_desligado") return "so_no_app";

  const hoje = horaLocal(agora).diaDaSemana;
  for (let horas = 1; horas < 24; horas++) {
    const depois = new Date(agora.getTime() + horas * 3_600_000);
    if (horaLocal(depois).diaDaSemana !== hoje) break;
    if (decidirEntrega(ajustadas, "email", "normal", depois).entregar) return "adiar";
  }
  return "enviar";
}

/**
 * Preferencias dos usuarios indicados. Falha na leitura nao derruba o aviso: registra e
 * entrega como se nao houvesse preferencia (mesma regra de send-push-notification).
 */
export async function carregarPreferencias(
  client: SupabaseClient,
  userIds: string[],
): Promise<Map<string, PreferenciasDeEntrega>> {
  const mapa = new Map<string, PreferenciasDeEntrega>();
  if (userIds.length === 0) return mapa;
  const { data, error } = await client
    .from("notification_preferences")
    .select("user_id, enabled_channels, min_urgency_push, min_urgency_email, quiet_hours_start, quiet_hours_end, weekend_silence")
    .in("user_id", userIds);
  if (error) console.error("notification_preferences lookup error:", error.message);
  for (const linha of (data ?? []) as Array<PreferenciasDeEntrega & { user_id: string }>) {
    mapa.set(linha.user_id, linha);
  }
  return mapa;
}
