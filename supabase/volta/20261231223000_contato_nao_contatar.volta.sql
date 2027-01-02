-- Volta de 20261231223000_contato_nao_contatar.
-- A tabela so sai VAZIA: com linha, para com erro (nada se apaga). A funcao sai sempre.
DO $v$
BEGIN
  IF to_regclass('public.contato_nao_contatar') IS NOT NULL THEN
    IF EXISTS (SELECT 1 FROM public.contato_nao_contatar) THEN
      RAISE EXCEPTION 'desfazer recusado: public.contato_nao_contatar tem dado (nada se apaga)';
    END IF;
    DROP TABLE public.contato_nao_contatar;
  END IF;
END $v$;
DROP FUNCTION IF EXISTS public.fn_contato_nao_contatar(uuid);
