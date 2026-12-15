CREATE OR REPLACE FUNCTION public.fn_xp_nivel(p_total integer)
 RETURNS integer
 LANGUAGE plpgsql
 IMMUTABLE PARALLEL SAFE
AS $function$
declare
  v_nivel integer := 1;
begin
  if p_total is null or p_total <= 0 then
    return 1;
  end if;
  while v_nivel < 100 and p_total >= public.fn_xp_limiar(v_nivel + 1) loop
    v_nivel := v_nivel + 1;
  end loop;
  return v_nivel;
end $function$
