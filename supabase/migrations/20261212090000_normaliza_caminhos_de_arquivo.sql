-- FRON-322: o link do arquivo passa a ser gerado sob demanda (300 s) em src/lib/storageUrls.ts.
-- Registro novo precisa guardar o caminho do objeto, nao a URL assinada de 1 ano que ficava valida
-- no navegador de quem a recebeu. Registro que ainda esta com a URL inteira e normalizado aqui.
-- Objetivo do UPDATE e o prefixo do bucket: /storage/v1/object/{sign|public|authenticated}/<bucket>/

CREATE OR REPLACE FUNCTION public.storage_object_path(p_valor text, p_bucket text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
AS $function$
DECLARE
  v_resto text;
  v_barra int;
  v_bucket text;
BEGIN
  IF p_valor IS NULL OR btrim(p_valor) = '' THEN
    RETURN NULL;
  END IF;
  IF position('/storage/v1/object/' IN p_valor) = 0 THEN
    RETURN ltrim(btrim(p_valor), '/');
  END IF;
  v_resto := regexp_replace(p_valor, '^.*/storage/v1/object/(sign|public|authenticated)/', '');
  v_barra := position('/' IN v_resto);
  IF v_barra = 0 THEN
    RETURN NULL;
  END IF;
  v_bucket := substr(v_resto, 1, v_barra - 1);
  IF v_bucket <> p_bucket THEN
    RETURN NULL;
  END IF;
  RETURN ltrim(split_part(substr(v_resto, v_barra + 1), '?', 1), '/');
END;
$function$;

-- Função utilitária interna: só o próprio banco (nas expressões destes UPDATEs e em
-- policies/views) precisa dela. Sem o REVOKE, o Postgres deixa o EXECUTE para PUBLIC e o
-- anon passa a poder chamá-la por /rest/v1/rpc — o gate de allowlist (tests/rls) barra isso.
REVOKE ALL ON FUNCTION public.storage_object_path(text, text) FROM PUBLIC, anon;

COMMENT ON FUNCTION public.storage_object_path(text, text) IS
  'Caminho do objeto dentro do bucket a partir de uma URL de storage (assinada, publica ou autenticada). Mesma regra de caminhoNoBucket em src/lib/storageUrls.ts.';

UPDATE public.documents
   SET file_url = public.storage_object_path(file_url, 'documents')
 WHERE file_url LIKE '%/storage/v1/object/%'
   AND public.storage_object_path(file_url, 'documents') IS NOT NULL;

UPDATE public.interactions
   SET audio_url = public.storage_object_path(audio_url, 'whatsapp-audio')
 WHERE audio_url LIKE '%/storage/v1/object/%'
   AND public.storage_object_path(audio_url, 'whatsapp-audio') IS NOT NULL;

UPDATE public.call_logs
   SET audio_url = public.storage_object_path(audio_url, 'whatsapp-audio')
 WHERE audio_url LIKE '%/storage/v1/object/%'
   AND public.storage_object_path(audio_url, 'whatsapp-audio') IS NOT NULL;
