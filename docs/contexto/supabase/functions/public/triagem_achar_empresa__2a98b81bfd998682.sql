CREATE OR REPLACE FUNCTION public.triagem_achar_empresa(p_contact_id uuid, OUT company_id uuid, OUT metodo text)
 RETURNS record
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  c_nossas   constant text := '(promo ?brindes|brasil marcas|brindes ?web|promo gifts)';
  v_texto    text;
  v_cnpjs    text[];
  v_emails   text[];
  v_dominios text[];
  v_ids      uuid[];
BEGIN
  SELECT string_agg(y.content, E'\n') INTO v_texto
    FROM (SELECT m.content FROM public.whatsapp_messages m
           WHERE m.contact_id = p_contact_id AND NOT m.from_me AND m.message_type = 'text'
           ORDER BY m."timestamp" DESC LIMIT 200) y;
  IF v_texto IS NULL THEN RETURN; END IF;

  SELECT array_agg(DISTINCT regexp_replace(r[1], '\D', '', 'g')) INTO v_cnpjs
    FROM regexp_matches(v_texto, '(?<![0-9])([0-9]{2}\.?[0-9]{3}\.?[0-9]{3}/?[0-9]{4}-?[0-9]{2})(?![0-9])', 'g') r;
  IF v_cnpjs IS NOT NULL THEN
    SELECT array_agg(DISTINCT c.id) INTO v_ids FROM public.companies c
     WHERE c.cnpj IS NOT NULL AND c.deleted_at IS NULL
       AND regexp_replace(c.cnpj, '\D', '', 'g') = ANY (v_cnpjs)
       AND concat_ws(' ', c.nome_crm, c.razao_social) !~* c_nossas;
    IF cardinality(v_ids) = 1 THEN company_id := v_ids[1]; metodo := 'CNPJ escrito na conversa'; RETURN; END IF;
  END IF;

  SELECT array_agg(DISTINCT lower(r[1])) INTO v_emails
    FROM regexp_matches(v_texto, '([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,})', 'g') r
   WHERE lower(r[1]) !~ '@(promobrindes|brindesweb)\.com\.br$';
  IF v_emails IS NULL THEN RETURN; END IF;

  SELECT array_agg(DISTINCT c.id) INTO v_ids
    FROM public.company_emails e JOIN public.companies c ON c.id = e.company_id AND c.deleted_at IS NULL
   WHERE lower(e.email::text) = ANY (v_emails) AND concat_ws(' ', c.nome_crm, c.razao_social) !~* c_nossas;
  IF cardinality(v_ids) = 1 THEN company_id := v_ids[1]; metodo := 'e-mail escrito na conversa'; RETURN; END IF;

  -- Mesma lista de provedores gratuitos usada na carga de 09/12 (scripts/conversas/conversas_empresas.py).
  SELECT array_agg(DISTINCT split_part(e, '@', 2)) INTO v_dominios FROM unnest(v_emails) e
   WHERE split_part(e, '@', 2) <> ALL (ARRAY[
     'gmail.com','googlemail.com','hotmail.com','hotmail.com.br','outlook.com','outlook.com.br','live.com',
     'live.com.br','msn.com','yahoo.com','yahoo.com.br','ymail.com','bol.com.br','uol.com.br','terra.com.br',
     'ig.com.br','globo.com','globomail.com','icloud.com','me.com','mac.com','aol.com','protonmail.com',
     'proton.me','zipmail.com.br','r7.com','oi.com.br','superig.com.br','pop.com.br','gmx.com','mail.com',
     'yandex.com','zoho.com','tutanota.com','brturbo.com.br','click21.com.br','estadao.com.br','veloxmail.com.br']);
  IF v_dominios IS NOT NULL THEN
    SELECT array_agg(DISTINCT c.id) INTO v_ids
      FROM public.company_emails e JOIN public.companies c ON c.id = e.company_id AND c.deleted_at IS NULL
     WHERE split_part(lower(e.email::text), '@', 2) = ANY (v_dominios)
       AND concat_ws(' ', c.nome_crm, c.razao_social) !~* c_nossas;
    IF cardinality(v_ids) = 1 THEN company_id := v_ids[1]; metodo := 'dominio do e-mail'; RETURN; END IF;
  END IF;
END;
$function$
