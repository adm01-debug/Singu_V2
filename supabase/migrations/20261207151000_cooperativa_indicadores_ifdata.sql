-- UP MIGRATION
-- Descricao: implementa o BUREAU DE COOPERATIVAS previsto nas regras do dono
-- (docs/contexto/regras/manual/regras.md, secao "Bureau de cooperativas (dono, 06/12/2026)").
--
-- Regras aplicadas:
--   * Guarda, para confederacao, central e singular, os numeros oficiais do Banco Central (IF.data):
--     ranking, ativo total, carteira de credito, depositos, captacoes, recursos sob custodia,
--     patrimonio liquido, indice de Basileia, numero de associados e de PAs.
--   * Atualizacao TRIMESTRAL com HISTORICO POR DATA-BASE: nunca se sobrescreve um trimestre anterior.
--     A tabela e APPEND-ONLY: UPDATE e DELETE sao bloqueados por trigger. Correcao de um trimestre
--     publicado se faz com uma nova REVISAO (revisao 2, 3...), preservando o que foi publicado antes.
--   * Escopo = tudo o que o painel publico do Bureau Cooperativo mostra, alem do BI.COOP. Indicadores
--     que nao tem coluna propria vao em indicadores_extra (jsonb) com a fonte declarada.
--
-- Idempotente.

CREATE TABLE IF NOT EXISTS public.cooperativa_indicadores_ifdata (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  data_base date NOT NULL,
  revisao integer NOT NULL DEFAULT 1 CHECK (revisao BETWEEN 1 AND 99),
  fonte text NOT NULL DEFAULT 'bcb_ifdata'
    CHECK (fonte IN ('bcb_ifdata','bureau_coop','bi_coop','manual')),
  fonte_url text,
  ranking integer CHECK (ranking IS NULL OR ranking > 0),
  ativo_total numeric(20,2),
  carteira_credito numeric(20,2),
  depositos numeric(20,2),
  captacoes numeric(20,2),
  recursos_custodia numeric(20,2),
  patrimonio_liquido numeric(20,2),
  indice_basileia numeric(8,4),
  numero_associados integer CHECK (numero_associados IS NULL OR numero_associados >= 0),
  numero_pas integer CHECK (numero_pas IS NULL OR numero_pas >= 0),
  indicadores_extra jsonb NOT NULL DEFAULT '{}'::jsonb,
  coletado_em timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT cooperativa_indicadores_data_base_trimestral
    CHECK (date_trunc('quarter', data_base)::date + interval '3 months - 1 day' = data_base),
  CONSTRAINT cooperativa_indicadores_data_base_minima
    CHECK (data_base >= date '2012-03-31')
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_cooperativa_indicadores_ifdata
  ON public.cooperativa_indicadores_ifdata (company_id, data_base, revisao);
CREATE INDEX IF NOT EXISTS idx_cooperativa_indicadores_company
  ON public.cooperativa_indicadores_ifdata(company_id, data_base DESC);

COMMENT ON TABLE public.cooperativa_indicadores_ifdata IS
  'Bureau de cooperativas: numeros oficiais do Banco Central (IF.data) por data-base trimestral. '
  'APPEND-ONLY: nunca sobrescreve trimestre anterior; correcao entra como nova revisao. '
  'Cobre confederacao, central e singular.';
COMMENT ON COLUMN public.cooperativa_indicadores_ifdata.data_base IS
  'Ultimo dia do trimestre de referencia (31/03, 30/06, 30/09, 31/12).';
COMMENT ON COLUMN public.cooperativa_indicadores_ifdata.revisao IS
  'Versao do trimestre. 1 = publicacao original; >1 = correcao/republicacao sem perder a anterior.';
COMMENT ON COLUMN public.cooperativa_indicadores_ifdata.indicadores_extra IS
  'Demais indicadores do painel publico do Bureau/BI.COOP sem coluna propria, com a fonte declarada.';

-- Append-only: o historico por data-base nao pode ser reescrito.
CREATE OR REPLACE FUNCTION public.fn_cooperativa_indicadores_append_only()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    RAISE EXCEPTION
      'cooperativa_indicadores_ifdata e historico append-only: registre uma nova revisao para corrigir o trimestre % (company %)',
      OLD.data_base, OLD.company_id
      USING ERRCODE = 'check_violation';
  END IF;
  RAISE EXCEPTION
    'cooperativa_indicadores_ifdata e historico append-only: DELETE bloqueado (company %, data-base %)',
    OLD.company_id, OLD.data_base
    USING ERRCODE = 'check_violation';
END;
$$;

DROP TRIGGER IF EXISTS trg_cooperativa_indicadores_append_only ON public.cooperativa_indicadores_ifdata;
CREATE TRIGGER trg_cooperativa_indicadores_append_only
  BEFORE UPDATE OR DELETE ON public.cooperativa_indicadores_ifdata
  FOR EACH ROW EXECUTE FUNCTION public.fn_cooperativa_indicadores_append_only();

-- Indicador vigente por empresa/data-base: maior revisao publicada.
CREATE OR REPLACE VIEW public.vw_cooperativa_indicadores_atual
WITH (security_invoker = true) AS
SELECT DISTINCT ON (i.company_id, i.data_base) i.*
  FROM public.cooperativa_indicadores_ifdata i
 ORDER BY i.company_id, i.data_base DESC, i.revisao DESC;

COMMENT ON VIEW public.vw_cooperativa_indicadores_atual IS
  'Indicador do Bureau vigente por empresa e data-base (ultima revisao de cada trimestre), com o '
  'trimestre mais recente primeiro.';

GRANT SELECT ON public.vw_cooperativa_indicadores_atual TO authenticated, service_role;

-- â”€â”€ RLS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
ALTER TABLE public.cooperativa_indicadores_ifdata ENABLE ROW LEVEL SECURITY;

-- Leitura: qualquer usuario autenticado (dado publico oficial do Banco Central, mesma visibilidade
-- das empresas). Escrita: dono da carteira da empresa e admin com MFA. Sem policy de IC reprovada
-- permissiva: a restricao entra como AND na policy de escrita.
DROP POLICY IF EXISTS cooperativa_indicadores_select ON public.cooperativa_indicadores_ifdata;
CREATE POLICY cooperativa_indicadores_select ON public.cooperativa_indicadores_ifdata
  FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS cooperativa_indicadores_insert ON public.cooperativa_indicadores_ifdata;
CREATE POLICY cooperativa_indicadores_insert ON public.cooperativa_indicadores_ifdata
  FOR INSERT TO authenticated
  WITH CHECK (
    (EXISTS (SELECT 1 FROM public.companies co
              WHERE co.id = cooperativa_indicadores_ifdata.company_id
                AND co.deleted_at IS NULL
                AND co.user_id = (SELECT auth.uid())))
    OR (has_role((SELECT auth.uid()), 'admin'::app_role)
        AND (SELECT (auth.jwt() ->> 'aal')) = 'aal2')
  );

REVOKE ALL ON TABLE public.cooperativa_indicadores_ifdata FROM anon, PUBLIC;
REVOKE UPDATE, TRUNCATE, REFERENCES, TRIGGER ON TABLE public.cooperativa_indicadores_ifdata FROM authenticated;
REVOKE DELETE, TRUNCATE, REFERENCES, TRIGGER ON TABLE public.cooperativa_indicadores_ifdata FROM authenticated;
GRANT SELECT, INSERT ON TABLE public.cooperativa_indicadores_ifdata TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.cooperativa_indicadores_ifdata TO service_role;
REVOKE ALL ON FUNCTION public.fn_cooperativa_indicadores_append_only() FROM anon, PUBLIC, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_cooperativa_indicadores_append_only() TO service_role;

-- DOWN MIGRATION (Rollback)
/*
DROP VIEW IF EXISTS public.vw_cooperativa_indicadores_atual;
DROP TABLE IF EXISTS public.cooperativa_indicadores_ifdata;
DROP FUNCTION IF EXISTS public.fn_cooperativa_indicadores_append_only();
*/