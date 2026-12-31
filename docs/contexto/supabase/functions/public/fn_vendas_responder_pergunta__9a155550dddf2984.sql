CREATE OR REPLACE FUNCTION public.fn_vendas_responder_pergunta(p_id uuid, p_response text)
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
  if coalesce(btrim(p_response), '') = '' then
    raise exception 'escreva a resposta' using errcode = '22023';
  end if;

  update public.deal_chat_history h
     set response = btrim(p_response)
   where h.id = p_id
     and (h.salesperson_id = v_sp
          or exists (select 1 from public.sales s where s.id = h.deal_id and s.salesperson_id = v_sp));
  if not found then
    raise exception 'pergunta nao encontrada na sua carteira' using errcode = '42501';
  end if;
end $function$
