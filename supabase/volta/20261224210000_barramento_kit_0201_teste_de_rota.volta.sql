-- Volta de 20261224210000_barramento_kit_0201_teste_de_rota.
-- A ida e so a trava de conferencia do barramento (verificacao): nao cria, troca nem apaga objeto.
-- Nada a desfazer na estrutura. A ida ja recusa sozinha quando a peca do kit esta errada.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

-- Sem efeito de estrutura: a migration so confere o barramento e levanta excecao se estiver errado.
SELECT 1;

COMMIT;
