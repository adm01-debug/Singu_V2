-- UP MIGRATION
-- Descricao: implementa as PRACAS de transportadora previstas nas regras do dono
-- (docs/contexto/regras/manual/regras.md, secao "Transportadora"): a transportadora tem matriz,
-- filiais e pracas (cidades atendidas). As pracas vem de API, raspagem do site ou cadastro manual,
-- e a regra e explicita: O MANUAL VENCE, e o automatico passa por conferencia.
--
-- Antes: carriers.cidades_atendidas / estados_atendidos eram text[] sem origem, sem conferencia e
-- sem regra de precedencia - qualquer rotina automatica podia sobrescrever o cadastro manual.
--
-- Esta migration cria public.carrier_pracas (fonte da verdade) e mantem os arrays legados de
-- carriers sincronizados por trigger, para nao existirem duas verdades.
--
-- Idempotente.

CREATE TABLE IF NOT EXISTS public.carrier_pracas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  carrier_id uuid NOT NULL REFERENCES public.carriers(id) ON DELETE CASCADE,
  uf char(2) NOT NULL CHECK (uf ~ '^[A-Z]{2}$'),
  cidade text NOT NULL CHECK (btrim(cidade) <> ''),
  codigo_ibge text,
  atendida boolean NOT NULL DEFAULT true,
  prazo_dias integer CHECK (prazo_dias IS NULL OR (prazo_dias BETWEEN 0 AND 365)),
  origem text NOT NULL DEFAULT 'manual'
    CHECK (origem IN ('manual','api','raspagem','importacao')),
  conferida boolean NOT NULL DEFAULT false,
  conferida_em timestamptz,
  conferida_por uuid,
  observacoes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Uma praca por transportadora/UF/cidade (cidade comparada sem caixa e sem espaco sobrando).
CREATE UNIQUE INDEX IF NOT EXISTS uq_carrier_pracas_praca
  ON public.carrier_pracas (carrier_id, uf, lower(btrim(cidade)));
CREATE INDEX IF NOT EXISTS idx_carrier_pracas_carrier ON public.carrier_pracas(carrier_id);
CREATE INDEX IF NOT EXISTS idx_carrier_pracas_uf ON public.carrier_pracas(uf);

COMMENT ON TABLE public.carrier_pracas IS
  'Pracas (cidades atendidas) da transportadora. Fonte da verdade: carriers.cidades_atendidas e '
  'estados_atendidos passam a ser espelho mantido por trigger. Regra do dono: o cadastro MANUAL vence '
  'o automatico (API/raspagem), e o automatico exige conferencia antes de valer.';
COMMENT ON COLUMN public.carrier_pracas.origem IS
  'manual = cadastro humano (vence sempre); api/raspagem/importacao = automatico (nao sobrescreve manual, '
  'nasce com conferida = false).';
COMMENT ON COLUMN public.carrier_pracas.conferida IS
  'Conferencia humana da praca automatica. Praca manual nasce conferida.';

DROP TRIGGER IF EXISTS trg_carrier_pracas_updated_at ON public.carrier_pracas;
CREATE TRIGGER trg_carrier_pracas_updated_at
  BEFORE UPDATE ON public.carrier_pracas
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- Ã¢â€â‚¬Ã¢â€â‚¬ Regra de precedencia: manual vence Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
-- 1) Cadastro MANUAL de uma praca que ja existe como automatica: apaga a automatica e assume.
-- 2) Cadastro AUTOMATICO de uma praca que ja e manual: ignorado (a linha manual permanece intacta).
-- 3) Praca manual nasce conferida, com autor e data de conferencia.
CREATE OR REPLACE FUNCTION public.fn_carrier_pracas_manual_vence()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF NEW.origem = 'manual' THEN
    NEW.conferida := true;
    NEW.conferida_em := COALESCE(NEW.conferida_em, now());
    NEW.conferida_por := COALESCE(NEW.conferida_por, (SELECT auth.uid()));

    IF TG_OP = 'INSERT' THEN
      DELETE FROM public.carrier_pracas
       WHERE carrier_id = NEW.carrier_id
         AND uf = NEW.uf
         AND lower(btrim(cidade)) = lower(btrim(NEW.cidade))
         AND origem <> 'manual';
    END IF;

    RETURN NEW;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.carrier_pracas p
     WHERE p.carrier_id = NEW.carrier_id
       AND p.uf = NEW.uf
       AND lower(btrim(p.cidade)) = lower(btrim(NEW.cidade))
       AND p.origem = 'manual'
       AND p.id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
  ) THEN
    -- Automatico nunca sobrescreve manual.
    RETURN NULL;
  END IF;

  NEW.conferida := false;
  NEW.conferida_em := NULL;
  NEW.conferida_por := NULL;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_carrier_pracas_manual_vence ON public.carrier_pracas;
CREATE TRIGGER trg_carrier_pracas_manual_vence
  BEFORE INSERT OR UPDATE ON public.carrier_pracas
  FOR EACH ROW EXECUTE FUNCTION public.fn_carrier_pracas_manual_vence();

-- Ã¢â€â‚¬Ã¢â€â‚¬ Espelho nos arrays legados de carriers Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
-- Mantem carriers.cidades_atendidas / estados_atendidos iguais as pracas atendidas, para as views
-- e telas antigas continuarem funcionando sem duas verdades.
CREATE OR REPLACE FUNCTION public.fn_carrier_pracas_sync_arrays()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  v_carrier_id uuid := COALESCE(NEW.carrier_id, OLD.carrier_id);
BEGIN
  UPDATE public.carriers ca
     SET cidades_atendidas = COALESCE((
           SELECT array_agg((btrim(p.cidade) || '/' || p.uf) ORDER BY btrim(p.cidade), p.uf)
             FROM public.carrier_pracas p
            WHERE p.carrier_id = v_carrier_id
              AND p.atendida
         ), '{}'::text[]),
         estados_atendidos = COALESCE((
           SELECT array_agg(DISTINCT p.uf ORDER BY p.uf)
             FROM public.carrier_pracas p
            WHERE p.carrier_id = v_carrier_id
              AND p.atendida
         ), '{}'::text[])
   WHERE ca.id = v_carrier_id;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_carrier_pracas_sync_arrays ON public.carrier_pracas;
CREATE TRIGGER trg_carrier_pracas_sync_arrays
  AFTER INSERT OR UPDATE OR DELETE ON public.carrier_pracas
  FOR EACH ROW EXECUTE FUNCTION public.fn_carrier_pracas_sync_arrays();

-- Backfill: transportadoras que ja tinham cidades/estados nos arrays legados ganham pracas automaticas
-- pendentes de conferencia (nao sobrescrevem nada manual, porque ainda nao existe manual).
DO $$
DECLARE
  r record;
  v_cidade text;
  v_uf char(2);
BEGIN
  FOR r IN
    SELECT id, cidades_atendidas FROM public.carriers
     WHERE cidades_atendidas IS NOT NULL AND array_length(cidades_atendidas, 1) > 0
  LOOP
    FOREACH v_cidade IN ARRAY r.cidades_atendidas LOOP
      CONTINUE WHEN btrim(COALESCE(v_cidade, '')) = '';
      IF position('/' IN v_cidade) > 0 THEN
        v_uf := upper(right(btrim(v_cidade), 2))::char(2);
        IF v_uf !~ '^[A-Z]{2}$' THEN CONTINUE; END IF;
        INSERT INTO public.carrier_pracas (carrier_id, uf, cidade, origem, conferida)
        VALUES (r.id, v_uf, left(btrim(v_cidade), length(btrim(v_cidade)) - 3), 'importacao', false)
        ON CONFLICT DO NOTHING;
      END IF;
    END LOOP;
  END LOOP;
END;
$$;

-- Ã¢â€â‚¬Ã¢â€â‚¬ RLS Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
ALTER TABLE public.carrier_pracas ENABLE ROW LEVEL SECURITY;

-- Dono da empresa dona da transportadora e admin com MFA. A restricao de empresa com IC reprovada
-- entra como AND aqui (nunca como policy permissiva separada: policies permissivas somam por OR).
DROP POLICY IF EXISTS carrier_pracas_owner_or_admin ON public.carrier_pracas;
CREATE POLICY carrier_pracas_owner_or_admin ON public.carrier_pracas
  FOR ALL TO authenticated
  USING (
    (
      (EXISTS (SELECT 1 FROM public.carriers ca
                 JOIN public.companies co ON co.id = ca.company_id
                WHERE ca.id = carrier_pracas.carrier_id
                  AND co.deleted_at IS NULL
                  AND co.user_id = (SELECT auth.uid())))
      OR (has_role((SELECT auth.uid()), 'admin'::app_role)
          AND (SELECT (auth.jwt() ->> 'aal')) = 'aal2')
    )
    AND (
      fn_pode_ver_reprovadas_ic()
      OR NOT EXISTS (SELECT 1 FROM public.carriers ca2
                      WHERE ca2.id = carrier_pracas.carrier_id
                        AND fn_empresa_reprovada_ic(ca2.company_id))
    )
  )
  WITH CHECK (
    (
      (EXISTS (SELECT 1 FROM public.carriers ca
                 JOIN public.companies co ON co.id = ca.company_id
                WHERE ca.id = carrier_pracas.carrier_id
                  AND co.deleted_at IS NULL
                  AND co.user_id = (SELECT auth.uid())))
      OR (has_role((SELECT auth.uid()), 'admin'::app_role)
          AND (SELECT (auth.jwt() ->> 'aal')) = 'aal2')
    )
    AND (
      fn_pode_ver_reprovadas_ic()
      OR NOT EXISTS (SELECT 1 FROM public.carriers ca2
                      WHERE ca2.id = carrier_pracas.carrier_id
                        AND fn_empresa_reprovada_ic(ca2.company_id))
    )
  );

DROP POLICY IF EXISTS carrier_pracas_gestor_select ON public.carrier_pracas;
CREATE POLICY carrier_pracas_gestor_select ON public.carrier_pracas
  FOR SELECT TO authenticated
  USING (has_role((SELECT auth.uid()), 'manager'::app_role));

-- Nao existe policy permissiva separada de "reprovada IC" de proposito: policies permissivas somam
-- por OR e uma condition de restricao em policy FOR ALL liberava o acesso geral. A restricao de IC
-- reprovada fica dentro da owner policy (acima) como AND.
DROP POLICY IF EXISTS carrier_pracas_reprovada_ic_restrita ON public.carrier_pracas;

-- Funcoes de trigger nao sao RPC: so o trigger pode executa-las (allowlist de functions).
REVOKE ALL ON FUNCTION public.fn_carrier_pracas_manual_vence() FROM anon, PUBLIC, authenticated;
REVOKE ALL ON FUNCTION public.fn_carrier_pracas_sync_arrays() FROM anon, PUBLIC, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_carrier_pracas_manual_vence() TO service_role;
GRANT EXECUTE ON FUNCTION public.fn_carrier_pracas_sync_arrays() TO service_role;

REVOKE ALL ON TABLE public.carrier_pracas FROM anon, PUBLIC;
REVOKE TRUNCATE, REFERENCES, TRIGGER ON TABLE public.carrier_pracas FROM authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.carrier_pracas TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.carrier_pracas TO service_role;

-- DOWN MIGRATION (Rollback)
/*
DROP TABLE IF EXISTS public.carrier_pracas;
DROP FUNCTION IF EXISTS public.fn_carrier_pracas_sync_arrays();
DROP FUNCTION IF EXISTS public.fn_carrier_pracas_manual_vence();
*/