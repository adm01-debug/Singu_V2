import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';
import type { Json } from '@/integrations/supabase/types';
import {
  lerFiltros, lerObjetoJson, mensagemErroConsole, validarIdentificador, validarLinhas, validarPosicaoInicial,
  validarTabelaPermitida, validarUuid, type Filtros,
} from '@/hooks/consoleDados.regras';

export interface ConsultaConsole { tabela: string; filtros: string; ordem: string; direcao: 'asc' | 'desc'; linhas: string; inicio: string }
export type LinhaConsole = Record<string, unknown>;

/** Tabelas liberadas para o console (get_singu_allowed_tables). */
export function useTabelasPermitidas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['console-dados-tabelas'],
    enabled: !!user,
    staleTime: 10 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_singu_allowed_tables');
      if (error) throw error;
      return [...(data ?? [])].sort();
    },
  });
}

/** Valida o formulário de consulta e devolve os filtros lidos, ou a primeira mensagem de erro. */
export function validarConsulta(c: ConsultaConsole, permitidas: readonly string[]): { filtros: Filtros } | { erro: string } {
  const erro = validarTabelaPermitida(c.tabela, permitidas)
    ?? validarLinhas(c.linhas) ?? validarPosicaoInicial(c.inicio) ?? validarIdentificador(c.ordem, 'Ordenar por');
  if (erro) return { erro };
  return lerFiltros(c.filtros);
}

/** singu_query: lê linhas da tabela, sempre só as do próprio usuário. */
export function useConsultaConsole(consulta: ConsultaConsole | null, permitidas: readonly string[]) {
  const { user } = useAuth();
  const v = consulta ? validarConsulta(consulta, permitidas) : null;
  return useQuery({
    queryKey: ['console-dados', consulta, user?.id],
    enabled: !!consulta && !!user && !!v && 'filtros' in v,
    queryFn: async (): Promise<LinhaConsole[]> => {
      if (!consulta || !user || !v || 'erro' in v) return [];
      const { data, error } = await supabase.rpc('singu_query', {
        p_table: consulta.tabela, p_user_id: user.id, p_filters: v.filtros,
        p_order_by: consulta.ordem.trim(), p_order_dir: consulta.direcao,
        p_limit: Number(consulta.linhas), p_offset: Number(consulta.inicio || 0),
      });
      if (error) throw error;
      return Array.isArray(data) ? (data as LinhaConsole[]) : [];
    },
  });
}

export function useGravacoesConsole(permitidas: readonly string[]) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const refresh = () => { void qc.invalidateQueries({ queryKey: ['console-dados'] }); };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[console-dados] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : mensagemErroConsole(e));
  };
  const base = (tabela: string) => {
    if (!user) throw new ErroDeRegra('Faça login para usar o console.');
    const erro = validarTabelaPermitida(tabela, permitidas);
    if (erro) throw new ErroDeRegra(erro);
    return user.id;
  };

  const inserir = useMutation({
    mutationFn: async ({ tabela, json }: { tabela: string; json: string }) => {
      const uid = base(tabela);
      const lido = lerObjetoJson(json);
      if ('erro' in lido) throw new ErroDeRegra(lido.erro);
      const { data, error } = await supabase.rpc('singu_insert', { p_table: tabela, p_user_id: uid, p_data: lido.dados });
      if (error) throw error;
      return data;
    },
    onSuccess: () => { toast.success('Linha criada.'); refresh(); },
    onError: falha('criar a linha'),
  });

  const atualizar = useMutation({
    mutationFn: async ({ tabela, id, json }: { tabela: string; id: string; json: string }) => {
      const uid = base(tabela);
      const e = validarUuid(id);
      if (e) throw new ErroDeRegra(e);
      const lido = lerObjetoJson(json);
      if ('erro' in lido) throw new ErroDeRegra(lido.erro);
      const { data, error } = await supabase.rpc('singu_update', { p_table: tabela, p_user_id: uid, p_id: id, p_data: lido.dados });
      if (error) throw error;
      if (data === null) throw new ErroDeRegra('Nada foi alterado: a linha não é sua ou os campos informados são protegidos.');
      return data as Json;
    },
    onSuccess: () => { toast.success('Linha atualizada.'); refresh(); },
    onError: falha('atualizar a linha'),
  });

  const excluir = useMutation({
    mutationFn: async ({ tabela, id }: { tabela: string; id: string }) => {
      const uid = base(tabela);
      const e = validarUuid(id);
      if (e) throw new ErroDeRegra(e);
      const { data, error } = await supabase.rpc('singu_delete', { p_table: tabela, p_user_id: uid, p_id: id });
      if (error) throw error;
      if (!data) throw new ErroDeRegra('Nenhuma linha foi apagada: ela não existe ou não é sua.');
    },
    onSuccess: () => { toast.success('Linha apagada.'); refresh(); },
    onError: falha('apagar a linha'),
  });

  return { inserir, atualizar, excluir };
}
