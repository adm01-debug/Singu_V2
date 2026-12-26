import { supabase } from "@/integrations/supabase/client";
import { isPreviewLocal } from "@/lib/logger";
import { sanitizarUrl } from "@/lib/urlSegura";

/**
 * Sinais de atrito de UX (rage click e busca sem resultado) gravados em error_logs.
 *
 * A privacidade e o ponto central: nada de texto digitado, nada de coordenada crua.
 * Da busca guardamos so o tamanho do termo e quantos caracteres tem prefixo conhecido;
 * do rage click, so o seletor estavel do elemento clicado.
 */
/** Marca toda linha de sinal de UX no contexto (error_logs.severity nao tem valor proprio). */
export const UX_SIGNAL_LEVEL = "ux_signal";

const PREFIXOS_CONHECIDOS = ["@empresa", "@contato", "@interacao", "@interação"];

/** Resume a busca sem expor o conteudo: comprimento e se usa prefixo. */
export function resumirTermoBusca(termo: string): {
  comprimento: number;
  tem_prefixo: boolean;
  prefixo: string | null;
} {
  const limpo = termo.trim();
  const prefixo = PREFIXOS_CONHECIDOS.find((p) => limpo.toLowerCase().startsWith(p)) ?? null;
  return {
    comprimento: limpo.length,
    tem_prefixo: prefixo !== null,
    prefixo,
  };
}

/** Seleciona o ancestral mais estavel para identificar onde o usuario insistiu. */
export function seletorEstavel(alvo: Element | null | undefined): string | null {
  if (!alvo) return null;
  let atual: Element | null = alvo;
  for (let i = 0; i < 4 && atual; i += 1) {
    const testId = atual.getAttribute("data-testid");
    if (testId) return `[data-testid="${testId}"]`;
    const id = atual.getAttribute("id");
    if (id) return `#${id}`;
    atual = atual.parentElement;
  }
  return alvo.tagName.toLowerCase();
}

type SinalUx = "rage_click" | "busca_sem_resultado";

/**
 * Persiste o sinal em error_logs (level = ux_signal). Falha em silencio: telemetria
 * de UX nunca pode quebrar a tela do usuario.
 */
export async function registrarSinalUx(
  sinal: SinalUx,
  dados: Record<string, unknown>,
  userId: string | null = null,
): Promise<void> {
  if (isPreviewLocal()) return;
  try {
    await supabase.from("error_logs").insert([{
      severity: "info",
      message: `[UX] ${sinal}`,
      user_id: userId,
      url: typeof window !== "undefined" ? sanitizarUrl(window.location.pathname) : null,
      user_agent: typeof navigator !== "undefined" ? navigator.userAgent : null,
      context: { sinal, ...dados, resolvido: false },
    }]);
  } catch {
    /* telemetria best-effort */
  }
}
