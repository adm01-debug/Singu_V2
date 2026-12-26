// Executor das regras da aba "Cadências CRM" (crm_cadence_rules).
// Gera somente TAREFAS INTERNAS: nada é enviado ao cliente (e-mail, WhatsApp, SMS ou push).
// O histórico em crm_automation_logs (aba "Auditoria CRM") é também o estado da sequência;
// como a retenção o apaga, o estado antigo é lido das próprias tarefas.
import { fetchAllPages } from "./pagination.ts";

export const AUTOMACAO_CADENCIA = "Cadência CRM";
/** Teto de tarefas novas por usuário por dia: a base tem milhares de contatos atrasados. */
export const LIMITE_DIARIO_CADENCIA = 20;

const DIA_MS = 86_400_000;
/** data_retention_policies expurga crm_automation_logs após 90 dias. */
const RETENCAO_HISTORICO_DIAS = 90;
const PREFIXO_DESCRICAO = `${AUTOMACAO_CADENCIA}: passo `;
const TIPO_TAREFA: Record<string, string> = { message: "follow_up", call: "call", email: "email", task: "todo" };
const PESO_PRIORIDADE: Record<string, number> = { urgent: 3, high: 2, medium: 1, low: 0 };

/** Forma mínima do cliente Supabase usada aqui (sem genérico <Database>). */
// deno-lint-ignore no-explicit-any
// eslint-disable-next-line @typescript-eslint/no-explicit-any, sonarjs/redundant-type-aliases -- cliente Supabase sem generico <Database>
type Db = any;

export interface RegraCadencia {
  id: string;
  user_id: string;
  relationship_stage: string;
  frequency_days: number;
  priority: string | null;
  cadence_steps: unknown;
}

export interface ContatoCadencia {
  id: string;
  first_name: string | null;
  last_name: string | null;
  company_id: string | null;
  last_interaction_at: string | null;
  created_at: string;
  companies?: { ic_reprovada_em: string | null } | null;
}

interface RegistroCadencia {
  contact_id: string | null;
  created_at: string;
  payload: { regra_id?: string; passo?: number } | null;
}

interface TarefaCadencia {
  contact_id: string | null;
  created_at: string;
  description: string;
}

interface Passo { tipo: string; espera: number; conteudo: string }

export interface PassoDevido {
  regra: RegraCadencia;
  contato: ContatoCadencia;
  passo: Passo;
  indice: number;
  total: number;
  venceEm: number;
  /** Estado que originou o passo: garante o mesmo id em execuções repetidas. */
  ancora: string;
}

export function lerPassos(bruto: unknown): Passo[] {
  const passos = (Array.isArray(bruto) ? bruto : []).map((p: Record<string, unknown>) => ({
    tipo: TIPO_TAREFA[String(p?.type)] ?? "follow_up",
    espera: Math.max(0, Math.trunc(Number(p?.delay_days)) || 0),
    conteudo: String(p?.content ?? "").trim() || "Retomar contato",
  }));
  // Regra sem passos ainda vale a frequência: um follow-up simples.
  return passos.length ? passos : [{ tipo: "follow_up", espera: 0, conteudo: "Retomar contato" }];
}

/**
 * Passos vencidos de uma regra. O ciclo começa após `frequency_days` sem interação;
 * cada passo seguinte aguarda `delay_days` do anterior; qualquer interação nova zera o ciclo.
 */
export function passosDevidos(
  regra: RegraCadencia,
  contatos: ContatoCadencia[],
  ultimos: Map<string, { passo: number; em: string }>,
  agora: Date,
): PassoDevido[] {
  const passos = lerPassos(regra.cadence_steps);
  const frequencia = Math.max(1, regra.frequency_days);
  const devidos: PassoDevido[] = [];
  for (const contato of contatos) {
    if (contato.companies?.ic_reprovada_em) continue;
    const interacao = contato.last_interaction_at ?? contato.created_at;
    const ultimo = ultimos.get(contato.id);
    const semResposta = !!ultimo && Date.parse(ultimo.em) > Date.parse(interacao);
    const emAndamento = semResposta && ultimo.passo + 1 < passos.length;
    const indice = emAndamento ? ultimo.passo + 1 : 0;
    const base = Date.parse(semResposta ? ultimo.em : interacao);
    const dias = passos[indice].espera + (emAndamento ? 0 : frequencia);
    const venceEm = base + dias * DIA_MS;
    if (venceEm > agora.getTime()) continue;
    devidos.push({
      regra, contato, passo: passos[indice], indice, total: passos.length, venceEm,
      ancora: `${interacao}|${ultimo?.em ?? ""}`,
    });
  }
  return devidos;
}

async function idDeterministico(texto: string): Promise<string> {
  const hash = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(texto));
  const hex = Array.from(new Uint8Array(hash), (b) => b.toString(16).padStart(2, "0")).join("");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-4${hex.slice(13, 16)}-8${hex.slice(17, 20)}-${hex.slice(20, 32)}`;
}

async function executarUsuario(db: Db, userId: string, regras: RegraCadencia[], agora: Date): Promise<number> {
  const registros = await fetchAllPages<RegistroCadencia>((de, ate) =>
    db.from("crm_automation_logs").select("contact_id, created_at, payload")
      .eq("user_id", userId).eq("automation_name", AUTOMACAO_CADENCIA)
      .order("created_at", { ascending: false }).order("id").range(de, ate));

  // Dia no fuso de São Paulo (UTC-3, sem horário de verão).
  const hoje = new Intl.DateTimeFormat("en-CA", { timeZone: "America/Sao_Paulo" }).format(agora);
  const inicioDoDia = Date.parse(`${hoje}T00:00:00-03:00`);
  const saldo = LIMITE_DIARIO_CADENCIA - registros.filter((r) => Date.parse(r.created_at) >= inicioDoDia).length;
  if (saldo <= 0) return 0;

  // Sem isto, o contato expurgado parece nunca atendido, repete o id antigo e a fila trava.
  const corte = new Date(agora.getTime() - (RETENCAO_HISTORICO_DIAS - 1) * DIA_MS).toISOString();
  const antigas = await fetchAllPages<TarefaCadencia>((de, ate) =>
    db.from("tasks").select("contact_id, created_at, description")
      .eq("user_id", userId).like("description", `${PREFIXO_DESCRICAO}%`).lt("created_at", corte)
      .order("created_at", { ascending: false }).order("id").range(de, ate));
  const passados: RegistroCadencia[] = [
    ...registros,
    ...antigas.map((t) => ({
      contact_id: t.contact_id,
      created_at: t.created_at,
      payload: { passo: (parseInt(t.description.slice(PREFIXO_DESCRICAO.length), 10) || 1) - 1 },
    })),
  ].sort((a, b) => Date.parse(b.created_at) - Date.parse(a.created_at));

  const devidos: PassoDevido[] = [];
  for (const regra of regras) {
    const ultimos = new Map<string, { passo: number; em: string }>();
    for (const r of passados) {
      // Ordem decrescente: o primeiro registro de cada contato é o mais recente.
      // Tarefa antiga não guarda a regra: vale para a regra do estágio atual do contato.
      const outraRegra = r.payload?.regra_id && r.payload.regra_id !== regra.id;
      if (outraRegra || !r.contact_id || ultimos.has(r.contact_id)) continue;
      ultimos.set(r.contact_id, { passo: r.payload?.passo ?? 0, em: r.created_at });
    }
    const contatos = await fetchAllPages<ContatoCadencia>((de, ate) =>
      db.from("contacts")
        .select("id, first_name, last_name, company_id, last_interaction_at, created_at, companies!contacts_company_id_fkey(ic_reprovada_em)")
        .eq("user_id", userId).eq("relationship_stage", regra.relationship_stage)
        .is("deleted_at", null).not("is_duplicate", "is", true)
        .order("id").range(de, ate));
    devidos.push(...passosDevidos(regra, contatos, ultimos, agora));
  }

  // Sequências já iniciadas primeiro; depois prioridade da regra; depois o mais atrasado.
  const peso = (d: PassoDevido) => PESO_PRIORIDADE[d.regra.priority ?? "medium"] ?? 1;
  devidos.sort((a, b) =>
    Number(b.indice > 0) - Number(a.indice > 0) || peso(b) - peso(a) || a.venceEm - b.venceEm);

  const lote = await Promise.all(devidos.slice(0, saldo).map(async (d) => ({
    ...d,
    id: await idDeterministico(`${d.regra.id}|${d.contato.id}|${d.indice}|${d.ancora}`),
  })));
  if (!lote.length) return 0;

  const repetidoIgnorado = { onConflict: "id", ignoreDuplicates: true };
  const tarefas = await db.from("tasks").upsert(lote.map((d) => ({
    id: d.id,
    user_id: userId,
    contact_id: d.contato.id,
    company_id: d.contato.company_id,
    title: `${d.passo.conteudo} — ${[d.contato.first_name, d.contato.last_name].filter(Boolean).join(" ") || "contato"}`,
    description: `${PREFIXO_DESCRICAO}${d.indice + 1} de ${d.total}. Nada foi enviado ao cliente.`,
    task_type: d.passo.tipo,
    priority: d.regra.priority ?? "medium",
    due_date: hoje,
    status: "pending",
    created_at: agora.toISOString(),
  })), repetidoIgnorado);
  if (tarefas.error) throw new Error(`tasks: ${tarefas.error.message}`);

  const historico = await db.from("crm_automation_logs").upsert(lote.map((d) => {
    const contexto = { regra_id: d.regra.id, estagio: d.regra.relationship_stage, passo: d.indice, tarefa_id: d.id };
    return {
      id: d.id,
      user_id: userId,
      contact_id: d.contato.id,
      automation_name: AUTOMACAO_CADENCIA,
      status: "success",
      payload: contexto,
      audit_context: contexto,
      created_at: agora.toISOString(),
    };
  }), repetidoIgnorado);
  if (historico.error) throw new Error(`crm_automation_logs: ${historico.error.message}`);
  return lote.length;
}

export async function executarCadenciasCrm(db: Db, agora = new Date()) {
  const regras = await fetchAllPages<RegraCadencia>((de, ate) =>
    db.from("crm_cadence_rules")
      .select("id, user_id, relationship_stage, frequency_days, priority, cadence_steps")
      .eq("is_active", true).order("id").range(de, ate));

  let tarefas = 0;
  const erros: string[] = [];
  for (const userId of new Set(regras.map((r) => r.user_id))) {
    // Falha de um usuário não impede os demais.
    try {
      tarefas += await executarUsuario(db, userId, regras.filter((r) => r.user_id === userId), agora);
    } catch (error) {
      erros.push(error instanceof Error ? error.message : String(error));
    }
  }
  return { regras: regras.length, tarefas, erros };
}
