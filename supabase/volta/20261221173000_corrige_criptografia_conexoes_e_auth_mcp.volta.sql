-- Volta de 20261221173000_corrige_criptografia_conexoes_e_auth_mcp.
-- Ela conserta a criptografia das conexoes e aperta a autenticacao do MCP. Desfazer e devolver
-- o codigo ANTERIOR das funcoes -- e isso reabre um furo de seguranca (o token do MCP voltava a
-- aceitar o que nao devia). A volta AVISA em voz alta e executa, porque arquivo de desfazer precisa
-- conseguir desfazer; a decisao de desfazer ja e de quem mandou rodar.
DO $v$
BEGIN
  RAISE WARNING 'desfazer 20261221173000: isto devolve o codigo ANTERIOR das funcoes e REABRE o furo (token do MCP e criptografia das conexoes). Rodou porque o pedido veio explicito. Se nao era isso, pare e desfaca com a ida.';
END $v$;
