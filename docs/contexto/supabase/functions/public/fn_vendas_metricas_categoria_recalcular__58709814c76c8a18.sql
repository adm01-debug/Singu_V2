CREATE OR REPLACE FUNCTION public.fn_vendas_metricas_categoria_recalcular(p_data date DEFAULT CURRENT_DATE)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_dia date := coalesce(p_data, current_date);
  v_total numeric;
  v_linhas integer;
begin
  select coalesce(sum(s.amount), 0) into v_total
    from public.sales s
   where s.deleted_at is null
     and (s.created_at at time zone 'America/Sao_Paulo')::date = v_dia;

  if v_total <= 0 then
    delete from public.category_metrics where date = v_dia;
    return 0;
  end if;

  insert into public.category_metrics (date, category, percentage)
  select v_dia, s.category, round(100 * sum(s.amount) / v_total, 2)
    from public.sales s
   where s.deleted_at is null
     and (s.created_at at time zone 'America/Sao_Paulo')::date = v_dia
   group by s.category
  on conflict (date, category) do update
    set percentage = excluded.percentage;

  delete from public.category_metrics cm
   where cm.date = v_dia
     and not exists (
       select 1 from public.sales s
        where s.deleted_at is null
          and (s.created_at at time zone 'America/Sao_Paulo')::date = v_dia
          and s.category = cm.category);

  select count(*) into v_linhas from public.category_metrics where date = v_dia;
  return v_linhas;
end $function$
