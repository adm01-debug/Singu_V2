CREATE OR REPLACE FUNCTION public.fn_vendas_garantir_conta(p_salesperson uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
begin
  if p_salesperson is null then
    return;
  end if;
  insert into public.salesperson_xp (salesperson_id) values (p_salesperson)
    on conflict (salesperson_id) do nothing;
  insert into public.activity_goals (salesperson_id) values (p_salesperson)
    on conflict (salesperson_id) do nothing;
  insert into public.salesperson_preferences (salesperson_id) values (p_salesperson)
    on conflict (salesperson_id) do nothing;
end $function$
