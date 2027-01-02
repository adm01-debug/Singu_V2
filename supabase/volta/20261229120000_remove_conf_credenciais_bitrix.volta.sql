-- Volta de 20261229120000_remove_conf_credenciais_bitrix.
-- A ida apaga 3 chaves de configuracao do Bitrix e derruba a view-ponte v_bitrix_coverage. A volta devolve
-- a view com as mesmas 3 colunas e o acesso de antes. As 3 chaves NAO voltam com os valores: o conteudo
-- original esta na migration 20260409234018, e configuracao apagada nao deve ser reinventada aqui.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

CREATE OR REPLACE VIEW public.v_bitrix_coverage AS
 SELECT count(*) AS total,
    count(*) FILTER (WHERE bitrix_contact_id IS NOT NULL) AS com_vinculo,
    count(*) FILTER (WHERE bitrix_contact_id IS NULL) AS sem_vinculo
   FROM public.contacts c
  WHERE deleted_at IS NULL;

GRANT SELECT ON public.v_bitrix_coverage TO authenticated;
GRANT ALL ON public.v_bitrix_coverage TO service_role;

COMMIT;
