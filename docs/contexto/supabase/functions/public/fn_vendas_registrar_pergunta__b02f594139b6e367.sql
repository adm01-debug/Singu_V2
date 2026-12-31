CREATE OR REPLACE FUNCTION public.fn_vendas_registrar_pergunta(p_sale uuid, p_question text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_sp uuid;
  v_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if coalesce(btrim(p_question), '') = '' then
    raise exception 'escreva a pergunta' using errcode = '22023';
  end if;
  if length(btrim(p_question)) > 2000 then
    raise exception 'pergunta acima de 2000 caracteres' using errcode = '22023';
  end if;
  if not exists (select 1 from public.sales s where s.id = p_sale and s.salesperson_id = v_sp) then
    raise exception 'venda nao encontrada na sua carteira' using errcode = '42501';
  end if;

  insert into public.deal_chat_history (deal_id, salesperson_id, question)
  values (p_sale, v_sp, btrim(p_question))
  returning id into v_id;
  return v_id;
end $function$
