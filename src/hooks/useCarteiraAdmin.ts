import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

export type AcaoCarteira =
  | { acao: 'transferir_carteira'; de_vendedor_id: number; para_vendedor_id: number; company_ids?: string[]; confirmar_carteira_inteira?: boolean }
  | { acao: 'vincular_sdr_closer'; sdr_id: number; sdr_nome: string; closer_id: number; closer_nome: string }
  | { acao: 'encerrar_vinculo_sdr_closer'; sdr_id: number; closer_id: number }
  | { acao: 'criar_grupo_economico'; nome: string; tipo?: string; descricao?: string };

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

export function validarGrupoNovo(nome: string): string | null {
  const n = nome.trim();
  if (n.length < 2) return 'Informe o nome do grupo (ao menos 2 caracteres).';
  if (n.length > 120) return 'O nome pode ter no máximo 120 caracteres.';
  return null;
}

async function mensagemDaEdge(error: unknown): Promise<string> {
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
    },
    onError: (e) => {
      logger.error('[carteira-admin] falha', e);
      toast.error(e instanceof Error ? e.message : 'Não foi possível concluir a operação.');
    },
  });
}
