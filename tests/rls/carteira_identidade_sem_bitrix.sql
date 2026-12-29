-- Substituição do Bitrix24: a carteira funciona para o vendedor que não tem
-- profiles.bitrix_user_id. Antes de 20261227160000, fn_usuario_app_id() lia só o id do Bitrix,
-- então vendedor sem esse campo não conseguia proteger empresa (SEM_VINCULO_VENDEDOR) e via a
-- carteira vazia.
--
-- Regra provada aqui (fn_usuario_app_id):
--   1) profiles.bitrix_user_id, quando existe, continua mandando;
--   2) sem ele, vale public.users.id da ficha ATIVA com o mesmo e-mail (lower);
--   3) login sem ficha ativa continua sem identidade — não ganha carteira por acidente.
--
-- O teste monta os três casos dentro da transação e desfaz tudo no fim; não depende de dado real.
BEGIN;

DO $pre$
BEGIN
  IF to_regprocedure('public.fn_usuario_app_id()') IS NULL THEN
    RAISE EXCEPTION 'fn_usuario_app_id não existe: a carteira não tem como identificar o vendedor';
  END IF;
END;
$pre$;

-- Caso A: login SEM bitrix_user_id, com ficha ativa de mesmo e-mail -> deve achar a ficha (fonte 2).
-- Caso B: login COM bitrix_user_id -> deve continuar devolvendo o id do Bitrix (fonte 1, intocado).
-- Caso C: login SEM bitrix_user_id e com ficha INATIVA -> deve continuar sem identidade (NULL).
DO $corpo$
DECLARE
  v_a uuid := gen_random_uuid();
  v_b uuid := gen_random_uuid();
  v_c uuid := gen_random_uuid();
  v_id_a integer;
  v_id_b integer;
  v_id_c integer;
  v_bitrix integer;  -- ficha legada do caso B (bitrix_user_id é FK para users.id)
  v_email_a text;
  v_email_b text;
  v_email_c text;
  v_obtido integer;
BEGIN
  -- Mesmas colunas que os outros testes do gate usam (o banco descartável traz um stub de auth.users).
  -- O e-mail leva o uuid do próprio login: profiles.email é UNIQUE e o arquivo pode rodar mais de uma vez
  -- no mesmo banco (o wrapper da transação não é o mesmo de execução a execução).
  v_email_a := 'sem-bitrix-a+' || replace(v_a::text, '-', '') || '@rls.example.invalid';
  v_email_b := 'com-bitrix-b+' || replace(v_b::text, '-', '') || '@rls.example.invalid';
  v_email_c := 'inativo-c+'   || replace(v_c::text, '-', '') || '@rls.example.invalid';

  INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password,
                          confirmed_at, created_at, updated_at)
  VALUES
    (v_a, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     v_email_a, 'x', now(), now(), now()),
    (v_b, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     v_email_b, 'x', now(), now(), now()),
    (v_c, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     v_email_c, 'x', now(), now(), now());

  -- O trigger on_auth_user_created já cria o profile de cada login; aqui só se acerta o vínculo
  -- legado (caso B) e se garante que A e C ficam sem ele.

  INSERT INTO public.users (name, email, is_active, is_vendedor)
  VALUES ('RLS sem bitrix A', v_email_a, true, true)
  RETURNING id INTO v_id_a;
  INSERT INTO public.users (name, email, is_active, is_vendedor)
  VALUES ('RLS inativa C', v_email_c, false, true)
  RETURNING id INTO v_id_c;

  -- Ficha legada do caso B: bitrix_user_id aponta para users.id (FK profiles_bitrix_user_id_fkey),
  -- então o "id do Bitrix" é literalmente um id de ficha — é isso que a função devolve hoje.
  INSERT INTO public.users (name, email, is_active, is_vendedor)
  VALUES ('RLS legado B', 'legado-b+' || replace(v_b::text, '-', '') || '@rls.example.invalid', true, true)
  RETURNING id INTO v_id_b;

  -- Só agora se acerta o vínculo legado do caso B (profile.bitrix_user_id = FK para users.id) e se garante
  -- que A e C ficam sem ele. O trigger on_auth_user_created já criou o profile de cada login.
  UPDATE public.profiles SET bitrix_user_id = NULL WHERE id IN (v_a, v_c);
  UPDATE public.profiles SET bitrix_user_id = v_id_b WHERE id = v_b;

  -- ---------- Caso A: substitui o Bitrix pela ficha do próprio sistema ----------
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_a)::text, true);
  v_obtido := public.fn_usuario_app_id();
  IF v_obtido IS DISTINCT FROM v_id_a THEN
    RAISE EXCEPTION 'caso A: vendedor sem bitrix_user_id devia resolver pela ficha %, veio %',
      v_id_a, coalesce(v_obtido::text, 'NULL');
  END IF;

  -- Prova de ponta a ponta: a função de carteira que recusava passa a reconhecer o vínculo.
  IF jsonb_extract_path_text(public.carteira_minhas_vagas(), 'vendedor_vinculado') IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'caso A: carteira_minhas_vagas continua dizendo vendedor_vinculado=false';
  END IF;

  -- ---------- Caso B: quem já tinha vínculo do Bitrix não muda ----------
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_b)::text, true);
  v_obtido := public.fn_usuario_app_id();
  IF v_obtido IS DISTINCT FROM v_id_b THEN
    RAISE EXCEPTION 'caso B: bitrix_user_id mandava e passou a devolver % (esperado %)',
      coalesce(v_obtido::text, 'NULL'), v_id_b;
  END IF;

  -- ---------- Caso C: ficha inativa não dá identidade ----------
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_c)::text, true);
  v_obtido := public.fn_usuario_app_id();
  IF v_obtido IS NOT NULL THEN
    RAISE EXCEPTION 'caso C: login com ficha inativa ganhou identidade % (devia ser NULL)', v_obtido;
  END IF;

  RAISE NOTICE 'carteira_identidade_sem_bitrix: 3 casos OK';
END;
$corpo$;

ROLLBACK;
