import { useMutation, useQuery } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { baixarArquivo } from '@/lib/baixarArquivo';
import { logger } from '@/lib/logger';
import { validarExportacao, type Exportacao, type Valores } from '@/hooks/exportacoesCatalogo';
import {
  linhasParaCsv, mensagemDeErroExportacao, nomeDoArquivo, resumoExportacao,
  validarDiasAuditoria, validarQuantidade, validarRegistroAuditoria, validarTabelaAuditoria,
  LIMITE_AUDITORIA_MAXIMO,
} from '@/hooks/exportacoes.regras';

/** Executa uma exportação do catálogo e baixa o arquivo (CSV ou JSON). */
export function useExecutarExportacao() {
  const { user } = useAuth();
  return useMutation({
    mutationFn: async ({ exportacao, valores }: { exportacao: Exportacao; valores: Omit<Valores, 'userId'> }) => {
      if (!user?.id) throw new ErroDeRegra('Faça login para exportar.');
      const completo: Valores = { ...valores, userId: user.id };
      const erro = validarExportacao(exportacao, completo);
      if (erro) throw new ErroDeRegra(erro);
      const { data, error } = await exportacao.executar(completo);
      if (error) throw error;
      const vazio = data === null || data === undefined || (Array.isArray(data) && data.length === 0);
      if (vazio) throw new ErroDeRegra('Nada para exportar com esses filtros.');
      const hoje = new Date();
      if (exportacao.formato === 'json') {
        baixarArquivo(JSON.stringify(data, null, 2), nomeDoArquivo(exportacao.titulo, hoje, 'json'), 'application/json');
        return resumoExportacao(1, 'json');
      }
      const linhas = Array.isArray(data) ? (data as Array<Record<string, unknown>>) : [];
      const csv = linhasParaCsv(linhas);
      if (!csv) throw new ErroDeRegra('Nada para exportar com esses filtros.');
      baixarArquivo(csv, nomeDoArquivo(exportacao.titulo, hoje, 'csv'), 'text/csv');
      return resumoExportacao(linhas.length, 'csv');
    },
    onSuccess: (resumo) => toast.success(resumo),
    onError: (e, { exportacao }) => {
      logger.error(`[exportacoes] falha em ${exportacao.id}`, e);
      toast.error(e instanceof ErroDeRegra ? e.message : mensagemDeErroExportacao(e));
    },
  });
}

// ── Auditoria ───────────────────────────────────────────────────────────────

export interface FiltroAcessos { dias: string; entidade: string; limite: string; somenteMeus: boolean }

/** Quem fez o quê nos dados (get_access_audit_log). `somenteMeus` filtra pelo usuário logado. */
export function useLogDeAcessos(filtro: FiltroAcessos, habilitado: boolean) {
  const { user } = useAuth();
  const erro = validarDiasAuditoria(filtro.dias) ?? validarQuantidade(filtro.limite, LIMITE_AUDITORIA_MAXIMO, 'Linhas');
  const entidade = filtro.entidade.trim();
  const erroEntidade = entidade ? validarTabelaAuditoria(entidade) : null;
  return useQuery({
    queryKey: ['auditoria-acessos', filtro, user?.id],
    enabled: habilitado && !erro && !erroEntidade && !!user?.id,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_access_audit_log', {
        p_days: Number(filtro.dias),
        p_limit: Number(filtro.limite),
        p_entity_type: entidade || undefined,
        p_user_id: filtro.somenteMeus ? user?.id : undefined,
      });
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useResumoAuditoria(dias: string, habilitado: boolean) {
  return useQuery({
    queryKey: ['auditoria-resumo', dias],
    enabled: habilitado && !validarDiasAuditoria(dias),
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_audit_stats', { p_days: Number(dias) });
      if (error) throw error;
      return data ?? [];
    },
  });
}

export interface ConsultaHistorico { tabela: string; registro: string }

/** Histórico de alterações de um registro (get_audit_history). */
export function useHistoricoDoRegistro(consulta: ConsultaHistorico | null) {
  const valida = !!consulta && !validarTabelaAuditoria(consulta.tabela) && !validarRegistroAuditoria(consulta.registro);
  return useQuery({
    queryKey: ['auditoria-historico', consulta],
    enabled: valida,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_audit_history', {
        p_table_name: consulta!.tabela.trim(), p_record_id: consulta!.registro.trim(), p_limit: 50,
      });
      if (error) throw error;
      return data ?? [];
    },
  });
}
