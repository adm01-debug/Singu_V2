-- Cria o bucket de Storage `logos`, que existe em producao e nenhuma migration criava.
--
-- 46.307 das 46.309 empresas de producao tem `companies.logo_url` apontando para
-- .../storage/v1/object/public/logos/companies/<id>.png (49.535 objetos no bucket).
-- As migrations 20260721000043/20260721000051/20260721000051/20260721194754/20260721200820
-- endurecem as policies DESSE bucket (UPDATE ... WHERE id = 'logos'), mas o INSERT em
-- storage.buckets nunca entrou no repositorio - entao banco reconstruido ficava sem o
-- bucket e todas essas URLs de logo deixavam de resolver.
--
-- Mesmo padrao ja usado em 20261006120100_storage_buckets_singu.sql (`documents`,
-- `whatsapp-audio`). Idempotente.

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'logos',
  'logos',
  true,
  2097152,
  ARRAY['image/jpeg','image/png','image/gif','image/webp','image/svg+xml','image/x-icon']
)
ON CONFLICT (id) DO UPDATE
  SET public             = true,
      file_size_limit    = EXCLUDED.file_size_limit,
      allowed_mime_types = EXCLUDED.allowed_mime_types;