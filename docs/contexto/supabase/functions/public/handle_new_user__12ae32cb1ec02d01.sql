CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_nome  text;
  v_papel record;
BEGIN
  v_nome := NULLIF(btrim(concat_ws(' ',
              NEW.raw_user_meta_data ->> 'first_name',
              NEW.raw_user_meta_data ->> 'last_name')), '');

  INSERT INTO public.profiles (id, email, first_name, last_name)
  VALUES (
    NEW.id,
    NEW.email,
    NEW.raw_user_meta_data ->> 'first_name',
    NEW.raw_user_meta_data ->> 'last_name'
  );

  -- Equipe operacional (rodizio, carteira, avaliacao de parceiros). O papel mora em user_roles
  -- ('salesperson' | 'admin'); quem nao tem papel ainda entra inativo, para nao receber lead por engano.
  BEGIN
    SELECT p.is_active,
           EXISTS (SELECT 1 FROM public.user_roles r
                    WHERE r.user_id = NEW.id AND r.role = 'salesperson') AS vende
      INTO v_papel
      FROM public.profiles p WHERE p.id = NEW.id;

    INSERT INTO public.users (name, email, is_active, is_vendedor, is_sdr)
    SELECT COALESCE(v_nome, NULLIF(split_part(NEW.email, '@', 1), ''), NEW.email, 'Novo usuário'),
           NEW.email,
           COALESCE(v_papel.is_active, false) AND COALESCE(v_papel.vende, false),
           COALESCE(v_papel.vende, false),
           false
     WHERE NOT EXISTS (
       SELECT 1 FROM public.users u WHERE lower(u.email) = lower(NEW.email)
     );
  EXCEPTION WHEN OTHERS THEN
    -- Nunca derruba o cadastro do Auth por causa da linha da equipe: a pessoa continua entrando e
    -- aparece no painel de equipe para ser ajustada a mao.
    RAISE WARNING 'handle_new_user: nao criou public.users para % (%): %', NEW.email, NEW.id, SQLERRM;
  END;

  RETURN NEW;
END;
$function$
