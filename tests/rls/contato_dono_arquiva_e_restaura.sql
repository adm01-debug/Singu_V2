-- O dono do contato arquiva e restaura; quem não é dono não vê, não arquiva e não restaura.
-- Trava o defeito de 26/12/2026: policy de SELECT com "deleted_at IS NULL" fazia o banco recusar o
-- próprio arquivamento (a linha nova precisa continuar visível para quem fez o UPDATE).
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'arquivo.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'arquivo.example.invalid'),
      updated_at = now();
DO $arquivo$
DECLARE
  dono uuid := gen_random_uuid();
  estranho uuid := gen_random_uuid();
  contato uuid;
  n integer;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (dono, dono::text || '@arquivo.example.invalid', '{"first_name":"Prova","last_name":"Dono"}'),
    (estranho, estranho::text || '@arquivo.example.invalid', '{"first_name":"Prova","last_name":"Estranho"}');
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (dono, 'Prova', 'Arquivar')
  RETURNING id INTO contato;

  -- 1) o dono arquiva
  PERFORM set_config('request.jwt.claim.sub', dono::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', dono, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  UPDATE public.contacts SET deleted_at = now() WHERE id = contato;
  GET DIAGNOSTICS n = ROW_COUNT;
  EXECUTE 'RESET ROLE';
  IF n <> 1 OR NOT EXISTS (SELECT 1 FROM public.contacts WHERE id = contato AND deleted_at IS NOT NULL) THEN
    RAISE EXCEPTION 'o dono não conseguiu arquivar o contato (% linha)', n;
  END IF;

  -- 2) quem não é dono não vê nem restaura o arquivado
  PERFORM set_config('request.jwt.claim.sub', estranho::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', estranho, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.contacts WHERE id = contato;
  IF n <> 0 THEN
    RAISE EXCEPTION 'quem não é dono viu o contato arquivado';
  END IF;
  UPDATE public.contacts SET deleted_at = NULL WHERE id = contato;
  GET DIAGNOSTICS n = ROW_COUNT;
  EXECUTE 'RESET ROLE';
  IF n <> 0 THEN
    RAISE EXCEPTION 'quem não é dono restaurou o contato';
  END IF;

  -- 3) o dono restaura
  PERFORM set_config('request.jwt.claim.sub', dono::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', dono, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  UPDATE public.contacts SET deleted_at = NULL WHERE id = contato;
  GET DIAGNOSTICS n = ROW_COUNT;
  EXECUTE 'RESET ROLE';
  IF n <> 1 OR EXISTS (SELECT 1 FROM public.contacts WHERE id = contato AND deleted_at IS NOT NULL) THEN
    RAISE EXCEPTION 'o dono não conseguiu restaurar o contato (% linha)', n;
  END IF;
END;
$arquivo$;
SELECT 'contato_dono_arquiva_e_restaura: OK' AS result;
ROLLBACK;
