/**
 * Links para o Zapp Web V2, o sistema de atendimento do ecossistema.
 *
 * Os botoes de WhatsApp apontavam para `https://wa.me/<numero>`, que abre o
 * WhatsApp pessoal de quem clica: a conversa sai de um celular particular, nao
 * entra na caixa de entrada da empresa, ninguem mais da equipe ve o historico e
 * nada fica ligado ao contato no Singu. Apontando para o Zapp, a conversa abre
 * no numero da empresa, com fila e historico compartilhados.
 *
 * O Zapp recebe o telefone na rota
 * `?view=inbox&telefone=<numero>&origem=<sistema>&ref=<id>&texto=<mensagem>`
 * (Zapp_Web_V2, src/hooks/system/useDeepLinkTelefone.ts).
 */

/**
 * Endereco do Zapp em producao. `zapp-web-v2.vercel.app` responde 503
 * `DEPLOYMENT_PAUSED`; o dominio vivo e `app.zappweb.app.br`. `VITE_ZAPP_URL`
 * sobrepoe (homologacao ou dominio proprio).
 */
const ZAPP_URL_PADRAO = 'https://app.zappweb.app.br';

/** Teto do texto na URL; o Zapp tambem corta em 2000. */
const TEXTO_MAX = 2000;

export const zappBaseUrl = (): string => {
  const configurado = String(import.meta.env?.VITE_ZAPP_URL ?? '').trim();
  let base = configurado || ZAPP_URL_PADRAO;
  // Corta as barras do fim sem regex: `/\/+$/` cai no guard sonarjs/super-linear-regex.
  while (base.endsWith('/')) base = base.slice(0, -1);
  return base;
};

/**
 * Chave de telefone que o Zapp usa (`55` + DDD + numero, so digitos), ou `null`
 * quando o cadastro nao traz um telefone brasileiro completo — fixo com 10
 * digitos ou celular com 11, com ou sem o 55 na frente.
 */
export const normalizarTelefoneZapp = (raw?: string | null): string | null => {
  const digitos = (raw ?? '').replace(/\D/g, '');
  if (digitos.length < 10) return null;
  const semPais = digitos.startsWith('55') && digitos.length > 11 ? digitos.slice(2) : digitos;
  if (semPais.length < 10 || semPais.length > 11) return null;
  return `55${semPais}`;
};

/**
 * URL que abre no Zapp a conversa do telefone informado, ou `null` quando o
 * numero esta incompleto (quem chama deixa de oferecer o link nesse caso).
 *
 * `ref` identifica o registro de origem no Singu (id do contato ou da empresa)
 * e `texto` ja deixa a mensagem no input.
 */
export const buildZappConversaUrl = (
  telefone: string | null | undefined,
  opcoes: { texto?: string | null; ref?: string | null } = {},
): string | null => {
  const numero = normalizarTelefoneZapp(telefone);
  if (!numero) return null;
  const params = new URLSearchParams({ view: 'inbox', telefone: numero, origem: 'singu' });
  if (opcoes.ref) params.set('ref', opcoes.ref);
  const texto = (opcoes.texto ?? '').trim();
  if (texto) params.set('texto', texto.slice(0, TEXTO_MAX));
  return `${zappBaseUrl()}/?${params.toString()}`;
};
