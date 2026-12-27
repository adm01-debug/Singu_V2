-- Ciclo do lead com o Champions (E287): a entrega ao vendedor acontece num lugar só, o Singu, e os outros refletem.
--
-- Combinado com o Champions e o kit em 27/12/2026. Um publicador por aviso:
--   * lead.fila.alterada (Singu): entrou na fila, foi entregue ou descartado. Abre, fecha e reabre "Distribuir lead" lá.
--     Cada reabertura soma uma volta: a tarefa que fechou não volta, nasce outra.
--   * lead.atribuido (Singu): cada entrega tem atribuicao_id próprio. Abre "Primeiro contato". Precisa do id do vendedor no
--     Departamento Pessoal: sem ele, espera, e sai sozinho quando o id chegar.
--   * lead.repassado (Champions): o SDR passou o lead ao closer. O Singu aceita se quem passou ainda for o dono; aceito ou
--     não, responde com lead.atribuido, para os dois lados ficarem com o mesmo vendedor.
--
-- A 20261231220000 não muda: os avisos saem de gatilhos, então qualquer caminho que entregue, devolva ou descarte avisa.
-- Enquanto não houver destino cadastrado, o aviso fica guardado e pode ser republicado (kit de eventos).

SET lock_timeout TO '5s';

ALTER TABLE public.lead_entradas
  ADD COLUMN IF NOT EXISTS volta integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS atribuicao_id uuid,
  ADD COLUMN IF NOT EXISTS atribuicao_anterior_id uuid,
  ADD COLUMN IF NOT EXISTS atribuicao_publicada_em timestamptz;
COMMENT ON COLUMN public.lead_entradas.volta IS 'Quantas vezes o lead voltou à fila. 0 = a primeira.';
COMMENT ON COLUMN public.lead_entradas.atribuicao_id IS 'A entrega em vigor. Nulo = na fila ou descartado.';

CREATE TABLE IF NOT EXISTS public.lead_repasses (
  repasse_id text PRIMARY KEY,
  lead_id uuid NOT NULL REFERENCES public.leads(id) ON DELETE RESTRICT,
  aceito boolean NOT NULL,
  motivo text CONSTRAINT lead_repasses_motivo_valido
    CHECK (motivo IN ('nao_e_o_dono', 'cliente_da_carteira', 'lead_encerrado', 'empresa_reprovada')),
  dp_de text NOT NULL,
  dp_para text NOT NULL,
  evento_id uuid,
  respondido_em timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT lead_repasses_recusa_tem_motivo CHECK (aceito = (motivo IS NULL))
);
COMMENT ON TABLE public.lead_repasses IS 'Passagens de lead do SDR ao closer, vindas do Champions: aceitas ou recusadas, com o motivo.';
CREATE INDEX IF NOT EXISTS idx_lead_repasses_lead ON public.lead_repasses (lead_id);
CREATE INDEX IF NOT EXISTS idx_lead_repasses_sem_resposta ON public.lead_repasses (created_at) WHERE respondido_em IS NULL;
ALTER TABLE public.lead_repasses ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.lead_repasses FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE ON TABLE public.lead_repasses TO service_role;
DROP POLICY IF EXISTS lead_repasses_servico ON public.lead_repasses;
CREATE POLICY lead_repasses_servico ON public.lead_repasses FOR ALL TO service_role USING (true) WITH CHECK (true);

INSERT INTO public.contratos_produzidos (tipo, versao, dono, chave_negocio) VALUES
  ('lead.fila.alterada', 1, 'Singu_V2', 'lead:{singu_lead_id}:fila:{volta}:{situacao}'),
  ('lead.atribuido', 1, 'Singu_V2', 'lead:{singu_lead_id}:atribuicao:{atribuicao_id}')
ON CONFLICT (tipo) DO NOTHING;

-- ── 1. publicar ──
CREATE OR REPLACE FUNCTION public.fn_instante_iso(p_quando timestamptz)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path TO 'pg_catalog'
AS $fn$ SELECT to_char(p_quando AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') $fn$;

CREATE OR REPLACE FUNCTION public.fn_lead_publicar_fila(p_lead_id uuid, p_situacao text, p_volta integer, p_motivo text, p_desfeita uuid)
RETURNS void
LANGUAGE sql
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT public.eventos_publicar('lead.fila.alterada', 'singu',
    -- clock_timestamp: na troca direta de vendedor, a volta e a entrega saem na mesma transação e a ordem precisa aparecer.
    jsonb_strip_nulls(jsonb_build_object(
      'situacao', p_situacao, 'volta', p_volta, 'alterado_em', public.fn_instante_iso(clock_timestamp()), 'motivo', p_motivo,
      'prazo_em', CASE WHEN p_situacao = 'na_fila' THEN public.fn_instante_iso(e.prazo_em) END,
      'empresa_nome', nullif(btrim(coalesce(c.nome_crm, l.empresa_nome)), ''), 'atribuicao_id', p_desfeita)),
    jsonb_strip_nulls(jsonb_build_object(
      'singu_lead_id', l.id, 'singu_contato_id', l.contact_id, 'singu_empresa_id', l.company_id, 'lead_captado_id', e.lead_captado_id)),
    'lead:' || l.id || ':fila:' || p_volta || ':' || p_situacao, 1)
  FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id LEFT JOIN public.companies c ON c.id = l.company_id
  WHERE l.id = p_lead_id
$fn$;

-- Devolve falso quando o vendedor ainda não tem o id do DP: a rotina de prazos tenta de novo.
CREATE OR REPLACE FUNCTION public.fn_lead_publicar_atribuicao(p_lead_id uuid, p_repasse_id text DEFAULT NULL, p_aceito boolean DEFAULT NULL)
RETURNS boolean
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  l public.leads;
  e public.lead_entradas;
  v_dp text;
  v_nome text;
  v_email text;
BEGIN
  SELECT * INTO e FROM public.lead_entradas WHERE lead_id = p_lead_id;
  SELECT * INTO l FROM public.leads WHERE id = p_lead_id;
  -- Nome e e-mail corporativo vão como retrato desta entrega: quem recebe não cria cadastro de vendedor com eles.
  SELECT u.dp_colaborador_id, coalesce(nullif(btrim(p.full_name), ''), u.name), nullif(lower(btrim(p.email)), '') INTO v_dp, v_nome, v_email
    FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id WHERE p.id = l.owner_id;
  IF e.atribuicao_id IS NULL OR v_dp IS NULL THEN
    RETURN false;
  END IF;
  PERFORM public.eventos_publicar('lead.atribuido', 'singu',
    jsonb_strip_nulls(jsonb_build_object(
      'atribuicao_id', e.atribuicao_id, 'atribuido_em', public.fn_instante_iso(e.distribuido_em),
      'criterio', CASE WHEN p_repasse_id IS NOT NULL THEN 'repasse' WHEN e.criterio = 'gestor' THEN 'coordenador' ELSE 'carteira' END,
      'prazo_em', public.fn_instante_iso(e.prazo_em), 'atribuicao_anterior_id', e.atribuicao_anterior_id,
      'empresa_nome', nullif(btrim(coalesce((SELECT c.nome_crm FROM public.companies c WHERE c.id = l.company_id), l.empresa_nome)), ''),
      'vendedor_nome', v_nome, 'vendedor_email', v_email, 'repasse_id', p_repasse_id, 'repasse_aceito', p_aceito)),
    jsonb_strip_nulls(jsonb_build_object(
      'singu_lead_id', l.id, 'dp_colaborador_id', v_dp, 'singu_contato_id', l.contact_id, 'singu_empresa_id', l.company_id,
      'lead_captado_id', e.lead_captado_id)),
    -- Repasse recusado: a entrega é a mesma, e a resposta não pode cair como repetida.
    'lead:' || l.id || ':atribuicao:' || e.atribuicao_id || CASE WHEN p_aceito IS FALSE THEN ':repasse:' || p_repasse_id ELSE '' END, 1);
  UPDATE public.lead_entradas SET atribuicao_publicada_em = coalesce(atribuicao_publicada_em, now()) WHERE lead_id = p_lead_id;
  RETURN true;
END;
$fn$;

-- ── 2. os três momentos em que o lead muda de situação ──
-- Entrou: na fila ou direto com o vendedor que já é dele.
CREATE OR REPLACE FUNCTION public.fn_lead_movimento_entrada()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF NEW.na_fila_desde IS NOT NULL THEN
    PERFORM public.fn_lead_publicar_fila(NEW.lead_id, 'na_fila', 0, NEW.motivo_fila, NULL);
  ELSE
    UPDATE public.lead_entradas SET atribuicao_id = gen_random_uuid() WHERE lead_id = NEW.lead_id;
    PERFORM public.fn_lead_publicar_atribuicao(NEW.lead_id);
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_entrada ON public.lead_entradas;
CREATE TRIGGER trg_lead_entradas_movimento_entrada AFTER INSERT ON public.lead_entradas
  FOR EACH ROW EXECUTE FUNCTION public.fn_lead_movimento_entrada();

-- Trocou de mãos: entrega, volta à fila ou repasse. As funções da fila gravam lead_entradas antes de leads.
CREATE OR REPLACE FUNCTION public.fn_lead_movimento_vendedor()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  e public.lead_entradas;
  v_repasse text := nullif(current_setting('singu.lead_repasse', true), '');
BEGIN
  SELECT * INTO e FROM public.lead_entradas WHERE lead_id = NEW.id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN NULL;  -- lead antigo do Bitrix
  END IF;
  -- Toda troca passa pela fila, menos o repasse: assim a tarefa do vendedor anterior fecha no Champions.
  IF OLD.owner_id IS NOT NULL AND v_repasse IS NULL THEN
    UPDATE public.lead_entradas SET volta = volta + 1, atribuicao_id = NULL, atribuicao_anterior_id = NULL, atribuicao_publicada_em = NULL
     WHERE lead_id = NEW.id;
    PERFORM public.fn_lead_publicar_fila(NEW.id, 'na_fila', e.volta + 1, coalesce(e.motivo_fila, 'reaberto'), e.atribuicao_id);
    e.volta := e.volta + 1;
  END IF;
  IF NEW.owner_id IS NOT NULL THEN
    UPDATE public.lead_entradas SET atribuicao_id = gen_random_uuid(), atribuicao_publicada_em = NULL,
           atribuicao_anterior_id = CASE WHEN v_repasse IS NOT NULL THEN e.atribuicao_id END
     WHERE lead_id = NEW.id;
    IF v_repasse IS NULL THEN
      PERFORM public.fn_lead_publicar_fila(NEW.id, 'entregue', e.volta, NULL, NULL);
      PERFORM public.fn_lead_publicar_atribuicao(NEW.id);
    END IF;
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_leads_movimento_vendedor ON public.leads;
CREATE TRIGGER trg_leads_movimento_vendedor AFTER UPDATE OF owner_id ON public.leads
  FOR EACH ROW WHEN (NEW.owner_id IS DISTINCT FROM OLD.owner_id)
  EXECUTE FUNCTION public.fn_lead_movimento_vendedor();

-- Triagem: saiu da fila sem vendedor, ou voltou porque foi engano.
CREATE OR REPLACE FUNCTION public.fn_lead_movimento_triagem()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF NEW.triagem IN ('fornecedor', 'sem_qualidade') THEN
    PERFORM public.fn_lead_publicar_fila(NEW.lead_id, 'descartado', NEW.volta, NEW.triagem, NULL);
  ELSIF OLD.triagem IN ('fornecedor', 'sem_qualidade') AND NEW.na_fila_desde IS NOT NULL THEN
    UPDATE public.lead_entradas SET volta = volta + 1 WHERE lead_id = NEW.lead_id;
    PERFORM public.fn_lead_publicar_fila(NEW.lead_id, 'na_fila', NEW.volta + 1, 'reaberto', NULL);
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_triagem ON public.lead_entradas;
CREATE TRIGGER trg_lead_entradas_movimento_triagem AFTER UPDATE OF triagem ON public.lead_entradas
  FOR EACH ROW WHEN (NEW.triagem IS DISTINCT FROM OLD.triagem)
  EXECUTE FUNCTION public.fn_lead_movimento_triagem();

-- ── 3. tratador de lead.repassado ──
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_repasse(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_repasse text := nullif(btrim(p_evento.dados->>'repasse_id'), '');
  v_dp_de text := nullif(btrim(p_evento.ids->>'dp_colaborador_anterior_id'), '');
  v_dp_para text := nullif(btrim(p_evento.ids->>'dp_colaborador_id'), '');
  l public.leads;
  e public.lead_entradas;
  v_de uuid;
  v_para uuid;
  v_nome text;
  v_motivo text;
BEGIN
  IF v_repasse IS NULL OR v_dp_de IS NULL OR v_dp_para IS NULL THEN
    RETURN 'REPASSE_INCOMPLETO';
  END IF;
  IF coalesce(p_evento.ids->>'singu_lead_id', '') !~ c_uuid THEN
    RETURN 'LEAD_NAO_ENCONTRADO';
  END IF;
  SELECT * INTO e FROM public.lead_entradas WHERE lead_id = (p_evento.ids->>'singu_lead_id')::uuid FOR UPDATE;
  SELECT * INTO l FROM public.leads WHERE id = e.lead_id AND deleted_at IS NULL;
  IF l.id IS NULL THEN
    RETURN 'LEAD_NAO_ENCONTRADO';
  END IF;
  IF EXISTS (SELECT 1 FROM public.lead_repasses WHERE repasse_id = v_repasse) THEN
    RETURN 'OK';  -- reentrega
  END IF;
  SELECT p.id INTO v_de FROM public.users u JOIN public.profiles p ON p.bitrix_user_id = u.id
   WHERE u.dp_colaborador_id = v_dp_de ORDER BY p.created_at LIMIT 1;
  SELECT p.id, coalesce(nullif(btrim(p.full_name), ''), u.name) INTO v_para, v_nome
    FROM public.users u JOIN public.profiles p ON p.bitrix_user_id = u.id AND p.is_active IS TRUE
   WHERE u.dp_colaborador_id = v_dp_para AND u.is_active IS TRUE AND u.is_vendedor IS TRUE ORDER BY p.created_at LIMIT 1;
  IF v_para IS NULL THEN
    RETURN 'VENDEDOR_SEM_CADASTRO';  -- fica pendente com o motivo; vale quando o vínculo com o DP chegar
  END IF;

  v_motivo := CASE
    WHEN l.status IN ('desqualificado', 'convertido') THEN 'lead_encerrado'
    WHEN l.owner_id IS NULL OR v_de IS DISTINCT FROM l.owner_id THEN 'nao_e_o_dono'
    WHEN e.criterio = 'carteira' THEN 'cliente_da_carteira'  -- troca de vendedor da carteira é feita na carteira
    WHEN public.fn_empresa_reprovada_ic(l.company_id) THEN 'empresa_reprovada' END;
  INSERT INTO public.lead_repasses (repasse_id, lead_id, aceito, motivo, dp_de, dp_para, evento_id)
  VALUES (v_repasse, l.id, v_motivo IS NULL, v_motivo, v_dp_de, v_dp_para, p_evento.evento_id);

  IF v_motivo IS NULL AND v_para IS DISTINCT FROM l.owner_id THEN
    UPDATE public.lead_entradas SET criterio = 'gestor', vendedor_nome = v_nome, distribuido_em = now(), distribuido_por = NULL,
           ultima_acao_em = NULL, alerta_parado_em = NULL, prazo_em = public.fn_prazo_horas_uteis(now(), 1), prazo_estourado_em = NULL
     WHERE lead_id = l.id;
    PERFORM set_config('singu.lead_repasse', v_repasse, true);
    UPDATE public.leads SET owner_id = v_para, updated_at = now() WHERE id = l.id;
    PERFORM set_config('singu.lead_repasse', '', true);
    -- O SDR não fica com o cliente depois de passar: o contato que era dele vai junto.
    UPDATE public.contacts SET user_id = v_para WHERE id = l.contact_id AND user_id = v_de AND deleted_at IS NULL;
    PERFORM public.fn_lead_avisar(l.id, ARRAY[v_para], 'Você recebeu um lead',
      coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') || ' foi passado a você. O primeiro retorno é em até 1 hora útil.');
  END IF;
  PERFORM public.fn_lead_responder_repasse(v_repasse);
  RETURN 'OK';
END;
$fn$;

-- Aceito: a entrega nova. Recusado: a entrega que continua valendo. Sem dono (na fila), a resposta é a próxima entrega.
CREATE OR REPLACE FUNCTION public.fn_lead_responder_repasse(p_repasse_id text)
RETURNS boolean
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  r public.lead_repasses;
BEGIN
  SELECT * INTO r FROM public.lead_repasses WHERE repasse_id = p_repasse_id AND respondido_em IS NULL FOR UPDATE;
  IF NOT FOUND OR NOT public.fn_lead_publicar_atribuicao(r.lead_id, r.repasse_id, r.aceito) THEN
    RETURN false;
  END IF;
  UPDATE public.lead_repasses SET respondido_em = now() WHERE repasse_id = p_repasse_id;
  RETURN true;
END;
$fn$;

-- O que esperava o id do vendedor no DP. Repasse primeiro: a resposta dele já leva a entrega.
CREATE OR REPLACE FUNCTION public.leads_publicar_pendentes()
RETURNS integer
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  r record;
  v_n integer := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN SELECT p.repasse_id FROM public.lead_repasses p WHERE p.respondido_em IS NULL ORDER BY p.created_at LOOP
    v_n := v_n + public.fn_lead_responder_repasse(r.repasse_id)::int;
  END LOOP;
  FOR r IN SELECT e.lead_id FROM public.lead_entradas e WHERE e.atribuicao_id IS NOT NULL AND e.atribuicao_publicada_em IS NULL
             ORDER BY e.distribuido_em LOOP
    v_n := v_n + public.fn_lead_publicar_atribuicao(r.lead_id)::int;
  END LOOP;
  RETURN v_n;
END;
$fn$;
DO $cron$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.schedule('singu-leads-prazos', '*/15 11-21 * * 1-5',
      'SELECT public.leads_verificar_prazos(); SELECT public.leads_publicar_pendentes();');
  END IF;
END $cron$;

-- Mesmo corpo de 20261231220000 + o desvio de lead.repassado.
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
  IF v_evento.tipo = 'lead.captado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_lead(v_evento);
  ELSIF v_evento.tipo = 'lead.repassado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_repasse(v_evento);
  ELSE
    v_resultado := public.fn_evento_inbox_aplicar(v_evento);
  END IF;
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

-- Mesmo corpo de 20261231220000 + lead.repassado na lista.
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
                      'ligacao.registrada', 'lead.captado', 'lead.repassado')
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

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_instante_iso(timestamptz)', 'fn_lead_publicar_fila(uuid, text, integer, text, uuid)',
    'fn_lead_publicar_atribuicao(uuid, text, boolean)', 'fn_lead_movimento_entrada()', 'fn_lead_movimento_vendedor()',
    'fn_lead_movimento_triagem()', 'fn_evento_inbox_aplicar_repasse(public.evento_inbox)', 'fn_lead_responder_repasse(text)',
    'leads_publicar_pendentes()', 'eventos_tratador_do_sistema(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; colunas, repasses e avisos já gravados ficam):
-- DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_entrada ON public.lead_entradas;
-- DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_triagem ON public.lead_entradas;
-- DROP TRIGGER IF EXISTS trg_leads_movimento_vendedor ON public.leads;
-- SELECT cron.schedule('singu-leads-prazos', '*/15 11-21 * * 1-5', 'SELECT public.leads_verificar_prazos();');
-- (recriar eventos_tratador_do_sistema e fn_evento_inbox_reprocessar a partir de 20261231220000: lead.repassado volta a
--  ficar guardado como sem tratador.)
