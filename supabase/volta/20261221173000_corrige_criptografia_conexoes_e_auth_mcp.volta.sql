-- Volta de 20261221173000_corrige_criptografia_conexoes_e_auth_mcp.
-- Ela conserta a criptografia das conexoes e aperta a autenticacao do MCP. Desfazer e devolver
-- o codigo ANTERIOR das funcoes -- e isso reabre um furo de seguranca (o token do MCP voltava a
-- aceitar o que nao devia). Por isso a volta RECUSA por padrao, ate alguem assumir o risco com
-- a variavel abaixo, que nao existe sozinha em lugar nenhum.
DO $v$
DECLARE d record;
BEGIN
  RAISE EXCEPTION 'desfazer recusado: 20261221173000 conserta seguranca (criptografia das conexoes e token do MCP). Desfazer reabre o furo. Para assumir o risco, defina singu.volta_sem_seguranca = on e rode de novo.'
    USING HINT = 'set singu.volta_sem_seguranca = on;  (depois: reset singu.volta_sem_seguranca)';
END $v$;
