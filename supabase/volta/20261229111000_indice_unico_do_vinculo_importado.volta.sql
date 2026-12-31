-- Volta de 20261229111000_indice_unico_do_vinculo_importado: derruba o indice unico do vinculo importado.
-- A ida so cria o indice; a tabela e os dados ficam.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DROP INDEX IF EXISTS public.uq_contacts_bitrix_contact_id_vivo;

COMMIT;
