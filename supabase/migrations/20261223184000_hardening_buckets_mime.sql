-- Migration: hardening_buckets_mime
-- Fecha o upload de qualquer tipo de arquivo nos buckets usados pelo front.
--
-- Problema: contact-avatars e company-logos sao PUBLICOS e nao tinham
-- allowed_mime_types; documents nao tinha nem teto de tamanho. Dava para subir
-- um HTML/SVG com script e obter uma URL publica no dominio do Supabase.
--
-- Os MIME abaixo sao os que o codigo realmente envia:
--   contact-avatars         -> ContactAvatarUpload.tsx:49 e Configuracoes.tsx:131 (imagem)
--   company-logos           -> CompanyLogoUpload.tsx:49 (imagem)
--   documents               -> useDocuments.ts:64 e useDealRooms.ts:349 (documento/planilha/
--                              apresentacao/PDF/imagem; teto de 50 MB = useDealRooms.ts:344)
--   interaction-attachments -> InteractionForm.tsx:181 (mesma lista; teto 20 MB =
--                              InteractionForm.tsx:171)
--   interaction-audios      -> VoiceInput.tsx:128, blob gravado como audio/webm
--                              (VoiceInput.tsx:57)
--
-- Idempotente: UPDATE por id, pode rodar quantas vezes precisar.
--
-- ROLLBACK:
--   UPDATE storage.buckets SET allowed_mime_types = NULL
--    WHERE id IN ('contact-avatars','company-logos','documents',
--                 'interaction-attachments','interaction-audios');
--   UPDATE storage.buckets SET file_size_limit = NULL WHERE id = 'documents';

UPDATE storage.buckets
SET allowed_mime_types = ARRAY['image/png', 'image/jpeg', 'image/webp']
WHERE id IN ('contact-avatars', 'company-logos');

UPDATE storage.buckets
SET
  file_size_limit    = 52428800,                   -- 50 MB
  allowed_mime_types = ARRAY[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'application/vnd.ms-powerpoint',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'text/csv',
    'text/plain',
    'image/png',
    'image/jpeg',
    'image/webp'
  ]
WHERE id = 'documents';

UPDATE storage.buckets
SET
  file_size_limit    = 20971520,                   -- 20 MB
  allowed_mime_types = ARRAY[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'application/vnd.ms-powerpoint',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'text/csv',
    'text/plain',
    'image/png',
    'image/jpeg',
    'image/webp'
  ]
WHERE id = 'interaction-attachments';

UPDATE storage.buckets
SET
  file_size_limit    = 26214400,                   -- 25 MB
  allowed_mime_types = ARRAY['audio/webm']
WHERE id = 'interaction-audios';
