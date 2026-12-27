import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';
import { MIDIA_VIDEO, motivoRecusaMidia } from '@/lib/fileValidation';

/**
 * Chave PIX do fornecedor (RB-015, DD-43/DD-120). O Singu é o dono da chave e do registro da validação.
 * Toda escrita passa pelas funções do banco (migration 20261207015300), que checam papel, titular = CNPJ,
 * espera de 24 h, gravação da videochamada e dupla checagem. A tela só mostra e chama.
 */

export const BUCKET_GRAVACOES_PIX = 'fornecedor-gravacoes-pix';

export const TIPOS_CHAVE = ['cnpj', 'email', 'telefone', 'aleatoria'] as const;
export type TipoChave = (typeof TIPOS_CHAVE)[number];
export const ROTULO_TIPO: Record<string, string> = {
  cnpj: 'CNPJ',
  cpf: 'CPF',
  email: 'E-mail',
  telefone: 'Telefone',
  aleatoria: 'Chave aleatória',
};

export const PLATAFORMAS = ['google_meet', 'whatsapp_video', 'outro'] as const;
export type Plataforma = (typeof PLATAFORMAS)[number];
export const ROTULO_PLATAFORMA: Record<string, string> = {
  google_meet: 'Google Meet',
  whatsapp_video: 'Vídeo do WhatsApp',
  outro: 'Outra',
};

export const ROTULO_STATUS: Record<string, string> = {
  cadastrada: 'Cadastrada',
  em_validacao: 'Em validação',
  validada: 'Validada',
  bloqueada: 'Bloqueada',
};

const textoOuNulo = z.string().nullable().optional().transform((v) => v ?? null);

const chaveSchema = z.object({
  id: z.string(),
  company_id: z.string(),
  pix_tipo: z.string(),
  pix_chave: z.string(),
  pix_favorecido: textoOuNulo,
  status: z.string(),
  titular_documento: textoOuNulo,
  created_at: z.string(),
  created_by: textoOuNulo,
  liberada_em: textoOuNulo,
  gravacao_url: textoOuNulo,
  gravacao_arquivo: textoOuNulo,
  gravacao_plataforma: textoOuNulo,
  gravacao_realizada_em: textoOuNulo,
  gravacao_registrada_por: textoOuNulo,
  validada_por: textoOuNulo,
  validada_em: textoOuNulo,
  bloqueada_em: textoOuNulo,
  motivo_bloqueio: textoOuNulo,
});
export type ChavePix = z.infer<typeof chaveSchema>;

const historicoSchema = z.object({
  id: z.union([z.number(), z.string()]),
  pix_account_id: z.string(),
  acao: z.string(),
  status_anterior: textoOuNulo,
  status_novo: z.string(),
  detalhes: z.record(z.string(), z.unknown()).catch({}),
  feito_por: textoOuNulo,
  feito_em: z.string(),
});
export type HistoricoChavePix = z.infer<typeof historicoSchema>;

const fichaSchema = z.object({
  pode_ler: z.boolean(),
  pode_cadastrar: z.boolean(),
  pode_registrar_gravacao: z.boolean(),
  pode_validar: z.boolean(),
  usuario_id: textoOuNulo,
  agora: z.string(),
  chaves: z.array(chaveSchema),
  historico: z.array(historicoSchema),
});
export type FichaChavesPix = z.infer<typeof fichaSchema>;

/** A chave pode ser validada por este usuário agora? Espelha a regra do banco para habilitar o botão. */
export function motivoParaNaoValidar(chave: ChavePix, usuarioId: string | null, agora: Date): string | null {
  if (chave.status !== 'em_validacao') return 'Falta registrar a gravação da videochamada.';
  if (usuarioId && (usuarioId === chave.created_by || usuarioId === chave.gravacao_registrada_por)) {
    return 'Quem cadastrou a chave ou registrou a gravação não pode validá-la.';
  }
  if (chave.liberada_em && agora < new Date(chave.liberada_em)) return 'Em espera de 24 h desde o cadastro.';
  return null;
}

const chaveDaFicha = (companyId: string) => ['chaves-pix', companyId] as const;

export function useChavesPix(companyId: string | undefined) {
  return useQuery({
    queryKey: chaveDaFicha(companyId ?? ''),
    enabled: Boolean(companyId),
    queryFn: async (): Promise<FichaChavesPix> => {
      const { data, error } = await supabase.rpc('chave_pix_listar', { p_company_id: companyId ?? '' });
      if (error) throw error;
      return fichaSchema.parse(data);
    },
  });
}

function useAposMudar(companyId: string) {
  const queryClient = useQueryClient();
  return () => queryClient.invalidateQueries({ queryKey: chaveDaFicha(companyId) });
}

export interface NovaChave {
  pixTipo: TipoChave;
  pixChave: string;
  favorecido: string;
  titularDocumento: string;
}

export function useCadastrarChavePix(companyId: string) {
  const aposMudar = useAposMudar(companyId);
  return useMutation({
    mutationFn: async (nova: NovaChave) => {
      const { data, error } = await supabase.rpc('chave_pix_cadastrar', {
        p_company_id: companyId,
        p_pix_tipo: nova.pixTipo,
        p_pix_chave: nova.pixChave,
        p_favorecido: nova.favorecido,
        p_titular_documento: nova.titularDocumento,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: aposMudar,
  });
}

export interface NovaGravacao {
  pixId: string;
  plataforma: Plataforma;
  realizadaEm: string;
  url: string;
  arquivo: File | null;
}

export function useRegistrarGravacaoPix(companyId: string) {
  const aposMudar = useAposMudar(companyId);
  return useMutation({
    mutationFn: async (g: NovaGravacao) => {
      let caminho: string | undefined;
      if (g.arquivo) {
        const recusa = motivoRecusaMidia(g.arquivo, MIDIA_VIDEO);
        if (recusa) throw new Error(recusa);
        const nomeSeguro = g.arquivo.name.replace(/[^\w.-]+/g, '_');
        caminho = `${companyId}/${g.pixId}/${Date.now()}-${nomeSeguro}`;
        const { error: erroEnvio } = await supabase.storage
          .from(BUCKET_GRAVACOES_PIX)
          .upload(caminho, g.arquivo, { upsert: false, contentType: g.arquivo.type || undefined });
        if (erroEnvio) throw erroEnvio;
      }
      const { error } = await supabase.rpc('chave_pix_registrar_gravacao', {
        p_pix_id: g.pixId,
        p_plataforma: g.plataforma,
        p_realizada_em: new Date(g.realizadaEm).toISOString(),
        p_gravacao_url: g.url.trim() || undefined,
        p_gravacao_arquivo: caminho,
      });
      if (error) throw error;
    },
    onSuccess: aposMudar,
  });
}

export function useValidarChavePix(companyId: string) {
  const aposMudar = useAposMudar(companyId);
  return useMutation({
    mutationFn: async (pixId: string) => {
      const { error } = await supabase.rpc('chave_pix_validar', { p_pix_id: pixId });
      if (error) throw error;
    },
    onSuccess: aposMudar,
  });
}

export function useBloquearChavePix(companyId: string) {
  const aposMudar = useAposMudar(companyId);
  return useMutation({
    mutationFn: async ({ pixId, motivo }: { pixId: string; motivo: string }) => {
      const { error } = await supabase.rpc('chave_pix_bloquear', { p_pix_id: pixId, p_motivo: motivo });
      if (error) throw error;
    },
    onSuccess: aposMudar,
  });
}

/** Link temporário (5 min) para assistir à gravação guardada no bucket privado. */
export async function abrirGravacaoPix(caminho: string): Promise<string> {
  const { data, error } = await supabase.storage.from(BUCKET_GRAVACOES_PIX).createSignedUrl(caminho, 300);
  if (error) throw error;
  return data.signedUrl;
}

/** As funções do banco devolvem o motivo da recusa em português: mostra o motivo, não um texto genérico. */
export function mensagemDeErroPix(erro: unknown): string {
  const obj = (erro ?? {}) as { code?: unknown; message?: unknown };
  const codigosDaRegra = ['42501', '22023', '55000', 'P0002', '23505'];
  if (typeof obj.code === 'string' && codigosDaRegra.includes(obj.code) && typeof obj.message === 'string') {
    return obj.message;
  }
  return parseApiError(erro, 'Não foi possível concluir. Tente novamente.');
}
