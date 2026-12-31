CREATE OR REPLACE FUNCTION public.fn_vendas_definir_metas_atividade(p_calls integer, p_emails integer, p_meetings integer, p_linkedin integer, p_whatsapp integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_sp uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if least(p_calls, p_emails, p_meetings, p_linkedin, p_whatsapp) < 0
     or greatest(p_calls, p_emails, p_meetings, p_linkedin, p_whatsapp) > 500 then
    raise exception 'meta diaria fora da faixa permitida (0 a 500)' using errcode = '22023';
  end if;

  insert into public.activity_goals
    (salesperson_id, calls_goal, emails_goal, meetings_goal, linkedin_goal, whatsapp_goal)
  values (v_sp, p_calls, p_emails, p_meetings, p_linkedin, p_whatsapp)
  on conflict (salesperson_id) do update
    set calls_goal = excluded.calls_goal,
        emails_goal = excluded.emails_goal,
        meetings_goal = excluded.meetings_goal,
        linkedin_goal = excluded.linkedin_goal,
        whatsapp_goal = excluded.whatsapp_goal,
        updated_at = now();
end $function$
