-- Volta de 20261231144000_dono_do_cadastro.sql (trecho DOWN ja escrito na migration).

DROP TRIGGER IF EXISTS trg_companies_dono_do_cadastro ON public.companies;
DROP TRIGGER IF EXISTS trg_contacts_dono_do_cadastro ON public.contacts;
DROP FUNCTION IF EXISTS public.fn_dono_do_cadastro();
ALTER POLICY contacts_compartilhado_select ON public.contacts USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl
  WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid())));
ALTER POLICY contacts_compartilhado_update ON public.contacts
  USING (EXISTS (SELECT 1 FROM public.user_contacts_link ucl WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.permission IN ('edit', 'admin')))
  WITH CHECK (EXISTS (SELECT 1 FROM public.user_contacts_link ucl WHERE ucl.contact_id = contacts.id AND ucl.user_id = (SELECT auth.uid()) AND ucl.permission IN ('edit', 'admin')));
-- (o índice por dono fica: voltar à chave antiga falha se dois donos tiverem compartilhado com a mesma pessoa)
