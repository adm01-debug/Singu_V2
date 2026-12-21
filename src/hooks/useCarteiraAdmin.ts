import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

export type AcaoCarteira =
  | { acao: 'transferir_carteira'; de_vendedor_id: number; para_vendedor_id: number; company_ids?: string[]; confirmar_carteira_inteira?: boolean }
  | { acao: 'vincular_sdr_closer'; sdr_id: number; sdr_nome: string; closer_id: number; closer_nome: string }
  | { acao: 'encerrar_vinculo_sdr_closer'; sdr_id: number; closer_id: number }
  | { acao: 'criar_grupo_economico'; nome: string; tipo: TipoGrupo; descricao?: string }
  | { acao: 'criar_campo_personalizado'; entidade: EntidadeCampo; nome_campo: string; rotulo: string; tipo: TipoCampo; opcoes?: string[]; obrigatorio?: boolean }
  | { acao: 'criar_modelo_mensagem'; nome: string; conteudo: string; tipo: TipoModelo }
  | { acao: 'materializar_empresas_sem_cadastro' };

export const TIPOS_GRUPO = {
  HOLDING: 'Holding', COOPERATIVA_CREDITO: 'Cooperativa de crédito', COOPERATIVA_AGRO: 'Cooperativa agro', REDE_FRANQUIAS: 'Rede de franquias',
  GRUPO_FAMILIAR: 'Grupo familiar', GRUPO_EMPRESARIAL: 'Grupo empresarial', MATRIZ_FILIAIS: 'Matriz e filiais',
} as const;
export type TipoGrupo = keyof typeof TIPOS_GRUPO;

export type EntidadeCampo = 'company' | 'contact' | 'deal' | 'proposal';
export type TipoCampo = 'text' | 'number' | 'date' | 'boolean' | 'select' | 'multiselect' | 'url' | 'email' | 'phone';
export type TipoModelo = 'whatsapp' | 'email' | 'call' | 'meeting' | 'note';

const NOME_TECNICO = /^[a-z][a-z0-9_]{1,39}$/;

/** Espelha a edge: nome técnico em minúsculas; campos de seleção pedem 2+ opções; demais não aceitam opções. */
export function validarCampoPersonalizado(nomeCampo: string, rotulo: string, tipo: TipoCampo, opcoes: string[]): string | null {
  if (!NOME_TECNICO.test(nomeCampo.trim())) return 'Nome técnico: minúsculas, números e _ (2 a 40 caracteres, começando por letra).';
  if (rotulo.trim().length < 2 || rotulo.trim().length > 80) return 'O rótulo do campo precisa ter de 2 a 80 caracteres.';
  const comLista = tipo === 'select' || tipo === 'multiselect';
  if (opcoes.length > 30 || opcoes.some((o) => o.length > 60)) return 'Use no máximo 30 opções, de até 60 caracteres cada.';
  if (comLista && opcoes.length < 2) return 'Campos de seleção precisam de ao menos 2 opções.';
  if (!comLista && opcoes.length > 0) return 'Opções só valem para campos de seleção.';
  return null;
}

export function validarModeloMensagem(nome: string, conteudo: string): string | null {
  if (nome.trim().length < 2 || nome.trim().length > 120) return 'O nome do modelo precisa ter de 2 a 120 caracteres.';
  if (conteudo.trim().length < 5) return 'O texto do modelo precisa de ao menos 5 caracteres.';
  if (conteudo.trim().length > 4000) return 'O texto pode ter no máximo 4000 caracteres.';
  return null;
}

/** "A, B ;C" -> ["A","B","C"] sem vazios nem repetidos. */
export function separarOpcoes(texto: string): string[] {
  return [...new Set(texto.split(/[,;\n]/).map((o) => o.trim()).filter(Boolean))];
}

/** Regra de negócio (espelha a edge): vendedores diferentes; carteira inteira só com confirmação explícita. */
export function validarTransferencia(de: string, para: string, carteiraInteira: boolean, confirmou: boolean): string | null {
  if (!de || !para) return 'Escolha o vendedor de origem e o de destino.';
  if (de === para) return 'Origem e destino precisam ser vendedores diferentes.';
  if (carteiraInteira && !confirmou) return 'Marque a confirmação para transferir a carteira inteira.';
  return null;
}

export function validarVinculo(sdr: string, closer: string): string | null {
  if (!sdr || !closer) return 'Escolha o SDR e o closer.';
  if (sdr === closer) return 'SDR e closer precisam ser pessoas diferentes.';
  return null;
}

export function validarGrupoNovo(nome: string, tipo: string): string | null {
  const n = nome.trim();
  if (!(tipo in TIPOS_GRUPO)) return 'Escolha o tipo do grupo.';
  if (n.length < 2) return 'Informe o nome do grupo (ao menos 2 caracteres).';
  if (n.length > 120) return 'O nome pode ter no máximo 120 caracteres.';
  return null;
}

export async function mensagemDaEdge(error: unknown): Promise<string> {
  const ctx = (error as { context?: Response } | null)?.context;
  if (ctx && typeof ctx.json === 'function') {
    try {
      const corpo = (await ctx.json()) as { error?: string };
      if (corpo.error) return corpo.error;
    } catch { /* corpo não é JSON: cai na mensagem padrão */ }
  }
  return error instanceof Error ? error.message : 'Não foi possível concluir a operação.';
}

export function useVinculosSdrCloser() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['sdr-closer-vinculos', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('sdr_closer_assignments')
        .select('id, sdr_id, sdr_nome, closer_id, closer_nome, data_inicio').eq('ativo', true).order('sdr_nome').limit(500);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useAcaoCarteira(sucesso: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (acao: AcaoCarteira) => {
      const { error } = await supabase.functions.invoke('carteira-admin', { body: acao });
      if (error) throw new Error(await mensagemDaEdge(error));
    },
    onSuccess: () => {
      toast.success(sucesso);
      void qc.invalidateQueries({ queryKey: ['sdr-closer-vinculos'] });
      void qc.invalidateQueries({ queryKey: ['grupos-economicos-lista'] });
      void qc.invalidateQueries({ queryKey: ['companies'] });
      void qc.invalidateQueries({ queryKey: ['custom-fields-admin'] });
      void qc.invalidateQueries({ queryKey: ['modelos-mensagem-admin'] });
    },
    onError: (e) => {
      logger.error('[carteira-admin] falha', e);
      toast.error(e instanceof Error ? e.message : 'Não foi possível concluir a operação.');
    },
  });
}

export function useCamposEModelos() {
  const { user } = useAuth();
  const campos = useQuery({
    queryKey: ['custom-fields-admin', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('custom_fields')
        .select('id, entity_type, field_name, field_label, field_type, is_required').order('created_at', { ascending: false }).limit(100);
      if (error) throw error;
      return data ?? [];
    },
  });
  const modelos = useQuery({
    queryKey: ['modelos-mensagem-admin', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('interaction_templates')
        .select('id, name, type, is_public').eq('is_public', true).order('created_at', { ascending: false }).limit(100);
      if (error) throw error;
      return data ?? [];
    },
  });
  return { campos, modelos };
}
