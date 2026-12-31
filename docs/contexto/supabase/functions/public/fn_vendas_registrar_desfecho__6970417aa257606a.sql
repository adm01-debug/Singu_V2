CREATE OR REPLACE FUNCTION public.fn_vendas_registrar_desfecho(p_sale uuid, p_outcome text, p_reason text, p_notes text DEFAULT NULL::text)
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
  if p_outcome not in ('won', 'lost') then
    raise exception 'desfecho deve ser won ou lost' using errcode = '22023';
  end if;
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'informe o motivo do desfecho' using errcode = '22023';
  end if;
  if not exists (select 1 from public.sales s where s.id = p_sale and s.salesperson_id = v_sp) then
    raise exception 'venda nao encontrada na sua carteira' using errcode = '42501';
  end if;

  insert into public.deal_outcomes (sale_id, salesperson_id, outcome, reason, notes)
  values (p_sale, v_sp, p_outcome, btrim(p_reason), nullif(btrim(coalesce(p_notes, '')), ''))
  on conflict (sale_id) do update
    set outcome = excluded.outcome,
        salesperson_id = excluded.salesperson_id,
        reason = excluded.reason,
        notes = excluded.notes;
end $function$
