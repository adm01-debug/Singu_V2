-- Resgatado de volume Docker orfao (esquema 0247eef7d29d); NAO e migration.
-- Itens: FUNCTION:verificar_papeis
-- Bancos de origem (exemplos): a7efa93df8ba/singu_rbac_teste (+0)

CREATE FUNCTION public.verificar_papeis(uid_persona uuid) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_proprio int;
  v_alheio int;
  v_qtd int;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(uid_persona::text, ''), false);
  SELECT count(*) FILTER (WHERE l.user_id = uid_persona),
         count(*) FILTER (WHERE l.user_id <> uid_persona),
         count(*)
    INTO v_proprio, v_alheio, v_qtd
    FROM public.leitura_papeis() l;
  RAISE NOTICE 'DBG % user=% uid=% qtd=% proprio=% alheio=%', current_setting('teste.persona'), current_user, uid_persona, v_qtd, v_proprio, v_alheio;
  CASE current_setting('teste.persona')
  WHEN 'admin' THEN
    IF v_qtd <> 2 THEN
      RAISE EXCEPTION 'admin passou a ver % linhas de user_roles (esperado: as 2 da fixture)', v_qtd;
    END IF;
  WHEN 'salesperson' THEN
    IF v_proprio <> 1 THEN
      RAISE EXCEPTION 'leitura_papeis deixou de devolver o proprio papel (useRBAC quebraria)';
    END IF;
    IF v_alheio > 0 THEN
      RAISE EXCEPTION 'usuario comum le papel alheio pela RPC exposta user_roles';
    END IF;
  ELSE
    IF v_alheio > 0 THEN
      RAISE EXCEPTION 'conta sem papel consulta o papel de outra conta pela RPC exposta';
    END IF;
  END CASE;
END $$;
