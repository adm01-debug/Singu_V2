-- Registrar ligacao, email e visita volta a funcionar; contagem por canal tambem.
--
-- Causa: as cinco funcoes escreviam/liam colunas que `interactions` nao tem mais --
-- tipo_interacao, canal, resumo_interacao, followup_pendente -- e falhavam com 42703 antes de
-- gravar qualquer linha. Alem disso o INSERT nao preenchia user_id, exigido pela RLS
-- (`singu_interactions_insert`: auth.uid() = user_id), nem channel e direction, que sao NOT NULL
-- sem default: mesmo compilando, o INSERT seria recusado.
--
-- Mapeamento, decidido pelos dados das 10.461 linhas existentes (nao por suposicao):
--   tipo_interacao    -> type      (dominio em uso: call, commercial, email, meeting, social,
--                                   system, whatsapp -- por isso 'call'/'email'/'meeting')
--   canal             -> channel   (dominio em uso em portugues: telefone, email, presencial,
--                                   comercial, redes_sociais, sistema, whatsapp)
--   resumo_interacao  -> conteudo e content (identicas em 10.456 de 10.456 linhas preenchidas;
--                                   gravar as duas evita criar a primeira divergencia.
--                                   `resumo` nao serve: so 5 linhas preenchidas)
--   followup_pendente -> requer_followup (followup_concluido ja tem default false)
--   usuario_responsavel_id: coluna mantida, continua recebendo o id inteiro do vendedor
--   user_id: passa a receber auth.uid(), sem o que a RLS recusa o INSERT
--   direction: 'outbound' -- quem registra e o vendedor (dominio em uso: inbound, outbound)
--
-- Em schedule_visit a data agendada passa a ir tambem para `data_agendada`, a coluna propria,
-- alem de data_followup como antes: sem isso a visita agendada nao aparece em nenhuma agenda.
--
-- Idempotente: CREATE OR REPLACE com as mesmas assinaturas e os mesmos retornos jsonb.
-- Rollback: reaplicar a versao anterior destas cinco funcoes (migrations anteriores no historico).

CREATE OR REPLACE FUNCTION public.register_call(p_company_id uuid, p_vendedor_id integer, p_resumo text DEFAULT NULL::text, p_data_followup timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'call', 'telefone', 'outbound', p_resumo, p_resumo,
    auth.uid(), p_vendedor_id, p_data_followup, p_data_followup IS NOT NULL
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'tipo', 'ligacao',
    'message', 'Ligação registrada com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.register_email(p_company_id uuid, p_vendedor_id integer, p_resumo text DEFAULT NULL::text, p_data_followup timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'email', 'email', 'outbound', p_resumo, p_resumo,
    auth.uid(), p_vendedor_id, p_data_followup, p_data_followup IS NOT NULL
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'tipo', 'email',
    'message', 'Email registrado com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.register_visit(p_company_id uuid, p_vendedor_id integer, p_resumo text DEFAULT NULL::text, p_data_followup timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'meeting', 'presencial', 'outbound', p_resumo, p_resumo,
    auth.uid(), p_vendedor_id, p_data_followup, p_data_followup IS NOT NULL
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'tipo', 'visita',
    'message', 'Visita registrada com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.schedule_visit(p_company_id uuid, p_vendedor_id integer, p_data_agendada timestamp with time zone, p_observacao text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
  v_texto text;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  v_texto := COALESCE(p_observacao, 'Visita agendada');

  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_agendada, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'meeting', 'presencial', 'outbound', v_texto, v_texto,
    auth.uid(), p_vendedor_id, p_data_agendada, p_data_agendada, true
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'data_agendada', p_data_agendada,
    'message', 'Visita agendada com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_interaction_counts_by_type(p_company_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_object_agg(COALESCE(canal, 'outros'), cnt)
  INTO result
  FROM (
    SELECT channel AS canal, COUNT(*) as cnt
    FROM interactions
    WHERE (p_company_id IS NULL OR company_id = p_company_id)
    GROUP BY channel
  ) t;

  RETURN COALESCE(result, '{}'::jsonb);
END;
$function$;

-- Verificacao: as cinco tem de compilar. Se qualquer uma continuar reprovada, a migration falha.
DO $$
DECLARE
  v_quebradas text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'plpgsql_check') THEN
    RAISE NOTICE 'plpgsql_check ausente: verificacao estatica nao executada';
    RETURN;
  END IF;

  SELECT string_agg(DISTINCT f.assinatura, ', ')
    INTO v_quebradas
  FROM (
    SELECT p.oid, p.oid::regprocedure::text AS assinatura
    FROM pg_proc p
    WHERE p.oid IN (
      'public.register_call(uuid,integer,text,timestamp with time zone)'::regprocedure,
      'public.register_email(uuid,integer,text,timestamp with time zone)'::regprocedure,
      'public.register_visit(uuid,integer,text,timestamp with time zone)'::regprocedure,
      'public.schedule_visit(uuid,integer,timestamp with time zone,text)'::regprocedure,
      'public.get_interaction_counts_by_type(uuid)'::regprocedure
    )
  ) f
  WHERE EXISTS (
    SELECT 1 FROM plpgsql_check_function_tb(f.oid, fatal_errors => true) c
    WHERE (c).level = 'error'
  );

  IF v_quebradas IS NOT NULL THEN
    RAISE EXCEPTION 'Funcoes ainda reprovadas no plpgsql_check: %', v_quebradas;
  END IF;
END
$$;
