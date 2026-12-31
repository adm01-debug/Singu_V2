CREATE OR REPLACE FUNCTION public.check_at_risk_contacts()
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
    v_teto_alertas_por_dono CONSTANT integer := 20;
BEGIN
    UPDATE public.contacts c
    SET relationship_stage = 'at_risk'
    WHERE c.relationship_stage NOT IN ('lost', 'at_risk')
      AND (
        c.relationship_score < 30
        OR COALESCE(c.last_interaction_at, c.created_at) < now() - interval '30 days'
      )
      AND EXISTS (SELECT 1 FROM auth.users u WHERE u.id = c.user_id);

    WITH abertos AS (
        SELECT a.user_id, count(*) AS qtd
        FROM public.alerts a
        WHERE a.type = 'relationship_risk'
          AND a.actioned_at IS NULL
        GROUP BY a.user_id
    ),
    candidatos AS (
        SELECT c.id,
               c.user_id,
               row_number() OVER (
                   PARTITION BY c.user_id
                   ORDER BY COALESCE(c.last_interaction_at, c.created_at) NULLS FIRST
               ) AS posicao
        FROM public.contacts c
        JOIN auth.users u ON u.id = c.user_id
        WHERE c.relationship_stage = 'at_risk'
          AND NOT EXISTS (
              SELECT 1 FROM public.alerts a
              WHERE a.contact_id = c.id
                AND a.type = 'relationship_risk'
                AND a.actioned_at IS NULL
          )
    )
    INSERT INTO public.alerts (user_id, contact_id, title, message, description, type, priority)
    SELECT cd.user_id,
           cd.id,
           'Contato em Risco',
           'O contato esta sem interacao ha mais de 30 dias.',
           'O contato esta sem interacao ha mais de 30 dias.',
           'relationship_risk',
           'high'
    FROM candidatos cd
    LEFT JOIN abertos ab ON ab.user_id = cd.user_id
    WHERE cd.posicao + COALESCE(ab.qtd, 0) <= v_teto_alertas_por_dono;
END;
$function$
