import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';
import { paraIsoLocal } from '@/hooks/useMeuDia';
import {
  parseTamanho, validarAtividade, validarDocumento, validarEvento, validarNotificacao,
  type AtividadeInput, type DocumentoInput, type EventoInput, type NotificacaoInput,
} from '@/hooks/agendaDocumentosRegras';

const isObj = (v: unknown): v is Record<string, unknown> => v !== null && typeof v === 'object' && !Array.isArray(v);

export function mensagemDeErro(e: unknown, padrao: string): string {
  return e instanceof ErroDeRegra ? e.message : padrao;
}

/** Nomes de empresas e contatos para exibir no lugar dos ids. */
export async function buscarNomes(empresaIds: string[], contatoIds: string[]): Promise<Record<string, string>> {
  const nomes: Record<string, string> = {};
  const emp = Array.from(new Set(empresaIds));
  const con = Array.from(new Set(contatoIds));
  if (emp.length > 0) {
    const { data } = await supabase.from('companies').select('id, nome_crm').in('id', emp);
    for (const c of data ?? []) nomes[c.id] = c.nome_crm;
  }
  if (con.length > 0) {
    const { data } = await supabase.from('contacts').select('id, first_name, last_name').in('id', con);
    for (const c of data ?? []) nomes[c.id] = `${c.first_name ?? ''} ${c.last_name ?? ''}`.trim() || 'Contato sem nome';
  }
  return nomes;
}

// ---------- Compromissos ----------
export function useEventosProximos() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['agenda-docs', 'eventos', user?.id],
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      const desde = new Date(Date.now() - 24 * 3_600_000).toISOString();
      const { data, error } = await supabase.from('calendar_events')
        .select('id, title, event_type, start_time, end_time, location, status, company_id')
        .eq('user_id', user.id).gte('start_time', desde).order('start_time').limit(50);
      if (error) throw error;
      const rows = data ?? [];
      const nomes = await buscarNomes(rows.flatMap((r) => (r.company_id ? [r.company_id] : [])), []);
      return rows.map((r) => ({ ...r, empresa: r.company_id ? nomes[r.company_id] ?? null : null }));
    },
  });
}

export function useCriarEvento() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: EventoInput & { empresaId: string }) => {
      if (!user) throw new ErroDeRegra('Faça login para criar compromissos.');
      const erro = validarEvento(i);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('create_calendar_event', {
        p_title: i.titulo.trim(), p_start_time: paraIsoLocal(i.inicio) as string, p_user_id: user.id,
        p_end_time: i.fim ? (paraIsoLocal(i.fim) as string) : undefined,
        p_company_id: i.empresaId || undefined, p_event_type: i.tipo,
        p_description: i.descricao.trim() || undefined, p_location: i.local.trim() || undefined,
      });
      if (r.error) throw new Error(r.error.message);
      if (isObj(r.data) && r.data.success === false) throw new ErroDeRegra('Não foi possível criar o compromisso.');
    },
    onSuccess: () => { toast.success('Compromisso criado.'); void qc.invalidateQueries({ queryKey: ['agenda-docs', 'eventos'] }); },
    onError: (e) => { logger.error('[agenda-docs] falha ao criar compromisso', e); toast.error(mensagemDeErro(e, 'Não foi possível criar o compromisso.')); },
  });
}

// ---------- Alertas e avisos ----------
export function useResolverAlerta() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (alertaId: string) => {
      const r = await supabase.rpc('resolve_alert', { p_alert_id: alertaId });
      if (r.error) throw new Error(r.error.message);
      if (isObj(r.data) && r.data.success === false) {
        throw new ErroDeRegra(typeof r.data.message === 'string' ? r.data.message : 'Alerta não encontrado ou já resolvido.');
      }
    },
    onSuccess: () => { toast.success('Alerta resolvido.'); void qc.invalidateQueries({ queryKey: ['alertas-pendentes'] }); },
    onError: (e) => { logger.error('[agenda-docs] falha ao resolver alerta', e); toast.error(mensagemDeErro(e, 'Não foi possível resolver o alerta.')); },
  });
}

export function useCriarAviso() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: NotificacaoInput) => {
      if (!user) throw new ErroDeRegra('Faça login para criar avisos.');
      const erro = validarNotificacao(i);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('create_notification', {
        p_user_id: user.id, p_type: i.tipo, p_title: i.titulo.trim(),
        p_message: i.mensagem.trim() || undefined, p_action_url: i.link.trim() || undefined,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => { toast.success('Aviso criado na sua central de notificações.'); void qc.invalidateQueries({ queryKey: ['notifications'] }); },
    onError: (e) => { logger.error('[agenda-docs] falha ao criar aviso', e); toast.error(mensagemDeErro(e, 'Não foi possível criar o aviso.')); },
  });
}

// ---------- Documentos por link ----------
export function useDocumentosRecentes() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['agenda-docs', 'documentos', user?.id],
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase.from('documents')
        .select('id, entity_type, entity_id, file_name, file_url, file_type, file_size, description, created_at')
        .eq('user_id', user.id).order('created_at', { ascending: false }).limit(50);
      if (error) throw error;
      const rows = data ?? [];
      const nomes = await buscarNomes(
        rows.filter((r) => r.entity_type === 'company').map((r) => r.entity_id),
        rows.filter((r) => r.entity_type === 'contact').map((r) => r.entity_id),
      );
      return rows.map((r) => ({ ...r, entidade: nomes[r.entity_id] ?? null }));
    },
  });
}

export function useAnexarDocumento() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: DocumentoInput) => {
      if (!user) throw new ErroDeRegra('Faça login para anexar documentos.');
      const erro = validarDocumento(i);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('attach_document', {
        p_entity_type: i.tipoEntidade, p_entity_id: i.entidadeId, p_file_name: i.nome.trim(), p_file_url: i.url.trim(),
        p_file_type: i.tipoArquivo, p_file_size: parseTamanho(i.tamanho) ?? undefined,
        p_description: i.descricao.trim() || undefined, p_user_id: user.id,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => {
      toast.success('Documento anexado.');
      void qc.invalidateQueries({ queryKey: ['agenda-docs', 'documentos'] });
      void qc.invalidateQueries({ queryKey: ['documents'] });
    },
    onError: (e) => { logger.error('[agenda-docs] falha ao anexar documento', e); toast.error(mensagemDeErro(e, 'Não foi possível anexar o documento.')); },
  });
}

export function useRemoverDocumento() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (documentoId: string) => {
      if (!user) throw new ErroDeRegra('Faça login para remover documentos.');
      const r = await supabase.rpc('remove_document', { p_document_id: documentoId, p_user_id: user.id });
      if (r.error) throw new Error(r.error.message);
      if (r.data !== true) throw new ErroDeRegra('Documento não encontrado ou já removido.');
    },
    onSuccess: () => {
      toast.success('Documento removido.');
      void qc.invalidateQueries({ queryKey: ['agenda-docs', 'documentos'] });
      void qc.invalidateQueries({ queryKey: ['documents'] });
    },
    onError: (e) => { logger.error('[agenda-docs] falha ao remover documento', e); toast.error(mensagemDeErro(e, 'Não foi possível remover o documento.')); },
  });
}

// ---------- Atividade manual ----------
export function useRegistrarAtividade() {
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (i: AtividadeInput) => {
      if (!user) throw new ErroDeRegra('Faça login para registrar atividades.');
      const erro = validarAtividade(i);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('log_activity', {
        p_type: i.tipo, p_description: i.descricao.trim(), p_user_id: user.id,
        p_company_id: i.empresaId || undefined, p_contact_id: i.contatoId || undefined,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => toast.success('Atividade registrada no histórico.'),
    onError: (e) => { logger.error('[agenda-docs] falha ao registrar atividade', e); toast.error(mensagemDeErro(e, 'Não foi possível registrar a atividade.')); },
  });
}
