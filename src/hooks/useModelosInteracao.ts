import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import { ErroDeRegra } from '@/lib/erroDeRegra';

/**
 * Tipos que o banco aceita em `interactions.type` (CHECK interactions_type_check) e que fazem
 * sentido para um modelo escrito por pessoa. `system` e `sdr_alert` são internos e ficam de fora.
 * `use_interaction_template` copia o tipo do modelo para a interação: tipo fora da lista estoura o CHECK.
 */
export const TIPOS_MODELO = [
  { value: 'whatsapp', label: 'WhatsApp' },
  { value: 'email', label: 'E-mail' },
  { value: 'call', label: 'Ligação' },
  { value: 'meeting', label: 'Reunião' },
  { value: 'social', label: 'Rede social' },
  { value: 'commercial', label: 'Comercial' },
  { value: 'note', label: 'Anotação' },
] as const;

export type TipoModelo = (typeof TIPOS_MODELO)[number]['value'];

const TIPOS_BANCO = ['whatsapp', 'call', 'email', 'meeting', 'note', 'social', 'system', 'commercial', 'sdr_alert'];

export const LIMITES_MODELO = { nome: 120, assunto: 200, conteudo: 5000, tags: 10, tag: 30 } as const;

export interface ModeloInput {
  nome: string;
  tipo: string;
  assunto: string;
  conteudo: string;
  tags: string[];
}

/** Tags em minúsculas, sem vazias nem repetidas. */
export function normalizarTags(tags: string[]): string[] {
  return Array.from(new Set(tags.map((t) => t.trim().toLowerCase()).filter(Boolean)));
}

/** O banco só exige nome e tipo preenchidos; o resto da regra vive aqui. */
export function validarModelo(i: ModeloInput): string | null {
  const nome = i.nome.trim();
  if (nome.length < 3) return 'Dê um nome ao modelo (mínimo 3 letras).';
  if (nome.length > LIMITES_MODELO.nome) return `O nome pode ter até ${LIMITES_MODELO.nome} caracteres.`;
  if (!TIPOS_MODELO.some((t) => t.value === i.tipo)) return 'Escolha o tipo do modelo.';
  if (i.assunto.trim().length > LIMITES_MODELO.assunto) return `O assunto pode ter até ${LIMITES_MODELO.assunto} caracteres.`;
  const conteudo = i.conteudo.trim();
  if (!conteudo) return 'Escreva o texto do modelo.';
  if (conteudo.length > LIMITES_MODELO.conteudo) return `O texto pode ter até ${LIMITES_MODELO.conteudo} caracteres.`;
  const tags = normalizarTags(i.tags);
  if (tags.length > LIMITES_MODELO.tags) return `Use no máximo ${LIMITES_MODELO.tags} etiquetas.`;
  if (tags.some((t) => t.length > LIMITES_MODELO.tag)) return `Cada etiqueta pode ter até ${LIMITES_MODELO.tag} caracteres.`;
  return null;
}

/** Marcadores `{{x}}` ainda presentes no texto. O banco só troca `{{nome_empresa}}`. */
export function marcadoresPendentes(texto: string): string[] {
  return Array.from(new Set(texto.match(/\{\{\s*[\w.]+\s*\}\}/g) ?? []));
}

/** `COALESCE(p_custom_notes, conteúdo)` no banco: string vazia NÃO cai no conteúdo do modelo, então enviamos undefined. */
export function notasParaRpc(notas: string): string | undefined {
  const t = notas.trim();
  return t ? t : undefined;
}

export interface RegistroInput {
  tipoModelo: string;
  conteudoModelo: string | null;
  companyId: string;
  contactId: string;
  notas: string;
}

/**
 * Espelha a regra de `use_interaction_template` + CHECKs de `interactions`. O banco aceitaria só o
 * contato (chk_interaction_target), mas a RPC tipada exige `p_company_id`, então a empresa é obrigatória aqui.
 */
export function validarRegistroInteracao(i: RegistroInput): string | null {
  if (!i.companyId) return 'Escolha a empresa da interação.';
  if (!TIPOS_BANCO.includes(i.tipoModelo)) return 'Este modelo tem um tipo que não pode virar interação. Edite o tipo do modelo.';
  const notas = notasParaRpc(i.notas);
  if (notas && notas.length > LIMITES_MODELO.conteudo) return `As observações podem ter até ${LIMITES_MODELO.conteudo} caracteres.`;
  if (!notas && !(i.conteudoModelo ?? '').trim()) return 'O modelo está sem texto: escreva as observações da interação.';
  return null;
}

const MENSAGENS_PG: Record<string, string> = {
  '42501': 'Sem permissão para esta ação. Só é possível usar empresas da sua carteira e criar modelos em seu nome.',
  '23503': 'Seu perfil de usuário não foi encontrado. Saia e entre novamente.',
  '23514': 'Algum dado não é aceito pelo sistema. Confira o tipo e os campos obrigatórios.',
};

/** Converte erro do banco em frase para o usuário, sem vazar texto técnico. */
export function mensagemErroModelo(e: unknown, padrao: string): string {
  if (e instanceof ErroDeRegra) return e.message;
  if (typeof e === 'object' && e !== null) {
    const { code, message } = e as { code?: string; message?: string };
    if (code && MENSAGENS_PG[code]) return MENSAGENS_PG[code];
    if (message?.includes('Template não encontrado')) return 'Modelo não encontrado. Atualize a lista.';
  }
  return padrao;
}

export interface ModeloInteracao {
  id: string;
  name: string;
  type: string;
  subject: string | null;
  content: string | null;
  tags: string[] | null;
  is_public: boolean | null;
  user_id: string | null;
  usage_count: number | null;
  created_at: string | null;
}

export interface EmpresaOpcao { id: string; nome_crm: string; nome_fantasia: string | null }
export interface ContatoOpcao { id: string; full_name: string | null }

const KEY_MODELOS = ['modelos-interacao'] as const;

export function useModelosInteracao() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...KEY_MODELOS, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<ModeloInteracao[]> => {
      const { data, error } = await supabase
        .from('interaction_templates')
        .select('id, name, type, subject, content, tags, is_public, user_id, usage_count, created_at')
        .order('usage_count', { ascending: false, nullsFirst: false })
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** `assert_company_access` só libera empresas cujo dono é o usuário: a lista já vem filtrada assim. */
export function useEmpresasDaCarteira(enabled: boolean) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['modelos-empresas-carteira', user?.id],
    enabled: enabled && !!user,
    staleTime: 5 * 60_000,
    queryFn: async (): Promise<EmpresaOpcao[]> => {
      const { data, error } = await supabase
        .from('companies')
        .select('id, nome_crm, nome_fantasia')
        .eq('user_id', user?.id ?? '')
        .is('deleted_at', null)
        .order('nome_crm')
        .limit(500);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useContatosDaEmpresa(companyId: string) {
  return useQuery({
    queryKey: ['modelos-contatos-empresa', companyId],
    enabled: !!companyId,
    staleTime: 5 * 60_000,
    queryFn: async (): Promise<ContatoOpcao[]> => {
      const { data, error } = await supabase
        .from('contacts')
        .select('id, full_name')
        .eq('company_id', companyId)
        .is('deleted_at', null)
        .order('full_name')
        .limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useCriarModeloInteracao(aoCriar?: () => void) {
  const qc = useQueryClient();
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (i: ModeloInput & { publico: boolean }) => {
      const erro = validarModelo(i);
      if (erro) throw new ErroDeRegra(erro);
      if (!user) throw new ErroDeRegra('Entre na sua conta para criar modelos.');
      const assunto = i.assunto.trim();
      const { data, error } = await supabase.rpc('create_interaction_template', {
        p_name: i.nome.trim(),
        p_type: i.tipo,
        p_subject: assunto || undefined,
        p_content: i.conteudo.trim(),
        p_tags: normalizarTags(i.tags),
        p_is_public: i.publico,
        p_user_id: user.id,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Modelo criado.');
      void qc.invalidateQueries({ queryKey: KEY_MODELOS });
      aoCriar?.();
    },
    onError: (e) => {
      logger.error('[modelos] falha ao criar modelo', e);
      toast.error(mensagemErroModelo(e, 'Não foi possível criar o modelo.'));
    },
  });
}

/** `use_template`: devolve o texto com `{{nome_empresa}}` trocado e conta o uso do modelo. */
export function useTextoDoModelo() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ modeloId, companyId }: { modeloId: string; companyId: string }): Promise<string> => {
      const { data, error } = await supabase.rpc('use_template', {
        p_template_id: modeloId,
        p_company_id: companyId || undefined,
      });
      if (error) throw error;
      const texto: string | null = data;
      if (!texto) {
        throw new ErroDeRegra('Não foi possível usar este modelo: ele não existe mais, está vazio ou só o autor (ou um admin) pode registrar o uso.');
      }
      return texto;
    },
    onSuccess: () => void qc.invalidateQueries({ queryKey: KEY_MODELOS }),
    onError: (e) => {
      logger.error('[modelos] falha ao preparar texto do modelo', e);
      toast.error(mensagemErroModelo(e, 'Não foi possível preparar o texto do modelo.'));
    },
  });
}

/** `use_interaction_template`: grava uma interação de saída no histórico a partir do modelo. */
export function useRegistrarInteracaoDoModelo(aoRegistrar?: () => void) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: RegistroInput & { modeloId: string }) => {
      const erro = validarRegistroInteracao(i);
      if (erro) throw new ErroDeRegra(erro);
      const { data, error } = await supabase.rpc('use_interaction_template', {
        p_template_id: i.modeloId,
        p_company_id: i.companyId,
        p_contact_id: i.contactId || undefined,
        p_custom_notes: notasParaRpc(i.notas),
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Interação registrada no histórico.');
      void qc.invalidateQueries({ queryKey: KEY_MODELOS });
      void qc.invalidateQueries({ queryKey: ['interactions'] });
      aoRegistrar?.();
    },
    onError: (e) => {
      logger.error('[modelos] falha ao registrar interação do modelo', e);
      toast.error(mensagemErroModelo(e, 'Não foi possível registrar a interação.'));
    },
  });
}
