/**
 * Colunas que um integrador de webhook pode escrever, por `target_entity`.
 * Fica de fora o que o sistema controla: id, datas, exclusão, scores, análises
 * calculadas e vínculos de origem (Bitrix). Usado pelo incoming-webhook e pelo
 * reprocesso da DLQ, que gravam com service role.
 */
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";

// Os tipos aceitam o mesmo que o Postgres converte sozinho (número em coluna de
// texto, número em string): validar não pode recusar o que hoje grava certo.
const texto = (max: number) =>
  z.union([z.string().max(max), z.number(), z.boolean()]).nullable();
const curto = texto(2_000);
const longo = texto(100_000);
const numero = z.union([z.number(), z.string().regex(/^\s*-?\d+(\.\d+)?\s*$/)]).nullable();
const logico = z.union([z.boolean(), z.number(), z.string().max(5)]).nullable();
const lista = z.array(z.unknown()).max(500).nullable();
const json = z.unknown();

type Colunas = Record<string, z.ZodTypeAny>;

function colunas(grupos: [z.ZodTypeAny, string][]): Colunas {
  return Object.fromEntries(
    grupos.flatMap(([tipo, nomes]) => nomes.split(" ").map((nome) => [nome, tipo])),
  );
}

const ENTIDADES: Record<string, Colunas> = {
  contact: colunas([
    [curto, "first_name last_name apelido nome_tratamento assinatura_contato email phone whatsapp"],
    [curto, "linkedin instagram twitter avatar_url role role_title cargo departamento company_id"],
    [curto, "cpf data_nascimento birthday sexo naturalidade_cidade naturalidade_uf signo"],
    [curto, "time_futebol presente_preferencia relationship_stage"],
    [longo, "notes personal_notes family_info"],
    [lista, "hobbies interests interests_array tags tags_array bebidas_preferidas presentes_recebidos"],
    [logico, "tem_filhos"],
    [json, "pets life_events extra_data"],
  ]),
  company: colunas([
    [curto, "nome_crm razao_social nome_fantasia cnpj inscricao_estadual inscricao_municipal website"],
    [curto, "ramo_atividade nicho_cliente industry grupo_economico status lead_status employee_count"],
    [curto, "annual_revenue financial_health logo_url data_fundacao natureza_juridica"],
    [curto, "natureza_juridica_desc porte_rf regime_tributario tipo_cooperativa numero_cooperativa"],
    [curto, "numero_cooperativa_singular matriz_id central_id singular_id confederacao_id"],
    [curto, "grupo_economico_id"],
    [longo, "notes"],
    [numero, "capital_social"],
    [logico, "is_customer is_supplier is_carrier is_matriz"],
    [lista, "competitors challenges tags tags_array"],
  ]),
  deal: colunas([
    [curto, "company_id contact_id titulo status pipeline_stage previsao_fechamento closed_at"],
    [curto, "loss_reason_id"],
    [longo, "motivo_perda notas"],
    [numero, "valor probabilidade"],
    [json, "metadata"],
  ]),
  interaction: colunas([
    [curto, "contact_id company_id channel direction status type assunto title data_interacao"],
    [curto, "data_agendada data_followup follow_up_date external_id sentiment prioridade"],
    [curto, "audio_url initiated_by outcome"],
    [longo, "resumo conteudo content transcription"],
    [numero, "duracao_segundos duration"],
    [logico, "requer_followup followup_concluido follow_up_required"],
    [lista, "attachments tags tags_array key_insights"],
    [json, "metadata anexos"],
  ]),
  note: colunas([
    [curto, "contact_id note_type"],
    [longo, "content"],
    [logico, "is_pinned is_archived"],
  ]),
};

const SCHEMAS = new Map(
  Object.entries(ENTIDADES).map(([entidade, shape]) => [entidade, z.object(shape).partial().strict()]),
);

/**
 * Campos que não podem ser gravados (desconhecidos, protegidos ou com tipo ou
 * tamanho inválido). `user_id` é ignorado: quem grava sobrescreve com o dono do
 * webhook. Entidade sem tabela (ex.: `custom`) não é validada.
 */
export function camposRecusados(entidade: string, linha: Record<string, unknown>): string[] {
  const schema = SCHEMAS.get(entidade);
  if (!schema) return [];
  const dados = Object.fromEntries(Object.entries(linha).filter(([campo]) => campo !== "user_id"));
  const resultado = schema.safeParse(dados);
  if (resultado.success) return [];
  const campos = resultado.error.issues.flatMap((issue) =>
    issue.code === "unrecognized_keys" ? issue.keys : [String(issue.path[0])]
  );
  return [...new Set(campos)].slice(0, 30);
}

/** Monta a linha pelo `field_mapping` (caminho.com.ponto); sem nada mapeado, vale o payload. */
export function mapearLinha(
  fieldMapping: unknown,
  payload: Record<string, unknown>,
): Record<string, unknown> {
  const mapped: Record<string, unknown> = {};
  for (const [target, path] of Object.entries((fieldMapping ?? {}) as Record<string, string>)) {
    let v: unknown = payload;
    for (const p of path.split(".")) v = (v as Record<string, unknown> | null)?.[p];
    if (v !== undefined) mapped[target] = v;
  }
  return Object.keys(mapped).length ? mapped : payload;
}

/** Se houver campo recusado, registra no log do webhook e devolve o 400; senão `null`. */
export async function recusarColunas(
  admin: SupabaseClient,
  entidade: string,
  linha: Record<string, unknown>,
  registro: Record<string, unknown>,
  cors: Record<string, string>,
): Promise<Response | null> {
  const campos = camposRecusados(entidade, linha);
  if (!campos.length) return null;
  await admin.from("incoming_webhook_logs").insert({
    ...registro,
    status: "error",
    http_status: 400,
    error_message: `Campos recusados: ${campos.join(", ")}`,
  });
  return new Response(JSON.stringify({ error: "Campos recusados", campos }), {
    status: 400,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}
