-- Migration: hardening_buckets_mime
-- Fecha o upload de qualquer tipo de arquivo nos buckets usados pelo front.
--
-- Problema: contact-avatars e company-logos sao PUBLICOS e nao tinham
-- allowed_mime_types; documents tambem nao tinha. Dava para subir um HTML/SVG
-- com script e obter uma URL publica no dominio do Supabase.
--
-- Esta migration mexe SO em allowed_mime_types. Nenhum file_size_limit e
-- alterado: os tetos de hoje (contact-avatars e company-logos 2 MB,
-- interaction-audios e interaction-attachments 25 MB, documents sem teto
-- proprio) ficam como estao.
--
-- Os MIME abaixo sao os que o codigo realmente envia:
--   contact-avatars         -> ContactAvatarUpload.tsx:49 e Configuracoes.tsx:131 (imagem)
--   company-logos           -> CompanyLogoUpload.tsx:49 (imagem)
--   documents               -> useDocuments.ts:67 e useDealRooms.ts:349 (documento/planilha/
--                              apresentacao/PDF/imagem/zip)
--   interaction-attachments -> InteractionForm.tsx:181 (mesma lista)
--   interaction-audios      -> VoiceInput.tsx:128, blob gravado como audio/webm
--                              (VoiceInput.tsx:57)
--
-- A lista de documento e a mesma de src/lib/fileValidation.ts (MIME_DOCUMENTO):
-- as duas precisam andar juntas, senao o front aceita um arquivo que o Storage
-- recusa com erro cru. zip e gif entram porque o cliente manda pacote de
-- arquivos e imagem animada em bucket PRIVADO; recusar arquivo legitimo do
-- cliente e pior do que aceitar um a mais.
--
-- Idempotente: UPDATE por id, pode rodar quantas vezes precisar.
--
-- ROLLBACK:
--   UPDATE storage.buckets SET allowed_mime_types = NULL
--    WHERE id IN ('contact-avatars','company-logos','documents',
--                 'interaction-attachments','interaction-audios');

UPDATE storage.buckets
SET allowed_mime_types = ARRAY['image/png', 'image/jpeg', 'image/webp']
WHERE id IN ('contact-avatars', 'company-logos');

UPDATE storage.buckets
SET allowed_mime_types = ARRAY[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'application/vnd.ms-powerpoint',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'application/zip',
    'application/x-zip-compressed',
    'text/csv',
    'text/plain',
    'image/png',
    'image/jpeg',
    'image/webp',
    'image/gif'
  ]
WHERE id IN ('documents', 'interaction-attachments');

UPDATE storage.buckets
SET allowed_mime_types = ARRAY['audio/webm']
WHERE id = 'interaction-audios';
