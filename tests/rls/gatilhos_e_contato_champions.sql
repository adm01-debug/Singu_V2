-- Migrations 20270101120000 e 20270101121000.
--   1. abertura, clique e resposta de e-mail de sequência viram sinal de interesse, com origem e peso; envio não vira;
--   2. se o sinal não puder ser gravado, o evento entra mesmo assim;
--   3. novidade de produto pode ser gravada, alterada e apagada;
--   4. o perfil de linguagem continua chegando ao contato;
--   5. Champions: cria empresa e contato com nome, telefone, e-mail e dono; repetir não duplica e só completa o que falta;
--   6. só o service_role executa a função do Champions.
BEGIN;
CREATE TEMP TABLE gx(k text PRIMARY KEY, v uuid) ON COMMIT DROP;
GRANT ALL ON gx TO service_role;

-- Em produção contacts.full_name é calculada; no banco montado pelas migrations é comum. Aqui ela recusa escrita como lá.
CREATE FUNCTION pg_temp.full_name_calculada() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.full_name IS NOT NULL AND (TG_OP = 'INSERT' OR NEW.full_name IS DISTINCT FROM OLD.full_name) THEN
    RAISE EXCEPTION 'cannot insert a non-DEFAULT value into column "full_name"' USING ERRCODE = '428C9';
  END IF;
  NEW.full_name := btrim(coalesce(NEW.first_name, '') || ' ' || coalesce(NEW.last_name, ''));
  RETURN NEW;
END $$;
SELECT (SELECT is_generated = 'NEVER' FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'contacts' AND column_name = 'full_name') AS rls_comum \gset
\if :rls_comum
CREATE TRIGGER aaa_full_name_calculada BEFORE INSERT OR UPDATE ON public.contacts FOR EACH ROW EXECUTE FUNCTION pg_temp.full_name_calculada();
\endif

DO $dados$
DECLARE u uuid := gen_random_uuid(); c uuid; s uuid; m uuid;
BEGIN
  INSERT INTO public.config_regras_negocio (chave, valor) VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'gx.example.invalid')
  ON CONFLICT (chave) DO UPDATE SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'gx.example.invalid');
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES (u, u || '@gx.example.invalid', '{"first_name":"Prova","last_name":"Gx"}');
  UPDATE public.profiles SET is_active = true WHERE id = u;
  INSERT INTO public.contacts(user_id, first_name) VALUES (u, 'Prova') RETURNING id INTO c;
  INSERT INTO public.sequences(user_id, name, status) VALUES (u, 'Prova', 'active') RETURNING id INTO s;
  INSERT INTO public.sequence_enrollments(sequence_id, contact_id, user_id) VALUES (s, c, u) RETURNING id INTO m;
  INSERT INTO gx VALUES ('u', u), ('c', c), ('s', s), ('m', m);
END $dados$;

CREATE FUNCTION pg_temp.evento(tipo text) RETURNS uuid LANGUAGE sql AS $$
  INSERT INTO public.sequence_events(enrollment_id, sequence_id, contact_id, user_id, event_type)
  SELECT (SELECT v FROM gx WHERE k = 'm'), (SELECT v FROM gx WHERE k = 's'), (SELECT v FROM gx WHERE k = 'c'), (SELECT v FROM gx WHERE k = 'u'), tipo
  RETURNING id
$$;

DO $sinais$
DECLARE x record; e uuid; r record; n integer;
BEGIN
  FOR x IN SELECT * FROM (VALUES ('opened', 'email_open', 1), ('clicked', 'email_click', 2), ('replied', 'email_reply', 3)) t(ev, sinal, peso) LOOP
    e := pg_temp.evento(x.ev);
    SELECT * INTO r FROM public.intent_signals WHERE signal_value->>'sequence_event_id' = e::text;
    IF r.signal_type IS DISTINCT FROM x.sinal OR r.weight IS DISTINCT FROM x.peso OR r.signal_source IS DISTINCT FROM 'sequence'
       OR r.contact_id IS DISTINCT FROM (SELECT v FROM gx WHERE k = 'c') THEN
      RAISE EXCEPTION '1. evento %: esperava sinal % peso %, veio %', x.ev, x.sinal, x.peso, to_jsonb(r);
    END IF;
  END LOOP;
  PERFORM pg_temp.evento('sent');
  SELECT count(*) INTO n FROM public.intent_signals WHERE contact_id = (SELECT v FROM gx WHERE k = 'c');
  IF n <> 3 THEN RAISE EXCEPTION '1. envio não é interesse: esperava 3 sinais, há %', n; END IF;

  ALTER TABLE public.intent_signals ADD CONSTRAINT gx_recusa CHECK (signal_source IS DISTINCT FROM 'sequence') NOT VALID;
  e := pg_temp.evento('opened');
  IF NOT EXISTS (SELECT 1 FROM public.sequence_events WHERE id = e) THEN RAISE EXCEPTION '2. o evento se perdeu com o sinal'; END IF;
  ALTER TABLE public.intent_signals DROP CONSTRAINT gx_recusa;
END $sinais$;

DO $novidade$
DECLARE p uuid;
BEGIN
  INSERT INTO public.products(name) VALUES ('Prova Gx') RETURNING id INTO p;
  INSERT INTO public.product_novelties(product_id) VALUES (p);
  UPDATE public.product_novelties SET is_active = false WHERE product_id = p;
  DELETE FROM public.product_novelties WHERE product_id = p;
END $novidade$;

DO $linguagem$
DECLARE u uuid := (SELECT v FROM gx WHERE k = 'u'); c uuid := (SELECT v FROM gx WHERE k = 'c'); r record;
BEGIN
  INSERT INTO public.vak_analysis_history(user_id, contact_id, primary_modality, visual_score, auditory_score, kinesthetic_score, digital_score)
  VALUES (u, c, 'A', 10, 80, 20, NULL);
  INSERT INTO public.metaprogram_analysis(user_id, contact_id, toward_score, away_from_score, options_score, procedures_score) VALUES (u, c, 70, 10, 5, 60);
  SELECT vak_dominant, motivation_direction, working_style INTO r FROM public.contacts WHERE id = c;
  IF (r.vak_dominant, r.motivation_direction, r.working_style)::text IS DISTINCT FROM '(A,toward,procedures)' THEN
    RAISE EXCEPTION '4. perfil não chegou ao contato: %', to_jsonb(r);
  END IF;
END $linguagem$;

SET LOCAL ROLE service_role;
INSERT INTO gx SELECT 'e1', public.upsert_company_from_champion('Prova Gx Champions', '  Maria   da Silva ', 'Maria@gx.example.invalid', NULL);
INSERT INTO gx SELECT 'e2', public.upsert_company_from_champion('prova gx champions', 'maria da silva', NULL, '11987650001');
INSERT INTO gx SELECT 'e3', public.upsert_company_from_champion('Prova Gx Champions', 'Outro Nome', 'maria@gx.example.invalid', '11900000000');
INSERT INTO gx SELECT 'e4', public.upsert_company_from_champion('Prova Gx Champions', 'João', NULL, NULL);
INSERT INTO gx SELECT 'e5', public.upsert_company_from_champion('Prova Gx Champions');
RESET ROLE;

DO $champions$
DECLARE r record; n integer; e uuid := (SELECT v FROM gx WHERE k = 'e1');
BEGIN
  SELECT count(DISTINCT v) INTO n FROM gx WHERE k ~ '^e[1-5]$';
  IF n <> 1 THEN RAISE EXCEPTION '5. a mesma empresa virou % cadastros', n; END IF;
  SELECT count(*) INTO n FROM public.contacts WHERE company_id = e;
  IF n <> 2 THEN RAISE EXCEPTION '5. esperava 2 contatos (Maria e João), há %', n; END IF;
  SELECT c.first_name, c.last_name, c.email, c.phone, p.is_active INTO r
    FROM public.contacts c JOIN public.profiles p ON p.id = c.user_id WHERE c.company_id = e AND c.first_name = 'Maria';
  IF (r.last_name, r.email, r.phone, r.is_active)::text IS DISTINCT FROM '("da Silva",maria@gx.example.invalid,11987650001,t)' THEN
    RAISE EXCEPTION '5. contato incompleto ou sem dono ativo: %', to_jsonb(r);
  END IF;
  IF has_function_privilege('anon', 'public.upsert_company_from_champion(text,text,text,text,text)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.upsert_company_from_champion(text,text,text,text,text)', 'EXECUTE')
     OR NOT has_function_privilege('service_role', 'public.upsert_company_from_champion(text,text,text,text,text)', 'EXECUTE') THEN
    RAISE EXCEPTION '6. permissão da função do Champions mudou';
  END IF;
END $champions$;
ROLLBACK;
