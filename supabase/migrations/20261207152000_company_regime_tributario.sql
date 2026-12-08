-- UP MIGRATION
-- Descricao: implementa o REGIME TRIBUTARIO DETALHADO COM ANO-BASE previsto nas regras do dono
-- (docs/contexto/regras/manual/regras.md, secao "Regime tributario (dono, 06/12/2026)").
--
-- Problema atual: companies.regime_tributario guarda texto solto e junta dois regimes num so valor
-- ("Lucro Real ou Presumido" = 31.051 empresas), alem de 16.693 sem informacao. Sem ano-base nao da
-- para saber a que exercicio o regime se refere.
--
-- Esta migration cria public.company_regime_tributario (regime por ano-base, com fonte) e passa a
-- espelhar em companies.regime_tributario o rotulo do ANO-BASE MAIS RECENTE, por trigger.
-- Nada e migrado em massa: "Lucro Real ou Presumido" continua como esta ate a fonte oficial
-- (Receita/CNPJa) separar os dois - inventar regime seria dado errado em nota fiscal.
--
-- Idempotente.

CREATE TABLE IF NOT EXISTS public.company_regime_tributario (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  ano_base integer NOT NULL CHECK (ano_base BETWEEN 2000 AND 2100),
  regime text NOT NULL
    CHECK (regime IN ('mei','simples_nacional','lucro_presumido','lucro_real','lucro_arbitrado','imune_isenta')),
  opcao_simples boolean,
  opcao_mei boolean,
  fonte text NOT NULL DEFAULT 'manual'
    CHECK (fonte IN ('receita_simples','receita_regime','cnpja','bigquery','manual','outro')),
  fonte_url text,
  coletado_em timestamptz NOT NULL DEFAULT now(),
  observacoes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT company_regime_tributario_ano_unico UNIQUE (company_id, ano_base)
);

CREATE INDEX IF NOT EXISTS idx_company_regime_tributario_company
  ON public.company_regime_tributario(company_id, ano_base DESC);
CREATE INDEX IF NOT EXISTS idx_company_regime_tributario_regime
  ON public.company_regime_tributario(regime, ano_base DESC);

COMMENT ON TABLE public.company_regime_tributario IS
  'Regime tributario da empresa por ANO-BASE (MEI, Simples Nacional, Lucro Presumido, Lucro Real, '
  'Lucro Arbitrado, Imune/Isenta), com a fonte do dado. Uma linha por empresa e ano-base.';
COMMENT ON COLUMN public.company_regime_tributario.ano_base IS
  'Exercicio a que o regime se refere. O regime de um ano nao vale para o outro.';
COMMENT ON COLUMN public.company_regime_tributario.opcao_simples IS
  'Opcao pelo Simples Nacional no ano-base (fonte: Receita/CNPJa).';
COMMENT ON COLUMN public.company_regime_tributario.opcao_mei IS
  'Opcao pelo MEI no ano-base (fonte: Receita/CNPJa).';

DROP TRIGGER IF EXISTS trg_company_regime_tributario_updated_at ON public.company_regime_tributario;
CREATE TRIGGER trg_company_regime_tributario_updated_at
  BEFORE UPDATE ON public.company_regime_tributario
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- Rotulo legivel do regime (usado no espelho de companies.regime_tributario).
CREATE OR REPLACE FUNCTION public.fn_regime_tributario_label(p_regime text)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path = public
AS $$
  SELECT CASE p_regime
    WHEN 'mei' THEN 'MEI'
    WHEN 'simples_nacional' THEN 'Simples Nacional'
    WHEN 'lucro_presumido' THEN 'Lucro Presumido'
    WHEN 'lucro_real' THEN 'Lucro Real'
    WHEN 'lucro_arbitrado' THEN 'Lucro Arbitrado'
    WHEN 'imune_isenta' THEN 'Imune/Isenta'
    ELSE NULL
  END;
$$;

-- Espelha em companies.regime_tributario o regime do ano-base mais recente da empresa.
CREATE OR REPLACE FUNCTION public.fn_company_regime_tributario_sync()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  v_company_id uuid := COALESCE(NEW.company_id, OLD.company_id);
  v_regime text;
BEGIN
  SELECT fn_regime_tributario_label(r.regime) INTO v_regime
    FROM public.company_regime_tributario r
   WHERE r.company_id = v_company_id
   ORDER BY r.ano_base DESC
   LIMIT 1;

  UPDATE public.companies
     SET regime_tributario = v_regime,
         updated_at = now()
   WHERE id = v_company_id
     AND regime_tributario IS DISTINCT FROM v_regime;

  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_company_regime_tributario_sync ON public.company_regime_tributario;
CREATE TRIGGER trg_company_regime_tributario_sync
  AFTER INSERT OR UPDATE OR DELETE ON public.company_regime_tributario
  FOR EACH ROW EXECUTE FUNCTION public.fn_company_regime_tributario_sync();

-- Regime vigente por empresa (ano-base mais recente).
CREATE OR REPLACE VIEW public.vw_company_regime_atual
WITH (security_invoker = true) AS
SELECT DISTINCT ON (r.company_id) r.*
  FROM public.company_regime_tributario r
 ORDER BY r.company_id, r.ano_base DESC;

COMMENT ON VIEW public.vw_company_regime_atual IS
  'Regime tributario vigente por empresa: a linha do ano-base mais recente.';

GRANT SELECT ON public.vw_company_regime_atual TO authenticated, service_role;

-- ── RLS ──────────────────────────────────────────────────────────────────────
ALTER TABLE public.company_regime_tributario ENABLE ROW LEVEL SECURITY;

-- Leitura: dono da carteira, gestor e admin com MFA. Escrita: dono da carteira e admin com MFA.
-- A restricao de IC reprovada entra como AND dentro das policies (nunca policy permissiva separada).
DROP POLICY IF EXISTS company_regime_tributario_owner_all ON public.company_regime_tributario;
CREATE POLICY company_regime_tributario_owner_all ON public.company_regime_tributario
  FOR ALL TO authenticated
  USING (
    EXISTS (SELECT 1 FROM public.companies co
             WHERE co.id = company_regime_tributario.company_id
               AND co.deleted_at IS NULL
               AND co.user_id = (SELECT auth.uid()))
    AND (fn_pode_ver_reprovadas_ic()
         OR NOT EXISTS (SELECT 1 FROM public.companies co2
                         WHERE co2.id = company_regime_tributario.company_id
                           AND fn_empresa_reprovada_ic(co2.id)))
  )
  WITH CHECK (
    EXISTS (SELECT 1 FROM public.companies co
             WHERE co.id = company_regime_tributario.company_id
               AND co.deleted_at IS NULL
               AND co.user_id = (SELECT auth.uid()))
    AND (fn_pode_ver_reprovadas_ic()
         OR NOT EXISTS (SELECT 1 FROM public.companies co2
                         WHERE co2.id = company_regime_tributario.company_id
                           AND fn_empresa_reprovada_ic(co2.id)))
  );

DROP POLICY IF EXISTS company_regime_tributario_gestor_select ON public.company_regime_tributario;
CREATE POLICY company_regime_tributario_gestor_select ON public.company_regime_tributario
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role));

DROP POLICY IF EXISTS company_regime_tributario_admin_all ON public.company_regime_tributario;
CREATE POLICY company_regime_tributario_admin_all ON public.company_regime_tributario
  FOR ALL TO authenticated
  USING (has_role((SELECT auth.uid()), 'admin'::app_role)
         AND (SELECT (auth.jwt() ->> 'aal')) = 'aal2')
  WITH CHECK (has_role((SELECT auth.uid()), 'admin'::app_role)
              AND (SELECT (auth.jwt() ->> 'aal')) = 'aal2');

REVOKE ALL ON TABLE public.company_regime_tributario FROM anon, PUBLIC;
REVOKE TRUNCATE, REFERENCES, TRIGGER ON TABLE public.company_regime_tributario FROM authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.company_regime_tributario TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.company_regime_tributario TO service_role;
REVOKE ALL ON FUNCTION public.fn_regime_tributario_label(text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.fn_regime_tributario_label(text) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.fn_company_regime_tributario_sync() FROM anon, PUBLIC, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_company_regime_tributario_sync() TO service_role;

-- DOWN MIGRATION (Rollback)
/*
DROP VIEW IF EXISTS public.vw_company_regime_atual;
DROP TABLE IF EXISTS public.company_regime_tributario;
DROP FUNCTION IF EXISTS public.fn_company_regime_tributario_sync();
DROP FUNCTION IF EXISTS public.fn_regime_tributario_label(text);
*/