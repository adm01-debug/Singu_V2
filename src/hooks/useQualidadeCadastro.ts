import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import type { Json } from '@/integrations/supabase/types';
import { logger } from '@/lib/logger';
import { parseApiError } from '@/lib/errorMessages';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import {
  montarLoteApelidos,
  validarApelido,
  validarDesativacaoRede,
  validarGoogleMaps,
  validarImportacaoBitrix,
  validarRemocaoTag,
  validarVisita,
  type EntradaGoogleMaps,
  type EntradaVisita,
  type ItemApelido,
  type TipoEntidadeSocial,
} from '@/hooks/qualidadeCadastro.regras';

/** Mensagem de erro pronta para o usuário: regra do front passa direto; o resto é saneado. */
export function mensagemDeErro(erro: unknown, fallback: string): string {
  return erro instanceof ErroDeRegra ? erro.message : parseApiError(erro, fallback);
}

function falhar(contexto: string, fallback: string) {
  return (erro: unknown) => {
    if (!(erro instanceof ErroDeRegra)) logger.error(contexto, erro);
    toast.error(mensagemDeErro(erro, fallback));
  };
}

function lerObjeto(valor: Json | null): Record<string, Json | undefined> {
  return valor && typeof valor === 'object' && !Array.isArray(valor) ? valor : {};
}

function numero(valor: Json | undefined): number {
  return typeof valor === 'number' ? valor : 0;
}

/** Remove caracteres que quebram o filtro `or`/`ilike` do PostgREST. */
export function termoSeguro(termo: string): string {
  return termo.replace(/[%_,()\\]/g, ' ').trim();
}

export interface EmpresaBusca {
  id: string;
  nome_crm: string;
  nome_fantasia: string | null;
  tags_array: string[] | null;
  user_id: string | null;
}

export interface ContatoBusca {
  id: string;
  full_name: string | null;
  apelido: string | null;
}

export function useBuscaEmpresas(termo: string) {
  const limpo = termoSeguro(termo);
  return useQuery({
    queryKey: ['qualidade-cadastro', 'busca-empresas', limpo],
    enabled: limpo.length >= 2,
    staleTime: 30_000,
    queryFn: async (): Promise<EmpresaBusca[]> => {
      const { data, error } = await supabase
        .from('companies')
        .select('id, nome_crm, nome_fantasia, tags_array, user_id')
        .ilike('nome_crm', `%${limpo}%`)
        .order('nome_crm')
        .limit(10);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useBuscaContatos(termo: string) {
  const limpo = termoSeguro(termo);
  return useQuery({
    queryKey: ['qualidade-cadastro', 'busca-contatos', limpo],
    enabled: limpo.length >= 2,
    staleTime: 30_000,
    queryFn: async (): Promise<ContatoBusca[]> => {
      const { data, error } = await supabase
        .from('contacts')
        .select('id, full_name, apelido')
        .is('deleted_at', null)
        .ilike('full_name', `%${limpo}%`)
        .order('full_name')
        .limit(10);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useSalvarApelido() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: { contatoId: string; apelido: string }) => {
      const apelido = validarApelido(entrada.apelido);
      const { data, error } = await supabase.rpc('atualizar_apelido', {
        p_contact_id: entrada.contatoId,
        p_apelido: apelido,
      });
      if (error) throw error;
      const resposta = lerObjeto(data);
      if (resposta.status !== 'success') {
        throw new ErroDeRegra(typeof resposta.message === 'string' ? resposta.message : 'Não foi possível salvar o apelido.');
      }
      return resposta;
    },
    onSuccess: () => {
      toast.success('Apelido salvo.');
      void qc.invalidateQueries({ queryKey: ['contacts-sem-apelido'] });
      void qc.invalidateQueries({ queryKey: ['qualidade-cadastro', 'busca-contatos'] });
    },
    onError: falhar('Erro ao salvar apelido', 'Não foi possível salvar o apelido.'),
  });
}

export function useSalvarApelidosLote() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (linhas: ReadonlyArray<ItemApelido>) => {
      const lote = montarLoteApelidos(linhas);
      const { data, error } = await supabase.rpc('atualizar_apelidos_batch', { p_dados: lote });
      if (error) throw error;
      const resposta = lerObjeto(data);
      return { recebidos: numero(resposta.total_recebidos), atualizados: numero(resposta.atualizados) };
    },
    onSuccess: ({ recebidos, atualizados }) => {
      if (atualizados < recebidos) {
        toast.warning(`${atualizados} de ${recebidos} apelidos salvos; os demais não foram encontrados.`);
      } else {
        toast.success(`${atualizados} apelidos salvos.`);
      }
      void qc.invalidateQueries({ queryKey: ['contacts-sem-apelido'] });
    },
    onError: falhar('Erro ao salvar apelidos em lote', 'Não foi possível salvar os apelidos em lote.'),
  });
}

export interface ResultadoImportacaoBitrix {
  recebidos: number;
  atualizados: number;
  jaPreenchidos: number;
  naoEncontrados: number;
}

export function useImportarApelidosBitrix() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (texto: string): Promise<ResultadoImportacaoBitrix> => {
      const itens = validarImportacaoBitrix(texto);
      const { data, error } = await supabase.rpc('importar_apelidos_bitrix', { p_dados: itens });
      if (error) throw error;
      const r = lerObjeto(data);
      return {
        recebidos: numero(r.total_recebidos),
        atualizados: numero(r.atualizados),
        jaPreenchidos: numero(r.ja_preenchidos),
        naoEncontrados: numero(r.nao_encontrados),
      };
    },
    onSuccess: (r) => {
      toast.success(`Importação concluída: ${r.atualizados} atualizados de ${r.recebidos} recebidos.`);
      void qc.invalidateQueries({ queryKey: ['contacts-sem-apelido'] });
    },
    onError: falhar('Erro ao importar apelidos do Bitrix', 'Não foi possível importar os apelidos.'),
  });
}

export interface RedeSocial {
  id: string;
  plataforma: string;
  handle: string | null;
  url: string | null;
  is_active: boolean | null;
}

export function useRedesSociais(tipo: TipoEntidadeSocial, entidadeId: string | null) {
  return useQuery({
    queryKey: ['qualidade-cadastro', 'redes', tipo, entidadeId],
    enabled: !!entidadeId,
    queryFn: async (): Promise<RedeSocial[]> => {
      if (!entidadeId) return [];
      const colunas = 'id, plataforma, handle, url, is_active';
      const consulta =
        tipo === 'company'
          ? supabase.from('company_social_media').select(colunas).eq('company_id', entidadeId)
          : supabase.from('contact_social_media').select(colunas).eq('contact_id', entidadeId);
      const { data, error } = await consulta.order('plataforma');
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useDesativarRedeSocial() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: { tipo: string; entidadeId: string; plataforma: string }) => {
      const v = validarDesativacaoRede(entrada);
      const { data, error } = await supabase.rpc('deactivate_social_media', {
        p_entity_type: v.tipo,
        p_entity_id: v.entidadeId,
        p_plataforma: v.plataforma,
      });
      if (error) throw error;
      if (!data) throw new ErroDeRegra('Nenhuma rede ativa foi encontrada para desativar.');
      return v;
    },
    onSuccess: (v) => {
      toast.success('Rede social desativada.');
      void qc.invalidateQueries({ queryKey: ['qualidade-cadastro', 'redes', v.tipo, v.entidadeId] });
    },
    onError: falhar('Erro ao desativar rede social', 'Não foi possível desativar a rede social.'),
  });
}

export function useSalvarGoogleMaps() {
  return useMutation({
    mutationFn: async (entrada: EntradaGoogleMaps) => {
      const v = validarGoogleMaps(entrada);
      const { data, error } = await supabase.rpc('upsert_company_google_maps', {
        p_company_id: v.empresaId,
        p_google_maps_url: v.url,
        p_google_place_id: v.placeId,
        p_handle: v.handle,
        p_latitude: v.latitude,
        p_longitude: v.longitude,
        p_origem: 'manual',
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => toast.success('Localização do Google Maps salva.'),
    onError: falhar('Erro ao salvar Google Maps', 'Não foi possível salvar a localização.'),
  });
}

export function useAgendarVisita() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaVisita) => {
      const v = validarVisita(entrada);
      const { data, error } = await supabase.rpc('schedule_company_visit', {
        p_company_id: v.empresaId,
        p_user_id: v.usuarioId,
        p_visit_date: v.dataHoraIso,
        p_visit_type: v.tipo,
        p_duration_minutes: v.duracaoMinutos,
        p_notes: v.observacoes,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Visita agendada.');
      void qc.invalidateQueries({ queryKey: ['scheduled-visits'] });
    },
    onError: falhar('Erro ao agendar visita', 'Não foi possível agendar a visita.'),
  });
}

export function useRemoverTagEmpresa() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: { empresaId: string; tag: string }) => {
      const v = validarRemocaoTag(entrada);
      const { data, error } = await supabase.rpc('remove_tag', { p_company_id: v.empresaId, p_tag: v.tag });
      if (error) throw error;
      if (!data) throw new ErroDeRegra('Só o responsável pela empresa pode remover tags.');
      return v;
    },
    onSuccess: () => {
      toast.success('Tag removida.');
      void qc.invalidateQueries({ queryKey: ['qualidade-cadastro', 'busca-empresas'] });
      void qc.invalidateQueries({ queryKey: ['companies'] });
    },
    onError: falhar('Erro ao remover tag', 'Não foi possível remover a tag.'),
  });
}
