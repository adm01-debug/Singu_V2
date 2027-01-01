-- Volta da 20261231144000_dono_do_cadastro.sql (E180 - registro).
-- So registro; nao execute. A ida criou fn_dono_do_cadastro(), os gatilhos trg_companies_dono_do_cadastro e
-- trg_contacts_dono_do_cadastro, trocou o indice unico por uq_user_contacts_link_por_dono e alterou as
-- policies contacts_compartilhado_select/update. O desfazer segue o bloco DOWN MIGRATION da migration.
SET lock_timeout TO '5s';
DROP TRIGGER IF EXISTS trg_companies_dono_do_cadastro ON public.companies;
DROP TRIGGER IF EXISTS trg_contacts_dono_do_cadastro ON public.contacts;
DROP FUNCTION IF EXISTS public.fn_dono_do_cadastro();
ALTER POLICY contacts_compartilhado_select ON public.contacts USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl
  WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid())));
ALTER POLICY contacts_compartilhado_update ON public.contacts
  USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.permission IN ('edit', 'admin')))
  WITH CHECK (EXISTS (SELECT 1 FROM public.user_contacts_link ucl WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.permission IN ('edit', 'admin')));
-- O indice uq_user_contacts_link_por_dono fica: voltar a chave antiga falharia se dois donos
-- tivessem compartilhado com a mesma pessoa.
