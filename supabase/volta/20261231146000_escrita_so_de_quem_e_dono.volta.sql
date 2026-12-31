-- Volta de 20261231146000_escrita_so_de_quem_e_dono.
-- A ida cria fn_gestao_com_segundo_fator e fn_tenho_papel, que TODAS as policies de escrita usam. Derrubar essas
-- funcoes quebraria a leitura e a escrita do sistema inteiro, entao elas ficam: sao pecas que o banco usa.
-- O que a volta desfaz e o unico ponto que so a ida criou e nada mais usa: as colunas created_by em sales_tasks e
-- em competitors. Elas ficam em vez de cair, por seguranca: a policy de criacao aponta para created_by, e apagar a
-- coluna derrubaria a policy junto (escrita parada). Marque no texto da entrega se quiser a remocao num passo proprio.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $g$
BEGIN
  IF to_regprocedure('public.fn_gestao_com_segundo_fator()') IS NULL
     OR to_regprocedure('public.fn_tenho_papel()') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: as funcoes de gestao e de papel sao usadas pelas policies em vigor; sem elas o sistema perde leitura e escrita';
  END IF;
END $g$;

COMMIT;
