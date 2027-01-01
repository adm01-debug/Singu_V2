// MKT-047: despacho da pesquisa de satisfacao pelo canal escolhido.
//
// O que ja existia e nao foi tocado: a tabela `csat_surveys` com `public_token`,
// as RPCs SECURITY DEFINER `get_public_csat_survey` / `submit_public_csat_survey`,
// a tela publica `/survey/:token` e os hooks de leitura e estatistica.
//
// O que faltava: ninguem mandava o link para o cliente. A mutation `send` de
// useCSATSurveys.ts so fazia INSERT com status 'pending' e `sent_at` nulo.
//
// Esta function resolve o canal da pesquisa, entrega o link e so marca
// status='sent' / sent_at quando o provedor confirma. Se o envio falha, a
// pesquisa permanece 'pending' — melhor ficar pendente de verdade do que
// aparecer como enviada sem ter saido.
import { createClient } from "npm:@supabase/supabase-js@2";
import { handleCorsAndMethod, withAuth, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { validate } from "../_shared/validate.ts";
import { bloqueadosParaEnvio, type CanalDeEnvio } from "../_shared/quem-pode-receber.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Corta barras finais sem regex: `/\/+$/` tem backtracking super-linear. */
export function semBarraFinal(url: string): string {
  let fim = url.length;
  while (fim > 0 && url[fim - 1] === "/") fim--;
  return url.slice(0, fim);
}

/** Mesma origem canonica de producao usada em _shared/auth.ts. */
const APP_URL = semBarraFinal(Deno.env.get("APP_PUBLIC_URL") || "https://singu-v2.vercel.app");

const TEXTO_POR_TIPO: Record<string, { assunto: string; pergunta: string }> = {
  csat: {
    assunto: "Como foi seu atendimento?",
    pergunta: "De 1 a 5, o quanto você ficou satisfeito com o nosso atendimento?",
  },
  nps: {
    assunto: "Você nos recomendaria?",
    pergunta: "De 0 a 10, o quanto você recomendaria a nossa empresa para um amigo ou colega?",
  },
  ces: {
    assunto: "Foi fácil resolver?",
    pergunta: "De 1 a 7, o quanto foi fácil resolver o que você precisava com a gente?",
  },
};

export function montarMensagem(
  surveyType: string,
  primeiroNome: string | null,
  link: string,
): { assunto: string; corpo: string } {
  const textos = TEXTO_POR_TIPO[surveyType] ?? TEXTO_POR_TIPO.csat;
  const saudacao = primeiroNome?.trim() ? `Olá, ${primeiroNome.trim()}!` : "Olá!";
  return {
    assunto: textos.assunto,
    corpo: `${saudacao}\n\n${textos.pergunta}\n\nÉ só clicar e responder, leva menos de um minuto:\n${link}\n\nObrigado pelo seu tempo.`,
  };
}

/** Só dígitos, como a Evolution espera no campo `number`. */
export function normalizarTelefone(valor: string): string {
  return valor.replace(/\D/g, "");
}

Deno.serve(async (req) => {
  const guard = handleCorsAndMethod(req);
  if (guard) return guard;

  const userId = await withAuth(req);
  if (userId instanceof Response) return userId;

  const { body: raw, error: bodyError } = await guardBody(req, 8 * 1024);
  if (bodyError) return bodyError;

  const v = validate(raw as Record<string, unknown>, {
    surveyId: { type: "string", required: true, maxLength: 64, pattern: UUID },
  });
  if (!v.ok) return jsonError(v.error, 400, req);
  const { surveyId } = v.data as { surveyId: string };

  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  if (!serviceKey || !supabaseUrl) {
    console.error("SUPABASE_URL ou SUPABASE_SERVICE_ROLE_KEY ausente");
    return jsonError("Server misconfigured", 500, req);
  }
  const admin = createClient(supabaseUrl, serviceKey);

  // O filtro por user_id vem do JWT verificado, nao do corpo do pedido: com a
  // service role o RLS nao se aplica, entao o dono da pesquisa e checado aqui.
  const { data: survey, error: erroSurvey } = await admin
    .from("csat_surveys")
    .select("id, user_id, contact_id, channel, survey_type, status, public_token, expires_at")
    .eq("id", surveyId)
    .eq("user_id", userId)
    .maybeSingle();

  if (erroSurvey) {
    console.error("send-survey: falha ao carregar pesquisa:", erroSurvey.message);
    return jsonError("Falha ao carregar a pesquisa", 500, req);
  }
  if (!survey) return jsonError("Pesquisa não encontrada", 404, req);
  if (survey.status !== "pending") {
    return jsonError(`Pesquisa já está em '${survey.status}'`, 409, req);
  }
  if (survey.expires_at && new Date(survey.expires_at) <= new Date()) {
    return jsonError("Pesquisa expirada", 409, req);
  }
  if (!survey.contact_id) return jsonError("Pesquisa sem contato", 422, req);

  const { data: contato, error: erroContato } = await admin
    .from("contacts")
    .select("first_name, email, phone, whatsapp")
    .eq("id", survey.contact_id)
    .maybeSingle();

  if (erroContato) {
    console.error("send-survey: falha ao carregar contato:", erroContato.message);
    return jsonError("Falha ao carregar o contato", 500, req);
  }
  if (!contato) return jsonError("Contato da pesquisa não existe mais", 422, req);

  const canal = (survey.channel || "email").toLowerCase();
  if (canal === "email" || canal === "whatsapp") {
    try {
      const bloqueados = await bloqueadosParaEnvio(admin, [survey.contact_id], canal as CanalDeEnvio);
      if (bloqueados.size > 0) return jsonError("Este contato pediu para não receber mensagens por este canal", 409, req);
    } catch (erro) {
      console.error("send-survey:", (erro as Error).message);
      return jsonError("Não foi possível conferir se o contato pode receber. Nada foi enviado", 503, req);
    }
  }
  const link = `${APP_URL}/survey/${survey.public_token}`;
  const { assunto, corpo } = montarMensagem(survey.survey_type, contato.first_name, link);
  // Uma pesquisa = um envio: a chave repete se alguem clicar duas vezes.
  const idempotencyKey = `survey-${survey.id}`;

  if (canal === "email") {
    const destino = (contato.email || "").trim();
    if (!destino) return jsonError("Contato sem e-mail para enviar a pesquisa", 422, req);

    const { data: entrega, error: erroEnvio } = await admin.functions.invoke<{ ok: boolean; messageId: string }>(
      "send-transactional-email",
      {
        body: {
          templateName: "survey",
          recipientEmail: destino,
          idempotencyKey,
          templateData: { subject: assunto, body: corpo },
        },
      },
    );
    if (erroEnvio || entrega?.ok !== true) {
      console.error("send-survey: e-mail não confirmado pelo provedor:", erroEnvio?.message ?? "resposta sem ok");
      return jsonError("O provedor de e-mail não confirmou o envio", 502, req);
    }
  } else if (canal === "whatsapp") {
    const numero = normalizarTelefone((contato.whatsapp || contato.phone || "").trim());
    if (!numero) return jsonError("Contato sem telefone para enviar a pesquisa", 422, req);

    const { data: instancia, error: erroInstancia } = await admin
      .from("whatsapp_instances")
      .select("instance_name, status")
      .eq("user_id", userId)
      .eq("status", "connected")
      .limit(1)
      .maybeSingle();

    if (erroInstancia) {
      console.error("send-survey: falha ao procurar instância:", erroInstancia.message);
      return jsonError("Falha ao procurar a instância de WhatsApp", 500, req);
    }
    if (!instancia?.instance_name) {
      return jsonError("Nenhuma instância de WhatsApp conectada; conecte uma ou use o canal de e-mail", 409, req);
    }

    const { error: erroWhats } = await admin.functions.invoke("evolution-api", {
      body: {
        action: "send-message",
        instanceName: instancia.instance_name,
        remoteJid: `${numero}@s.whatsapp.net`,
        message: `${assunto}\n\n${corpo}`,
      },
    });
    if (erroWhats) {
      console.error("send-survey: WhatsApp não confirmado:", erroWhats.message);
      return jsonError("O WhatsApp não confirmou o envio", 502, req);
    }
  } else {
    return jsonError(`Canal '${canal}' não é suportado; use 'email' ou 'whatsapp'`, 422, req);
  }

  const enviadoEm = new Date().toISOString();
  const { error: erroUpdate } = await admin
    .from("csat_surveys")
    .update({ status: "sent", sent_at: enviadoEm, updated_at: enviadoEm })
    .eq("id", survey.id)
    .eq("user_id", userId);

  if (erroUpdate) {
    // A mensagem saiu; so o registro falhou. Avisar em vez de fingir sucesso,
    // senao o operador manda de novo sem saber que o cliente ja recebeu.
    console.error("send-survey: enviado, mas falhou marcar como enviada:", erroUpdate.message);
    return jsonError("A pesquisa foi enviada, mas não foi possível registrar o envio", 500, req);
  }

  return jsonOk({ ok: true, channel: canal, sentAt: enviadoEm, link }, req);
});
