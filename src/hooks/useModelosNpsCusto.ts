import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';
import { buscarNomes, mensagemDeErro } from '@/hooks/useAgendaDocumentos';
import { parseNota, parseTokens, validarCusto, validarNps } from '@/hooks/agendaDocumentosRegras';

const isObj = (v: unknown): v is Record<string, unknown> => v !== null && typeof v === 'object' && !Array.isArray(v);

// ---------- Modelos de mensagem ----------
export function useModelosMensagem() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['agenda-docs', 'modelos'],
    enabled: !!user,
    staleTime: 5 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('message_templates')
        .select('id, name, channel, category').eq('is_active', true).order('name').limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export interface ModeloAplicado { canal: string; assunto: string | null; corpo: string }

export function useAplicarModelo() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: { modeloId: string; empresaId: string; contatoId: string }): Promise<ModeloAplicado> => {
      if (!i.modeloId) throw new ErroDeRegra('Escolha o modelo de mensagem.');
      const r = await supabase.rpc('apply_template', {
        p_template_id: i.modeloId, p_company_id: i.empresaId || undefined, p_contact_id: i.contatoId || undefined,
      });
      if (r.error) throw new Error(r.error.message);
      const d = r.data;
      if (!isObj(d) || d.success !== true || typeof d.body !== 'string') {
        throw new ErroDeRegra(isObj(d) && typeof d.error === 'string' ? d.error : 'Não foi possível aplicar o modelo.');
      }
      return { canal: typeof d.channel === 'string' ? d.channel : '', assunto: typeof d.subject === 'string' ? d.subject : null, corpo: d.body };
    },
    onSuccess: () => { void qc.invalidateQueries({ queryKey: ['agenda-docs', 'modelos'] }); },
    onError: (e) => { logger.error('[agenda-docs] falha ao aplicar modelo', e); toast.error(mensagemDeErro(e, 'Não foi possível aplicar o modelo.')); },
  });
}

// ---------- Número de proposta ----------
export function useReservarNumeroProposta() {
  return useMutation({
    mutationFn: async (): Promise<string> => {
      const r = await supabase.rpc('generate_proposal_number');
      if (r.error) throw new Error(r.error.message);
      if (typeof r.data !== 'string' || r.data === '') throw new ErroDeRegra('O sistema não devolveu um número de proposta.');
      return r.data;
    },
    onError: (e) => { logger.error('[agenda-docs] falha ao gerar número de proposta', e); toast.error(mensagemDeErro(e, 'Não foi possível gerar o número da proposta.')); },
  });
}

// ---------- NPS ----------
export function useNpsPendentes() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['agenda-docs', 'nps', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('nps_surveys')
        .select('id, company_id, contact_id, sent_at').is('score', null).order('sent_at', { ascending: false }).limit(50);
      if (error) throw error;
      const rows = data ?? [];
      const nomes = await buscarNomes(
        rows.flatMap((r) => (r.company_id ? [r.company_id] : [])),
        rows.flatMap((r) => (r.contact_id ? [r.contact_id] : [])),
      );
      return rows.map((r) => ({
        id: r.id, enviadaEm: r.sent_at,
        empresa: r.company_id ? nomes[r.company_id] ?? null : null,
        contato: r.contact_id ? nomes[r.contact_id] ?? null : null,
      }));
    },
  });
}

export function useRegistrarNps() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: { pesquisaId: string; nota: string; comentario: string }) => {
      const erro = validarNps(i);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('record_nps_response', {
        p_survey_id: i.pesquisaId, p_score: parseNota(i.nota) as number, p_feedback: i.comentario.trim() || undefined,
      });
      if (r.error) throw new Error(r.error.message);
      if (r.data !== true) throw new ErroDeRegra('Esta pesquisa já foi respondida ou não foi encontrada.');
    },
    onSuccess: () => { toast.success('Resposta de NPS registrada.'); void qc.invalidateQueries({ queryKey: ['agenda-docs', 'nps'] }); },
    onError: (e) => { logger.error('[agenda-docs] falha ao registrar NPS', e); toast.error(mensagemDeErro(e, 'Não foi possível registrar a resposta.')); },
  });
}

// ---------- Custo de IA ----------
export function useModelosIa() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['agenda-docs', 'modelos-ia'],
    enabled: !!user,
    staleTime: 10 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('model_pricing_v2')
        .select('model, provider, input_cost_per_1m, output_cost_per_1m').order('provider').order('model').limit(300);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export interface CustoEstimado { modelo: string; entradaUsd: number; saidaUsd: number; totalUsd: number; totalBrl: number }

export function useEstimarCusto() {
  return useMutation({
    mutationFn: async (i: { modelo: string; entrada: string; saida: string }): Promise<CustoEstimado> => {
      const erro = validarCusto(i);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('estimate_cost', {
        p_model: i.modelo, p_input_tokens: parseTokens(i.entrada) as number, p_output_tokens: parseTokens(i.saida) as number,
      });
      if (r.error) throw new Error(r.error.message);
      const linha = r.data?.[0];
      if (!linha) throw new ErroDeRegra('Este modelo não tem preço cadastrado.');
      return {
        modelo: linha.model, entradaUsd: linha.input_cost ?? 0, saidaUsd: linha.output_cost ?? 0,
        totalUsd: linha.total_cost ?? 0, totalBrl: linha.total_cost_brl ?? 0,
      };
    },
    onError: (e) => { logger.error('[agenda-docs] falha ao estimar custo', e); toast.error(mensagemDeErro(e, 'Não foi possível estimar o custo.')); },
  });
}
