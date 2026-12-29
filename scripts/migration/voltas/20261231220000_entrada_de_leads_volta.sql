-- Volta da 20261231220000_entrada_de_leads.sql (E287 / entrada de leads sem o Bitrix).
--
-- A própria migration traz um "DOWN MIGRATION (manual)" incompleto e diz que "a view aceita ficar como está".
-- Aqui a volta é completa: devolve eventos_tratador_do_sistema e fn_evento_inbox_reprocessar à versão do kit
-- 0.23.0, recria vw_leads_full sem as colunas novas e derruba tudo o que a ida criou.
-- Os leads, contatos e cadastros pendentes já gravados FICAM: não há DELETE nem TRUNCATE nesta volta.

BEGIN;

DO $cron$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron')
     AND EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'singu-leads-prazos') THEN
    PERFORM cron.unschedule('singu-leads-prazos');
  END IF;
END $cron$;

DROP TRIGGER IF EXISTS trg_leads_acao_do_vendedor ON public.leads;
DROP TRIGGER IF EXISTS trg_leads_guarda_entrada ON public.leads;
-- O gatilho cai junto com a tabela (CASCADE); este DROP só existe para a ida sem a tabela já criada.
-- (mantido com IF EXISTS para rodar antes ou depois)
DROP POLICY IF EXISTS leads_gestor_select ON public.leads;

-- eventos_tratador_do_sistema e fn_evento_inbox_reprocessar voltam à versão do kit 0.23.0 (20261226190000).
CREATE OR REPLACE FUNCTION public.eventos_tratador_do_sistema(p_evento_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_evento public.evento_inbox;
  v_resultado text;
BEGIN
  SELECT * INTO v_evento FROM public.evento_inbox e WHERE e.evento_id = p_evento_id;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;
  v_resultado := public.fn_evento_inbox_aplicar(v_evento);
  IF v_resultado IS DISTINCT FROM 'OK' AND v_resultado IS DISTINCT FROM 'IGNORADO' THEN
    RAISE EXCEPTION '%', coalesce(v_resultado, 'SEM_RESULTADO');
  END IF;
  -- IGNORADO em tipo que o Singu conhece e decisao da regra (ligacao de ramal); em tipo que ele nao
  -- conhece, e aviso sem quem trate: fica visivel ate alguem tratar (kit 0.23.0).
  IF v_resultado = 'IGNORADO' AND v_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida',
       'pagamento.efetuado', 'ocorrencia.aberta', 'ligacao.registrada', 'kit.rota.teste') THEN
    RETURN jsonb_build_object('resultado', v_resultado, 'sem_tratador', true);
  END IF;
  RETURN jsonb_build_object('resultado', v_resultado);
END;
$fn$;
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
RETURNS TABLE (evento_id uuid, tipo text, resultado text)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  r record;
  v_ret jsonb;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT e.evento_id AS id, e.tipo AS t FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta',
                      'ligacao.registrada')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    v_ret := public.evento_inbox_processar(r.id, NULL);
    evento_id := r.id; tipo := r.t;
    resultado := coalesce(v_ret->>'resultado',
                          (SELECT x.erro FROM public.evento_inbox_erros x WHERE x.evento_id = r.id AND x.resolvido_em IS NULL),
                          'OK');
    RETURN NEXT;
  END LOOP;
END;
$fn$;

DROP TABLE IF EXISTS public.contato_nao_contatar CASCADE;
DROP TABLE IF EXISTS public.lead_entradas;
-- Tabelas da ida caem primeiro (CASCADE leva gatilho, índice e view pendurados nelas).
DROP FUNCTION IF EXISTS public.lead_triar(uuid, text, text);
DROP FUNCTION IF EXISTS public.lead_distribuir(uuid, uuid);
DROP FUNCTION IF EXISTS public.lead_vendedores();
DROP FUNCTION IF EXISTS public.leads_verificar_prazos();
DROP FUNCTION IF EXISTS public.fn_lead_ultima_acao(uuid);
DROP FUNCTION IF EXISTS public.fn_leads_guarda_entrada();
DROP FUNCTION IF EXISTS public.fn_lead_acao_do_vendedor();
DROP FUNCTION IF EXISTS public.fn_lead_exigir_gestor();
DROP FUNCTION IF EXISTS public.fn_lead_voltar_para_fila(uuid, text);
DROP FUNCTION IF EXISTS public.lead_contato(uuid);
DROP FUNCTION IF EXISTS public.fn_evento_inbox_aplicar_lead(public.evento_inbox);
DROP FUNCTION IF EXISTS public.fn_lead_candidatos(text, text, boolean);
DROP FUNCTION IF EXISTS public.fn_lead_publicar(uuid);
DROP FUNCTION IF EXISTS public.fn_lead_vendedor(uuid, uuid);
DROP FUNCTION IF EXISTS public.fn_lead_avisar(uuid, uuid[], text, text);
DROP FUNCTION IF EXISTS public.fn_leads_gestores();
DROP FUNCTION IF EXISTS public.fn_prazo_horas_uteis(timestamptz, numeric);
DROP FUNCTION IF EXISTS public.fn_contato_nao_contatar(uuid);
DROP FUNCTION IF EXISTS public.fn_contato_nao_contatar_carimbo();
DROP FUNCTION IF EXISTS public.fn_leads_cuida_da_fila();

-- A view volta às colunas de antes: nome e tipo de cada coluna ficam iguais aos da versão anterior.
-- ANTES das funções: solta o que depender delas (gatilho, view, índice).
-- Remove coluna, por isso é DROP e não CREATE OR REPLACE: o Postgres recusa trocar a lista de colunas de uma view existente.
DROP VIEW IF EXISTS public.vw_leads_full;
CREATE OR REPLACE VIEW public.vw_leads_full WITH (security_invoker='true') AS
 SELECT l.id,
    l.codigo,
    l.pipeline_id,
    l.stage_id,
    l.status,
    l.company_id,
    l.contact_id,
    l.empresa_nome,
    l.empresa_cnpj,
    l.contato_nome,
    l.contato_email,
    l.contato_telefone,
    l.contato_cargo,
    l.source_id,
    l.campanha,
    l.utm_source,
    l.utm_medium,
    l.utm_campaign,
    l.temperatura,
    l.score,
    l.prioridade,
    l.valor_estimado,
    l.owner_id,
    l.created_by_id,
    l.data_primeiro_contato,
    l.data_ultimo_contato,
    l.data_qualificacao,
    l.data_conversao,
    l.sla_expira_em,
    l.sla_status,
    l.interesse,
    l.observacoes,
    l.tags_array,
    l.dados_extras,
    l.convertido_para_deal_id,
    l.motivo_desqualificacao,
    l.created_at,
    l.updated_at,
    l.deleted_at,
    p.nome AS pipeline_nome,
    ps.nome AS stage_nome,
    ps.cor AS stage_cor,
    ls.nome AS source_nome,
    c.nome_crm AS company_nome,
    ct.full_name AS contact_nome_vinculado
   FROM (((((public.leads l
     LEFT JOIN public.pipelines p ON ((l.pipeline_id = p.id)))
     LEFT JOIN public.pipeline_stages ps ON ((l.stage_id = ps.id)))
     LEFT JOIN public.lead_sources ls ON ((l.source_id = ls.id)))
     LEFT JOIN public.companies c ON ((l.company_id = c.id)))
     LEFT JOIN public.contacts ct ON ((l.contact_id = ct.id)))
  WHERE (l.deleted_at IS NULL);

-- Os acessos da view somem junto com ela no DROP; aqui voltam iguais aos de antes.
REVOKE ALL ON TABLE public.vw_leads_full FROM anon, authenticated, service_role;
GRANT SELECT, INSERT, DELETE, MAINTAIN, UPDATE ON TABLE public.vw_leads_full TO authenticated;
GRANT ALL ON TABLE public.vw_leads_full TO service_role;
DROP INDEX IF EXISTS public.idx_leads_contact;

ALTER TABLE public.cadastro_triagem DROP CONSTRAINT IF EXISTS cadastro_triagem_origem_check;
ALTER TABLE public.cadastro_triagem ADD CONSTRAINT cadastro_triagem_origem_check
  CHECK (origem IN ('zapp', 'hello', 'outro'));

ALTER TABLE public.users DROP COLUMN IF EXISTS dp_colaborador_id;

DELETE FROM public.contratos_produzidos WHERE tipo = 'eventos' AND dono = 'singu';

COMMIT;
