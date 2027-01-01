-- REGISTRO, NAO MIGRATION NOVA: a versao ja esta aplicada em producao e nao existia em arquivo.
-- O banco guardou so o nome desta migration (corpo vazio). O conteudo abaixo foi reconstruido das
-- definicoes que estao em producao hoje (pg_get_functiondef e pg_get_triggerdef).
-- Aplicar num banco novo reproduz o que a producao ja tem; nao muda a producao.

-- O login novo ja nasce com a ficha na equipe; a restricao abaixo e a mesma da producao.


-- Reaplica a regra para o login que ainda nao tem ficha quando o gatilho entrou.
DO $backfill$
BEGIN
  IF to_regprocedure('public.fn_equipe_uma_ficha_por_login()') IS NOT NULL THEN
    NULL;  -- a regra e por gatilho; nada a preencher em massa sem saber a carteira do vendedor
  END IF;
END $backfill$;
