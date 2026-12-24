import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";
import { scopedCorsHeaders, withAuth, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { fetchAI } from "../_shared/fetch-utils.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { parseToolArguments } from "../_shared/ai-tool-json.ts";

 const InputSchema = z.object({
   contactId: z.string().optional(),
   contact: z.record(z.unknown()).optional(),
   interactions: z.array(z.record(z.unknown())).optional(),
   company: z.record(z.unknown()).optional(),
 });

const limiter = rateLimit({ windowMs: 60_000, max: 20 });
const RoadmapItemSchema = z.object({
  months_ahead: z.union([z.literal(1), z.literal(3), z.literal(6)]),
  predicted_need: z.string().trim().min(10).max(300),
  suggested_offering: z.string().trim().min(3).max(120),
  probability: z.number().min(0).max(100),
  rationale: z.string().trim().min(10).max(500),
});
// O roadmap e validado a parte, com safeParse: um marco malformado nao pode
// derrubar a sugestao, que e a resposta principal da funcao.
const SuggestionSchema = z.object({
  confidence: z.number(),
  action_type: z.string(),
}).passthrough();

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: scopedCorsHeaders(req) });
  }

  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
  const limited = await limiter.checkAsync(ip, req);
  if (limited) return limited;

  // 🔒 Authenticate — userId from JWT
  const authResult = await withAuth(req);
  if (authResult instanceof Response) return authResult;
  const userId = authResult;

  const { body: rawBody, error: bodyError } = await guardBody(req, 64 * 1024);
  if (bodyError) return bodyError;

  try {
    const LOVABLE_API_KEY = Deno.env.get("DEEPSEEK_API_KEY");
    if (!LOVABLE_API_KEY) {
      throw new Error("DEEPSEEK_API_KEY is not configured");
    }

     const parsed = InputSchema.safeParse(rawBody);
     if (!parsed.success) {
       return jsonError(`Invalid input: ${JSON.stringify(parsed.error.flatten().fieldErrors)}`, 400, req);
     }
     const { contactId } = parsed.data;
     let { contact, interactions, company } = parsed.data;
 
     const supabase = createClient(
       Deno.env.get("SUPABASE_URL")!,
       Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
     );
 
     // 🔄 Auto-fetch context if contactId provided — verify ownership with user_id filter
     if (contactId && !contact) {
       const [{ data: dbContact }, { data: dbInteractions }] = await Promise.all([
         supabase
           .from('contacts')
           .select('*, companies(*)')
           .eq('id', contactId)
           .eq('user_id', userId)
           .single(),
         supabase
           .from('interactions')
           .select('*')
           .eq('contact_id', contactId)
           .eq('user_id', userId)
           .order('created_at', { ascending: false })
           .limit(10),
       ]);

       if (dbContact) {
         contact = dbContact;
         company = dbContact.companies;
         interactions = dbInteractions || [];
       }
     }

    const systemPrompt = `Você é um assistente especializado em relacionamentos comerciais e CRM. Sua função é analisar o perfil de um contato, seu histórico de interações e sugerir a melhor próxima ação a ser tomada.

Considere:
1. O perfil comportamental DISC do contato e como isso afeta a comunicação
2. O histórico de interações recentes (frequência, tipo, sentimento)
3. O estágio do relacionamento atual
4. Eventos importantes (aniversários, últimas reuniões)
5. O cargo e papel de decisão do contato
6. O tempo desde a última interação

Gere UMA sugestão de próxima ação que seja:
- Específica e acionável
- Baseada no contexto real do relacionamento
- Adequada ao perfil comportamental do contato
- Com timing apropriado

Quando a sua confianca na sugestao for maior que 80, preencha tambem o campo roadmap
com exatamente 3 marcos (1, 3 e 6 meses). Cada marco precisa sair do contexto real
deste contato e desta empresa: a necessidade prevista, a oferta correspondente, a
probabilidade e o porque. Se o contexto nao sustentar uma previsao honesta, deixe o
roadmap fora da resposta - e melhor nao prever do que inventar.

Use tool calling para retornar a resposta estruturada.`;

    const userPrompt = `Analise este contato e sugira a melhor próxima ação:

CONTATO:
${JSON.stringify(contact, null, 2)}

HISTÓRICO DE INTERAÇÕES (últimas 10):
${JSON.stringify(interactions?.slice(0, 10) || [], null, 2)}

EMPRESA:
${JSON.stringify(company || {}, null, 2)}

Com base nestes dados, qual é a melhor próxima ação a ser tomada com este contato?`;

    const response = await fetchAI("https://ai.gateway.lovable.dev/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${LOVABLE_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "google/gemini-3-flash-preview",
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: userPrompt },
        ],
        tools: [
          {
            type: "function",
            function: {
              name: "suggest_next_action",
              description: "Retorna a sugestão de próxima ação para o contato.",
              parameters: {
                type: "object",
                properties: {
                  action_type: {
                    type: "string",
                    enum: ["call", "email", "whatsapp", "meeting", "social", "gift", "follow_up"],
                    description: "Tipo de ação sugerida"
                  },
                  title: { type: "string", description: "Título curto da ação (max 60 caracteres)" },
                  description: { type: "string", description: "Descrição detalhada da ação e porque ela é recomendada" },
                  suggested_message: { type: "string", description: "Exemplo de mensagem ou script para a interação (opcional)" },
                  urgency: { type: "string", enum: ["low", "medium", "high", "critical"], description: "Nível de urgência da ação" },
                  best_time: { type: "string", description: "Melhor horário ou dia para realizar a ação" },
                  reasoning: { type: "string", description: "Explicação de por que esta ação é a melhor escolha" },
                  confidence: { type: "number", description: "Nível de confiança na sugestão (0-100)" },
                  roadmap: {
                    type: "array",
                    description: "Só quando confidence > 80: 3 marcos previstos (1, 3 e 6 meses) derivados do contexto real deste contato. Omita se o contexto não sustentar uma previsão honesta.",
                    maxItems: 3,
                    items: {
                      type: "object",
                      properties: {
                        months_ahead: { type: "number", enum: [1, 3, 6], description: "Meses à frente" },
                        predicted_need: { type: "string", description: "Necessidade prevista do contato nesse marco" },
                        suggested_offering: { type: "string", description: "Oferta correspondente a essa necessidade" },
                        probability: { type: "number", description: "Probabilidade estimada (0-100)" },
                        rationale: { type: "string", description: "Por que essa previsão se sustenta no histórico" }
                      },
                      required: ["months_ahead", "predicted_need", "suggested_offering", "probability", "rationale"],
                      additionalProperties: false
                    }
                  }
                },
                required: ["action_type", "title", "description", "urgency", "reasoning", "confidence"],
                additionalProperties: false
              }
            }
          }
        ],
        tool_choice: { type: "function", function: { name: "suggest_next_action" } },
        temperature: 0.7,
        max_tokens: 2500,
      }),
    });

    if (!response.ok) {
      if (response.status === 429) return jsonError("Limite de requisições excedido. Tente novamente em alguns minutos.", 429, req);
      if (response.status === 402) return jsonError("Créditos insuficientes. Adicione créditos em Configurações > Workspace > Uso.", 402, req);
      if (response.status === 503) return jsonError("IA indisponível no momento. Tente novamente em alguns minutos.", 503, req);
      const errorText = await response.text();
      console.error("AI gateway error:", response.status, errorText);
      return jsonError("Erro ao gerar sugestão", 500, req);
    }

     const aiResponse = await response.json();
     let suggestion: z.infer<typeof SuggestionSchema> | null = null;
     const toolCall = aiResponse.choices?.[0]?.message?.tool_calls?.[0];
     
     if (toolCall?.function?.arguments) {
       try {
         const parsedSuggestion: unknown = parseToolArguments<unknown>(toolCall.function.arguments);
         const nextSuggestion = SuggestionSchema.parse(parsedSuggestion);
         suggestion = nextSuggestion;
         
         // Roadmap: grava apenas o que o modelo devolveu. Antes desta mudanca, os
         // 3 marcos eram sorteados de uma lista fixa de 5 frases genericas com
         // Math.random e gravados em contact_predictive_roadmap como previsao real.
         const roadmapParsed = z.array(RoadmapItemSchema).max(3).safeParse(
           (parsedSuggestion as { roadmap?: unknown }).roadmap ?? [],
         );
         if (!roadmapParsed.success) {
           console.error("roadmap_invalido_descartado:", roadmapParsed.error.message);
         }
         const roadmap = roadmapParsed.success ? roadmapParsed.data : [];
         if (contactId && nextSuggestion.confidence > 80 && roadmap.length > 0) {
           const rows = roadmap.map((item) => {
             const forecastDate = new Date();
             forecastDate.setMonth(forecastDate.getMonth() + item.months_ahead);
             return {
               contact_id: contactId,
               user_id: userId,
               forecast_month: forecastDate.toISOString().split('T')[0],
               predicted_need: item.predicted_need,
               suggested_offering: item.suggested_offering,
               probability: Math.round(item.probability),
               rationale: item.rationale,
             };
           });
           const { error: roadmapError } = await supabase
             .from('contact_predictive_roadmap')
             .upsert(rows);
           if (roadmapError) {
             console.error("roadmap_persist_failed:", roadmapError.message);
           }
         }
       } catch (parseError) {
         console.error("Error parsing/persisting prediction:", parseError);
         throw parseError;
       }
     }

     if (!suggestion) throw new Error("O gateway não retornou uma sugestão válida");
 
     return jsonOk({ suggestion }, req);
  } catch (error) {
    console.error("suggest-next-action error:", error);
    return jsonError("Internal server error", 500, req);
  }
});
