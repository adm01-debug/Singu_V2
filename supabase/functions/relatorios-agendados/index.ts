/**
 * Executa os relatórios salvos (`custom_reports`) — a porta de service_role que faltava para
 * `run_custom_report`.
 *
 * Por que uma edge e não um botão na tela: `run_custom_report` não tem `EXECUTE` para
 * `authenticated` e começa com
 *
 *   IF auth.uid() IS NOT NULL THEN RAISE EXCEPTION 'This function is reserved for the
 *   service role' USING ERRCODE = 'insufficient_privilege';
 *
 * Com a chave de service_role o JWT não tem `sub`, então `auth.uid()` é NULL e a guarda passa
 * — é justamente para isso que ela foi escrita assim. Pela tela, com o JWT do usuário, a
 * chamada sempre falharia; por isso o cartão de relatórios não tem botão de executar.
 *
 * O que esta função faz, e só isso: escolhe os relatórios que estão para rodar, chama a RPC
 * de cada um e devolve os resultados. Quem registra `run_count` e `last_run_at` é a própria
 * RPC, e é isso que a tela mostra.
 *
 * O que ela NÃO faz: guardar o conteúdo do relatório. Não existe tabela para isso, e criar
 * uma é decisão de arquitetura do dono (AGENTS.md §8). Até lá o payload sai na resposta, para
 * quem chama encaminhar.
 */
import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, requireCronSecret, jsonError, jsonOk } from "../_shared/auth.ts";
import { extractTraceId, tracedLogger } from "../_shared/tracing.ts";

/** Janela de folga: um cron diário não cai exatamente na mesma hora todo dia. */
const HORAS_DE_FOLGA = 20;

/** Teto por execução, para um cron não virar varredura longa. */
const MAXIMO_POR_RODADA = 50;

interface RelatorioParaRodar {
  id: string;
  name: string;
  last_run_at: string | null;
}

Deno.serve(async (req) => {
  const traceId = extractTraceId(req);
  const log = tracedLogger(traceId, "relatorios-agendados");

  if (req.method === 'OPTIONS') {
    return new Response(null, { headers: scopedCorsHeaders(req) });
  }

  const erroCron = await requireCronSecret(req);
  if (erroCron) {
    log.warn("unauthorized_cron_access");
    return erroCron;
  }

  try {
    const admin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    );

    const corte = new Date(Date.now() - HORAS_DE_FOLGA * 60 * 60 * 1000).toISOString();

    // Nunca rodados primeiro; depois os mais atrasados. `or` cobre o nulo, que um
    // `lt` sozinho descartaria.
    const { data, error } = await admin
      .from('custom_reports')
      .select('id, name, last_run_at')
      .or(`last_run_at.is.null,last_run_at.lt.${corte}`)
      .order('last_run_at', { ascending: true, nullsFirst: true })
      .limit(MAXIMO_POR_RODADA);

    if (error) {
      log.error('fetch_reports_failed', { error: error.message });
      return jsonError('Não foi possível listar os relatórios', 500, req);
    }

    const pendentes = (data ?? []) as RelatorioParaRodar[];
    log.info('reports_selected', { count: pendentes.length });

    const resultados: Array<{ id: string; name: string; ok: boolean; erro?: string; data?: unknown }> = [];

    for (const relatorio of pendentes) {
      const { data: payload, error: erroRpc } = await admin.rpc('run_custom_report', {
        p_report_id: relatorio.id,
      });

      if (erroRpc) {
        log.error('run_report_failed', { reportId: relatorio.id, error: erroRpc.message });
        resultados.push({ id: relatorio.id, name: relatorio.name, ok: false, erro: erroRpc.message });
        continue;
      }

      // A RPC devolve { error } em vez de levantar quando o relatório não existe.
      const comErro = (payload ?? {}) as { error?: string };
      if (comErro.error) {
        log.warn('run_report_returned_error', { reportId: relatorio.id, error: comErro.error });
        resultados.push({ id: relatorio.id, name: relatorio.name, ok: false, erro: comErro.error });
        continue;
      }

      resultados.push({ id: relatorio.id, name: relatorio.name, ok: true, data: payload });
    }

    const falhas = resultados.filter((r) => !r.ok).length;
    log.info('run_finished', { total: resultados.length, falhas });

    return jsonOk({
      traceId,
      selecionados: pendentes.length,
      executados: resultados.length - falhas,
      falhas,
      limiteDaRodada: MAXIMO_POR_RODADA,
      horasDeFolga: HORAS_DE_FOLGA,
      resultados,
    }, req);
  } catch (erro) {
    const mensagem = erro instanceof Error ? erro.message : 'Erro desconhecido';
    log.error('unexpected_failure', { error: mensagem });
    return jsonError('Falha ao executar os relatórios agendados', 500, req);
  }
});
