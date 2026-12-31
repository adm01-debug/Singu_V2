CREATE OR REPLACE FUNCTION public.fn_vendas_desempenho_painel()
 RETURNS TABLE(salesperson_id uuid, nome text, total_xp integer, nivel integer, xp_proximo_nivel integer, calls_goal integer, emails_goal integer, meetings_goal integer, linkedin_goal integer, whatsapp_goal integer, calls_hoje integer, emails_hoje integer, meetings_hoje integer, linkedin_hoje integer, whatsapp_hoje integer, sound_enabled boolean, sound_volume numeric, celebration_sound text, notification_sound text, conquistas integer, vendas_ganhas integer, vendas_perdidas integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_sp uuid;
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    return;
  end if;
  perform public.fn_vendas_garantir_conta(v_sp);

  return query
  with atividade as (
    select
      count(*) filter (where a.activity_type = 'call')::integer as calls,
      count(*) filter (where a.activity_type = 'email')::integer as emails,
      count(*) filter (where a.activity_type = 'meeting')::integer as meetings,
      count(*) filter (where a.activity_type = 'linkedin')::integer as linkedin,
      count(*) filter (where a.activity_type = 'whatsapp')::integer as whatsapp
    from public.sales_activities a
    where a.salesperson_id = v_sp
      and a.deleted_at is null
      and (a.created_at at time zone 'America/Sao_Paulo')::date = v_hoje
  )
  select
    v_sp,
    sp.name,
    x.total_xp,
    x.current_level,
    x.xp_to_next_level,
    g.calls_goal, g.emails_goal, g.meetings_goal, g.linkedin_goal, g.whatsapp_goal,
    atv.calls, atv.emails, atv.meetings, atv.linkedin, atv.whatsapp,
    p.sound_enabled, p.sound_volume, p.celebration_sound, p.notification_sound,
    (select count(*)::integer from public.achievements ac where ac.salesperson_id = v_sp),
    (select count(*)::integer from public.deal_outcomes o where o.salesperson_id = v_sp and o.outcome = 'won'),
    (select count(*)::integer from public.deal_outcomes o where o.salesperson_id = v_sp and o.outcome = 'lost')
  from public.salespeople sp
  cross join atividade atv
  left join public.salesperson_xp x on x.salesperson_id = sp.id
  left join public.activity_goals g on g.salesperson_id = sp.id
  left join public.salesperson_preferences p on p.salesperson_id = sp.id
  where sp.id = v_sp;
end $function$
