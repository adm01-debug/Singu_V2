// ==============================================
// nlp-analyzer
// Analisa uma interacao (ou o historico de um contato) e grava
// VAK, metaprogramas e estado emocional.
//
// Antes esta analise so existia no navegador (`useNLPAutoAnalysis`), entao
// toda interacao importada por WhatsApp/telefonia nunca era analisada:
// `vak_analysis_history`, `metaprogram_analysis` e `emotional_states_history`
// ficavam vazias sobre uma base de milhares de interacoes.
// O calculo vem de `_shared/nlp/perfil-nlp.ts`, a mesma fonte que o front usa.
// ==============================================

import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import {
  guardBody,
  handleCorsAndMethod,
  jsonError,
  isServiceRoleCaller,
  jsonOk,
  withAuthOrServiceRole,
} from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import {
  analisarMetaprogramas,
  analisarVAK,
  confiancaDosMetaprogramas,
  detectarEstadoEmocional,
  textoElegivel,
} from "../_shared/nlp/perfil-nlp.ts";
import { z } from "npm:zod@3.23.8";

const LIMITE_PADRAO = 50;
const LIMITE_MAXIMO = 200;

const bodySchema = z
  .object({
    interaction_id: z.string().uuid().optional(),
    contact_id: z.string().uuid().optional(),
    user_id: z.string().uuid().optional(),
    limite: z.number().int().min(1).max(LIMITE_MAXIMO).optional(),
  })
  .refine((v) => Boolean(v.interaction_id || v.contact_id), {
    message: "Informe interaction_id ou contact_id",
  });

const limiter = rateLimit({ windowMs: 60_000, max: 30 });

interface Interacao {
  id: string;
  contact_id: string;
  content: string | null;
  transcription: string | null;
  type: string;
}

Deno.serve(async (req) => {
  const pre = handleCorsAndMethod(req);
  if (pre) return pre;

  const auth = await withAuthOrServiceRole(req);
  if (auth instanceof Response) return auth;

  const { body: rawBody, error: bodyError } = await guardBody(req);
  if (bodyError) return bodyError;

  const parsed = bodySchema.safeParse(rawBody);
  if (!parsed.success) {
    return jsonError(parsed.error.issues[0]?.message ?? "Invalid request body", 400, req);
  }
  const { interaction_id: interactionId, contact_id: contactId, limite } = parsed.data;

  const ehServico = isServiceRoleCaller(auth);
  const userId = ehServico ? parsed.data.user_id : auth;
  if (!userId) {
    return jsonError("Informe user_id ao chamar com a chave de servico", 400, req);
  }

  if (!ehServico) {
    const limited = await limiter.checkAsync(userId, req);
    if (limited) return limited;
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  let consulta = supabase
    .from("interactions")
    .select("id, contact_id, content, transcription, type")
    .eq("user_id", userId);

  consulta = interactionId
    ? consulta.eq("id", interactionId)
    : consulta.eq("contact_id", contactId!);

  const { data: interacoes, error: erroInteracoes } = await consulta
    .order("created_at", { ascending: true })
    .limit(interactionId ? 1 : (limite ?? LIMITE_PADRAO));

  if (erroInteracoes) {
    return jsonError(`Falha ao ler interacoes: ${erroInteracoes.message}`, 500, req);
  }
  if (!interacoes || interacoes.length === 0) {
    return jsonError("Interacao nao encontrada", 404, req);
  }

  const candidatas = (interacoes as Interacao[]).filter((i) =>
    textoElegivel(i.type ?? "", i.content, i.transcription),
  );

  if (candidatas.length === 0) {
    return jsonOk({ analisadas: 0, ignoradas: interacoes.length, total: interacoes.length }, req);
  }

  const idsCandidatos = candidatas.map((i) => i.id);
  const jaAnalisadas = new Set<string>();
  const [vakExistentes, metaExistentes, emocionalExistentes] = await Promise.all([
    supabase.from("vak_analysis_history").select("interaction_id").in("interaction_id", idsCandidatos),
    supabase.from("metaprogram_analysis").select("interaction_id").in("interaction_id", idsCandidatos),
    supabase.from("emotional_states_history").select("interaction_id").in("interaction_id", idsCandidatos),
  ]);
  for (const linha of [...(vakExistentes.data ?? []), ...(metaExistentes.data ?? []), ...(emocionalExistentes.data ?? [])]) {
    const id = (linha as { interaction_id: string | null }).interaction_id;
    if (id) jaAnalisadas.add(id);
  }

  const pendentes = candidatas.filter((i) => !jaAnalisadas.has(i.id));
  if (pendentes.length === 0) {
    return jsonOk({ analisadas: 0, ignoradas: interacoes.length, total: interacoes.length }, req);
  }

  const lote = analisarPendentes(userId, pendentes);

  const inserts = await Promise.all([
    lote.linhasVak.length > 0 ? supabase.from("vak_analysis_history").insert(lote.linhasVak) : Promise.resolve({ error: null }),
    lote.linhasMeta.length > 0 ? supabase.from("metaprogram_analysis").insert(lote.linhasMeta) : Promise.resolve({ error: null }),
    lote.linhasEmocional.length > 0 ? supabase.from("emotional_states_history").insert(lote.linhasEmocional) : Promise.resolve({ error: null }),
  ]);
  const erroInsert = inserts.find((r) => (r as { error: { message: string } | null }).error);
  if (erroInsert) {
    const msg = (erroInsert as { error: { message: string } }).error.message;
    return jsonError(`Falha ao gravar analise: ${msg}`, 500, req);
  }

  const { contatosAtualizados, falhasContato } = await atualizarContatos(
    supabase,
    userId,
    lote.ultimoPorContato,
  );

  return jsonOk(
    {
      analisadas: lote.analisadas.length,
      ignoradas: interacoes.length - lote.analisadas.length,
      total: interacoes.length,
      contatos_atualizados: contatosAtualizados,
      falhas: [...lote.falhas, ...falhasContato],
    },
    req,
  );
});

/** Gera as tres linhas de analise (VAK, metaprogramas, emocional) por interacao. */
function analisarPendentes(userId: string, pendentes: Interacao[]) {
  const linhasVak: Record<string, unknown>[] = [];
  const linhasMeta: Record<string, unknown>[] = [];
  const linhasEmocional: Record<string, unknown>[] = [];
  // Ultimo resultado por contato: o front grava a cada interacao, entao o
  // estado final do contato e sempre o da interacao mais recente.
  const ultimoPorContato = new Map<string, string>();
  const analisadas: string[] = [];
  const falhas: string[] = [];

  for (const interacao of pendentes) {
    const texto = interacao.transcription || interacao.content || "";
    try {
      const vak = analisarVAK(texto);
      const meta = analisarMetaprogramas(texto);
      const emocional = detectarEstadoEmocional(texto);

      linhasVak.push({
        user_id: userId,
        contact_id: interacao.contact_id,
        interaction_id: interacao.id,
        visual_score: Math.round(vak.visual.score),
        auditory_score: Math.round(vak.auditory.score),
        kinesthetic_score: Math.round(vak.kinesthetic.score),
        digital_score: Math.round(vak.digital.score),
        visual_words: vak.visual.words,
        auditory_words: vak.auditory.words,
        kinesthetic_words: vak.kinesthetic.words,
        digital_words: vak.digital.words,
        primary_modality: vak.dominantSystem,
        secondary_modality: vak.secondarySystem,
        confidence: vak.confidence,
        analysis_source: "keyword_match",
        analyzed_text: texto.substring(0, 1000),
      });

      linhasMeta.push({
        user_id: userId,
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

      linhasEmocional.push({
        user_id: userId,
        contact_id: interacao.contact_id,
        interaction_id: interacao.id,
        emotional_state: emocional.state,
        confidence: emocional.confidence,
        trigger: emocional.matchedWords[0] || null,
        context: texto.substring(0, 200),
      });

      ultimoPorContato.set(interacao.contact_id, texto);
      analisadas.push(interacao.id);
    } catch (erro) {
      falhas.push(`${interacao.id}: ${erro instanceof Error ? erro.message : String(erro)}`);
    }
  }

  return { linhasVak, linhasMeta, linhasEmocional, analisadas, falhas, ultimoPorContato };
}


/** Grava no contato (e na empresa vinculada) o perfil da interacao mais recente. */
async function atualizarContatos(
  supabase: SupabaseClient,
  userId: string,
  ultimoPorContato: Map<string, string>,
): Promise<{ contatosAtualizados: number; falhasContato: string[] }> {
  let contatosAtualizados = 0;
  const falhasContato: string[] = [];

  for (const [contatoId, texto] of ultimoPorContato) {
    const vak = analisarVAK(texto);
    const meta = analisarMetaprogramas(texto);
    const confiancaMeta = confiancaDosMetaprogramas(meta.scores);

    const campos = {
      vak_dominant: vak.dominantSystem,
      motivation_direction: meta.scores.toward >= meta.scores.awayFrom ? "toward" : "away_from",
      working_style: meta.scores.options >= meta.scores.procedures ? "options" : "procedures",
      reference_frame: meta.scores.internal >= meta.scores.external ? "internal" : "external",
      chunk_size: meta.scores.general >= meta.scores.specific ? "general" : "specific",
      action_filter: meta.scores.proactive >= meta.scores.reactive ? "proactive" : "reactive",
      comparison_style: meta.scores.sameness >= meta.scores.difference ? "sameness" : "difference",
      vak_profile: {
        primary: vak.dominantSystem,
        scores: {
          visual: vak.visual.score,
          auditory: vak.auditory.score,
          kinesthetic: vak.kinesthetic.score,
          digital: vak.digital.score,
        },
        confidence: vak.confidence,
        last_updated: new Date().toISOString(),
      },
      metaprogram_profile: {
        motivation: meta.scores.toward >= meta.scores.awayFrom ? "toward" : "away_from",
        working_style: meta.scores.options >= meta.scores.procedures ? "options" : "procedures",
        reference_frame: meta.scores.internal >= meta.scores.external ? "internal" : "external",
        confidence: confiancaMeta,
        last_updated: new Date().toISOString(),
      },
    };

    const { data: contato, error: erroContato } = await supabase
      .from("contacts")
      .update(campos)
      .eq("user_id", userId)
      .eq("id", contatoId)
      .select("company_id")
      .maybeSingle();

    if (erroContato) {
      falhasContato.push(`contato ${contatoId}: ${erroContato.message}`);
      continue;
    }
    contatosAtualizados++;

    if (contato?.company_id) {
      await supabase
        .from("companies")
        .update({
          vak_dominant: campos.vak_dominant,
          motivation_direction: campos.motivation_direction,
          working_style: campos.working_style,
          reference_frame: campos.reference_frame,
          chunk_size: campos.chunk_size,
          action_filter: campos.action_filter,
          comparison_style: campos.comparison_style,
        })
        .eq("user_id", userId)
        .eq("id", contato.company_id);
    }
  }

  return { contatosAtualizados, falhasContato };
}

