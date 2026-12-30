-- Volta de 20261224130500_run_custom_report_execute_authenticated: devolve o EXECUTE a quem
-- executava antes, lido do registro gravado pela propria migration no primeiro aplicar.
DO $v$
DECLARE papeis text; p record;
BEGIN
  IF to_regprocedure('public.run_custom_report(uuid)') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: run_custom_report(uuid) nao existe';
  END IF;
  -- O registro mora em public._historico_volta, criada pela 20261224130100 (que vai junto nesta
  -- entrega). Se a tabela ainda nao existir, o desfazer nao tem de onde ler: para, em vez de
  -- falhar com "relation does not exist".
  IF to_regclass('public._historico_volta') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: public._historico_volta nao existe (criada pela 20261224130100)';
  END IF;
  SELECT valor INTO papeis FROM public._historico_volta WHERE chave = 'run_custom_report_execute';
  IF papeis IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: sem registro de quem executava run_custom_report antes de 20261224130500';
  END IF;
  EXECUTE 'REVOKE ALL ON FUNCTION public.run_custom_report(uuid) FROM PUBLIC, anon, authenticated';
  IF papeis <> '-' THEN
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.run_custom_report(uuid) TO ' || papeis;
  END IF;
  p := NULL;
END $v$;

-- A tabela de registro sai VAZIA ao fim do desfazer (com linha, para com erro e nada se apaga).
-- Nesta entrega a 20261224130100 nao vem (a volta dela e da PR dos historicos), entao e esta
-- volta a ultima a usar a tabela: ela pode apagar. Se a 130100 vier junto, as voltas rodam em
-- ordem decrescente (esta antes) e o DROP IF EXISTS daquela volta so nao acha mais nada.
DO $v$
BEGIN
  IF to_regclass('public._historico_volta') IS NOT NULL THEN
    -- A tabela guarda SO o registro das policies (chave 'policy_all:%' / 'policy_drop:%') e de
    -- quem executava run_custom_report. Linha de outro tipo e dado de negocio: ai para, nada se apaga.
    IF EXISTS (
      SELECT 1 FROM public._historico_volta
       WHERE chave NOT LIKE 'policy\_all:%'
         AND chave NOT LIKE 'policy\_drop:%'
         AND chave <> 'run_custom_report_execute'
    ) THEN
      RAISE EXCEPTION 'desfazer recusado: public._historico_volta tem dado (nada se apaga)';
    END IF;
    DROP TABLE public._historico_volta;
  END IF;
END $v$;
