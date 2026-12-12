import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import {
  guardBody,
  isServiceRoleCaller,
  jsonError,
  jsonOk,
  requireCronCaller,
  scopedCorsHeaders,
  withAuthOrServiceRole,
} from "../_shared/auth.ts";
import { extractTraceId, tracedLogger } from "../_shared/tracing.ts";
import { fetchAllPages } from "../_shared/pagination.ts";
import {
  analyzeMetaprograms,
  analyzeVAK,
  confiancaDosMetaprogramas,
  detectEmotionalState,
  textoAnalisavel,
} from "../_shared/nlp/analyzers.ts";

/**
 * Analise de PNL (VAK, metaprogramas e estado emocional) no servidor.
 *
 * Antes a analise so existia no navegador (src/hooks/useNLPAutoAnalysis.ts) e disparava apenas
 * quando o vendedor criava uma interacao a mao. Resultado: as tabelas vak_analysis_history,
 * metaprogram_analysis e emotional_states_history estavam vazias e as interacoes importadas do
 * WhatsApp nunca eram analisadas.
 *
 * Chamadas:
 *  - cron (header `x-cron-secret`): varre todas as interacoes pendentes, de todos os usuarios.
 *  - usuario (JWT): analisa as interacoes pendentes dele (opcionalmente so de 1 contato).
 *  - qualquer um: `{ "contactId": "<uuid>" }` limita a um contato; `"reanalyze": true` refaz.
 */

/** Tipos de interacao com texto que valem analise (mesma lista do front). */
const TIPOS_ANALISAVEIS = ["call", "meeting", "whatsapp", "email"];
/** Abaixo disso o texto nao da sinal suficiente (mesmo corte do front). */
const TAMANHO_MINIMO = 100;
const LOTE_PADRAO = 200;
const LOTE_MAXIMO = 500;
const INSERT_CHUNK = 200;

interface InteractionRow {
  id: string;
  user_id: string;
  contact_id: string | null;
  type: string | null;
  content: string | null;
  transcription: string | null;
  created_at: string;
}

Deno.serve(async (req) => {
  const traceId = extractTraceId(req);
  const log = tracedLogger(traceId, "nlp-analyze");

  if (req.method === "OPTIONS") {
    return new Response(null, { headers: scopedCorsHeaders(req) });
  }
  if (req.method !== "POST") return jsonError("Method not allowed", 405, req);

  // Aceita JWT de usuario, service role (import/cron) e x-cron-secret (pg_cron). O service role
  // roda em nome do sistema, entao nao tem usuario: o escopo vem do body ou e todos.
  const authResult = await withAuthOrServiceRole(req);
  let usuarioAutenticado: string | null = null;
  if (authResult instanceof Response) {
    const cronError = await requireCronCaller(req);
    if (cronError) {
      log.warn("unauthorized_access");
      return cronError;
    }
  } else if (!isServiceRoleCaller(authResult)) {
    usuarioAutenticado = authResult;
  }

  const { body: rawBody, error: bodyError } = await guardBody(req, 64 * 1024);
  if (bodyError) return bodyError;

  const textoBody = typeof rawBody === "string" ? rawBody : "";
  let entrada: { limit?: number; contactId?: string; contactIds?: string[]; userId?: string; reanalyze?: boolean } = {};
  if (textoBody.trim().length > 1) {
    try {
      entrada = JSON.parse(textoBody);
    } catch {
      return jsonError("Body invalido: JSON esperado", 400, req);
    }
  }

  // Chamada do navegador sempre fica presa ao proprio usuario; o service role pode escolher.
  const escopoUsuario = usuarioAutenticado ?? entrada.userId ?? null;
  const escopoContato = entrada.contactId ?? null;
  const escopoContatos = Array.isArray(entrada.contactIds)
    ? [...new Set(entrada.contactIds.filter(id => typeof id === "string" && id.length > 0))].slice(0, 200)
    : [];
  const limite = Math.min(
    LOTE_MAXIMO,
    Math.max(1, Number.isFinite(entrada.limit) ? Number(entrada.limit) : LOTE_PADRAO),
  );
  const reanalisar = entrada.reanalyze === true;

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const candidatas = await fetchAllPages<InteractionRow>((from, to) => {
      let q = supabase.from("interactions")
        .select("id, user_id, contact_id, type, content, transcription, created_at")
        .in("type", TIPOS_ANALISAVEIS)
        .not("contact_id", "is", null)
        .or("content.not.is.null,transcription.not.is.null")
        .order("created_at", { ascending: true })
        .range(from, to);
      if (escopoUsuario) q = q.eq("user_id", escopoUsuario);
      if (escopoContato) q = q.eq("contact_id", escopoContato);
      if (!escopoContato && escopoContatos.length > 0) q = q.in("contact_id", escopoContatos);
      return q;
    });

    const jaAnalisadas = new Set<string>();
    if (!reanalisar && candidatas.length > 0) {
      const historico = await fetchAllPages<{ interaction_id: string | null }>((from, to) => {
        let q = supabase.from("vak_analysis_history")
          .select("interaction_id")
          .not("interaction_id", "is", null)
          .order("id")
          .range(from, to);
        if (escopoUsuario) q = q.eq("user_id", escopoUsuario);
        if (escopoContato) q = q.eq("contact_id", escopoContato);
        if (!escopoContato && escopoContatos.length > 0) q = q.in("contact_id", escopoContatos);
        return q;
      });
      for (const h of historico) if (h.interaction_id) jaAnalisadas.add(h.interaction_id);
    }

    const pendentes = candidatas
      .filter(i => !jaAnalisadas.has(i.id))
      .filter(i => textoAnalisavel(i.content, i.transcription).length >= TAMANHO_MINIMO)
      .slice(0, limite);

    if (pendentes.length === 0) {
      log.info("nothing_to_analyze", { candidatas: candidatas.length });
      return jsonOk({ analyzed: 0, pending: 0, contactsUpdated: 0, failures: [], traceId }, req);
    }

    const vakRows: Record<string, unknown>[] = [];
    const metaRows: Record<string, unknown>[] = [];
    const emoRows: Record<string, unknown>[] = [];
    // Ultima interacao analisada por contato e a que define o perfil agregado (ordem cronologica).
    const perfis = new Map<string, { userId: string; contactId: string; vak: ReturnType<typeof analyzeVAK>; meta: ReturnType<typeof analyzeMetaprograms>; metaConfianca: number }>();

    for (const interacao of pendentes) {
      const texto = textoAnalisavel(interacao.content, interacao.transcription);
      const vak = analyzeVAK(texto);
      const meta = analyzeMetaprograms(texto);
      const emo = detectEmotionalState(texto);

      vakRows.push({
        user_id: interacao.user_id,
        contact_id: interacao.contact_id,
        interaction_id: interacao.id,
        primary_modality: vak.dominantSystem,
        secondary_modality: vak.secondarySystem,
        confidence: vak.confidence,
        analysis_source: "keyword_match",
        visual_score: Math.round(vak.visual.score),
        auditory_score: Math.round(vak.auditory.score),
        kinesthetic_score: Math.round(vak.kinesthetic.score),
        digital_score: Math.round(vak.digital.score),
        visual_words: vak.visual.words,
        auditory_words: vak.auditory.words,
        kinesthetic_words: vak.kinesthetic.words,
        digital_words: vak.digital.words,
        analyzed_text: texto.substring(0, 1000),
      });

      metaRows.push({
        user_id: interacao.user_id,
        contact_id: interacao.contact_id,
        interaction_id: interacao.id,
        toward_score: meta.scores.toward,
        away_from_score: meta.scores.awayFrom,
        toward_words: meta.detectedWords.toward,
        away_from_words: meta.detectedWords.awayFrom,
        internal_score: meta.scores.internal,
        external_score: meta.scores.external,
        internal_words: meta.detectedWords.internal,
        external_words: meta.detectedWords.external,
        options_score: meta.scores.options,
        procedures_score: meta.scores.procedures,
        options_words: meta.detectedWords.options,
        procedures_words: meta.detectedWords.procedures,
        general_score: meta.scores.general,
        specific_score: meta.scores.specific,
        general_words: meta.detectedWords.general,
        specific_words: meta.detectedWords.specific,
        proactive_score: meta.scores.proactive,
        reactive_score: meta.scores.reactive,
        proactive_words: meta.detectedWords.proactive,
        reactive_words: meta.detectedWords.reactive,
        sameness_score: meta.scores.sameness,
        difference_score: meta.scores.difference,
        sameness_words: meta.detectedWords.sameness,
        difference_words: meta.detectedWords.difference,
        analyzed_text: texto.substring(0, 1000),
      });

      emoRows.push({
        user_id: interacao.user_id,
        contact_id: interacao.contact_id,
        interaction_id: interacao.id,
        emotional_state: emo.state,
        confidence: emo.confidence,
        trigger: emo.matchedWords[0] ?? null,
        context: texto.substring(0, 200),
      });

      perfis.set(`${interacao.user_id}:${interacao.contact_id}`, {
        userId: interacao.user_id,
        contactId: interacao.contact_id!,
        vak,
        meta,
        metaConfianca: confiancaDosMetaprogramas(meta.scores),
      });
    }

    const falhas: string[] = [];
    for (const [tabela, rows] of [
      ["vak_analysis_history", vakRows],
      ["metaprogram_analysis", metaRows],
      ["emotional_states_history", emoRows],
    ] as Array<[string, Record<string, unknown>[]]>) {
      for (let i = 0; i < rows.length; i += INSERT_CHUNK) {
        const { error } = await supabase.from(tabela).insert(rows.slice(i, i + INSERT_CHUNK));
        if (error) {
          falhas.push(`${tabela}: ${error.message}`);
          log.error("insert_failed", { tabela, error: error.message });
        }
      }
    }

    let contatosAtualizados = 0;
    for (const perfil of perfis.values()) {
      const { vak, meta } = perfil;
      const comportamento = {
        vak_dominant: vak.dominantSystem,
        motivation_direction: meta.scores.toward >= meta.scores.awayFrom ? "toward" : "away_from",
        working_style: meta.scores.options >= meta.scores.procedures ? "options" : "procedures",
        reference_frame: meta.scores.internal >= meta.scores.external ? "internal" : "external",
        chunk_size: meta.scores.general >= meta.scores.specific ? "general" : "specific",
        action_filter: meta.scores.proactive >= meta.scores.reactive ? "proactive" : "reactive",
        comparison_style: meta.scores.sameness >= meta.scores.difference ? "sameness" : "difference",
      };
      const agora = new Date().toISOString();
      const { data: contato, error: contatoError } = await supabase.from("contacts")
        .update({
          ...comportamento,
          vak_profile: {
            primary: vak.dominantSystem,
            scores: {
              visual: vak.visual.score,
              auditory: vak.auditory.score,
              kinesthetic: vak.kinesthetic.score,
              digital: vak.digital.score,
            },
            confidence: vak.confidence,
            last_updated: agora,
          },
          metaprogram_profile: {
            motivation: comportamento.motivation_direction,
            working_style: comportamento.working_style,
            reference_frame: comportamento.reference_frame,
            confidence: perfil.metaConfianca,
            last_updated: agora,
          },
        })
        .eq("user_id", perfil.userId)
        .eq("id", perfil.contactId)
        .select("company_id")
        .maybeSingle();
      if (contatoError) {
        falhas.push(`contacts: ${contatoError.message}`);
        log.warn("contact_update_failed", { contactId: perfil.contactId, error: contatoError.message });
        continue;
      }
      contatosAtualizados++;
      if (contato?.company_id) {
        const { error: empresaError } = await supabase.from("companies")
          .update(comportamento).eq("user_id", perfil.userId).eq("id", contato.company_id);
        if (empresaError) log.warn("company_update_failed", { companyId: contato.company_id, error: empresaError.message });
      }
    }

    log.info("analysis_complete", {
      analyzed: pendentes.length,
      contactsUpdated: contatosAtualizados,
      failures: falhas.length,
    });

    return jsonOk({
      analyzed: pendentes.length,
      pending: Math.max(0, candidatas.length - jaAnalisadas.size - pendentes.length),
      contactsUpdated: contatosAtualizados,
      failures: falhas,
      traceId,
    }, req);
  } catch (err) {
    const mensagem = err instanceof Error ? err.message : String(err);
    log.error("analysis_failed", { error: mensagem });
    return jsonError(`Falha na analise de PNL: ${mensagem}`, 500, req);
  }
});
