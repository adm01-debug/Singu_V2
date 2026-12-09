import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import type { Json } from '@/integrations/supabase/types';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import { ErroDeRegra } from '@/lib/erroDeRegra';

export const LIMITES_WEBHOOK = { nome: 100, url: 2048, eventos: 20, evento: 64, segredoMin: 16, segredoMax: 256, cabecalhos: 10, valorCabecalho: 500 } as const;

/** Cabeçalhos que o transporte HTTP controla: aceitá-los quebraria ou falsificaria a entrega. */
const CABECALHOS_PROIBIDOS = ['host', 'content-length', 'transfer-encoding', 'connection', 'content-type'];

const EVENTO_VALIDO = /^[a-z][a-z0-9_]*(\.[a-z0-9_*]+)*$/;
const CABECALHO_VALIDO = /^[A-Za-z0-9-]+$/;

/** Eventos em minúsculas, sem vazios nem repetidos. */
export function normalizarEventos(eventos: string[]): string[] {
  return Array.from(new Set(eventos.map((e) => e.trim().toLowerCase()).filter(Boolean)));
}

function hostInterno(host: string): boolean {
  const h = host.toLowerCase().replace(/^\[|\]$/g, '');
  if (h === 'localhost' || h.endsWith('.localhost') || h.endsWith('.local') || h.endsWith('.internal')) return true;
  if (h === '::1' || h === '::' || /^f[cd][0-9a-f]{2}:/.test(h) || h.startsWith('fe80:')) return true;
  const m = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(h);
  if (!m) return false;
  const [a, b] = [Number(m[1]), Number(m[2])];
  return a === 10 || a === 127 || a === 0 || (a === 169 && b === 254) || (a === 172 && b >= 16 && b <= 31) || (a === 192 && b === 168);
}

/** O banco guarda qualquer texto como URL; a regra de entrega segura (https, endereço público) fica aqui. */
export function validarUrlWebhook(url: string): string | null {
  const u = url.trim();
  if (!u) return 'Informe a URL de destino.';
  if (u.length > LIMITES_WEBHOOK.url) return `A URL pode ter até ${LIMITES_WEBHOOK.url} caracteres.`;
  let parsed: URL;
  try {
    parsed = new URL(u);
  } catch {
    return 'URL inválida. Exemplo: https://exemplo.com.br/webhook.';
  }
  if (parsed.protocol !== 'https:') return 'Use uma URL https:// (conexão segura).';
  if (parsed.username || parsed.password) return 'Não coloque usuário e senha na URL; use cabeçalhos ou o segredo.';
  if (hostInterno(parsed.hostname)) return 'A URL precisa ser um endereço público, não interno ou local.';
  if (!parsed.hostname.includes('.') && !parsed.hostname.includes(':')) return 'Informe um domínio completo.';
  return null;
}

export function validarEventos(eventos: string[]): string | null {
  const lista = normalizarEventos(eventos);
  if (lista.length === 0) return 'Informe pelo menos um evento.';
  if (lista.length > LIMITES_WEBHOOK.eventos) return `Use no máximo ${LIMITES_WEBHOOK.eventos} eventos.`;
  const ruim = lista.find((e) => e.length > LIMITES_WEBHOOK.evento || !EVENTO_VALIDO.test(e));
  if (ruim) return `Evento inválido: "${ruim}". Use letras minúsculas, números e _ separados por ponto, como contact.created.`;
  return null;
}

export function validarSegredo(segredo: string): string | null {
  const s = segredo.trim();
  if (!s) return null;
  if (s.length < LIMITES_WEBHOOK.segredoMin) return `O segredo precisa ter pelo menos ${LIMITES_WEBHOOK.segredoMin} caracteres.`;
  if (s.length > LIMITES_WEBHOOK.segredoMax) return `O segredo pode ter até ${LIMITES_WEBHOOK.segredoMax} caracteres.`;
  return null;
}

/** Lê cabeçalhos no formato "Nome: valor", um por linha. Lança ErroDeRegra com a linha problemática. */
export function lerCabecalhos(texto: string): Record<string, string> {
  const linhas = texto.split('\n').map((l) => l.trim()).filter(Boolean);
  if (linhas.length > LIMITES_WEBHOOK.cabecalhos) throw new ErroDeRegra(`Use no máximo ${LIMITES_WEBHOOK.cabecalhos} cabeçalhos.`);
  const out: Record<string, string> = {};
  for (const linha of linhas) {
    const i = linha.indexOf(':');
    const nome = i > 0 ? linha.slice(0, i).trim() : '';
    const valor = i > 0 ? linha.slice(i + 1).trim() : '';
    if (!nome || !valor) throw new ErroDeRegra(`Cabeçalho inválido: "${linha}". Use o formato Nome: valor.`);
    if (!CABECALHO_VALIDO.test(nome)) throw new ErroDeRegra(`Nome de cabeçalho inválido: "${nome}".`);
    if (CABECALHOS_PROIBIDOS.includes(nome.toLowerCase())) throw new ErroDeRegra(`O cabeçalho ${nome} é controlado pelo sistema.`);
    if (valor.length > LIMITES_WEBHOOK.valorCabecalho) throw new ErroDeRegra(`O valor do cabeçalho ${nome} é longo demais.`);
    if (Object.keys(out).some((k) => k.toLowerCase() === nome.toLowerCase())) throw new ErroDeRegra(`Cabeçalho repetido: ${nome}.`);
    out[nome] = valor;
  }
  return out;
}

export interface WebhookInput { nome: string; url: string; eventos: string[]; segredo: string; cabecalhos: string }

/** Valida tudo e devolve os cabeçalhos já lidos; lança ErroDeRegra no primeiro problema. */
export function validarWebhook(i: WebhookInput): Record<string, string> {
  const nome = i.nome.trim();
  if (nome.length < 3) throw new ErroDeRegra('Dê um nome ao webhook (mínimo 3 letras).');
  if (nome.length > LIMITES_WEBHOOK.nome) throw new ErroDeRegra(`O nome pode ter até ${LIMITES_WEBHOOK.nome} caracteres.`);
  const erro = validarUrlWebhook(i.url) ?? validarEventos(i.eventos) ?? validarSegredo(i.segredo);
  if (erro) throw new ErroDeRegra(erro);
  return lerCabecalhos(i.cabecalhos);
}

/** Mostra só domínio e caminho: a query string de URLs de webhook costuma carregar token. */
export function urlResumida(url: string): string {
  try {
    const u = new URL(url);
    return `${u.host}${u.pathname === '/' ? '' : u.pathname}${u.search ? '?…' : ''}`;
  } catch {
    return 'URL inválida';
  }
}

/** Segredo aleatório de 48 caracteres hexadecimais para assinar as entregas. */
export function gerarSegredo(): string {
  const bytes = new Uint8Array(24);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

function mensagemErroWebhook(e: unknown): string {
  if (e instanceof ErroDeRegra) return e.message;
  const code = typeof e === 'object' && e !== null ? (e as { code?: string }).code : undefined;
  if (code === '42501') return 'Sem permissão para criar webhook. Administradores precisam de verificação em duas etapas (MFA) ativa.';
  if (code === '23503') return 'Seu perfil de usuário não foi encontrado. Saia e entre novamente.';
  return 'Não foi possível criar o webhook.';
}

/** Colunas sem `secret` nem `headers`: o segredo nunca volta para a tela. */
export interface WebhookResumo {
  id: string;
  name: string;
  url: string;
  events: string[];
  is_active: boolean | null;
  last_triggered_at: string | null;
  failure_count: number | null;
  created_at: string | null;
}

const KEY_WEBHOOKS = ['webhooks-saida'] as const;

export function useWebhooksSaida() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY_WEBHOOKS, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<WebhookResumo[]> => {
      const { data, error } = await supabase
        .from('webhooks')
        .select('id, name, url, events, is_active, last_triggered_at, failure_count, created_at')
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useCriarWebhook(aoCriar?: () => void) {
  const qc = useQueryClient();
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (i: WebhookInput) => {
      const cabecalhos = validarWebhook(i);
      if (!user) throw new ErroDeRegra('Entre na sua conta para criar webhooks.');
      const segredo = i.segredo.trim();
      const { data, error } = await supabase.rpc('create_webhook', {
        p_name: i.nome.trim(),
        p_url: i.url.trim(),
        p_events: normalizarEventos(i.eventos),
        p_secret: segredo || undefined,
        p_headers: cabecalhos as Json,
        p_user_id: user.id,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Webhook criado.');
      void qc.invalidateQueries({ queryKey: KEY_WEBHOOKS });
      aoCriar?.();
    },
    onError: (e) => {
      logger.error('[webhooks] falha ao criar webhook', e);
      toast.error(mensagemErroWebhook(e));
    },
  });
}
