-- Volta da 20270101171000_volta_da_juncao_com_empresa_trocada.sql.
-- Derruba o que a ida criou. Nada se apaga: se houver valor guardado em empresa_do_certo a volta para com erro.
SET lock_timeout TO '5s';
BEGIN;
DROP INDEX IF EXISTS public.idx_contact_emails_email_minusculo;
DO $chk$
BEGIN
  IF to_regclass('public.contato_fusoes') IS NOT NULL THEN
    DROP TRIGGER IF EXISTS trg_contato_fusao_empresa_volta ON public.contato_fusoes;
    DROP TRIGGER IF EXISTS trg_contato_fusao_empresa ON public.contato_fusoes;
  END IF;
END;
$chk$;
DROP FUNCTION IF EXISTS public.fn_contato_fusao_empresa();
DO $chk2$
BEGIN
  IF to_regclass('public.contato_fusoes') IS NOT NULL THEN
    IF EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema = 'public' AND table_name = 'contato_fusoes' AND column_name = 'empresa_do_certo') THEN
      IF (SELECT count(*) FROM public.contato_fusoes WHERE empresa_do_certo IS NOT NULL) > 0 THEN
        RAISE EXCEPTION 'contato_fusoes.empresa_do_certo tem valor(es): nada se apaga. Guarde o dado antes de desfazer.'
          USING ERRCODE = 'dependent_objects_still_exist';
      END IF;
      ALTER TABLE public.contato_fusoes DROP COLUMN IF EXISTS empresa_do_certo;
    END IF;
  END IF;
END;
$chk2$;
COMMIT;
