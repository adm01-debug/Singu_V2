CREATE OR REPLACE FUNCTION public.fn_xp_limiar(p_nivel integer)
 RETURNS integer
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
AS $function$ select greatest(0, 50 * p_nivel * (p_nivel - 1)) $function$
