-- Compartilhar contato: quem compartilha é o dono do contato, com outra pessoa. Quem recebe lê e pode sair.
-- A permissão (ver ou editar) é escolha do dono. A tela já funciona assim.

SET lock_timeout TO '5s';

DROP POLICY IF EXISTS user_contacts_link_owner_access ON public.user_contacts_link;
DROP POLICY IF EXISTS user_contacts_link_owner_rw ON public.user_contacts_link;

DROP POLICY IF EXISTS user_contacts_link_recebido_le ON public.user_contacts_link;
CREATE POLICY user_contacts_link_recebido_le ON public.user_contacts_link FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS user_contacts_link_recebido_sai ON public.user_contacts_link;
CREATE POLICY user_contacts_link_recebido_sai ON public.user_contacts_link FOR DELETE TO authenticated
  USING (user_id = (SELECT auth.uid()));

ALTER POLICY user_contacts_link_dono_gerencia ON public.user_contacts_link
  WITH CHECK (shared_by = (SELECT auth.uid()) AND user_id <> (SELECT auth.uid())
              AND (SELECT public.fn_sou_dono_do_contato(user_contacts_link.contact_id)));

RESET lock_timeout;

-- DOWN MIGRATION (manual):
-- DROP POLICY IF EXISTS user_contacts_link_recebido_le ON public.user_contacts_link;
-- DROP POLICY IF EXISTS user_contacts_link_recebido_sai ON public.user_contacts_link;
-- ALTER POLICY user_contacts_link_dono_gerencia ON public.user_contacts_link
--   WITH CHECK (shared_by = (SELECT auth.uid()) AND (SELECT public.fn_sou_dono_do_contato(user_contacts_link.contact_id)));
-- CREATE POLICY user_contacts_link_owner_access ON public.user_contacts_link FOR ALL TO authenticated
--   USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));
-- CREATE POLICY user_contacts_link_owner_rw ON public.user_contacts_link FOR ALL TO authenticated
--   USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
