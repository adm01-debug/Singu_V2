-- Regras de arquivo por pessoa logada (migration 20261231130000): cada um abre o que é seu, ninguém abre o de outro,
-- a mídia do histórico abre para a dona do contato e para quem recebeu a concessão, e "logos" só recebe arquivo do servidor.
BEGIN;
-- O stub do banco de prova cria a tabela de arquivos sem a proteção que o serviço de verdade liga.
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
GRANT USAGE ON SCHEMA storage TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON storage.objects TO authenticated;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'arquivo.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'arquivo.example.invalid'), updated_at = now();

-- Roda como a pessoa; devolve o número pedido ou o código do erro.
CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_uid::text, true),
          set_config('request.jwt.claims', jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql INTO v; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE;
  RETURN v;
END $$;

DO $prova$
DECLARE
  a uuid := gen_random_uuid(); b uuid := gen_random_uuid(); g uuid := gen_random_uuid(); ad uuid := gen_random_uuid();
  ct uuid; p uuid; pasta text; t text;
  c_conta constant text := 'SELECT count(*)::text FROM storage.objects WHERE bucket_id = %L AND name = %L';
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@arquivo.example.invalid' FROM unnest(ARRAY[a, b, g, ad]) u;
  INSERT INTO public.profiles(id, email, is_active) SELECT u, u || '@arquivo.example.invalid', true FROM unnest(ARRAY[a, b, g, ad]) u
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.user_roles(user_id, role) VALUES (a, 'salesperson'), (b, 'salesperson'), (g, 'manager'), (ad, 'admin') ON CONFLICT DO NOTHING;
  INSERT INTO public.contacts(user_id, first_name) VALUES (a, 'Prova') RETURNING id INTO ct;

  FOREACH pasta IN ARRAY ARRAY['documents', 'interaction-attachments', 'interaction-audios', 'whatsapp-audio'] LOOP
    FOREACH p IN ARRAY ARRAY[a, b, g, ad] LOOP
      t := pg_temp.como(p, format('WITH n AS (INSERT INTO storage.objects(bucket_id, name) VALUES (%L, %L) RETURNING 1) SELECT count(*)::text FROM n', pasta, p || '/prova.x'));
      IF t <> '1' THEN RAISE EXCEPTION 'envio na própria pasta de %: %', pasta, t; END IF;
      t := pg_temp.como(p, format('SELECT count(*)::text FROM storage.objects WHERE bucket_id = %L AND split_part(name, ''/'', 1) = %L', pasta, p));
      IF t <> '1' THEN RAISE EXCEPTION 'abrir o próprio em %: %', pasta, t; END IF;
      t := pg_temp.como(p, format('SELECT count(*)::text FROM storage.objects WHERE bucket_id = %L AND split_part(name, ''/'', 1) <> %L', pasta, p));
      IF t <> '0' THEN RAISE EXCEPTION 'abriu o de outra pessoa em %: %', pasta, t; END IF;
      t := pg_temp.como(p, format('WITH n AS (INSERT INTO storage.objects(bucket_id, name) VALUES (%L, %L) RETURNING 1) SELECT count(*)::text FROM n', pasta, gen_random_uuid() || '/x'));
      IF t <> '42501' THEN RAISE EXCEPTION 'enviou na pasta de outra pessoa em %: %', pasta, t; END IF;
    END LOOP;
  END LOOP;

  INSERT INTO storage.objects(bucket_id, name) VALUES ('whatsapp-media', 'contacts/' || ct || '/m.x'), ('audio-messages', 'contacts/' || ct || '/m.x'), ('logos', 'companies/prova.png');
  FOREACH pasta IN ARRAY ARRAY['whatsapp-media', 'audio-messages'] LOOP
    IF pg_temp.como(a, format(c_conta, pasta, 'contacts/' || ct || '/m.x')) <> '1' THEN RAISE EXCEPTION 'a dona do contato não abre %', pasta; END IF;
    IF pg_temp.como(b, format(c_conta, pasta, 'contacts/' || ct || '/m.x')) <> '0' THEN RAISE EXCEPTION 'outro vendedor abre %', pasta; END IF;
  END LOOP;
  INSERT INTO zapp_history.admin_grants(user_id, note) VALUES (b, 'prova'), (g, 'prova');
  IF pg_temp.como(b, format(c_conta, 'whatsapp-media', 'contacts/' || ct || '/m.x')) <> '1' THEN RAISE EXCEPTION 'a concessão não vale'; END IF;
  IF pg_temp.como(b, 'SELECT count(*)::text FROM zapp_history.admin_grants') <> '1' OR pg_temp.como(a, 'SELECT count(*)::text FROM zapp_history.admin_grants') <> '0' THEN
    RAISE EXCEPTION 'cada um lê só a própria concessão'; END IF;

  -- encerrada: a linha fica e não vale mais, nem na mídia nem na própria tabela
  UPDATE zapp_history.admin_grants SET encerrada_em = now(), encerrada_motivo = 'prova' WHERE user_id = b;
  IF pg_temp.como(b, format(c_conta, 'whatsapp-media', 'contacts/' || ct || '/m.x')) <> '0' OR pg_temp.como(b, 'SELECT count(*)::text FROM zapp_history.admin_grants') <> '0'
     OR zapp_history.user_can_access_contact(ct, b) OR NOT zapp_history.user_can_access_contact(ct, g) OR NOT zapp_history.user_can_access_contact(ct, a)
     OR pg_temp.como(g, format(c_conta, 'whatsapp-media', 'contacts/' || ct || '/m.x')) <> '1' THEN RAISE EXCEPTION 'concessão encerrada continua valendo, ou derrubou a de outra pessoa'; END IF;

  t := pg_temp.como(a, 'INSERT INTO storage.objects(bucket_id, name) VALUES (''logos'', ''companies/x.png'')');
  IF t IS DISTINCT FROM '42501' THEN RAISE EXCEPTION 'pessoa logada grava em logos: %', t; END IF;
  t := pg_temp.como(a, 'WITH n AS (UPDATE storage.objects SET name = name WHERE bucket_id = ''logos'' RETURNING 1) SELECT count(*)::text FROM n');
  IF t <> '0' THEN RAISE EXCEPTION 'pessoa logada troca em logos: %', t; END IF;
  IF NOT (SELECT public FROM storage.buckets WHERE id = 'logos') THEN RAISE EXCEPTION 'os logos deixaram de abrir'; END IF;
END $prova$;
SELECT 'regras_de_arquivo: OK' AS result;
ROLLBACK;
