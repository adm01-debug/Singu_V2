-- UP MIGRATION
-- Descricao: completa os dados pessoais/de trajetoria do contato previstos nas regras do dono
-- (docs/contexto/regras/manual/regras.md, linhas 111-139) e que nao existiam no banco:
--   - public.contact_education              -> formacao academica (varias por contato)
--   - public.contact_professional_history   -> historico profissional (varias empresas/cargos)
--   - public.contact_sensitive_personal_data-> religiao (dado pessoal sensivel, LGPD art. 11)
--
-- Regras aplicadas:
--   * Formacao e historico guardam a FONTE do dado (manual, linkedin, importacao) e a DATA da
--     fonte, porque dado vindo de enriquecimento externo precisa ser rastreavel.
--   * Religiao fica em tabela propria 1:1 (nao em contacts) para nao vazar em `select *` de
--     contato, em listas ou em exportacoes. So existe com consentimento registrado: o CHECK
--     exige data e forma do consentimento sempre que houver valor.
--   * RLS: quem enxerga e o dono da carteira (contacts.user_id) e o gestor (app_role manager).
--     Admin NAO entra na religiao: dado sensivel nao e "administravel", e sim do titular.
--
-- Idempotente: IF NOT EXISTS em tudo e DROP POLICY IF EXISTS antes de CREATE POLICY.

CREATE TABLE IF NOT EXISTS public.contact_education (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  contact_id uuid NOT NULL REFERENCES public.contacts(id) ON DELETE CASCADE,
  level text NOT NULL DEFAULT 'outro'
    CHECK (level IN ('fundamental','medio','tecnico','graduacao','pos_graduacao','mestrado','doutorado','outro')),
  course text,
  institution text,
  status text NOT NULL DEFAULT 'concluido'
    CHECK (status IN ('cursando','concluido','trancado','outro')),
  start_year integer CHECK (start_year IS NULL OR (start_year BETWEEN 1900 AND 2100)),
  end_year integer CHECK (end_year IS NULL OR (end_year BETWEEN 1900 AND 2100)),
  source text NOT NULL DEFAULT 'manual'
    CHECK (source IN ('manual','linkedin','importacao','outro')),
  source_url text,
  source_date date,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT contact_education_periodo_valido
    CHECK (start_year IS NULL OR end_year IS NULL OR end_year >= start_year)
);

CREATE TABLE IF NOT EXISTS public.contact_professional_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  contact_id uuid NOT NULL REFERENCES public.contacts(id) ON DELETE CASCADE,
  company_name text NOT NULL,
  role_title text,
  area text,
  start_date date,
  end_date date,
  is_current boolean NOT NULL DEFAULT false,
  description text,
  source text NOT NULL DEFAULT 'manual'
    CHECK (source IN ('manual','linkedin','importacao','outro')),
  source_url text,
  source_date date,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT contact_professional_history_periodo_valido
    CHECK (start_date IS NULL OR end_date IS NULL OR end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS public.contact_sensitive_personal_data (
  contact_id uuid PRIMARY KEY REFERENCES public.contacts(id) ON DELETE CASCADE,
  user_id uuid NOT NULL,
  religiao text,
  religiao_consentimento_em timestamptz,
  religiao_consentimento_forma text
    CHECK (religiao_consentimento_forma IS NULL
           OR religiao_consentimento_forma IN ('verbal','escrito','digital','outro')),
  religiao_consentimento_evidencia text,
  observacoes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT contact_sensitive_personal_data_consentimento_obrigatorio
    CHECK (religiao IS NULL
           OR (religiao_consentimento_em IS NOT NULL AND religiao_consentimento_forma IS NOT NULL))
);

CREATE INDEX IF NOT EXISTS idx_contact_education_contact ON public.contact_education(contact_id);
CREATE INDEX IF NOT EXISTS idx_contact_education_user ON public.contact_education(user_id);
CREATE INDEX IF NOT EXISTS idx_contact_professional_history_contact ON public.contact_professional_history(contact_id);
CREATE INDEX IF NOT EXISTS idx_contact_professional_history_user ON public.contact_professional_history(user_id);

COMMENT ON TABLE public.contact_education IS
  'Formacao academica do contato (multipla). Guarda a fonte e a data do dado (linkedin/importacao/manual).';
COMMENT ON TABLE public.contact_professional_history IS
  'Historico profissional do contato (multiplas empresas/cargos). Guarda a fonte e a data do dado.';
COMMENT ON TABLE public.contact_sensitive_personal_data IS
  'Dado pessoal sensivel do contato (LGPD art. 11). Hoje: religiao. Tabela separada de contacts para nao '
  'aparecer em listas, exportacoes ou consultas amplas. Valor so existe com consentimento (data e forma) '
  'registrado. Visivel apenas ao dono da carteira e ao gestor.';

DROP TRIGGER IF EXISTS trg_contact_education_updated_at ON public.contact_education;
CREATE TRIGGER trg_contact_education_updated_at
  BEFORE UPDATE ON public.contact_education
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_contact_professional_history_updated_at ON public.contact_professional_history;
CREATE TRIGGER trg_contact_professional_history_updated_at
  BEFORE UPDATE ON public.contact_professional_history
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_contact_sensitive_personal_data_updated_at ON public.contact_sensitive_personal_data;
CREATE TRIGGER trg_contact_sensitive_personal_data_updated_at
  BEFORE UPDATE ON public.contact_sensitive_personal_data
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.contact_education ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_professional_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_sensitive_personal_data ENABLE ROW LEVEL SECURITY;

-- ── Formacao academica ───────────────────────────────────────────────────────
DROP POLICY IF EXISTS contact_education_owner_all ON public.contact_education;
CREATE POLICY contact_education_owner_all ON public.contact_education
  FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = contact_education.contact_id
                    AND c.deleted_at IS NULL
                    AND c.user_id = (SELECT auth.uid())))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = contact_education.contact_id
                         AND c.deleted_at IS NULL
                         AND c.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS contact_education_manager_select ON public.contact_education;
CREATE POLICY contact_education_manager_select ON public.contact_education
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role));

DROP POLICY IF EXISTS contact_education_reprovada_ic_restrita ON public.contact_education;
CREATE POLICY contact_education_reprovada_ic_restrita ON public.contact_education
  FOR ALL TO authenticated
  USING (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id));

-- ── Historico profissional ───────────────────────────────────────────────────
DROP POLICY IF EXISTS contact_professional_history_owner_all ON public.contact_professional_history;
CREATE POLICY contact_professional_history_owner_all ON public.contact_professional_history
  FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = contact_professional_history.contact_id
                    AND c.deleted_at IS NULL
                    AND c.user_id = (SELECT auth.uid())))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = contact_professional_history.contact_id
                         AND c.deleted_at IS NULL
                         AND c.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS contact_professional_history_manager_select ON public.contact_professional_history;
CREATE POLICY contact_professional_history_manager_select ON public.contact_professional_history
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role));

DROP POLICY IF EXISTS contact_professional_history_reprovada_ic_restrita ON public.contact_professional_history;
CREATE POLICY contact_professional_history_reprovada_ic_restrita ON public.contact_professional_history
  FOR ALL TO authenticated
  USING (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id));

-- ── Dado sensivel (religiao) ─────────────────────────────────────────────────
-- Sem policy de admin de proposito: dado sensivel (LGPD art. 11) fica com o titular e com
-- quem cuida da carteira, nao com o administrador do sistema.
DROP POLICY IF EXISTS contact_sensitive_personal_data_owner_all ON public.contact_sensitive_personal_data;
CREATE POLICY contact_sensitive_personal_data_owner_all ON public.contact_sensitive_personal_data
  FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = contact_sensitive_personal_data.contact_id
                    AND c.deleted_at IS NULL
                    AND c.user_id = (SELECT auth.uid())))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = contact_sensitive_personal_data.contact_id
                         AND c.deleted_at IS NULL
                         AND c.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS contact_sensitive_personal_data_manager_select ON public.contact_sensitive_personal_data;
CREATE POLICY contact_sensitive_personal_data_manager_select ON public.contact_sensitive_personal_data
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role));

DROP POLICY IF EXISTS contact_sensitive_personal_data_reprovada_ic_restrita ON public.contact_sensitive_personal_data;
CREATE POLICY contact_sensitive_personal_data_reprovada_ic_restrita ON public.contact_sensitive_personal_data
  FOR ALL TO authenticated
  USING (fn_pode_ver_reprovadas_ic() OR NOT fn_contato_de_empresa_reprovada_ic(contact_id));

-- Privilégios explicitos: authenticated escreve (RLS decide), anon nunca.
REVOKE ALL ON TABLE public.contact_education FROM anon, PUBLIC;
REVOKE ALL ON TABLE public.contact_professional_history FROM anon, PUBLIC;
REVOKE ALL ON TABLE public.contact_sensitive_personal_data FROM anon, PUBLIC;
REVOKE TRUNCATE, REFERENCES, TRIGGER ON TABLE public.contact_education FROM authenticated;
REVOKE TRUNCATE, REFERENCES, TRIGGER ON TABLE public.contact_professional_history FROM authenticated;
REVOKE TRUNCATE, REFERENCES, TRIGGER ON TABLE public.contact_sensitive_personal_data FROM authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.contact_education TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.contact_professional_history TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.contact_sensitive_personal_data TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.contact_education TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.contact_professional_history TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.contact_sensitive_personal_data TO service_role;

-- DOWN MIGRATION (Rollback)
/*
DROP TABLE IF EXISTS public.contact_sensitive_personal_data;
DROP TABLE IF EXISTS public.contact_professional_history;
DROP TABLE IF EXISTS public.contact_education;
*/