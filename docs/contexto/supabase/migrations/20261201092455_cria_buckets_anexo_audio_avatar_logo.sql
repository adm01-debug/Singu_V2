-- CORE-005..008: os 4 buckets que o front usa nunca foram criados em producao.
-- Conferido em 01/12/2026: storage.buckets tinha so audio-messages, documents, logos,
-- whatsapp-audio e whatsapp-media. Resultado: anexo de interacao, audio de voz, avatar de
-- contato e logo de empresa falhavam com "Bucket not found".
--
-- As migrations que criam estes buckets existem no repositorio (20260412172243,
-- 20260511185221, 20260404201550) mas nunca entraram no ledger de producao (PLT-016).
-- Esta migration reaplica so a parte de storage.
--
-- Publico x privado segue o uso real do front:
--   contact-avatars / company-logos  -> publicos: ContactAvatarUpload.tsx:48 e
--                                      CompanyLogoUpload.tsx:47 usam getPublicUrl
--   interaction-audios / attachments -> privados (audio e anexo de conversa com cliente);
--                                      o front passa a usar createSignedUrl, igual ao que
--                                      useDocuments.ts:65 e useWhatsAppImport.ts:80 ja fazem
--
-- Conferido que nenhuma das policies abaixo existe hoje (pg_policy em storage.objects tem
-- 15 policies, nenhuma destas), por isso sao CREATE puro, sem DROP.
--
-- ROLLBACK:
--   DELETE FROM storage.buckets WHERE id IN
--     ('contact-avatars','company-logos','interaction-audios','interaction-attachments');
--   (apaga tambem os objetos; so faca com os buckets vazios)

INSERT INTO storage.buckets (id, name, public, file_size_limit)
VALUES
  ('contact-avatars',         'contact-avatars',         true,   2097152),
  ('company-logos',           'company-logos',           true,   2097152),
  ('interaction-audios',      'interaction-audios',      false, 26214400),
  ('interaction-attachments', 'interaction-attachments', false, 26214400)
ON CONFLICT (id) DO NOTHING;

DO $$
DECLARE
  b text;
  publicos text[] := ARRAY['contact-avatars','company-logos'];
  privados text[] := ARRAY['interaction-audios','interaction-attachments'];
BEGIN
  -- leitura publica nos dois buckets publicos (o front usa getPublicUrl)
  FOREACH b IN ARRAY publicos LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid='storage.objects'::regclass
                     AND polname = b || '_public_read') THEN
      EXECUTE format(
        'CREATE POLICY %I ON storage.objects FOR SELECT USING (bucket_id = %L)',
        b || '_public_read', b);
    END IF;
  END LOOP;

  -- leitura restrita a pasta do proprio usuario nos privados
  FOREACH b IN ARRAY privados LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid='storage.objects'::regclass
                     AND polname = b || '_owner_read') THEN
      EXECUTE format(
        'CREATE POLICY %I ON storage.objects FOR SELECT TO authenticated '
        'USING (bucket_id = %L AND (storage.foldername(name))[1] = auth.uid()::text)',
        b || '_owner_read', b);
    END IF;
  END LOOP;

  -- escrita (insert/update/delete) sempre restrita a pasta do proprio usuario, nos 4
  FOREACH b IN ARRAY publicos || privados LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid='storage.objects'::regclass
                     AND polname = b || '_owner_insert') THEN
      EXECUTE format(
        'CREATE POLICY %I ON storage.objects FOR INSERT TO authenticated '
        'WITH CHECK (bucket_id = %L AND (storage.foldername(name))[1] = auth.uid()::text)',
        b || '_owner_insert', b);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid='storage.objects'::regclass
                     AND polname = b || '_owner_update') THEN
      EXECUTE format(
        'CREATE POLICY %I ON storage.objects FOR UPDATE TO authenticated '
        'USING (bucket_id = %L AND (storage.foldername(name))[1] = auth.uid()::text) '
        'WITH CHECK (bucket_id = %L AND (storage.foldername(name))[1] = auth.uid()::text)',
        b || '_owner_update', b, b);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid='storage.objects'::regclass
                     AND polname = b || '_owner_delete') THEN
      EXECUTE format(
        'CREATE POLICY %I ON storage.objects FOR DELETE TO authenticated '
        'USING (bucket_id = %L AND (storage.foldername(name))[1] = auth.uid()::text)',
        b || '_owner_delete', b);
    END IF;
  END LOOP;
END $$;
