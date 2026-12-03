import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";

// Contrato de insert/update contra o schema gerado (src/integrations/supabase/types.ts):
// um campo obrigatório ausente faz o PostgREST recusar a gravação inteira — e, em escrita
// "best-effort", a falha fica invisível para o usuário.

const TYPES = new URL("../../../src/integrations/supabase/types.ts", import.meta.url);

type Regra = {
  arquivo: string;
  trecho: RegExp;
  tabela: string;
  obrigatorios: string[];
  // Colunas preenchidas por valor simples (fora do escopo de user_id/thread_id do handler).
  variaveis?: string[];
};

// F/S1: ai-assistant salvava document_views sem document_id/user_id; o insert em
// document_signatures só aceita colunas reais.
const REGRAS: Regra[] = [
  {
    arquivo: "get-signature/index.ts",
    trecho: /from\("document_views"\)\s*\.insert\(\{([^}]*)\}\)/,
    tabela: "document_views",
    obrigatorios: ["document_id", "user_id", "viewer_ip", "viewer_user_agent", "viewer_email"],
  },
  {
    arquivo: "ai-assistant/index.ts",
    trecho: /from\("ai_chat_messages"\)\s*\.insert\(\{([^}]*)\}\)/,
    tabela: "ai_chat_messages",
    obrigatorios: ["thread_id", "user_id", "role", "content"],
    variaveis: ["user_id", "thread_id"],
  },
];

async function colunasDaTabela(tabela: string): Promise<Set<string>> {
  const tipos = await Deno.readTextFile(TYPES);
  const inicio = tipos.indexOf(`      ${tabela}: {`);
  assert(inicio > 0, `tabela ${tabela} ausente do schema gerado`);
  const insert = tipos.slice(inicio).split("Insert:")[1]?.split("Update:")[0] ?? "";
  const colunas = new Set<string>();
  for (const match of insert.matchAll(/\n\s{10}([a-z_][a-z0-9_]*)(\??):/g)) colunas.add(match[1]);
  return colunas;
}

for (const regra of REGRAS) {
  Deno.test(`${regra.arquivo} grava ${regra.tabela} com as colunas do schema`, async () => {
    const fonte = await Deno.readTextFile(new URL(`../${regra.arquivo}`, import.meta.url));
    const match = regra.trecho.exec(fonte);
    assert(match, `insert em ${regra.tabela} não encontrado em ${regra.arquivo}`);
    const enviadas = new Set([...match[1].matchAll(/(^|[\s,])([a-z_][a-z0-9_]*)\s*:/g)].map(m => m[2]));
    const colunas = await colunasDaTabela(regra.tabela);
    const desconhecidas = [...enviadas].filter(c => !colunas.has(c));
    assertEquals(desconhecidas, [], `${regra.tabela} não tem essas colunas`);
    const faltando = regra.obrigatorios.filter(c => !enviadas.has(c) && !regra.variaveis?.includes(c));
    assertEquals(faltando, [], `${regra.tabela} exige colunas obrigatórias`);
  });
}
