CREATE OR REPLACE FUNCTION public.fn_sales_activities_xp()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_xp integer;
begin
  if new.salesperson_id is null then
    return null;
  end if;
  v_xp := case new.activity_type
            when 'meeting' then 15
            when 'call' then 5
            when 'linkedin' then 3
            when 'whatsapp' then 3
            when 'email' then 2
            else 1
          end;
  perform public.fn_xp_conceder(
    new.salesperson_id, v_xp, 'atividade', new.id::text,
    'Atividade: ' || new.activity_type::text);
  return null;
exception when others then
  raise warning 'XP da atividade % nao creditado: %', new.id, sqlerrm;
  return null;
end $function$
