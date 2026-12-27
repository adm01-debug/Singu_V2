-- Dono de empresa e de contato (user_id): quem passa o cadastro a outra pessoa é o próprio dono, o administrador ou o servidor.
-- Vendedor da carteira continua editando o resto. Quem recebeu um contato para editar não troca a empresa dele nem arquiva. As funções do banco que entregam, juntam ou repassam conferem quem chama e seguem iguais.
--
-- Compartilhar contato: vale o que o dono atual compartilhou. Contato que troca de dono não leva os compartilhamentos do anterior:
-- a linha fica guardada, sem valer, e o dono novo compartilha com quem quiser, inclusive com as mesmas pessoas.

SET lock_timeout TO '5s';

-- Sem DEFINER de propósito: é o usuário da vez que diz se a mudança veio direto da API ou de uma função do banco.
CREATE OR REPLACE FUNCTION public.fn_dono_do_cadastro()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF current_user <> 'authenticated' OR OLD.user_id = auth.uid()
     OR (auth.jwt()->>'aal' = 'aal2' AND public.has_role(auth.uid(), 'admin'::public.app_role)) THEN
    RETURN NEW;
  END IF;
  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    RAISE EXCEPTION 'Só o dono do cadastro ou o administrador passa a outra pessoa' USING ERRCODE = '42501';
  END IF;
  -- Daqui em diante é contato mudando de empresa ou sendo arquivado: além do dono, só o vendedor que tem a empresa dele na carteira.
  IF OLD.company_id IN (SELECT public.fn_carteira_minhas_empresas()) THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'Quem recebeu o contato edita os dados. Trocar de empresa ou arquivar é do dono' USING ERRCODE = '42501';
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_dono_do_cadastro() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_dono_do_cadastro() TO service_role;

DROP TRIGGER IF EXISTS trg_companies_dono_do_cadastro ON public.companies;
CREATE TRIGGER trg_companies_dono_do_cadastro BEFORE UPDATE OF user_id ON public.companies
  FOR EACH ROW WHEN (NEW.user_id IS DISTINCT FROM OLD.user_id) EXECUTE FUNCTION public.fn_dono_do_cadastro();
DROP TRIGGER IF EXISTS trg_contacts_dono_do_cadastro ON public.contacts;
CREATE TRIGGER trg_contacts_dono_do_cadastro BEFORE UPDATE OF user_id, company_id, deleted_at ON public.contacts
  FOR EACH ROW WHEN (NEW.user_id IS DISTINCT FROM OLD.user_id OR NEW.company_id IS DISTINCT FROM OLD.company_id OR NEW.deleted_at IS DISTINCT FROM OLD.deleted_at) EXECUTE FUNCTION public.fn_dono_do_cadastro();

ALTER TABLE public.user_contacts_link DROP CONSTRAINT IF EXISTS user_contacts_link_user_id_contact_id_key;
CREATE UNIQUE INDEX IF NOT EXISTS uq_user_contacts_link_por_dono ON public.user_contacts_link (user_id, contact_id, shared_by);
ALTER POLICY contacts_compartilhado_select ON public.contacts
  USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl
                  WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.shared_by = contacts.user_id));
ALTER POLICY contacts_compartilhado_update ON public.contacts
  USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl
                  WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.shared_by = contacts.user_id AND ucl.permission IN ('edit', 'admin')))
  WITH CHECK (EXISTS (SELECT 1 FROM public.user_contacts_link ucl
                  WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.shared_by = contacts.user_id AND ucl.permission IN ('edit', 'admin')));

RESET lock_timeout;

-- DOWN MIGRATION (manual):
-- DROP TRIGGER IF EXISTS trg_companies_dono_do_cadastro ON public.companies;
-- DROP TRIGGER IF EXISTS trg_contacts_dono_do_cadastro ON public.contacts;
-- DROP FUNCTION IF EXISTS public.fn_dono_do_cadastro();
-- ALTER POLICY contacts_compartilhado_select ON public.contacts USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl
--   WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid())));
-- ALTER POLICY contacts_compartilhado_update ON public.contacts
--   USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.permission IN ('edit', 'admin')))
--   WITH CHECK (EXISTS (SELECT 1 FROM public.user_contacts_link ucl WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.permission IN ('edit', 'admin')));
-- (o índice por dono fica: voltar à chave antiga falha se dois donos tiverem compartilhado com a mesma pessoa)
