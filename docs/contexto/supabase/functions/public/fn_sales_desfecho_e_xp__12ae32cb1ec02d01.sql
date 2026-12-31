CREATE OR REPLACE FUNCTION public.fn_sales_desfecho_e_xp()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_outcome text;
  v_xp integer;
begin
  if new.status is null or new.status not in ('completed', 'cancelled') then
    return null;
  end if;
  if tg_op = 'UPDATE' and old.status = new.status then
    return null;
  end if;

  v_outcome := case when new.status = 'completed' then 'won' else 'lost' end;

  insert into public.deal_outcomes (sale_id, salesperson_id, outcome, reason)
  values (
    new.id,
    new.salesperson_id,
    v_outcome,
    coalesce(
      nullif(btrim(new.delete_reason), ''),
      case when v_outcome = 'won' then 'venda concluida' else 'nao informado' end)
  )
  on conflict (sale_id) do update
    set outcome = excluded.outcome,
        salesperson_id = excluded.salesperson_id,
        -- motivo escrito por pessoa (via fn_vendas_registrar_desfecho) nao e sobrescrito
        reason = case
                   when public.deal_outcomes.reason in ('venda concluida', 'nao informado')
                     then excluded.reason
                   else public.deal_outcomes.reason
                 end;

  if v_outcome = 'won' and new.salesperson_id is not null then
    v_xp := greatest(10, least(500, floor(coalesce(new.amount, 0) / 100)::integer));
    perform public.fn_xp_conceder(
      new.salesperson_id, v_xp, 'venda', new.id::text,
      'Venda concluida: ' || coalesce(new.client_name, 'cliente'));
  end if;

  return null;
exception when others then
  raise warning 'desfecho da venda % nao gravado: %', new.id, sqlerrm;
  return null;
end $function$
