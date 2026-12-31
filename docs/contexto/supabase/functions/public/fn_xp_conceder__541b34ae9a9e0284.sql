CREATE OR REPLACE FUNCTION public.fn_xp_conceder(p_salesperson uuid, p_xp integer, p_source_type text, p_source_id text DEFAULT NULL::text, p_descricao text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_total integer;
  v_nivel integer;
begin
  if p_salesperson is null or p_xp is null or p_xp <= 0 or coalesce(btrim(p_source_type), '') = '' then
    return;
  end if;
  if not exists (select 1 from public.salespeople sp where sp.id = p_salesperson) then
    return;
  end if;

  begin
    insert into public.xp_history (salesperson_id, xp_amount, source_type, source_id, description)
    values (p_salesperson, p_xp, btrim(p_source_type), p_source_id, p_descricao);
  exception when unique_violation then
    -- mesma origem ja pontuou: nada a fazer (gatilho repetido ou backfill reexecutado)
    return;
  end;

  select coalesce(sum(xp_amount), 0) into v_total
    from public.xp_history where salesperson_id = p_salesperson;
  v_nivel := public.fn_xp_nivel(v_total);

  insert into public.salesperson_xp (salesperson_id, total_xp, current_level, xp_to_next_level)
  values (p_salesperson, v_total, v_nivel, greatest(0, public.fn_xp_limiar(v_nivel + 1) - v_total))
  on conflict (salesperson_id) do update
    set total_xp = excluded.total_xp,
        current_level = excluded.current_level,
        xp_to_next_level = excluded.xp_to_next_level,
        updated_at = now();
end $function$
