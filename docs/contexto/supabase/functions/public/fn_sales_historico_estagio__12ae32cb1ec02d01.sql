CREATE OR REPLACE FUNCTION public.fn_sales_historico_estagio()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
begin
  if tg_op = 'INSERT' then
    insert into public.deal_stage_history (sale_id, stage, entered_at)
    values (new.id, new.status, coalesce(new.created_at, now()));
  elsif new.status is distinct from old.status then
    update public.deal_stage_history
       set exited_at = now()
     where sale_id = new.id and exited_at is null;
    insert into public.deal_stage_history (sale_id, stage, entered_at)
    values (new.id, new.status, now());
  end if;
  return null;
exception when others then
  raise warning 'historico de estagio da venda % nao gravado: %', new.id, sqlerrm;
  return null;
end $function$
