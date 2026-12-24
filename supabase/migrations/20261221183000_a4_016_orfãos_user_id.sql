-- A4-016 — Reatribui órfãos de user_id e restabelece a ligação segura com auth.users.
--
-- Medido em produção em 2026-12-21:
--   companies.user_id     : 3.606 órfãos (a coluna é legado: nenhum caminho de escrita a
--                           grava hoje, e `customers.vendedor_id` é o dono de fato da empresa)
--   contacts.user_id      :   100 órfãos (uuid e1beebbf-…, conta apagada; 95 conversas de
--                           WhatsApp sem empresa + 5 fichas de exemplo)
--   interactions.user_id  :     2 órfãos (uuid d7fb1bd7-…, conta apagada; chamada e reunião
--                           de 12/04/2026 na empresa AGUAS MINERAIS FONTES D MIRANDA LTDA,
--                           cujo dono atual em customers é o vendedor bitrix 15)
--
--
-- A trava é SECURITY DEFINER porque `authenticated` não tem (e não deve ter) SELECT em
-- auth.users: sem isso, qualquer insert de empresa feito por RPC DEFINER (persist_company_composite)
-- passava o INSERT sob o papel do chamador e morria em "permission denied for table users".
-- O corpo só devolve booleano, tem search_path fixo e EXECUTE revogado de anon/authenticated.
--
-- Depois da entrega, uma conta apagada entre a migration e o uso deixa linhas órfãs que
-- continuam visíveis como órfãs (nada é apagado nem escondido). A conta e1beebbf-… tinha
-- configuração própria em compatibility_settings e health_alert_settings criada pelo seed
-- 20261207430000; as linhas ficam preservadas como histórico e voltam a funcionar se a conta
-- retornar com o mesmo id.
--
-- As FKs foram derrubadas pelo alinhamento de estrutura (20261216240000) justamente porque não
-- havia ligação segura. Aqui os órfãos são reatribuídos e a trava volta por trigger de escrita:
-- uma FK física faria o banco varrer auth.users em cada carga em massa (medido em 21/12/2026:
-- mais de 5 minutos só para validar as linhas já existentes).

DO $$
DECLARE
  v_contatos    integer;
  v_interacoes  integer;
  v_empresas    integer;
  v_novo_dono   uuid;
BEGIN
  -- Um único anti-join com auth.users para as 25 mil linhas (a medição de 2026-12-21 mostrou
  -- que repetir o NOT EXISTS linha a linha estoura o limite de tempo do banco).
  CREATE TEMP TABLE _contas_inexistentes ON COMMIT DROP AS
    SELECT s.user_id
      FROM (SELECT user_id FROM public.contacts WHERE user_id IS NOT NULL
            UNION SELECT user_id FROM public.interactions WHERE user_id IS NOT NULL
            UNION SELECT user_id FROM public.companies WHERE user_id IS NOT NULL
            UNION SELECT user_id FROM public.deals WHERE user_id IS NOT NULL) s
     WHERE NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = s.user_id);

  CREATE INDEX ON _contas_inexistentes (user_id);

  -- 1. Contatos: 95 conversas de WhatsApp apontavam para uma conta já apagada. O dono correto
  --    é o vendedor que atende a carteira do SDR de WhatsApp (dono único do dado). Os 5 que
  --    sobrarem sem dono (as fichas de exemplo Carlos Mendes etc.) ficam com o primeiro admin.
  SELECT p.id INTO v_novo_dono
  FROM public.profiles p
  JOIN auth.users u ON u.id = p.id
  WHERE p.id IN (SELECT ur.user_id FROM public.user_roles ur WHERE ur.role = 'admin')
  ORDER BY p.created_at
  LIMIT 1;

  SELECT count(*) INTO v_contatos
  FROM public.contacts c
  WHERE c.user_id IN (SELECT user_id FROM _contas_inexistentes);

  IF v_contatos > 0 AND v_novo_dono IS NULL THEN
    RAISE EXCEPTION 'A4-016: há % contatos órfãos e nenhum admin ativo para assumi-los', v_contatos;
  END IF;

  UPDATE public.contacts c
  SET user_id = v_novo_dono
  WHERE c.user_id IN (SELECT user_id FROM _contas_inexistentes);

  -- 2. Interações: 2 registros de uma conta apagada que pertencem a empresas com dono atual.
  UPDATE public.interactions i
  SET user_id = s.dono
  FROM (
    SELECT co.id AS company_id,
           (SELECT p.id
              FROM public.profiles p
             WHERE p.bitrix_user_id = cu.vendedor_id
               AND EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
             LIMIT 1) AS dono
      FROM public.companies co
      JOIN public.customers cu ON cu.company_id = co.id
  ) s
  WHERE i.company_id = s.company_id
    AND s.dono IS NOT NULL
    AND i.user_id IN (SELECT user_id FROM _contas_inexistentes);

  SELECT count(*) INTO v_interacoes
  FROM public.interactions i
  WHERE i.user_id IN (SELECT user_id FROM _contas_inexistentes);

  IF v_interacoes > 0 AND v_novo_dono IS NOT NULL THEN
    UPDATE public.interactions i
    SET user_id = v_novo_dono
    WHERE i.user_id IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = i.user_id);
  END IF;

  -- 2b. Oportunidades: 1 deal ("Projeto Brindes 2026") aponta para a mesma conta apagada; ele
  --     vai para o dono da empresa dele, e só sem empresa cai no admin.
  UPDATE public.deals d
  SET user_id = COALESCE(co.user_id, v_novo_dono)
  FROM (
    SELECT dd.id, dd.company_id
      FROM public.deals dd
     WHERE dd.user_id IN (SELECT user_id FROM _contas_inexistentes)
  ) alvo
  LEFT JOIN public.companies co ON co.id = alvo.company_id
  WHERE d.id = alvo.id;

  -- 3. Empresas: user_id é coluna legada (nenhum INSERT do app a grava) mas ainda define escopo
  --    em algumas consultas do front (busca conversacional, deduplicação de contatos). Os 3.606
  --    valores apontam para 8 contas apagadas, então cada empresa órfã passa para o dono de fato
  --    da carteira — o vendedor em customers.vendedor_id, ou o SDR em customers.sdr_id — e só
  --    quando não há carteira fica com o admin. Nenhuma empresa em branco.
  SELECT count(*) INTO v_empresas
  FROM public.companies co
  WHERE co.user_id IN (SELECT user_id FROM _contas_inexistentes);

  -- Uma única passagem: dono de carteira da empresa, quando existir e ainda estiver ativo.
  WITH dores AS MATERIALIZED (
    SELECT DISTINCT ON (cu.company_id)
           cu.company_id AS company_id, p.id AS dono_id
      FROM public.customers cu
      JOIN public.profiles p ON p.bitrix_user_id IN (cu.vendedor_id, cu.sdr_id)
      JOIN auth.users u ON u.id = p.id
     WHERE cu.deleted_at IS NULL
     ORDER BY cu.company_id, (p.bitrix_user_id = cu.vendedor_id) DESC
  )
  UPDATE public.companies co
  SET user_id = COALESCE(d.dono_id, v_novo_dono)
  FROM (
    SELECT c.id, c.user_id
      FROM public.companies c
     WHERE c.user_id IN (SELECT user_id FROM _contas_inexistentes)
  ) alvo
  LEFT JOIN dores d ON d.company_id = alvo.id
  WHERE co.id = alvo.id;

  RAISE NOTICE 'A4-016: % contatos e % interacoes reatribuidos; % empresas legadas herdaram o dono de carteira',
    v_contatos, v_interacoes, v_empresas;
END $$;

-- 4. Trava: a partir daqui o banco não aceita mais um vínculo com conta inexistente. Em vez de
--    uma FK física (validar a FK contra auth.users travou o banco por mais de 5 min na medição
--    de 2026-12-21), a checagem é feita no momento da escrita, barata para as linhas novas.
CREATE OR REPLACE FUNCTION public.user_id_existente()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_id uuid := NEW.user_id;
BEGIN
  IF v_id IS NULL THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND v_id IS NOT DISTINCT FROM OLD.user_id THEN
    RETURN NEW;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = v_id) THEN
    RAISE EXCEPTION 'user_id % nao corresponde a uma conta existente', v_id
      USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END $function$;

DROP TRIGGER IF EXISTS tr_user_id_existente ON public.contacts;
CREATE TRIGGER tr_user_id_existente
  BEFORE INSERT OR UPDATE OF user_id ON public.contacts
  FOR EACH ROW EXECUTE FUNCTION public.user_id_existente();

DROP TRIGGER IF EXISTS tr_user_id_existente ON public.interactions;
CREATE TRIGGER tr_user_id_existente
  BEFORE INSERT OR UPDATE OF user_id ON public.interactions
  FOR EACH ROW EXECUTE FUNCTION public.user_id_existente();

DROP TRIGGER IF EXISTS tr_user_id_existente ON public.companies;
CREATE TRIGGER tr_user_id_existente
  BEFORE INSERT OR UPDATE OF user_id ON public.companies
  FOR EACH ROW EXECUTE FUNCTION public.user_id_existente();

DROP TRIGGER IF EXISTS tr_user_id_existente ON public.deals;
CREATE TRIGGER tr_user_id_existente
  BEFORE INSERT OR UPDATE OF user_id ON public.deals
  FOR EACH ROW EXECUTE FUNCTION public.user_id_existente();

REVOKE ALL ON FUNCTION public.user_id_existente() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.user_id_existente() TO service_role;

COMMENT ON FUNCTION public.user_id_existente() IS
  'A4-016: impede gravar user_id de conta inexistente em contacts, interactions, companies e deals (no lugar das FKs derrubadas em 20261216240000).';
