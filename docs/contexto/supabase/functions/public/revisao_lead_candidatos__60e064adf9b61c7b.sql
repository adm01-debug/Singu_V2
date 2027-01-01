CREATE OR REPLACE FUNCTION public.revisao_lead_candidatos(p_caso_id uuid)
 RETURNS TABLE(id uuid, nome text, detalhe text, vendedor text, por text[], total integer)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
DECLARE
  c record;
  v_empresa text;
  v_contato uuid;
  -- provedor de e-mail não diz de que empresa a pessoa é
  v_dominios text[];
BEGIN
  IF NOT public.fn_pode_ver_reprovadas_ic() THEN
    RAISE EXCEPTION 'Só admin, gestor ou Inteligência Comercial decidem casos da fila de revisão' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO c FROM public.fn_lead_do_caso(p_caso_id);
  IF c.lead_id IS NULL THEN RETURN; END IF;
  SELECT immutable_unaccent(lower(nullif(btrim(l.empresa_nome), ''))), l.contact_id INTO v_empresa, v_contato FROM public.leads l WHERE l.id = c.lead_id;

  IF c.campo = 'contact_id' THEN
    RETURN QUERY
    WITH achados AS (
      SELECT x.contato AS quem, 'e-mail'::text AS motivo FROM unnest(c.emails) e CROSS JOIN LATERAL public.fn_lead_candidatos(e, NULL, false) x
      UNION SELECT x.contato, 'telefone' FROM unnest(c.telefones) t CROSS JOIN LATERAL public.fn_lead_candidatos(NULL, t, false) x
    )
    SELECT p.id, coalesce(nullif(btrim(concat_ws(' ', p.first_name, p.last_name)), ''), 'Contato sem nome'), coalesce(e.nome_crm, e.nome_fantasia)::text,
           (SELECT u.name::text FROM public.customers cu JOIN public.users u ON u.id = cu.vendedor_id WHERE cu.company_id = p.company_id AND cu.deleted_at IS NULL),
           array_agg(DISTINCT a.motivo ORDER BY a.motivo), (count(*) OVER ())::integer
      FROM achados a JOIN public.contacts p ON p.id = a.quem LEFT JOIN public.companies e ON e.id = p.company_id
     GROUP BY p.id, e.id ORDER BY count(DISTINCT a.motivo) DESC, 2 LIMIT 10;
    RETURN;
  END IF;

  v_dominios := ARRAY(SELECT DISTINCT split_part(e, '@', 2) FROM unnest(c.emails) e
    WHERE split_part(e, '@', 2) !~ '^(gmail|googlemail|hotmail|outlook|live|msn|yahoo|ymail|rocketmail|uol|bol|terra|ig|icloud|me|globo|globomail|r7|zipmail|oi|proton|protonmail)\.(com|net|me)(\.br)?$');
  RETURN QUERY
  WITH numeros AS (  -- com e sem 55, com e sem o nono dígito
    SELECT DISTINCT p || n AS numero FROM unnest(c.telefones) t
      CROSS JOIN LATERAL (VALUES (t), (CASE WHEN t ~ '^\d{2}9\d{8}$' THEN left(t, 2) || substr(t, 4) WHEN t ~ '^\d{2}[6-9]\d{7}$' THEN left(t, 2) || '9' || substr(t, 3) END)) v(n)
      CROSS JOIN (VALUES (''), ('55')) x(p) WHERE n IS NOT NULL
  ), achados AS (
    SELECT t.company_id AS quem, 'telefone'::text AS motivo, 3 AS peso FROM public.company_phones t JOIN numeros n ON n.numero = t.numero_normalizado
    UNION SELECT m.company_id, 'e-mail', 3 FROM public.company_emails m WHERE lower(m.email::text) = ANY (c.emails)
    UNION SELECT p.company_id, 'empresa do contato', 3 FROM public.contacts p WHERE p.id = v_contato AND p.company_id IS NOT NULL
    UNION SELECT m.company_id, 'mesmo domínio', 1 FROM public.company_emails m WHERE split_part(lower(m.email::text), '@', 2) = ANY (v_dominios)
    UNION SELECT e.id, 'nome parecido', CASE WHEN similarity(immutable_unaccent(lower(e.nome_crm::text)), v_empresa) >= 0.8 THEN 2 ELSE 1 END
      FROM public.companies e WHERE immutable_unaccent(lower(e.nome_crm::text)) % v_empresa AND similarity(immutable_unaccent(lower(e.nome_crm::text)), v_empresa) >= 0.5
    UNION SELECT e.id, 'nome parecido', 1 FROM public.companies e WHERE e.razao_social % v_empresa AND similarity(e.razao_social, v_empresa) >= 0.5
  )
  SELECT e.id, coalesce(e.nome_crm, e.nome_fantasia, e.razao_social, 'Empresa sem nome')::text,
         nullif(concat_ws(' · ', nullif(e.cnpj::text, ''), (SELECT concat_ws('/', a2.cidade, a2.estado) FROM public.company_addresses a2 WHERE a2.company_id = e.id ORDER BY a2.is_primary DESC NULLS LAST LIMIT 1)), ''),
         (SELECT u.name::text FROM public.customers cu JOIN public.users u ON u.id = cu.vendedor_id WHERE cu.company_id = e.id AND cu.deleted_at IS NULL),
         array_agg(DISTINCT a.motivo ORDER BY a.motivo), (count(*) OVER ())::integer
    FROM achados a JOIN public.companies e ON e.id = a.quem AND e.deleted_at IS NULL
   GROUP BY e.id ORDER BY sum(a.peso) DESC, 2 LIMIT 10;
END;
$function$
