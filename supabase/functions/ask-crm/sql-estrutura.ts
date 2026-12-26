/**
 * Leitura estrutural do SQL gerado pelo modelo. Casar texto nao basta: a consulta
 * roda sem RLS, entao so passa o formato conhecido
 * `SELECT ... FROM t [JOIN t ON ...] [WHERE ...] [GROUP BY|HAVING|ORDER BY|LIMIT|OFFSET ...]`.
 * Qualquer outra forma e recusada.
 */

type Token = { tipo: "nome" | "citado" | "texto" | "numero" | "simbolo"; valor: string; nivel: number };

/** Uma tabela da consulta e as condicoes que de fato restringem as linhas dela. */
export type TabelaLida = { nome: string; apelido: string; condicoes: Token[][] };

export type Analise =
  | { ok: true; tabelas: TabelaLida[] }
  | { ok: false; falha: "forma" | "subconsulta" | "funcao" | "or" };

const PADROES: ReadonlyArray<[Token["tipo"] | "espaco", RegExp]> = [
  ["espaco", /[ \t\n\r\f\v]+/y],
  ["texto", /'(?:[^']|'')*'/y],
  ["citado", /"(?:[^"]|"")+"/y],
  // Como no Postgres, todo caractere fora do ASCII faz parte do nome.
  ["nome", /[A-Za-z_\u0080-\uFFFF][A-Za-z0-9_$\u0080-\uFFFF]*/y],
  // Precisa parar antes de letras: `1FROM x` e `1 FROM x` para o banco.
  ["numero", /(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?/y],
  ["simbolo", /::|[+\-*/<>=~!@#%^&|?]+|[().,[\]:]/y],
];

/** Funcoes sem acesso a tabela, arquivo, rede ou configuracao. */
const FUNCOES = new Set(
  ("count sum avg min max coalesce nullif greatest least lower upper initcap length char_length " +
    "trim btrim ltrim rtrim substr substring left right concat concat_ws replace split_part strpos " +
    "starts_with round ceil ceiling floor abs trunc mod power sqrt now date date_trunc date_part age " +
    "to_char to_date to_timestamp to_number make_date make_interval string_agg array_agg json_agg " +
    "jsonb_agg json_build_object jsonb_build_object jsonb_array_length array_length cardinality " +
    "bool_and bool_or row_number rank dense_rank lag lead first_value last_value percentile_cont " +
    "percentile_disc mode cast numeric decimal varchar varying char timestamp timestamptz interval").split(" "),
);

/** Palavras da linguagem que podem vir antes de um parentese. */
const PALAVRAS_ANTES_DE_PARENTESE = new Set(
  ("select and or not in on where as by over filter group within when then else case between like " +
    "ilike any all distinct having array row is limit offset").split(" "),
);

const NAO_E_APELIDO = new Set(
  ("join inner left right full cross natural on using where group having order limit offset window " +
    "fetch for as lateral only tablesample union intersect except").split(" "),
);
const INICIO_DE_JOIN = ["join", "inner", "left", "right", "full", "cross", "natural"];
const DEPOIS_DO_WHERE = ["group", "having", "order", "limit", "offset", "window", "fetch", "for"];

function tokenizar(sql: string): Token[] | null {
  // Barra invertida muda onde um literal termina (E'...', U&"...").
  if (sql.includes("\\")) return null;
  const tokens: Token[] = [];
  let posicao = 0;
  let nivel = 0;
  while (posicao < sql.length) {
    let achado: { tipo: Token["tipo"] | "espaco"; bruto: string } | null = null;
    for (const [tipo, padrao] of PADROES) {
      padrao.lastIndex = posicao;
      const casou = padrao.exec(sql);
      if (casou) {
        achado = { tipo, bruto: casou[0] };
        break;
      }
    }
    if (!achado) return null;
    posicao += achado.bruto.length;
    const { tipo, bruto } = achado;
    if (tipo === "espaco") continue;

    let valor = bruto;
    if (tipo === "nome") valor = bruto.toLowerCase();
    if (tipo === "citado") valor = bruto.slice(1, -1).replaceAll('""', '"');
    if (tipo === "texto") valor = bruto.slice(1, -1).replaceAll("''", "'");

    const anterior = tokens[tokens.length - 1]?.valor;
    // `c.end` e `AS case` sao nomes: contariam parentese que nao existe.
    if (tipo === "nome" && (valor === "case" || valor === "end") && (anterior === "." || anterior === "as")) {
      return null;
    }
    // U&"..." UESCAPE '!' esconde o nome real (funcao ou tabela) sem usar barra invertida.
    if (tipo === "nome" && valor === "uescape") return null;
    const fecha = valor === ")" || valor === "]" || valor === "end";
    if (fecha && tipo !== "texto" && tipo !== "citado") nivel -= 1;
    if (nivel < 0) return null;
    tokens.push({ tipo, valor, nivel });
    const abre = valor === "(" || valor === "[" || valor === "case";
    if (abre && tipo !== "texto" && tipo !== "citado") nivel += 1;
  }
  return nivel === 0 ? tokens : null;
}

/** Palavra ou simbolo do token; literal e nome entre aspas nunca sao palavra-chave. */
function palavra(token: Token | undefined): string {
  return token && (token.tipo === "nome" || token.tipo === "simbolo") ? token.valor : "";
}

function ehNome(token: Token | undefined): token is Token {
  return token?.tipo === "nome" || token?.tipo === "citado";
}

const orSolto = (token: Token) => token.nivel === 0 && palavra(token) === "or";

/** Existe um OR fora de parenteses? Um OR no nivel do WHERE alarga o filtro de usuario. */
export function temOrNoNivelPrincipal(sql: string): boolean {
  return tokenizar(sql)?.some(orSolto) ?? true;
}

/** Divide a condicao nos AND de primeiro nivel (o AND do BETWEEN nao divide). */
function separarPorAnd(tokens: Token[]): Token[][] {
  const partes: Token[][] = [[]];
  let entreValores = false;
  for (const token of tokens) {
    if (token.nivel === 0 && palavra(token) === "between") entreValores = true;
    if (token.nivel === 0 && palavra(token) === "and") {
      if (!entreValores) {
        partes.push([]);
        continue;
      }
      entreValores = false;
    }
    partes[partes.length - 1].push(token);
  }
  return partes;
}

/** Le `[public.]tabela [[AS] apelido]` a partir de `inicio`. */
function lerTabela(tokens: Token[], inicio: number): { tabela: TabelaLida; fim: number } | null {
  let i = inicio;
  if (tokens[i]?.valor === "public" && palavra(tokens[i + 1]) === ".") i += 2;
  const nome = tokens[i];
  if (!ehNome(nome) || palavra(tokens[i + 1]) === ".") return null;
  i += 1;
  let apelido = nome.valor;
  const temAs = palavra(tokens[i]) === "as";
  if (temAs) i += 1;
  const candidato = tokens[i];
  if (ehNome(candidato) && !NAO_E_APELIDO.has(palavra(candidato))) {
    apelido = candidato.valor;
    i += 1;
  } else if (temAs) {
    return null;
  }
  return { tabela: { nome: nome.valor.toLowerCase(), apelido, condicoes: [] }, fim: i };
}

/** Indice do primeiro token de primeiro nivel que encerra a condicao. */
function fimDaCondicao(tokens: Token[], inicio: number, encerram: readonly string[]): number {
  let i = inicio;
  for (; i < tokens.length; i += 1) {
    const token = tokens[i];
    const p = palavra(token);
    // left(...) e right(...) sao funcoes, nao o comeco de um JOIN.
    const funcao = (p === "left" || p === "right") && palavra(tokens[i + 1]) === "(";
    if (token.nivel === 0 && (p === "," || (encerram.includes(p) && !funcao))) break;
  }
  return i;
}

function lerTabelas(tokens: Token[], from: number): TabelaLida[] | null {
  const primeira = lerTabela(tokens, from + 1);
  if (!primeira) return null;
  const tabelas = [primeira.tabela];
  let i = primeira.fim;

  for (;;) {
    const p = palavra(tokens[i]);
    const externo = p === "left";
    if (externo) i += palavra(tokens[i + 1]) === "outer" ? 2 : 1;
    else if (p === "inner") i += 1;
    else if (p !== "join") break;
    if (palavra(tokens[i]) !== "join") return null;

    const proxima = lerTabela(tokens, i + 1);
    if (!proxima || palavra(tokens[proxima.fim]) !== "on") return null;
    const fim = fimDaCondicao(tokens, proxima.fim + 1, [...INICIO_DE_JOIN, ...DEPOIS_DO_WHERE, "where"]);
    const condicoes = separarPorAnd(tokens.slice(proxima.fim + 1, fim));
    tabelas.push(proxima.tabela);
    // LEFT JOIN: o ON so restringe a tabela que entra; no JOIN comum restringe todas.
    for (const tabela of externo ? [proxima.tabela] : tabelas) tabela.condicoes.push(...condicoes);
    i = fim;
  }

  if (palavra(tokens[i]) === "where") {
    const fim = fimDaCondicao(tokens, i + 1, DEPOIS_DO_WHERE);
    const condicoes = separarPorAnd(tokens.slice(i + 1, fim));
    for (const tabela of tabelas) tabela.condicoes.push(...condicoes);
    i = fim;
  }

  if (i < tokens.length && !["group", "having", "order", "limit", "offset"].includes(palavra(tokens[i]))) return null;
  if (tokens.slice(i).some((t) => palavra(t) === "join")) return null;
  const apelidos = new Set(tabelas.map((t) => t.apelido));
  return apelidos.size === tabelas.length ? tabelas : null;
}

export function analisarConsulta(sql: string): Analise {
  const tokens = tokenizar(sql);
  if (!tokens) return { ok: false, falha: "forma" };

  if (tokens.some((t, i) => palavra(t) === "table" || (i > 0 && palavra(t) === "select"))) {
    return { ok: false, falha: "subconsulta" };
  }
  const funcaoEstranha = tokens.some((t, i) => {
    if (!ehNome(t) || palavra(tokens[i + 1]) !== "(") return false;
    return !FUNCOES.has(t.valor) && !PALAVRAS_ANTES_DE_PARENTESE.has(palavra(t));
  });
  if (funcaoEstranha) return { ok: false, falha: "funcao" };
  if (tokens.some(orSolto)) return { ok: false, falha: "or" };

  const froms = tokens.map((t, i) => (palavra(t) === "from" ? i : -1)).filter((i) => i >= 0);
  if (froms.length !== 1 || tokens[froms[0]].nivel !== 0) return { ok: false, falha: "forma" };

  const tabelas = lerTabelas(tokens, froms[0]);
  return tabelas ? { ok: true, tabelas } : { ok: false, falha: "forma" };
}

/**
 * A tabela tem, ligada por AND, a condicao exata `user_id = '<id>'`?
 * Sem qualificador so vale quando ha uma unica tabela na consulta.
 */
export function filtraPorUsuario(tabela: TabelaLida, userId: string, unica: boolean): boolean {
  return tabela.condicoes.some((condicao) => {
    let resto = condicao;
    if (resto[0]?.valor === "public" && resto[3]?.valor === ".") resto = resto.slice(2);
    if (palavra(resto[1]) === ".") {
      if (!ehNome(resto[0]) || resto[0].valor !== tabela.apelido) return false;
      resto = resto.slice(2);
    } else if (!unica) {
      return false;
    }
    const [coluna, igual, valor, cast, tipo, ...sobra] = resto;
    const semCast = !cast || (palavra(cast) === "::" && ["uuid", "text"].includes(palavra(tipo)));
    return (
      ehNome(coluna) && coluna.valor === "user_id" && palavra(igual) === "=" &&
      valor?.tipo === "texto" && valor.valor.toLowerCase() === userId.toLowerCase() &&
      semCast && sobra.length === 0
    );
  });
}
