-- Volta da 20261231143000_compartilhar_contato.sql (E180 - registro).
-- So registro; nao execute. A ida trocou as policies de user_contacts_link: derrubou owner_access/owner_rw
-- e criou recebido_le/recebido_sai e alterou o WITH CHECK de dono_gerencia. O desfazer devolve o bloco
-- DOWN MIGRATION que a propria migration traz.
SET lock_timeout TO '5s';
DROP POLICY IF EXISTS user_contacts_link_recebido_le ON public.user_contacts_link;
DROP POLICY IF EXISTS user_contacts_link_recebido_sai ON public.user_contacts_link;
ALTER POLICY user_contacts_link_dono_gerencia ON public.user_contacts_link
  WITH CHECK (shared_by = (SELECT auth.uid()) AND (SELECT public.fn_sou_dono_do_contato(user_contacts_link.contact_id)));
DROP POLICY IF EXISTS user_contacts_link_owner_access ON public.user_contacts_link;
CREATE POLICY user_contacts_link_owner_access ON public.user_contacts_link FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS user_contacts_link_owner_rw ON public.user_contacts_link;
CREATE POLICY user_contacts_link_owner_rw ON public.user_contacts_link FOR ALL TO authenticated
  USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
