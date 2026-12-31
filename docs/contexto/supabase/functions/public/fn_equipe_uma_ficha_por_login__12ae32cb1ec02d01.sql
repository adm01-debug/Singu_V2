CREATE OR REPLACE FUNCTION public.fn_equipe_uma_ficha_por_login()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_ficha integer;
BEGIN
  IF TG_TABLE_NAME = 'users' THEN
    SELECT p.bitrix_user_id INTO v_ficha FROM public.profiles p
     WHERE lower(btrim(p.email)) = lower(btrim(NEW.email)) AND p.bitrix_user_id IS NOT NULL AND p.bitrix_user_id <> NEW.id LIMIT 1;
  ELSE
    SELECT u.id INTO v_ficha FROM public.users u WHERE lower(btrim(u.email)) = lower(btrim(NEW.email)) AND u.id <> NEW.bitrix_user_id LIMIT 1;
    -- Todo login novo ganha uma ficha vazia. Ligar a pessoa à ficha antiga dela solta a vazia; ficha em uso, quem decide é gente.
    IF v_ficha IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_ficha AND (u.is_vendedor OR u.is_sdr OR u.participa_rodizio_closer OR u.participa_rodizio_sdr))
       AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.vendedor_id = v_ficha OR c.sdr_id = v_ficha)
       AND NOT EXISTS (SELECT 1 FROM public.customer_ownership_history h WHERE h.vendedor_id = v_ficha) THEN
      INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)
      SELECT 'users', u.id::text, jsonb_build_object('email', u.email, 'is_active', u.is_active), 'ficha vazia do login: vale a ficha ' || NEW.bitrix_user_id, 'ligacao' FROM public.users u WHERE u.id = v_ficha;
      UPDATE public.users SET email = NULL, is_active = false WHERE id = v_ficha;
      v_ficha := NULL;
    END IF;
  END IF;
  IF v_ficha IS NOT NULL THEN
    RAISE EXCEPTION 'Este login já tem a ficha % na equipe. Use essa ficha, ou solte antes o e-mail dela.', v_ficha USING ERRCODE = 'unique_violation';
  END IF;
  RETURN NEW;
END;
$function$
