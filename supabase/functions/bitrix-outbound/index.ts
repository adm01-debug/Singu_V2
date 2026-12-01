// MKT-045: saida do Singu para o Bitrix24.
//
// A sincronizacao Bitrix -> Singu ja existia e populou quase tudo: em 01/12/2026
// havia 4.446 de 4.729 contatos com `bitrix_contact_id` e 49.436 de 57.475
// empresas com `bitrix_company_id`. O que nunca existiu foi a volta — contato ou
// empresa criado dentro do Singu nao chegava ao Bitrix.
//
// Decisoes de projeto, porque isto escreve em sistema de terceiro em producao:
//
// 1. UM registro por chamada, acionada explicitamente. Nao ha gatilho
//    automatico nem varredura em massa: um laco sobre os 8.039 registros sem
//    id criaria 8.039 cadastros no Bitrix de uma vez, e isso ninguem desfaz
//    com um clique.
// 2. Idempotente pelo id externo. Com `bitrix_*_id` preenchido vai `update`;
//    sem ele vai `add` e o id volta para a coluna. Chamar duas vezes nao
//    duplica.
// 3. `deal` ficou de fora: `deals` nao tem coluna de id do Bitrix, e criar uma
//    e migration em producao — decisao do dono, nao minha.
import { createClient } from "npm:@supabase/supabase-js@2";
import { handleCorsAndMethod, withAuth, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { validate } from "../_shared/validate.ts";
import { fetchAPI } from "../_shared/fetch-utils.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

interface RespostaBitrix {
  result?: unknown;
  error?: string;
  error_description?: string;
}

/** Monta o payload de contato no formato de campos do Bitrix. */
export function camposDoContato(contato: {
  first_name: string | null;
  last_name: string | null;
  email: string | null;
  phone: string | null;
  whatsapp: string | null;
  role_title: string | null;
}): Record<string, unknown> {
  const campos: Record<string, unknown> = {
    NAME: (contato.first_name ?? "").trim() || "Sem nome",
    LAST_NAME: (contato.last_name ?? "").trim(),
  };
  if (contato.role_title?.trim()) campos.POST = contato.role_title.trim();
  const email = contato.email?.trim();
  if (email) campos.EMAIL = [{ VALUE: email, VALUE_TYPE: "WORK" }];
  const telefone = (contato.whatsapp || contato.phone || "").trim();
  if (telefone) campos.PHONE = [{ VALUE: telefone, VALUE_TYPE: "WORK" }];
  return campos;
}

/** Monta o payload de empresa no formato de campos do Bitrix. */
export function camposDaEmpresa(empresa: {
  nome_crm: string | null;
  cnpj: string | null;
  website: string | null;
}): Record<string, unknown> {
  const campos: Record<string, unknown> = {
    TITLE: (empresa.nome_crm ?? "").trim() || "Empresa sem nome",
  };
  if (empresa.cnpj?.trim()) campos.UF_CRM_CNPJ = empresa.cnpj.trim();
  const site = empresa.website?.trim();
  if (site) campos.WEB = [{ VALUE: site, VALUE_TYPE: "WORK" }];
  return campos;
}

Deno.serve(async (req) => {
  const guard = handleCorsAndMethod(req);
  if (guard) return guard;

  const userId = await withAuth(req);
  if (userId instanceof Response) return userId;

  const webhook = Deno.env.get("BITRIX_WEBHOOK_URL");
  if (!webhook) {
    console.error("BITRIX_WEBHOOK_URL não configurada");
    return jsonError("Integração com o Bitrix não está configurada", 503, req);
  }

  const { body: raw, error: bodyError } = await guardBody(req, 8 * 1024);
  if (bodyError) return bodyError;

  const v = validate(raw as Record<string, unknown>, {
    entity: { type: "string", required: true, maxLength: 16, pattern: /^(contact|company)$/ },
    id: { type: "string", required: true, maxLength: 64, pattern: UUID },
  });
  if (!v.ok) return jsonError(v.error, 400, req);
  const { entity, id } = v.data as { entity: "contact" | "company"; id: string };

  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  if (!serviceKey || !supabaseUrl) {
    console.error("SUPABASE_URL ou SUPABASE_SERVICE_ROLE_KEY ausente");
    return jsonError("Server misconfigured", 500, req);
  }
  const admin = createClient(supabaseUrl, serviceKey);

  const chamarBitrix = async (metodo: string, params: Record<string, unknown>): Promise<RespostaBitrix> => {
    const res = await fetchAPI(`${webhook}/${metodo}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(params),
    });
    const corpo = await res.json().catch(() => null) as RespostaBitrix | null;
    if (!res.ok || !corpo || corpo.error) {
      throw new Error(`Bitrix ${metodo} ${res.status}: ${corpo?.error_description ?? corpo?.error ?? "sem detalhe"}`);
    }
    return corpo;
  };

  const tabela = entity === "contact" ? "contacts" : "companies";
  const colunaId = entity === "contact" ? "bitrix_contact_id" : "bitrix_company_id";
  const selecao = entity === "contact"
    ? `id, user_id, ${colunaId}, first_name, last_name, email, phone, whatsapp, role_title`
    : `id, user_id, ${colunaId}, nome_crm, cnpj, website`;

  // O dono vem do JWT verificado: com service role o RLS nao se aplica.
  const { data: registro, error: erroRegistro } = await admin
    .from(tabela)
    .select(selecao)
    .eq("id", id)
    .eq("user_id", userId)
    .maybeSingle();

  if (erroRegistro) {
    console.error("bitrix-outbound: falha ao carregar registro:", erroRegistro.message);
    return jsonError("Falha ao carregar o registro", 500, req);
  }
  if (!registro) return jsonError("Registro não encontrado", 404, req);

  // A string do `select` e montada em tempo de execucao (um conjunto de colunas
  // por entidade), entao o supabase-js nao consegue inferir a forma da linha e
  // tipa o retorno como erro generico. O cast passa por `unknown` de proposito,
  // como o proprio compilador pede em TS2352.
  const linha = registro as unknown as Record<string, unknown>;
  const idExistente = linha[colunaId] as number | string | null;
  const campos = entity === "contact"
    ? camposDoContato(linha as unknown as Parameters<typeof camposDoContato>[0])
    : camposDaEmpresa(linha as unknown as Parameters<typeof camposDaEmpresa>[0]);

  const agora = new Date().toISOString();
  let bitrixId: number | null = idExistente ? Number(idExistente) : null;
  let criou = false;

  try {
    if (bitrixId) {
      await chamarBitrix(`crm.${entity}.update`, { id: bitrixId, fields: campos });
    } else {
      const resposta = await chamarBitrix(`crm.${entity}.add`, { fields: campos });
      const novo = Number(resposta.result);
      if (!Number.isInteger(novo) || novo <= 0) {
        throw new Error(`Bitrix crm.${entity}.add não devolveu um id utilizável`);
      }
      bitrixId = novo;
      criou = true;
    }
  } catch (e) {
    const mensagem = e instanceof Error ? e.message : String(e);
    console.error("bitrix-outbound:", mensagem);
    await admin.from("sync_log").insert({
      sync_type: entity, direction: "outbound", entity_id: id,
      bitrix_id: bitrixId, status: "error", error_message: mensagem.slice(0, 500),
      records_processed: 1, records_failed: 1, started_at: agora, completed_at: new Date().toISOString(),
    });
    return jsonError(mensagem, 502, req);
  }

  // Só grava a coluna quando o registro foi criado agora: num update o id já era
  // o que estava no banco, e reescrever só geraria ruído de `updated_at`.
  if (criou) {
    const atualizacao: Record<string, unknown> = { [colunaId]: bitrixId, bitrix_created_at: agora };
    const { error: erroUpdate } = await admin.from(tabela).update(atualizacao).eq("id", id).eq("user_id", userId);
    if (erroUpdate) {
      // O registro já existe no Bitrix. Sem a coluna gravada, a próxima chamada
      // criaria um duplicado — então isto é erro, não detalhe.
      console.error("bitrix-outbound: criado no Bitrix, mas id não foi gravado:", erroUpdate.message);
      await admin.from("sync_log").insert({
        sync_type: entity, direction: "outbound", entity_id: id, bitrix_id: bitrixId,
        status: "error", error_message: `Criado no Bitrix (${bitrixId}) mas o id não foi gravado: ${erroUpdate.message}`.slice(0, 500),
        records_processed: 1, records_created: 1, records_failed: 1,
        started_at: agora, completed_at: new Date().toISOString(),
      });
      return jsonError(
        `Registro criado no Bitrix com o id ${bitrixId}, mas não foi possível gravá-lo aqui. Não tente de novo sem corrigir, senão vai duplicar.`,
        500,
        req,
      );
    }
  }

  await admin.from("sync_log").insert({
    sync_type: entity, direction: "outbound", entity_id: id, bitrix_id: bitrixId,
    status: "success", records_processed: 1,
    records_created: criou ? 1 : 0, records_updated: criou ? 0 : 1,
    started_at: agora, completed_at: new Date().toISOString(),
  });

  return jsonOk({ ok: true, entity, bitrixId, created: criou }, req);
});
