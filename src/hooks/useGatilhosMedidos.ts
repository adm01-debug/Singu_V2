/**
 * Porta de entrada das quatro tabelas de gatilho que ninguém no código tocava
 * (`trigger_types`, `trigger_usage_log`, `contact_trigger_preferences`, `trigger_templates`)
 * e da função `suggest_triggers_for_contact`, consertada em 20261209160000.
 *
 * O catálogo do navegador (`useClientTriggers`) continua intocado: ele responde "o que a
 * teoria recomenda para este perfil". Estes hooks respondem outra pergunta — "o que já foi
 * usado com esta pessoa e o que deu resultado" — que só o banco tem como responder.
 *
 * Enquanto a migration não for aplicada em produção, `suggest_triggers_for_contact` responde
 * 42501 (falta o GRANT EXECUTE). `mensagemDeErroRelacionamento` traduz isso para "ainda não
 * liberado no banco"; o histórico e as preferências funcionam de qualquer forma, porque são
 * leitura e escrita direta em tabela com RLS.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import {
  atualizarRelacionamento,
  chamarRpcRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  gatilhoDoCatalogoSchema,
  preferenciaDeGatilhoSchema,
  sugestaoDeGatilhoSchema,
  usoDeGatilhoSchema,
  resultadoDerivado,
  type GatilhoDoCatalogo,
  type PreferenciaDeGatilho,
  type ResultadoGatilho,
  type SugestaoDeGatilho,
  type UsoDeGatilho,
} from '@/types/gatilhos';

const CHAVE = 'gatilhos-medidos';

function useInvalidar(contatoId: string) {
  const queryClient = useQueryClient();
  return () => {
    void queryClient.invalidateQueries({ queryKey: [CHAVE, 'uso', contatoId] });
    void queryClient.invalidateQueries({ queryKey: [CHAVE, 'preferencia', contatoId] });
    void queryClient.invalidateQueries({ queryKey: [CHAVE, 'sugestoes', contatoId] });
  };
}

/** O catálogo semeado no banco: 18 gatilhos ativos, em português. Não muda por contato. */
export function useCatalogoDeGatilhos() {
  return useQuery<GatilhoDoCatalogo[]>({
    queryKey: [CHAVE, 'catalogo'],
    staleTime: 10 * 60 * 1000,
    queryFn: async () => {
      const linhas = await lerRelacionamento('trigger_types', {
        filtros: [{ coluna: 'is_active', valor: true }],
        ordenarPor: 'name_pt',
        ascendente: true,
      });
      return z.array(gatilhoDoCatalogoSchema).parse(linhas);
    },
  });
}

/** Histórico de uso com este contato. É o que alimenta a efetividade medida. */
export function useHistoricoDeGatilhos(contatoId: string) {
  return useQuery<UsoDeGatilho[]>({
    queryKey: [CHAVE, 'uso', contatoId],
    enabled: Boolean(contatoId),
    queryFn: async () => {
      const linhas = await lerRelacionamento('trigger_usage_log', {
        filtros: [{ coluna: 'contact_id', valor: contatoId }],
        ordenarPor: 'created_at',
      });
      return z.array(usoDeGatilhoSchema).parse(linhas);
    },
  });
}

/**
 * `suggest_triggers_for_contact`. Consulta, não mutação: a função só lê.
 * `retry: false` de propósito — sem o GRANT ela falha sempre igual, e repetir três vezes
 * só atrasa a mensagem que explica o motivo.
 */
export function useSugestoesDeGatilho(contatoId: string, contexto?: string) {
  return useQuery<SugestaoDeGatilho[]>({
    queryKey: [CHAVE, 'sugestoes', contatoId, contexto ?? null],
    enabled: Boolean(contatoId),
    retry: false,
    queryFn: async () => {
      const dados = await chamarRpcRelacionamento('suggest_triggers_for_contact', {
        p_contact_id: contatoId,
        p_context: contexto ?? null,
      });
      return z.array(sugestaoDeGatilhoSchema).parse(dados ?? []);
    },
  });
}

export interface NovoUsoDeGatilho {
  contatoId: string;
  codigo: string;
  contexto?: string | null;
  intensidade?: number | null;
  trechoDaMensagem?: string | null;
  observacao?: string | null;
  /** Já se sabe o desfecho no momento do registro? Normalmente não. */
  respondeu?: boolean;
  converteu?: boolean;
}

/**
 * O escritor que `trigger_usage_log` nunca teve.
 *
 * `user_id` e `contact_id` são NOT NULL; `trigger_code` também. Quando o desfecho ainda não
 * é conhecido grava `outcome = 'pending'` com os dois booleanos em false — e não null, porque
 * a função do banco soma `led_to_conversion`/`response_received` e null não entra na conta.
 */
export function useRegistrarUsoDeGatilho() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: NovoUsoDeGatilho): Promise<UsoDeGatilho> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const respondeu = entrada.respondeu ?? false;
      const converteu = entrada.converteu ?? false;
      const criado = await inserirRelacionamento('trigger_usage_log', {
        user_id: user.id,
        contact_id: entrada.contatoId,
        trigger_code: entrada.codigo,
        context: entrada.contexto ?? null,
        intensity_used: entrada.intensidade ?? null,
        message_excerpt: entrada.trechoDaMensagem ?? null,
        notes: entrada.observacao ?? null,
        outcome: respondeu || converteu ? resultadoDerivado({ respondeu, converteu }) : 'pending',
        response_received: respondeu,
        led_to_conversion: converteu,
      });
      return usoDeGatilhoSchema.parse(criado);
    },
    onSuccess: (uso) => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE, 'uso', uso.contact_id] });
      void queryClient.invalidateQueries({ queryKey: [CHAVE, 'sugestoes', uso.contact_id] });
    },
  });
}

/** Fecha o ciclo: o registro nasce 'pending' e aqui recebe o que aconteceu depois. */
export function useRegistrarResultadoDeGatilho(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  return useMutation({
    mutationFn: async (entrada: {
      id: string;
      resultado: ResultadoGatilho;
      respondeu: boolean;
      converteu: boolean;
      minutosAteResponder?: number | null;
    }): Promise<UsoDeGatilho> => {
      const alterado = await atualizarRelacionamento('trigger_usage_log', entrada.id, {
        outcome: entrada.resultado,
        response_received: entrada.respondeu,
        led_to_conversion: entrada.converteu,
        response_time_minutes: entrada.minutosAteResponder ?? null,
      });
      return usoDeGatilhoSchema.parse(alterado);
    },
    onSuccess: invalidar,
  });
}

export function usePreferenciaDeGatilho(contatoId: string) {
  return useQuery<PreferenciaDeGatilho | null>({
    queryKey: [CHAVE, 'preferencia', contatoId],
    enabled: Boolean(contatoId),
    queryFn: async () => {
      const linhas = await lerRelacionamento('contact_trigger_preferences', {
        filtros: [{ coluna: 'contact_id', valor: contatoId }],
        limite: 1,
      });
      if (linhas.length === 0) return null;
      return preferenciaDeGatilhoSchema.parse(linhas[0]);
    },
  });
}

export interface NovaPreferenciaDeGatilho {
  contatoId: string;
  funcionam: string[];
  evitar: string[];
  intensidade: number;
  observacao?: string | null;
}

/**
 * `contact_trigger_preferences` não tem UNIQUE em `contact_id` (pg_constraint, 2026-12-09),
 * então não dá para usar upsert: duas chamadas criariam duas linhas para o mesmo contato e a
 * função do banco leria uma delas ao acaso (`LIMIT 1`). Por isso é ler primeiro e então
 * atualizar a linha que existe, ou criar a primeira.
 *
 * Um código só pode estar numa das duas listas: se a pessoa marca "funciona com ele" num
 * gatilho que estava em "evitar", sai de "evitar". O banco não impede a contradição; a
 * função pontuaria 75 e 10 para o mesmo gatilho e o primeiro CASE venceria em silêncio.
 */
export function useSalvarPreferenciaDeGatilho() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: NovaPreferenciaDeGatilho): Promise<PreferenciaDeGatilho> => {
      if (!user?.id) throw new Error('Sessão expirada. Entre novamente.');
      const evitar = entrada.evitar.filter((codigo) => !entrada.funcionam.includes(codigo));
      const campos = {
        effective_triggers: entrada.funcionam,
        avoid_triggers: evitar,
        preferred_intensity: entrada.intensidade,
        notes: entrada.observacao ?? null,
        updated_at: new Date().toISOString(),
      };

      const existentes = await lerRelacionamento('contact_trigger_preferences', {
        colunas: 'id',
        filtros: [{ coluna: 'contact_id', valor: entrada.contatoId }],
        limite: 1,
      });
      const atual = z.array(z.object({ id: z.string() })).parse(existentes)[0];

      const salvo = atual
        ? await atualizarRelacionamento('contact_trigger_preferences', atual.id, campos)
        : await inserirRelacionamento('contact_trigger_preferences', {
            ...campos,
            user_id: user.id,
            contact_id: entrada.contatoId,
          });
      return preferenciaDeGatilhoSchema.parse(salvo);
    },
    onSuccess: (pref) => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE, 'preferencia', pref.contact_id] });
      void queryClient.invalidateQueries({ queryKey: [CHAVE, 'sugestoes', pref.contact_id] });
    },
  });
}
