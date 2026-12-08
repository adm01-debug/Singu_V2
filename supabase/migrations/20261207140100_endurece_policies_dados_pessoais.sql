-- UP MIGRATION
-- Descricao: corrige o isolamento de contact_education, contact_professional_history e
-- contact_sensitive_personal_data.
--
-- Causa: a migration 20261207140000 criou a policy `*_reprovada_ic_restrita` com FOR ALL e
-- USING (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)).
-- Politicas permissivas somam por OR, entao essa condicao — pensada como restricao — virava
-- uma liberacao total: fn_contato_de_empresa_reprovada_ic() devolve false para contato sem
-- empresa (company_id nulo) e para contato de empresa regular, e NOT false = true. Resultado:
-- qualquer authenticated lia formacao, historico e religiao de contato alheio (o contrato
-- tests/rls/contato_dados_pessoais.sql pegou exatamente isso).
--
-- Correcao: a condicao de empresa reprovada IC passa a ser AND dentro da policy de acesso
-- (dono e gestor), e a policy separada FOR ALL e removida. Assim continua valendo a regra de
-- negocio (contato de empresa com IC reprovada nao aparece para quem nao pode ver reprovadas)
-- sem abrir leitura geral.
--
-- Idempotente: DROP POLICY IF EXISTS antes de cada CREATE.

-- ── Formacao academica ───────────────────────────────────────────────────────
DROP POLICY IF EXISTS contact_education_reprovada_ic_restrita ON public.contact_education;
DROP POLICY IF EXISTS contact_education_owner_all ON public.contact_education;
CREATE POLICY contact_education_owner_all ON public.contact_education
  FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = contact_education.contact_id
                    AND c.deleted_at IS NULL
                    AND c.user_id = (SELECT auth.uid()))
         AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = contact_education.contact_id
                         AND c.deleted_at IS NULL
                         AND c.user_id = (SELECT auth.uid()))
              AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)));

DROP POLICY IF EXISTS contact_education_manager_select ON public.contact_education;
CREATE POLICY contact_education_manager_select ON public.contact_education
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role)
         AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)));

-- ── Historico profissional ───────────────────────────────────────────────────
DROP POLICY IF EXISTS contact_professional_history_reprovada_ic_restrita ON public.contact_professional_history;
DROP POLICY IF EXISTS contact_professional_history_owner_all ON public.contact_professional_history;
CREATE POLICY contact_professional_history_owner_all ON public.contact_professional_history
  FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = contact_professional_history.contact_id
                    AND c.deleted_at IS NULL
                    AND c.user_id = (SELECT auth.uid()))
         AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = contact_professional_history.contact_id
                         AND c.deleted_at IS NULL
                         AND c.user_id = (SELECT auth.uid()))
              AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)));

DROP POLICY IF EXISTS contact_professional_history_manager_select ON public.contact_professional_history;
CREATE POLICY contact_professional_history_manager_select ON public.contact_professional_history
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role)
         AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)));

-- ── Dado sensivel (religiao) ─────────────────────────────────────────────────
DROP POLICY IF EXISTS contact_sensitive_personal_data_reprovada_ic_restrita ON public.contact_sensitive_personal_data;
DROP POLICY IF EXISTS contact_sensitive_personal_data_owner_all ON public.contact_sensitive_personal_data;
CREATE POLICY contact_sensitive_personal_data_owner_all ON public.contact_sensitive_personal_data
  FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = contact_sensitive_personal_data.contact_id
                    AND c.deleted_at IS NULL
                    AND c.user_id = (SELECT auth.uid()))
         AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = contact_sensitive_personal_data.contact_id
                         AND c.deleted_at IS NULL
                         AND c.user_id = (SELECT auth.uid()))
              AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)));

DROP POLICY IF EXISTS contact_sensitive_personal_data_manager_select ON public.contact_sensitive_personal_data;
CREATE POLICY contact_sensitive_personal_data_manager_select ON public.contact_sensitive_personal_data
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role)
         AND (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id)));

-- DOWN MIGRATION (Rollback)
/*
DROP POLICY IF EXISTS contact_education_owner_all ON public.contact_education;
DROP POLICY IF EXISTS contact_education_manager_select ON public.contact_education;
DROP POLICY IF EXISTS contact_professional_history_owner_all ON public.contact_professional_history;
DROP POLICY IF EXISTS contact_professional_history_manager_select ON public.contact_professional_history;
DROP POLICY IF EXISTS contact_sensitive_personal_data_owner_all ON public.contact_sensitive_personal_data;
DROP POLICY IF EXISTS contact_sensitive_personal_data_manager_select ON public.contact_sensitive_personal_data;
*/