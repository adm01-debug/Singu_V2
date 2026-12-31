CREATE OR REPLACE FUNCTION public.empresa_contatos_vinculados(p_company_id uuid)
 RETURNS TABLE(vinculo_id uuid, contact_id uuid, nome text, papel text, cargo text, empresa text, telefone text, email text, desde date, abre_ficha boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  WITH eu AS MATERIALIZED (
    SELECT auth.uid() AS id, public.has_role(auth.uid(), 'admin'::public.app_role) AS admin,
           public.has_role(auth.uid(), 'manager'::public.app_role) AS gestor, public.fn_pode_ver_reprovadas_ic() AS ve_reprovada
     WHERE auth.uid() IS NOT NULL
  ), minhas AS MATERIALIZED (SELECT m AS id FROM public.fn_carteira_minhas_empresas() m)
  SELECT r.id, ct.id, btrim(concat_ws(' ', ct.first_name, ct.last_name)), r.role::text,
         coalesce(r.metadata->>'cargo', ct.role_title), pr.nome_crm,
         (SELECT p.numero FROM public.contact_phones p
           WHERE p.contact_id = ct.id AND coalesce(p.phone_type::text, '') NOT IN ('celular_pessoal', 'invalido')
             -- Confirmado por alguém, ou fixo de verdade: DDD + número que começa de 2 a 5, ou 0800/0300. Fixo de 10
             -- dígitos começando de 6 a 9 é celular antigo sem o nono dígito: espera confirmação, como os celulares.
             AND (p.numero_da_empresa OR (p.phone_type::text = 'fixo_comercial'
                  AND p.numero_normalizado ~ '^([0-9]{2}[2-5][0-9]{7}|0?[38]00[0-9]{6,7})$'))
           ORDER BY p.is_primary DESC NULLS LAST, p.created_at, p.id LIMIT 1)::text,
         (SELECT e.email FROM public.contact_emails e
           WHERE e.contact_id = ct.id AND e.email_type::text IN ('corporativo', 'comercial', 'compras', 'financeiro', 'marketing', 'nfe')
           ORDER BY e.is_primary DESC NULLS LAST, e.created_at, e.id LIMIT 1)::text,
         r.started_at,
         (ct.user_id = eu.id OR eu.gestor OR coalesce(ct.company_id IN (SELECT id FROM minhas), false))
    FROM eu
    JOIN public.companies alvo ON alvo.id = p_company_id AND alvo.deleted_at IS NULL
     AND (alvo.user_id = eu.id OR eu.admin OR eu.gestor OR alvo.id IN (SELECT id FROM minhas))
     AND (alvo.ic_reprovada_em IS NULL OR eu.ve_reprovada)
    JOIN public.entity_relationships r ON r.to_type = 'company' AND r.to_id = alvo.id AND r.from_type = 'contact'
     AND (r.ended_at IS NULL OR r.ended_at > current_date)
    JOIN public.contacts ct ON ct.id = r.from_id AND ct.deleted_at IS NULL
     AND (eu.ve_reprovada OR NOT public.fn_empresa_reprovada_ic(ct.company_id))
    LEFT JOIN public.companies pr ON pr.id = ct.company_id AND pr.deleted_at IS NULL
   ORDER BY 3
$function$
