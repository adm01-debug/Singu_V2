/**
 * Nome de pessoa não se reconhece pelo formato. Por isso o aviso de erro só leva o texto que
 * tem formato técnico conhecido, e os endereços sem consulta.
 */
import { sanitizarUrl } from '@/lib/urlSegura';

const NOME_SQL = '"?[a-z_][a-z0-9_.]{0,62}"?';
const NOME_JS = '[A-Za-z_$][\\w$]{0,60}';

const MENSAGENS_TECNICAS: RegExp[] = [
  `Cannot (read|set) properties of (undefined|null) \\((reading|setting) '${NOME_JS}'\\)`,
  `${NOME_JS}(\\.${NOME_JS}){0,4} is not (a function|defined|iterable|a constructor)`,
  `Cannot access '${NOME_JS}' before initialization`,
  'Failed to fetch|Load failed|NetworkError when attempting to fetch resource\\.',
  '(Failed to fetch|error loading) dynamically imported module: https?://[^\\s?#]+\\.m?js',
  'Loading (CSS )?chunk [\\w-]+ failed\\.?',
  'Minified React error #\\d+',
  'Maximum call stack size exceeded',
  'ResizeObserver loop (limit exceeded|completed with undelivered notifications\\.)',
  `permission denied for (table|view|function|schema|sequence|relation) ${NOME_SQL}`,
  `new row violates row-level security policy( ${NOME_SQL})? for table ${NOME_SQL}`,
  `duplicate key value violates unique constraint ${NOME_SQL}`,
  `(insert or update|update or delete) on table ${NOME_SQL} violates foreign key constraint ${NOME_SQL}( on table ${NOME_SQL})?`,
  `null value in column ${NOME_SQL}( of relation ${NOME_SQL})? violates not-null constraint`,
  `(relation|column|function) ${NOME_SQL} does not exist`,
  'JWT expired',
  '\\[Web Vital\\] [A-Z]{2,5} above threshold: [\\d.]+ > [\\d.]+',
].map((padrao) => new RegExp(`^(?:${padrao})$`));

export function mensagemTecnica(texto: string): boolean {
  return MENSAGENS_TECNICAS.some((padrao) => padrao.test(texto));
}

const PREFIXO_ARMAZENAMENTO = /\/storage\/v1\/(?:object|render\/image)\/(?:(?:public|sign|authenticated)\/)?[^/]+\//;

/**
 * Endereço sem consulta nem fragmento. Saem também nomes de arquivo do armazenamento e trechos
 * de caminho com espaço ou codificação. `mascarar` trata o que sobra por formato.
 */
export function limparCaminho(url: string, marcador: string, mascarar: (texto: string) => string): string {
  const [base] = sanitizarUrl(url).split('?', 1);
  const origem = /^[a-z][a-z0-9+.-]{0,20}:\/\/[^/]*/i.exec(base)?.[0] ?? '';
  const caminho = base.slice(origem.length);
  const balde = PREFIXO_ARMAZENAMENTO.exec(caminho);
  const semArquivo = balde ? `${caminho.slice(0, balde.index + balde[0].length)}${marcador}` : caminho;
  const limpo = semArquivo
    .split('/')
    .map((parte) => (/[%\s@]|^\d{6,}$/.test(parte) && !parte.startsWith('@') ? marcador : mascarar(parte)))
    .join('/');
  return `${origem}${limpo}`;
}

/** Trilha de clique: fica o seletor (marca e classes); atributos como rótulo e título saem. */
export function limparSeletor(mensagem: string, marcador: string): string {
  const seletor = mensagem.replace(/\[[a-z-]+="[^"]*"\]/gi, '');
  const soSeletor = !seletor.includes('"') && seletor.split(' > ').every((parte) => !/\s/.test(parte));
  return soSeletor ? seletor : marcador;
}
