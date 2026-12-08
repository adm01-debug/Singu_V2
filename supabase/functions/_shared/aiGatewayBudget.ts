// Gate de orcamento do AI Gateway (MEM-M05).
//
// ai_gateway_metrics registra consumo depois do fato; nada impedia uma funcao de
// gastar sem teto. Este helper consulta public.check_ai_gateway_budget ANTES da
// chamada ao provedor. Fail-open de proposito: se a checagem nao puder ser feita
// (RPC indisponivel, env ausente), a chamada segue como antes, porque bloquear
// producao por falha de telemetria e pior do que o gasto excedente.
import { createClient } from 'npm:@supabase/supabase-js@2.117.3';

export interface AiBudgetDecision {
  allowed: boolean;
  used: number;
  maxCalls: number | null;
  windowMinutes: number | null;
}

const ALLOW: AiBudgetDecision = {
  allowed: true,
  used: 0,
  maxCalls: null,
  windowMinutes: null,
};

export async function checkAiGatewayBudget(
  functionName: string,
): Promise<AiBudgetDecision> {
  try {
    const url = Deno.env.get('SUPABASE_URL');
    const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !key || !functionName) return ALLOW;
    const admin = createClient(url, key, { auth: { persistSession: false } });
    const { data, error } = await admin.rpc('check_ai_gateway_budget', {
      _function_name: functionName,
    });
    if (error) return ALLOW;
    const row = Array.isArray(data) ? data[0] : data;
    if (!row || typeof row.allowed !== 'boolean') return ALLOW;
    return {
      allowed: row.allowed,
      used: Number(row.used ?? 0),
      maxCalls: row.max_calls === null ? null : Number(row.max_calls),
      windowMinutes: row.window_minutes === null ? null : Number(row.window_minutes),
    };
  // Best-effort: qualquer falha na leitura do budget libera a chamada.
  // eslint-disable-next-line sonarjs/no-ignored-exceptions
  } catch (_) {
    return ALLOW;
  }
}