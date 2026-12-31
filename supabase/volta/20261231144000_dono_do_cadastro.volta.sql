-- Volta de 20261231144000_dono_do_cadastro.
-- A ida cria fn_dono_do_cadastro e os gatilhos que impedem trocar o dono do cadastro por fora do proprio dono.
-- A ida ainda acrescenta created_by e as regras de compartilhar contato. A volta derruba gatilhos e a funcao.
-- created_by e as regras de compartilhamento ficam: guardam quem criou e nao mudam nada de leitura.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $g$
DECLARE
  t text;
BEGIN
  FOR t IN
    SELECT c.relname
      FROM pg_trigger g
      JOIN pg_class c ON c.oid = g.tgrelid
     WHERE NOT g.tgisinternal
       AND g.tgname = 'trg_companies_dono_do_cadastro'
       AND c.relnamespace = 'public'::regnamespace
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_companies_dono_do_cadastro ON public.%I', t);
  END LOOP;
END $g$;

DROP TRIGGER IF EXISTS trg_contacts_dono_do_cadastro ON public.contacts;

DROP FUNCTION IF EXISTS public.fn_dono_do_cadastro();

COMMIT;
