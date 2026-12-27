-- E182/A5-004 — o id legado do Bitrix fica único entre contatos vivos.
-- Prova: (A) índice existe e é único parcial; (B) segundo contato vivo com o
-- mesmo id é recusado; (C) contato apagado com o mesmo id é aceito; (D) id
-- nulo não é limitado (contatos sem vínculo com o Bitrix seguem livres).
\set ON_ERROR_STOP on

BEGIN;

DO $indice$
DECLARE v_def text;
BEGIN
  SELECT indexdef INTO v_def
  FROM pg_indexes
  WHERE schemaname = 'public' AND indexname = 'uq_contacts_bitrix_contact_id_vivo';

  IF v_def IS NULL THEN
    RAISE EXCEPTION 'Caso A: indice uq_contacts_bitrix_contact_id_vivo nao existe';
  END IF;
  IF v_def NOT ILIKE 'CREATE UNIQUE INDEX%' THEN
    RAISE EXCEPTION 'Caso A: indice existe mas nao e UNIQUE: %', v_def;
  END IF;
  IF v_def NOT ILIKE '%deleted_at IS NULL%' THEN
    RAISE EXCEPTION 'Caso A: indice deveria ser PARCIAL (deleted_at IS NULL): %', v_def;
  END IF;
  RAISE NOTICE 'Caso A OK: indice unico parcial presente';
END
$indice$;

DO $corpo$
DECLARE
  v_bitrix int := 900000 + floor(random() * 99999)::int;
  v_vivo   uuid;
  v_apagado uuid;
  v_recusou boolean := false;
  v_dono   uuid;
BEGIN
  -- contacts.user_id e NOT NULL: usa um perfil de prova do proprio banco
  SELECT id INTO v_dono FROM public.profiles ORDER BY id LIMIT 1;
  IF v_dono IS NULL THEN
    RAISE EXCEPTION 'sem profile no banco de prova para usar como dono do contato';
  END IF;

  INSERT INTO public.contacts (user_id, first_name, last_name, bitrix_contact_id)
  VALUES (v_dono, 'Teste', 'E182 vivo', v_bitrix) RETURNING id INTO v_vivo;

  -- B: segundo contato VIVO com o mesmo id legado tem que ser recusado
  BEGIN
    INSERT INTO public.contacts (user_id, first_name, last_name, bitrix_contact_id)
    VALUES (v_dono, 'Teste', 'E182 duplicado', v_bitrix);
  EXCEPTION WHEN unique_violation THEN
    v_recusou := true;
  END;
  IF NOT v_recusou THEN
    RAISE EXCEPTION 'Caso B: segundo contato vivo com bitrix_contact_id=% foi aceito', v_bitrix;
  END IF;
  RAISE NOTICE 'Caso B OK: duplicata viva recusada (bitrix_contact_id=%)', v_bitrix;

  -- C: contato APAGADO com o mesmo id legado pode conviver com o vivo
  INSERT INTO public.contacts (user_id, first_name, last_name, bitrix_contact_id, deleted_at)
  VALUES (v_dono, 'Teste', 'E182 apagado', v_bitrix, now()) RETURNING id INTO v_apagado;
  IF v_apagado IS NULL THEN
    RAISE EXCEPTION 'Caso C: contato apagado com o mesmo id legado nao foi criado';
  END IF;
  RAISE NOTICE 'Caso C OK: apagado convive com o vivo';

  -- D: dois contatos sem vinculo com o Bitrix (id nulo) seguem permitidos
  INSERT INTO public.contacts (user_id, first_name, last_name, bitrix_contact_id)
  VALUES (v_dono, 'Teste','E182 nulo 1',NULL);
  INSERT INTO public.contacts (user_id, first_name, last_name, bitrix_contact_id)
  VALUES (v_dono, 'Teste','E182 nulo 2',NULL);
  RAISE NOTICE 'Caso D OK: contatos sem id legado nao sao limitados';
END
$corpo$;

ROLLBACK;
