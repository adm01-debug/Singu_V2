-- Ligação do Hello entra no histórico do cliente (evento `ligacao.registrada`, HE-02 / DD-45).
--
-- Antes: o Singu recebia o evento, respondia IGNORADO e marcava processado_em — a ligação sumia sem
-- deixar registro e sem poder ser reprocessada (20261217090000, fn_evento_inbox_aplicar).
--
-- Agora, para cada ligação (atendida, perdida ou abandonada):
--   1. acha o dono do telefone: contato informado no evento -> telefone exato do contato -> telefone
--      da empresa -> DDD + 8 últimos dígitos (nono dígito). Só atribui quando há UM candidato;
--   2. grava 1 linha em interactions (type call, channel telefone, source_system hello,
--      external_id = id da ligação no Hello). Reentrega não duplica (índice único);
--   3. telefone sem dono: cadastro pendente, como no Zapp — nenhuma ligação some;
--   4. cliente ligou e ninguém atendeu: tarefa "Retornar ligação" para o responsável pelo contato.
--      Uma aberta por contato/empresa; nova tentativa não empilha tarefa.
--
-- Fora desta migration: lead no Champions (`lead.criado` ainda não tem contrato no kit de eventos).
-- Telefone com menos de 10 dígitos (ramal, 190, 0800 incompleto) não vira registro: IGNORADO.
BEGIN;

CREATE UNIQUE INDEX IF NOT EXISTS uq_interactions_hello_ligacao
  ON public.interactions (external_id) WHERE source_system = 'hello';

CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_ligacao(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_ligacao text := nullif(btrim(p_evento.ids->>'hello_call_session_id'), '');
  v_tel text := regexp_replace(coalesce(p_evento.dados->>'telefone', ''), '\D', '', 'g');
  v_status text := p_evento.dados->>'status';
  v_recebida boolean := p_evento.dados->>'direcao' = 'inbound';
  v_atendida boolean := p_evento.dados->>'status' = 'completed';
  v_quando timestamptz := coalesce(nullif(p_evento.dados->>'iniciada_em', '')::timestamptz, p_evento.ocorrido_em, now());
  v_duracao integer := greatest(coalesce(nullif(p_evento.dados->>'duracao_segundos', '')::integer, 0), 0);
  v_agente text := nullif(btrim(p_evento.dados->>'agente'), '');
  v_ref text;
  v_contato uuid;
  v_empresa uuid;
  v_contatos uuid[];
  v_empresas uuid[];
  v_ambiguo boolean := false;
  v_pendente boolean := false;
  v_responsavel uuid;
  v_titulo text;
  v_interacao uuid;
BEGIN
  IF v_ligacao IS NULL THEN
    RETURN 'SEM_LIGACAO';
  END IF;
  IF v_status IS NULL OR v_status NOT IN ('completed', 'missed', 'abandoned') THEN
    RETURN 'STATUS_INVALIDO';
  END IF;
  IF EXISTS (SELECT 1 FROM public.interactions WHERE source_system = 'hello' AND external_id = v_ligacao) THEN
    RETURN 'OK';  -- reentrega
  END IF;

  IF length(v_tel) >= 12 AND v_tel LIKE '55%' THEN
    v_tel := substr(v_tel, 3);
  ELSIF length(v_tel) IN (11, 12) AND v_tel LIKE '0%' AND v_tel NOT LIKE '0800%' THEN
    v_tel := substr(v_tel, 2);  -- 0 + DDD + número
  END IF;
  IF length(v_tel) < 10 THEN
    RETURN 'IGNORADO';
  END IF;

  -- 1a. contato que o próprio evento aponta (id do Singu ou deep link aberto no Singu)
  v_ref := coalesce(nullif(p_evento.ids->>'singu_contato_id', ''),
    CASE WHEN p_evento.dados->>'origem_sistema' = 'singu' THEN nullif(p_evento.ids->>'origem_registro_id', '') END);
  IF v_ref ~ c_uuid THEN
    SELECT id, company_id INTO v_contato, v_empresa
      FROM public.contacts WHERE id = v_ref::uuid AND deleted_at IS NULL;
  END IF;

  -- 1b. telefone exato do contato
  IF v_contato IS NULL THEN
    -- contato sem empresa conta como candidato à parte (coalesce), para não somar com a empresa de outro
    SELECT array_agg(DISTINCT c.id), array_agg(DISTINCT coalesce(c.company_id, c.id))
      INTO v_contatos, v_empresas
      FROM public.contact_phones cp
      JOIN public.contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
     WHERE cp.numero_normalizado IN (v_tel, '55' || v_tel);

    -- 1c. telefone da empresa
    IF v_contatos IS NULL THEN
      SELECT array_agg(DISTINCT cp.company_id) INTO v_empresas
        FROM public.company_phones cp
       WHERE cp.numero_normalizado IN (v_tel, '55' || v_tel);
    END IF;

    -- 1d. mesmo número com ou sem o nono dígito
    IF v_contatos IS NULL AND v_empresas IS NULL THEN
      SELECT array_agg(DISTINCT c.id), array_agg(DISTINCT coalesce(c.company_id, c.id))
        INTO v_contatos, v_empresas
        FROM public.contact_phones cp
        JOIN public.contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
       WHERE public.whatsapp_phone_key(cp.numero_normalizado) = public.whatsapp_phone_key(v_tel);
    END IF;

    IF cardinality(v_contatos) = 1 THEN
      v_contato := v_contatos[1];
      SELECT company_id INTO v_empresa FROM public.contacts WHERE id = v_contato;
    ELSIF cardinality(v_empresas) = 1 THEN
      v_empresa := v_empresas[1];  -- vários contatos da mesma empresa, ou só o telefone da empresa
    ELSE
      v_ambiguo := coalesce(cardinality(v_contatos), 0) + coalesce(cardinality(v_empresas), 0) > 0;
    END IF;
  END IF;

  -- responsável: dono do contato, se ativo; senão o primeiro administrador ativo
  SELECT p.id INTO v_responsavel
    FROM public.contacts c JOIN public.profiles p ON p.id = c.user_id AND p.is_active IS TRUE
   WHERE c.id = v_contato;
  IF v_responsavel IS NULL THEN
    SELECT p.id INTO v_responsavel
      FROM public.profiles p
     WHERE p.is_active IS TRUE
     ORDER BY EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin') DESC,
              p.created_at ASC NULLS LAST
     LIMIT 1;
  END IF;

  -- 3. ninguém no cadastro com esse telefone
  IF v_contato IS NULL AND v_empresa IS NULL THEN
    IF v_responsavel IS NULL THEN
      RETURN 'SEM_RESPONSAVEL_ATIVO';  -- fica pendente e é reprocessável
    END IF;
    -- sem `source`: o enum data_source não tem valor de telefone; a origem fica em contact_phones.fonte
    INSERT INTO public.contacts (user_id, first_name, last_name, tags, notes, relationship_score)
    VALUES (v_responsavel, 'Contato Hello', '', ARRAY['cadastro_pendente'],
      'Cadastro pendente criado por ligação do Hello. Telefone: +55' || v_tel
        || CASE WHEN v_ambiguo THEN '. O número já aparece em mais de um cadastro: decidir com qual juntar' ELSE '' END
        || '. Triagem: juntar com o cliente existente ou completar o cadastro.', 0)
    RETURNING id INTO v_contato;
    INSERT INTO public.contact_phones (contact_id, numero, numero_normalizado, numero_e164,
      is_primary, is_whatsapp, is_verified, fonte, observacao)
    VALUES (v_contato, v_tel, v_tel, '+55' || v_tel, true, false, false, 'hello', 'Criado por ligação do Hello')
    ON CONFLICT DO NOTHING;
    v_pendente := true;
  END IF;

  -- 2. a ligação no histórico
  v_titulo := CASE
    WHEN v_recebida AND v_atendida THEN 'Ligação recebida'
    WHEN v_recebida THEN 'Ligação recebida não atendida'
    WHEN v_atendida THEN 'Ligação feita'
    ELSE 'Ligação feita sem resposta' END;
  INSERT INTO public.interactions (contact_id, company_id, channel, type, direction, status, title,
    data_interacao, duracao_segundos, external_id, source_system, metadata)
  VALUES (v_contato, v_empresa, 'telefone', 'call', CASE WHEN v_recebida THEN 'inbound' ELSE 'outbound' END,
    'concluido', v_titulo, v_quando, v_duracao, v_ligacao, 'hello',
    jsonb_strip_nulls(jsonb_build_object('desfecho', v_status, 'agente', v_agente, 'telefone', v_tel,
      'origem_sistema', p_evento.dados->>'origem_sistema', 'evento_id', p_evento.evento_id,
      'contact_pending', v_pendente, 'ambiguous_phone', v_ambiguo)))
  ON CONFLICT (external_id) WHERE source_system = 'hello' DO NOTHING
  RETURNING id INTO v_interacao;
  IF v_interacao IS NULL THEN
    RETURN 'OK';  -- duas entregas ao mesmo tempo: a outra gravou
  END IF;

  -- 4. cliente ligou e ninguém atendeu
  IF v_recebida AND NOT v_atendida AND v_responsavel IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.tasks t
        WHERE t.task_type = 'call' AND t.status IN ('pending', 'in_progress')
          AND t.title LIKE 'Retornar ligação%'
          AND (t.contact_id = v_contato OR (v_contato IS NULL AND t.contact_id IS NULL AND t.company_id = v_empresa))) THEN
    INSERT INTO public.tasks (user_id, contact_id, company_id, title, description, status, priority, task_type, due_date)
    VALUES (v_responsavel, v_contato, v_empresa, 'Retornar ligação: +55' || v_tel,
      'O cliente ligou em ' || to_char(v_quando AT TIME ZONE 'America/Sao_Paulo', 'DD/MM/YYYY HH24:MI')
        || ' e ninguém atendeu.'
        || CASE WHEN v_pendente THEN ' Número ainda sem cadastro: ao retornar, completar ou juntar com o cliente existente.' ELSE '' END,
      'pending', 'high', 'call', (now() AT TIME ZONE 'America/Sao_Paulo')::date);
  END IF;
  RETURN 'OK';
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_evento_inbox_aplicar_ligacao(public.evento_inbox) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_evento_inbox_aplicar_ligacao(public.evento_inbox) TO service_role;

-- Mesmo corpo de 20261217090000 + o desvio de ligacao.registrada.
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  v_empresa uuid;
  v_contato uuid;
  v_ref text;
  v_orc text;
  v_quando timestamptz;
  v_res jsonb;
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
BEGIN
  IF p_evento.tipo IN ('compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta') THEN
    RETURN public.fn_evento_inbox_aplicar_fornecedor(p_evento);
  END IF;
  IF p_evento.tipo = 'ligacao.registrada' THEN
    RETURN public.fn_evento_inbox_aplicar_ligacao(p_evento);
  END IF;
  IF p_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado') THEN
    RETURN 'IGNORADO';  -- tipo que o Singu recebe mas não transforma em registro
  END IF;

  IF coalesce(p_evento.ids->>'singu_empresa_id', '') !~ c_uuid THEN
    RETURN 'SEM_EMPRESA_DO_SINGU';
  END IF;
  SELECT id INTO v_empresa FROM public.companies WHERE id = (p_evento.ids->>'singu_empresa_id')::uuid;
  IF v_empresa IS NULL THEN
    RETURN 'EMPRESA_NAO_ENCONTRADA';
  END IF;
  IF coalesce(p_evento.ids->>'singu_contato_id', '') ~ c_uuid THEN
    SELECT id INTO v_contato FROM public.contacts WHERE id = (p_evento.ids->>'singu_contato_id')::uuid;
  END IF;

  IF p_evento.tipo = 'pedido.formalizado' THEN
    v_ref := nullif(p_evento.ids->>'champions_pedido_id', '');
    v_quando := coalesce(nullif(p_evento.dados->>'formalizado_em', '')::timestamptz, p_evento.ocorrido_em, now());
    IF v_ref IS NULL THEN
      RETURN 'SEM_PEDIDO';
    END IF;
    v_res := public.registrar_pedido_erp(jsonb_build_object(
      'company_id', v_empresa,
      'pedido_id', v_ref,
      'data_pedido', (v_quando AT TIME ZONE 'America/Sao_Paulo')::date,
      'valor', p_evento.dados->>'valor_total',
      'origem', 'ERP',
      'evento_id', p_evento.evento_id,
      'ids', p_evento.ids,
      'dados', p_evento.dados));
    IF v_res->>'status' = 'error' THEN
      RETURN v_res->>'code';
    END IF;
    IF v_contato IS NOT NULL THEN
      UPDATE public.customer_purchases SET contact_id = v_contato
       WHERE origem = 'ERP' AND origem_pedido_id = v_ref AND contact_id IS NULL;
    END IF;
    -- o contrato do pedido.formalizado fecha `ids`; o orçamento de origem viaja em `dados`
    v_orc := coalesce(nullif(p_evento.dados->>'gifts_orcamento_id', ''), nullif(p_evento.ids->>'gifts_orcamento_id', ''));
    IF v_orc IS NOT NULL THEN
      UPDATE public.customer_quotes SET pedido_id = v_ref, convertido_em = v_quando, updated_at = now()
       WHERE origem = 'GIFTS' AND origem_orcamento_id = v_orc AND pedido_id IS NULL;
    END IF;
    RETURN 'OK';
  END IF;

  -- orcamento.enviado
  v_ref := nullif(p_evento.ids->>'gifts_orcamento_id', '');
  IF v_ref IS NULL THEN
    RETURN 'SEM_ORCAMENTO';
  END IF;
  v_quando := coalesce(nullif(p_evento.dados->>'enviado_em', '')::timestamptz, p_evento.ocorrido_em, now());
  INSERT INTO public.customer_quotes
    (company_id, contact_id, origem, origem_orcamento_id, numero, enviado_em, validade, valor_total, canais, raw)
  VALUES
    (v_empresa, v_contato, 'GIFTS', v_ref, p_evento.dados->>'numero', v_quando,
     nullif(p_evento.dados->>'validade', '')::date,
     nullif(p_evento.dados->>'valor_total', '')::numeric(14,2),
     coalesce(ARRAY(SELECT jsonb_array_elements_text(
       CASE WHEN jsonb_typeof(p_evento.dados->'canais') = 'array' THEN p_evento.dados->'canais' ELSE '[]'::jsonb END)), '{}'),
     jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids, 'dados', p_evento.dados))
  ON CONFLICT (origem, origem_orcamento_id) DO UPDATE SET
    -- reenvio do mesmo orçamento: vale o envio mais recente; o vínculo com o pedido é preservado
    contact_id = coalesce(EXCLUDED.contact_id, public.customer_quotes.contact_id),
    numero = coalesce(EXCLUDED.numero, public.customer_quotes.numero),
    enviado_em = GREATEST(EXCLUDED.enviado_em, public.customer_quotes.enviado_em),
    validade = coalesce(EXCLUDED.validade, public.customer_quotes.validade),
    valor_total = coalesce(EXCLUDED.valor_total, public.customer_quotes.valor_total),
    canais = EXCLUDED.canais,
    raw = EXCLUDED.raw,
    updated_at = now();
  RETURN 'OK';
END;
$fn$;

-- Mesmo corpo de 20261217090000 + ligacao.registrada na lista.
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
RETURNS TABLE (evento_id uuid, tipo text, resultado text)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  r public.evento_inbox;
  v_resultado text;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT * FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta',
                      'ligacao.registrada')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    BEGIN
      v_resultado := public.fn_evento_inbox_aplicar(r);
    EXCEPTION WHEN OTHERS THEN
      v_resultado := 'ERRO: ' || SQLERRM;
    END;
    IF v_resultado = 'OK' THEN
      UPDATE public.evento_inbox e SET processado_em = now() WHERE e.evento_id = r.evento_id;
    END IF;
    evento_id := r.evento_id; tipo := r.tipo; resultado := v_resultado;
    RETURN NEXT;
  END LOOP;
END;
$fn$;

COMMIT;

-- DOWN MIGRATION (Rollback): recriar fn_evento_inbox_aplicar e fn_evento_inbox_reprocessar de
-- 20261217090000 e depois:
-- DROP FUNCTION IF EXISTS public.fn_evento_inbox_aplicar_ligacao(public.evento_inbox);
-- DROP INDEX IF EXISTS public.uq_interactions_hello_ligacao;
-- As interações, contatos e tarefas já gravados ficam (interação nunca é apagada).
