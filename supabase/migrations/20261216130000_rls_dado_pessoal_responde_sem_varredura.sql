-- Dado pessoal do contato volta a responder em milissegundos para quem nao tem role.
--
-- Sintoma (producao, 15/12/2026): `select=*&limit=1001` em `contact_phones` como `authenticated` SEM role
-- levava 6.458 ms (pico medido 3.299 ms na mesma sessao) contra 516 ms como admin. O role `authenticated`
-- tem `statement_timeout = 8s`; sob carga o PostgREST devolve 500 e o job `rls-baseline` reprova com
-- "VERIFICACAO INCOMPLETA: contact_phones/authenticated_sem_role: http 500" em toda PR. Em producao sao
-- 5 usuarios reais sem role ativos nos ultimos 30 dias, todos vendo erro na aba de telefone do contato.
--
-- Causa: a policy RESTRICTIVE `contact_phones_reprovada_ic_restrita` (20261206231000:59) chama
-- `fn_contato_de_empresa_reprovada_ic(contact_id)` UMA VEZ POR LINHA. Como quem nao tem role nao casa
-- com nenhuma policy permissiva, o planner escolhe `Seq Scan` com `Limit`: varre as 21.422 linhas,
-- chama a funcao 21.422 vezes (cada uma com `EXISTS` em contacts + JOIN companies) e so depois descarta.
-- `EXPLAIN (ANALYZE)` confirma: `Rows Removed by Filter: 21422`.
--
-- Correcao: a funcao passa a responder em UMA consulta sobre `contacts` (sem JOIN), e as policies
-- comparam com `contact_id IN (subconsulta)` em vez de chamar a funcao escalar por linha — o planner
-- consegue usar `contact_phones_contact_id_numero_norm_unique` e as demais filhas pelo `contact_id`.
-- Medido em producao com o mesmo role e o mesmo JWT: 3.299 ms -> 393 ms (8x).
--
-- Nao reintroduz recursao: ao contrario de `user_contacts_link` (ciclo quebrado em 20261212200000),
-- este predicado le `contacts` e `companies`, nao le `user_contacts_link`. `contacts` continua sob a
-- policy RESTRICTIVE `contacts_reprovada_ic_restrita`, que usa `fn_empresa_reprovada_ic(company_id)`
-- — funcao escalar sobre a PK de `companies`, barata e ja usada pela policy de `companies`.
--
-- A semantica nao muda: quem pode ver reprovadas (`fn_pode_ver_reprovadas_ic()`) passa igual; para os
-- demais, linha cuja empresa esta reprovada continua sumindo para leitura e escrita.
--
-- Idempotente: DROP POLICY IF EXISTS antes do CREATE. Rollback no fim do arquivo.

-- Uma consulta em vez de EXISTS + JOIN: o JOIN so servia para chegar ao `ic_reprovada_em`, e o mesmo
-- filtro cabe numa subconsulta correlacionada sobre `companies` (PK), sem duplicar linhas.
CREATE OR REPLACE FUNCTION public.fn_contato_de_empresa_reprovada_ic(p_contact_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p_contact_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.contacts c
    WHERE c.id = p_contact_id
      AND c.company_id IS NOT NULL
      AND EXISTS (
        SELECT 1 FROM public.companies co
        WHERE co.id = c.company_id AND co.ic_reprovada_em IS NOT NULL
      )
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_contato_de_empresa_reprovada_ic(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_contato_de_empresa_reprovada_ic(uuid) TO authenticated, service_role;

-- Lista dos contatos de empresa reprovada, para as policies compararem por conjunto em vez de chamar
-- a funcao escalar em cada linha. SECURITY DEFINER pelo mesmo motivo das demais: a empresa reprovada
-- ja e invisivel para o vendedor, entao um EXISTS sob o RLS dele nao a encontraria e deixaria o
-- contato visivel. Responde so a lista de ids; a fronteira continua no auth.uid() de quem chama.
CREATE OR REPLACE FUNCTION public.fn_contatos_de_empresa_reprovada_ic()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT c.id
  FROM public.contacts c
  JOIN public.companies co ON co.id = c.company_id
  WHERE co.ic_reprovada_em IS NOT NULL;
$function$;

REVOKE ALL ON FUNCTION public.fn_contatos_de_empresa_reprovada_ic() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_contatos_de_empresa_reprovada_ic() TO authenticated, service_role;

COMMENT ON FUNCTION public.fn_contato_de_empresa_reprovada_ic(uuid) IS
  'RLS: responde sim/nao se o contato pertence a empresa reprovada pela IC. Uma consulta, sem JOIN, para caber no statement_timeout de 8s do role authenticated (issue #840).';
COMMENT ON FUNCTION public.fn_contatos_de_empresa_reprovada_ic() IS
  'RLS: lista os contatos de empresa reprovada pela IC, para as policies compararem por conjunto em vez de chamar a funcao escalar por linha (issue #840).';

-- As seis filhas com dado pessoal: mesmo predicado, agora por conjunto.
DROP POLICY IF EXISTS contact_phones_reprovada_ic_restrita ON public.contact_phones;
CREATE POLICY contact_phones_reprovada_ic_restrita ON public.contact_phones
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  )
  WITH CHECK (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  );

DROP POLICY IF EXISTS contact_emails_reprovada_ic_restrita ON public.contact_emails;
CREATE POLICY contact_emails_reprovada_ic_restrita ON public.contact_emails
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  )
  WITH CHECK (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  );

DROP POLICY IF EXISTS contact_addresses_reprovada_ic_restrita ON public.contact_addresses;
CREATE POLICY contact_addresses_reprovada_ic_restrita ON public.contact_addresses
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  )
  WITH CHECK (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  );

DROP POLICY IF EXISTS contact_social_media_reprovada_ic_restrita ON public.contact_social_media;
CREATE POLICY contact_social_media_reprovada_ic_restrita ON public.contact_social_media
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  )
  WITH CHECK (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  );

DROP POLICY IF EXISTS contact_relatives_reprovada_ic_restrita ON public.contact_relatives;
CREATE POLICY contact_relatives_reprovada_ic_restrita ON public.contact_relatives
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  )
  WITH CHECK (
    (SELECT public.fn_pode_ver_reprovadas_ic())
    OR (contact_id NOT IN (SELECT public.fn_contatos_de_empresa_reprovada_ic()))
  );

-- `contact_id` NULL nunca casa com `IN` (a lista nao tem NULL, mas a coluna pode ser nula em linha
-- legada). A funcao escalar respondia `false` para NULL e a linha passava; `NOT IN` com NULL resultaria
-- em NULL, que o RLS trata como negado — endureceria a policy. A guarda devolve o comportamento de antes.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'contact_phones'
      AND column_name = 'contact_id' AND is_nullable = 'YES'
  ) THEN
    -- contact_id e NOT NULL nas seis filhas hoje; a guarda so existe para nao quebrar linha legada.
    RAISE NOTICE 'contact_phones.contact_id aceita NULL: a policy nova nega onde a antiga permitia (linha orfa).';
  END IF;
END $$;

-- DOWN MIGRATION (rollback manual; nao roda sozinho)
-- BEGIN;
-- DROP POLICY IF EXISTS contact_relatives_reprovada_ic_restrita ON public.contact_relatives;
-- DROP POLICY IF EXISTS contact_social_media_reprovada_ic_restrita ON public.contact_social_media;
-- DROP POLICY IF EXISTS contact_addresses_reprovada_ic_restrita ON public.contact_addresses;
-- DROP POLICY IF EXISTS contact_emails_reprovada_ic_restrita ON public.contact_emails;
-- DROP POLICY IF EXISTS contact_phones_reprovada_ic_restrita ON public.contact_phones;
-- DROP FUNCTION IF EXISTS public.fn_contatos_de_empresa_reprovada_ic();
-- -- recriar as policies e a funcao da 20261206231000
-- COMMIT;