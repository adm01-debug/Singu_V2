CREATE OR REPLACE FUNCTION public.fn_achievements_xp()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
begin
  perform public.fn_xp_conceder(
    new.salesperson_id, 25, 'conquista', new.id::text,
    'Conquista: ' || coalesce(new.achievement_type, 'daily_goal'));
  return null;
exception when others then
  raise warning 'XP da conquista % nao creditado: %', new.id, sqlerrm;
  return null;
end $function$
