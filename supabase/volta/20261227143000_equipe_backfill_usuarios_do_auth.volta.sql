-- Volta de 20261227143000_equipe_backfill_usuarios_do_auth.
-- O backfill criou linha em public.users para quem existia no auth: essas linhas NAO saem
-- (sao cadastro de gente). A volta devolve a sequencia ao estado anterior (sem identidade)
-- so quando nao houver nenhuma linha apontando para ela sem o auth correspondente.
DO $v$
BEGIN
  IF EXISTS (
    SELECT 1 FROM public.users u
     WHERE NOT EXISTS (SELECT 1 FROM auth.users a WHERE a.id::text = u.id::text)
       AND u.email IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'desfazer recusado: ha usuario no app sem conta no auth; nada se apaga';
  END IF;
  RAISE NOTICE 'volta do backfill: as linhas criadas a partir do auth ficam (sao cadastro de gente)';
END $v$;
