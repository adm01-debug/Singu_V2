import { createClient } from "npm:@supabase/supabase-js@2";
import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { z } from "npm:zod@3.23.8";
import { scopedCorsHeaders, withAuthOrServiceRole, jsonError, jsonOk, isServiceRoleCaller, guardBody } from "../_shared/auth.ts";
import { fetchAI } from "../_shared/fetch-utils.ts";
import { rateLimit } from "../_shared/rate-limit.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 5 });

const SocialBehaviorInput = z.object({
  contactId: z.string().uuid('contactId deve ser UUID válido'),
  userId: z.string().uuid().optional(),
});

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: scopedCorsHeaders(req) });
  }

   // 🔒 Authenticate — userId from JWT or Service Role
   const authResult = await withAuthOrServiceRole(req);
   if (authResult instanceof Response) return authResult;

   if (!isServiceRoleCaller(authResult)) {
     const rl = await limiter.checkAsync(authResult, req);
     if (rl) return rl;
   }

  const { body: rawBody, error: bodyError } = await guardBody(req, 256 * 1024);
  if (bodyError) return bodyError;

  try {
    const LOVABLE_API_KEY = Deno.env.get("DEEPSEEK_API_KEY");
    if (!LOVABLE_API_KEY) {
      throw new Error("DEEPSEEK_API_KEY is not configured");
    }

    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: req.headers.get("Authorization")! } } }
    );

     const parsed = SocialBehaviorInput.safeParse(rawBody);
     if (!parsed.success) {
       return jsonError(`Input inválido: ${JSON.stringify(parsed.error.flatten().fieldErrors)}`, 400, req);
     }
     const { contactId } = parsed.data;
     const userId = isServiceRoleCaller(authResult) ? parsed.data.userId : authResult;
 
     if (!userId) return jsonError("User ID required", 400, req);

    // All three reads are independent — fetch in parallel
    const [
      { data: socialProfiles, error: profilesError },
      { data: interactions },
      { data: contact },
    ] = await Promise.all([
      supabaseClient.from("social_profiles").select("*").eq("contact_id", contactId),
      supabaseClient.from("interactions")
        .select("content, type, sentiment, transcription")
        .eq("contact_id", contactId)
        .order("created_at", { ascending: false })
        .limit(10),
      supabaseClient.from("contacts").select("*").eq("id", contactId).single(),
    ]);

    if (profilesError || !socialProfiles || socialProfiles.length === 0) {
      return jsonError("No social profiles found for this contact", 404, req);
    }

    const profilesSummary = socialProfiles.map(p => ({
      platform: p.platform, headline: p.headline, current_company: p.current_company,
      current_position: p.current_position, skills: p.skills, followers: p.followers_count,
      following: p.following_count, recent_posts: p.recent_posts?.slice(0, 5), experience: p.experience,
    }));

    const systemPrompt = `Você é um especialista em análise comportamental e psicologia aplicada a vendas. Sua tarefa é analisar perfis de redes sociais para extrair insights comportamentais que ajudem em estratégias de relacionamento comercial.

Analise os dados fornecidos e retorne insights nas seguintes categorias:
1. TRAÇOS DE PERSONALIDADE (Big Five inferido)
2. ESTILO DE COMUNICAÇÃO
3. INTERESSES E MOTIVAÇÕES
4. NÍVEL DE INFLUÊNCIA
5. INSIGHTS DE VENDAS

Responda APENAS com um JSON válido no formato especificado.`;

     const userPrompt = `Analise o perfil e as interações recentes:
 
 CONTATO: ${contact?.first_name} ${contact?.last_name}
 CARGO: ${contact?.role || "Não informado"}
 
 PERFIS SOCIAIS:
 ${JSON.stringify(profilesSummary, null, 2)}
 
 INTERAÇÕES RECENTES:
 ${JSON.stringify(interactions, null, 2)}
 
 Retorne um JSON com personality_traits, communication_style, interests, topics, keywords, hashtags, overall_sentiment, sentiment_score, influence_level, influence_score, active_hours, active_days, sales_insights, executive_summary. Além disso, inclua um campo "analytical_profile" com: preferences (array de strings), recurrent_topics (array de strings), communication_style_tag (string).`;

    const response = await fetchAI("https://ai.gateway.lovable.dev/v1/chat/completions", {
      method: "POST",
      headers: { Authorization: `Bearer ${LOVABLE_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: "google/gemini-3-flash-preview",
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: userPrompt },
        ],
        temperature: 0.5,
        max_tokens: 3000,
      }),
    });

    if (!response.ok) {
      if (response.status === 429) return jsonError("Rate limit exceeded. Please try again later.", 429, req);
      if (response.status === 402) return jsonError("Insufficient credits.", 402, req);
      if (response.status === 503) return jsonError("IA indisponível no momento. Tente novamente em alguns minutos.", 503, req);
      throw new Error(`AI gateway error: ${response.status}`);
    }

    const aiResponse = await response.json();
    const content = aiResponse.choices?.[0]?.message?.content;

    // deno-lint-ignore no-explicit-any
    // eslint-disable-next-line @typescript-eslint/no-explicit-any -- AI response JSON shape not statically typed
    let analysis: any = null;
    try {
      // eslint-disable-next-line sonarjs/super-linear-regex -- regex verified non-catastrophic (no nested ambiguous quantifiers / bounded)
      const jsonMatch = content.match(/\{[\s\S]*\}/);
      if (jsonMatch) analysis = JSON.parse(jsonMatch[0]);
    } catch (parseError) {
      console.error("Error parsing AI response:", parseError);
    }

    if (!analysis) { return jsonError("Failed to parse analysis results", 500, req); }

     const { data: savedAnalysis, error: saveError } = await supabaseClient
       .from("social_behavior_analysis")
       .insert({
         contact_id: contactId, user_id: userId,
         personality_traits: analysis.personality_traits, communication_style: analysis.communication_style,
         interests: analysis.interests, topics: analysis.topics,
         overall_sentiment: analysis.overall_sentiment, sentiment_score: analysis.sentiment_score,
         active_hours: analysis.active_hours, active_days: analysis.active_days,
         influence_level: analysis.influence_level, influence_score: analysis.influence_score,
         keywords: analysis.keywords, hashtags: analysis.hashtags,
         sales_insights: analysis.sales_insights, executive_summary: analysis.executive_summary,
         confidence: 0.85,
       })
       .select().single();
 
     if (saveError) console.error("Error saving analysis:", saveError);

     if (analysis.analytical_profile) {
       await bestEffortWrite(supabaseClient
         .from("contact_analytical_profiles")
         .upsert({
           contact_id: contactId,
           user_id: userId,
           preferences: analysis.analytical_profile.preferences,
           recurrent_topics: analysis.analytical_profile.recurrent_topics,
           communication_style: analysis.analytical_profile.communication_style_tag,
           sentiment_trend: analysis.overall_sentiment,
           last_updated_at: new Date().toISOString()
         }, { onConflict: 'contact_id' }), "contact_analytical_profiles upsert error:");
     }

    return jsonOk({ success: true, analysis, savedId: savedAnalysis?.id }, req);
  } catch (error) {
    console.error("social-behavior-analyzer error:", error);
    return jsonError("Internal server error", 500, req);
  }
});
