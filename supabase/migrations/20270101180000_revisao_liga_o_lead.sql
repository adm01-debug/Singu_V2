-- Fila de revisão: aprovar o caso de um lead do Bitrix passa a gravar a ligação (E259, coordenador, 27/12/2026).
--
-- Antes aprovar só marcava o caso. Dos 1.789 casos, 522 trazem a proposta (criar o contato, ou ligar a um que existe) e 1.267
-- perguntam qual de vários cadastros é o certo. Agora:
--   * com proposta, aprovar grava. Sem proposta, a pessoa escolhe o contato ou a empresa: revisao_lead_vincular.
--   * revisao_lead_candidatos: quem combina com o lead por telefone, e-mail, domínio ou nome.
--   * revisao_lead_nenhum: nenhum serve. O caso continua pendente, com quem olhou, quando e por quê, e vai para o fim da lista.
--   * revisao_lead_desfazer: devolve o valor de antes e o caso volta para a fila.
-- Recusar não muda nada. O valor anterior fica em lead_vinculo_revisao. Nada se apaga.

SET lock_timeout TO '5s';

CREATE TABLE IF NOT EXISTS public.lead_vinculo_revisao (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  caso_id uuid NOT NULL,  -- sem FK: caso da fila nunca se apaga, e quem barra isso é a guarda dela
  acao text NOT NULL CONSTRAINT lead_vinculo_revisao_acao CHECK (acao IN ('ligou', 'nenhum')),
  lead_id uuid,
  campo text CONSTRAINT lead_vinculo_revisao_campo CHECK (campo IN ('contact_id', 'company_id')),
  valor_anterior uuid,
  valor_novo uuid,
  contato_criado boolean NOT NULL DEFAULT false,
  como_nasceu jsonb,  -- retrato do contato que o caso criou: se mudar, alguém já o usa
  motivo text,
  feito_por uuid,
  feito_em timestamptz NOT NULL DEFAULT now(),
  desfeito_em timestamptz,
  desfeito_por uuid,
  CONSTRAINT lead_vinculo_revisao_coerente CHECK (
    (acao = 'ligou' AND lead_id IS NOT NULL AND campo IS NOT NULL AND valor_novo IS NOT NULL)
    OR (acao = 'nenhum' AND valor_novo IS NULL AND length(btrim(coalesce(motivo, ''))) >= 3))
);
COMMENT ON TABLE public.lead_vinculo_revisao IS
  'O que cada caso de lead da fila de revisão gravou: campo, valor de antes e de depois, quem e quando; ou "nenhum destes", com o motivo. Só o banco escreve.';
CREATE UNIQUE INDEX IF NOT EXISTS uq_lead_vinculo_revisao_ativo ON public.lead_vinculo_revisao (caso_id) WHERE acao = 'ligou' AND desfeito_em IS NULL;
CREATE INDEX IF NOT EXISTS idx_lead_vinculo_revisao_caso ON public.lead_vinculo_revisao (caso_id, feito_em DESC);
ALTER TABLE public.lead_vinculo_revisao ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.lead_vinculo_revisao FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.lead_vinculo_revisao TO authenticated, service_role;
DROP POLICY IF EXISTS lead_vinculo_revisao_leitura ON public.lead_vinculo_revisao;
CREATE POLICY lead_vinculo_revisao_leitura ON public.lead_vinculo_revisao FOR SELECT TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()));

-- A guarda da fila continua: decisão é definitiva, e a proposta não muda. A única volta é a do caso que acabou de ser desfeito.
CREATE OR REPLACE FUNCTION public.fila_revisao_guarda()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $function$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN
    RAISE EXCEPTION 'Casos da fila de revisão não podem ser apagados (dono, 25/12/2026).'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF OLD.status <> 'pendente' AND NOT (OLD.status = 'aprovada' AND NEW.status = 'pendente' AND OLD.tipo = 'lead_bitrix_vinculo'
      AND EXISTS (SELECT 1 FROM public.lead_vinculo_revisao v WHERE v.caso_id = OLD.id AND v.acao = 'ligou' AND v.desfeito_em = now())) THEN
    RAISE EXCEPTION 'Caso % já foi decidido (%); a decisão é definitiva.', OLD.id, OLD.status
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF NEW.tipo IS DISTINCT FROM OLD.tipo OR NEW.chave_origem IS DISTINCT FROM OLD.chave_origem
     OR NEW.origem IS DISTINCT FROM OLD.origem OR NEW.payload IS DISTINCT FROM OLD.payload
     OR NEW.created_at IS DISTINCT FROM OLD.created_at OR NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'Na fila de revisão só a decisão muda; tipo, chave, origem e proposta ficam como chegaram.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END;
$function$;

-- De que lead é o caso, e se ele pergunta pelo contato ou pela empresa.
CREATE OR REPLACE FUNCTION public.fn_lead_do_caso(p_caso_id uuid)
RETURNS TABLE (lead_id uuid, campo text, emails text[], telefones text[], acao text)
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT l.id,
         CASE WHEN 'contato' IN (split_part(f.chave_origem, ':', 3), split_part(f.payload->>'motivo_revisao', '_', 1)) THEN 'contact_id' ELSE 'company_id' END,
         ARRAY(SELECT DISTINCT e FROM regexp_split_to_table(lower(concat_ws(' ', f.payload->'prova'->>'Emails', l.contato_email)), '[\s,;|]+') e WHERE e ~ '^[^@]+@[^@]+\.[a-z]+$'),
         ARRAY(SELECT DISTINCT regexp_replace(regexp_replace(t, '\D', '', 'g'), '^55(\d{10,11})$', '\1')
                 FROM regexp_split_to_table(concat_ws('|', replace(f.payload->'prova'->>'Telefones', ' ', '|'), l.contato_telefone), '[,;|]+') t
                WHERE length(regexp_replace(t, '\D', '', 'g')) >= 10),
         lower(f.payload->'proposta'->>'Acao')
    FROM public.fila_revisao f
    JOIN public.leads l ON l.deleted_at IS NULL AND CASE WHEN f.payload->'referencias' ? 'lead_id' THEN l.id = (f.payload->'referencias'->>'lead_id')::uuid
                                ELSE l.bitrix_lead_id = substring(split_part(f.chave_origem, ':', 2) from '^\d{1,9}$')::integer END
   WHERE f.id = p_caso_id AND f.tipo = 'lead_bitrix_vinculo'
$fn$;

CREATE OR REPLACE FUNCTION public.revisao_lead_candidatos(p_caso_id uuid)
RETURNS TABLE (id uuid, nome text, detalhe text, vendedor text, por text[], total integer)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $fn$
DECLARE
  c record;
  v_empresa text;
  v_contato uuid;
  -- provedor de e-mail não diz de que empresa a pessoa é
  v_dominios text[];
BEGIN
  IF NOT public.fn_pode_ver_reprovadas_ic() THEN
    RAISE EXCEPTION 'Só admin, gestor ou Inteligência Comercial decidem casos da fila de revisão' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO c FROM public.fn_lead_do_caso(p_caso_id);
  IF c.lead_id IS NULL THEN RETURN; END IF;
  SELECT immutable_unaccent(lower(nullif(btrim(l.empresa_nome), ''))), l.contact_id INTO v_empresa, v_contato FROM public.leads l WHERE l.id = c.lead_id;

  IF c.campo = 'contact_id' THEN
    RETURN QUERY
    WITH achados AS (
      SELECT x.contato AS quem, 'e-mail'::text AS motivo FROM unnest(c.emails) e CROSS JOIN LATERAL public.fn_lead_candidatos(e, NULL, false) x
      UNION SELECT x.contato, 'telefone' FROM unnest(c.telefones) t CROSS JOIN LATERAL public.fn_lead_candidatos(NULL, t, false) x
    )
    SELECT p.id, coalesce(nullif(btrim(concat_ws(' ', p.first_name, p.last_name)), ''), 'Contato sem nome'), coalesce(e.nome_crm, e.nome_fantasia)::text,
           (SELECT u.name::text FROM public.customers cu JOIN public.users u ON u.id = cu.vendedor_id WHERE cu.company_id = p.company_id AND cu.deleted_at IS NULL),
           array_agg(DISTINCT a.motivo ORDER BY a.motivo), (count(*) OVER ())::integer
      FROM achados a JOIN public.contacts p ON p.id = a.quem LEFT JOIN public.companies e ON e.id = p.company_id
     GROUP BY p.id, e.id ORDER BY count(DISTINCT a.motivo) DESC, 2 LIMIT 10;
    RETURN;
  END IF;

  v_dominios := ARRAY(SELECT DISTINCT split_part(e, '@', 2) FROM unnest(c.emails) e
    WHERE split_part(e, '@', 2) !~ '^(gmail|googlemail|hotmail|outlook|live|msn|yahoo|ymail|rocketmail|uol|bol|terra|ig|icloud|me|globo|globomail|r7|zipmail|oi|proton|protonmail)\.(com|net|me)(\.br)?$');
  RETURN QUERY
  WITH numeros AS (  -- com e sem 55, com e sem o nono dígito
    SELECT DISTINCT p || n AS numero FROM unnest(c.telefones) t
      CROSS JOIN LATERAL (VALUES (t), (CASE WHEN t ~ '^\d{2}9\d{8}$' THEN left(t, 2) || substr(t, 4) WHEN t ~ '^\d{2}[6-9]\d{7}$' THEN left(t, 2) || '9' || substr(t, 3) END)) v(n)
      CROSS JOIN (VALUES (''), ('55')) x(p) WHERE n IS NOT NULL
  ), achados AS (
    SELECT t.company_id AS quem, 'telefone'::text AS motivo, 3 AS peso FROM public.company_phones t JOIN numeros n ON n.numero = t.numero_normalizado
    UNION SELECT m.company_id, 'e-mail', 3 FROM public.company_emails m WHERE lower(m.email::text) = ANY (c.emails)
    UNION SELECT p.company_id, 'empresa do contato', 3 FROM public.contacts p WHERE p.id = v_contato AND p.company_id IS NOT NULL
    UNION SELECT m.company_id, 'mesmo domínio', 1 FROM public.company_emails m WHERE split_part(lower(m.email::text), '@', 2) = ANY (v_dominios)
    UNION SELECT e.id, 'nome parecido', CASE WHEN similarity(immutable_unaccent(lower(e.nome_crm::text)), v_empresa) >= 0.8 THEN 2 ELSE 1 END
      FROM public.companies e WHERE immutable_unaccent(lower(e.nome_crm::text)) % v_empresa AND similarity(immutable_unaccent(lower(e.nome_crm::text)), v_empresa) >= 0.5
    UNION SELECT e.id, 'nome parecido', 1 FROM public.companies e WHERE e.razao_social % v_empresa AND similarity(e.razao_social, v_empresa) >= 0.5
  )
  SELECT e.id, coalesce(e.nome_crm, e.nome_fantasia, e.razao_social, 'Empresa sem nome')::text,
         nullif(concat_ws(' · ', nullif(e.cnpj::text, ''), (SELECT concat_ws('/', a2.cidade, a2.estado) FROM public.company_addresses a2 WHERE a2.company_id = e.id ORDER BY a2.is_primary DESC NULLS LAST LIMIT 1)), ''),
         (SELECT u.name::text FROM public.customers cu JOIN public.users u ON u.id = cu.vendedor_id WHERE cu.company_id = e.id AND cu.deleted_at IS NULL),
         array_agg(DISTINCT a.motivo ORDER BY a.motivo), (count(*) OVER ())::integer
    FROM achados a JOIN public.companies e ON e.id = a.quem AND e.deleted_at IS NULL
   GROUP BY e.id ORDER BY sum(a.peso) DESC, 2 LIMIT 10;
END;
$fn$;

-- Retrato de um contato: quantas linhas de cada tabela apontam para ele, com quem está compartilhado e a impressão digital do
-- cadastro. Dois retratos iguais = ninguém usou nem mexeu. Do lead do caso entra só a situação: se virou negócio, o contato está em
-- uso. A pontuação dele muda sozinha e não conta.
CREATE OR REPLACE FUNCTION public.fn_contato_retrato(p_contact_id uuid, p_lead_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  r record;
  n bigint;
  v_usos jsonb := '{}';
BEGIN
  FOR r IN SELECT x.tabela, x.coluna, x.tipo, x.filtro FROM public.fn_contato_referencias() x WHERE (x.tabela, x.coluna) <> ('leads', 'contact_id')
            UNION ALL SELECT 'user_contacts_link', 'contact_id', 'uuid', 'true' LOOP
    EXECUTE format('SELECT count(*) FROM public.%I WHERE %I = $1::text::%s AND %s', r.tabela, r.coluna, r.tipo, r.filtro) INTO n USING p_contact_id;
    IF n > 0 THEN v_usos := v_usos || jsonb_build_object(r.tabela || '.' || r.coluna, n); END IF;
  END LOOP;
  RETURN jsonb_build_object('usos', v_usos, 'cadastro', (SELECT md5((to_jsonb(p) - 'updated_at')::text) FROM public.contacts p WHERE p.id = p_contact_id),
    'lead', (SELECT jsonb_build_array(l.status, l.data_conversao, l.convertido_para_deal_id) FROM public.leads l WHERE l.id = p_lead_id));
END;
$fn$;

-- Grava a ligação de um caso. Sem escolha, segue a proposta do caso, quando há uma. Só é chamada por quem já conferiu o papel.
CREATE OR REPLACE FUNCTION public.fn_lead_vinculo_aplicar(p_caso_id uuid, p_escolha uuid, p_motivo text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  c record;
  l public.leads;
  v_antes uuid;
  v_novo uuid := p_escolha;
  v_criado boolean := false;
  v_achados uuid[];
  v_nome text;
BEGIN
  SELECT * INTO c FROM public.fn_lead_do_caso(p_caso_id);
  IF c.lead_id IS NULL THEN
    RAISE EXCEPTION 'O lead deste caso não existe mais' USING ERRCODE = '55000';
  END IF;
  -- A mesma trava de quem recebe lead e conversa: duas aprovações do mesmo e-mail não criam dois contatos.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  SELECT * INTO l FROM public.leads WHERE id = c.lead_id FOR UPDATE;
  v_antes := CASE c.campo WHEN 'contact_id' THEN l.contact_id ELSE l.company_id END;

  IF v_novo IS NULL THEN
    IF c.acao IS DISTINCT FROM 'criar contato' AND c.acao IS DISTINCT FROM 'ligar contato' THEN
      RAISE EXCEPTION 'Este caso não traz proposta: escolha qual cadastro é o certo' USING ERRCODE = '22023';
    END IF;
    -- Dois casos do mesmo e-mail: o segundo liga ao contato que o primeiro criou.
    v_achados := ARRAY(SELECT DISTINCT x.contato FROM unnest(c.emails) e CROSS JOIN LATERAL public.fn_lead_candidatos(e, NULL, false) x);
    IF c.acao = 'ligar contato' THEN
      v_novo := (SELECT (f.payload->'referencias'->>'contact_id')::uuid FROM public.fila_revisao f WHERE f.id = p_caso_id);
    ELSIF cardinality(v_achados) = 1 THEN
      v_novo := v_achados[1];
    ELSIF cardinality(v_achados) > 1 THEN
      RAISE EXCEPTION 'Já existe mais de um contato com este e-mail: escolha qual é' USING ERRCODE = '22023';
    ELSIF v_antes IS NULL THEN
      v_nome := btrim(regexp_replace(left(coalesce(l.contato_nome, ''), 100), '\s+', ' ', 'g'));
      IF v_nome = '' OR cardinality(c.emails) = 0 THEN
        RAISE EXCEPTION 'O lead não tem nome e e-mail para criar o contato' USING ERRCODE = '22023';
      END IF;
      INSERT INTO public.contacts (user_id, company_id, first_name, last_name, notes)
      VALUES (coalesce((SELECT p.id FROM public.profiles p WHERE p.id = l.owner_id), auth.uid()), l.company_id, split_part(v_nome, ' ', 1),
        btrim(substr(v_nome, length(split_part(v_nome, ' ', 1)) + 2)), 'Criado na revisão dos leads antigos do Bitrix (lead ' || coalesce(l.bitrix_lead_id::text, '-') || ').')
      RETURNING id INTO v_novo;
      -- O contato é do vendedor do lead, e quem aprova é outra pessoa: libera só este contato, só neste ponto (20270101170000).
      PERFORM set_config('singu.juntando_contatos', v_novo::text, true);
      INSERT INTO public.contact_emails (contact_id, email, is_primary, fonte)
      SELECT v_novo, e, row_number() OVER (ORDER BY e = lower(l.contato_email) DESC NULLS LAST, e) = 1, 'revisao_lead' FROM unnest(c.emails) e;
      PERFORM set_config('singu.juntando_contatos', '', true);
      v_criado := true;
    END IF;
    IF v_antes IS NOT NULL AND v_antes IS DISTINCT FROM v_novo THEN
      RAISE EXCEPTION 'Este lead já foi ligado a outro cadastro depois que o caso entrou na fila: escolha qual vale' USING ERRCODE = '55000';
    END IF;
  END IF;

  -- Trava o escolhido: quem estiver arquivando ao mesmo tempo espera, ou chegou antes e o caso é recusado.
  IF c.campo = 'contact_id' THEN
    PERFORM 1 FROM public.contacts x WHERE x.id = v_novo AND x.deleted_at IS NULL FOR SHARE;
  ELSE
    PERFORM 1 FROM public.companies x WHERE x.id = v_novo AND x.deleted_at IS NULL FOR SHARE;
  END IF;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'O cadastro escolhido não existe ou foi arquivado' USING ERRCODE = '55000';
  END IF;
  IF c.campo = 'contact_id' THEN
    UPDATE public.leads SET contact_id = v_novo WHERE id = l.id AND contact_id IS DISTINCT FROM v_novo;
  ELSE
    UPDATE public.leads SET company_id = v_novo WHERE id = l.id AND company_id IS DISTINCT FROM v_novo;
  END IF;
  INSERT INTO public.lead_vinculo_revisao (caso_id, acao, lead_id, campo, valor_anterior, valor_novo, contato_criado, como_nasceu, motivo, feito_por)
  VALUES (p_caso_id, 'ligou', l.id, c.campo, v_antes, v_novo, v_criado, CASE WHEN v_criado THEN public.fn_contato_retrato(v_novo, l.id) END, nullif(btrim(coalesce(p_motivo, '')), ''), auth.uid());
END;
$fn$;

-- Aprovar por qualquer caminho grava: ou a decisão e a ligação valem, ou nenhuma das duas.
CREATE OR REPLACE FUNCTION public.fn_fila_revisao_ligar_lead()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.lead_vinculo_revisao v WHERE v.caso_id = NEW.id AND v.acao = 'ligou' AND v.desfeito_em IS NULL) THEN
    PERFORM public.fn_lead_vinculo_aplicar(NEW.id, NULL, NEW.motivo);
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_fila_revisao_ligar_lead ON public.fila_revisao;
CREATE TRIGGER trg_fila_revisao_ligar_lead AFTER UPDATE OF status ON public.fila_revisao
  FOR EACH ROW WHEN (OLD.status = 'pendente' AND NEW.status = 'aprovada' AND NEW.tipo = 'lead_bitrix_vinculo')
  EXECUTE FUNCTION public.fn_fila_revisao_ligar_lead();

-- Confere o papel e trava o caso. Devolve a situação.
CREATE OR REPLACE FUNCTION public.fn_revisao_lead_abrir(p_caso_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_status text;
BEGIN
  IF NOT public.fn_pode_ver_reprovadas_ic() THEN
    RAISE EXCEPTION 'Só admin, gestor ou Inteligência Comercial decidem casos da fila de revisão' USING ERRCODE = '42501';
  END IF;
  SELECT f.status INTO v_status FROM public.fila_revisao f WHERE f.id = p_caso_id AND f.tipo = 'lead_bitrix_vinculo' FOR UPDATE;
  IF v_status IS NULL THEN
    RAISE EXCEPTION 'Caso não encontrado' USING ERRCODE = '22023';
  END IF;
  RETURN v_status;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.revisao_lead_vincular(p_caso_id uuid, p_escolha uuid, p_motivo text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF public.fn_revisao_lead_abrir(p_caso_id) <> 'pendente' THEN
    RAISE EXCEPTION 'Este caso já foi decidido' USING ERRCODE = '55000';
  END IF;
  IF p_escolha IS NULL THEN
    RAISE EXCEPTION 'Escolha qual cadastro é o certo' USING ERRCODE = '22023';
  END IF;
  PERFORM public.fn_lead_vinculo_aplicar(p_caso_id, p_escolha, p_motivo);
  UPDATE public.fila_revisao SET status = 'aprovada', decidido_por = auth.uid(), decidido_em = now(), motivo = nullif(btrim(coalesce(p_motivo, '')), '') WHERE id = p_caso_id;
  RETURN jsonb_build_object('status', 'success');
END;
$fn$;

CREATE OR REPLACE FUNCTION public.revisao_lead_nenhum(p_caso_id uuid, p_motivo text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF public.fn_revisao_lead_abrir(p_caso_id) <> 'pendente' THEN
    RAISE EXCEPTION 'Este caso já foi decidido' USING ERRCODE = '55000';
  END IF;
  IF length(btrim(coalesce(p_motivo, ''))) NOT BETWEEN 3 AND 1000 THEN
    RAISE EXCEPTION 'Diga por que nenhum destes serve' USING ERRCODE = '22023';
  END IF;
  INSERT INTO public.lead_vinculo_revisao (caso_id, acao, motivo, feito_por) VALUES (p_caso_id, 'nenhum', btrim(p_motivo), auth.uid());
  RETURN jsonb_build_object('status', 'success');
END;
$fn$;

CREATE OR REPLACE FUNCTION public.revisao_lead_desfazer(p_caso_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v public.lead_vinculo_revisao;
  v_linhas integer;
  v_intocado boolean := false;
  v_arquivado boolean := false;
BEGIN
  PERFORM public.fn_revisao_lead_abrir(p_caso_id);
  -- A mesma trava de quem liga: ninguém passa a usar o contato entre a conferência e o arquivamento.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  SELECT * INTO v FROM public.lead_vinculo_revisao x WHERE x.caso_id = p_caso_id AND x.acao = 'ligou' AND x.desfeito_em IS NULL FOR UPDATE;
  IF v.id IS NULL THEN
    RAISE EXCEPTION 'Não há ligação para desfazer neste caso' USING ERRCODE = '55000';
  END IF;
  IF v.contato_criado THEN
    PERFORM 1 FROM public.contacts p WHERE p.id = v.valor_novo AND p.deleted_at IS NULL FOR UPDATE;
    v_intocado := FOUND AND public.fn_contato_retrato(v.valor_novo, v.lead_id) = v.como_nasceu;
  END IF;
  -- Só devolve se o lead ainda está como o caso deixou: mudança posterior de alguém não é atropelada.
  IF v.campo = 'contact_id' THEN
    UPDATE public.leads SET contact_id = v.valor_anterior WHERE id = v.lead_id AND contact_id = v.valor_novo;
  ELSE
    UPDATE public.leads SET company_id = v.valor_anterior WHERE id = v.lead_id AND company_id = v.valor_novo;
  END IF;
  GET DIAGNOSTICS v_linhas = ROW_COUNT;
  -- O contato que o caso criou sai junto, se está como nasceu e nenhum outro lead aponta para ele. Usado ou mexido, fica.
  IF v_intocado THEN
    UPDATE public.contacts p SET deleted_at = now() WHERE p.id = v.valor_novo AND p.deleted_at IS NULL
       AND NOT EXISTS (SELECT 1 FROM public.leads l WHERE l.contact_id = p.id);
    v_arquivado := FOUND;
  END IF;
  UPDATE public.lead_vinculo_revisao SET desfeito_em = now(), desfeito_por = auth.uid() WHERE id = v.id;
  UPDATE public.fila_revisao SET status = 'pendente', decidido_por = NULL, decidido_em = NULL, motivo = NULL WHERE id = p_caso_id;
  RETURN jsonb_build_object('status', 'success', 'lead_devolvido', v_linhas = 1, 'contato_arquivado', v_arquivado);
END;
$fn$;

-- Caso já olhado, em que nenhum servia, vai para o fim: a fila não trava nos primeiros.
CREATE OR REPLACE FUNCTION public.revisao_fila_listar(
  p_tipo text DEFAULT NULL,
  p_status text DEFAULT 'pendente',
  p_limite integer DEFAULT 100,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  tipo text,
  chave_origem text,
  origem text,
  payload jsonb,
  status text,
  decidido_por uuid,
  decidido_em timestamptz,
  motivo text,
  created_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT f.id, f.tipo, f.chave_origem, f.origem, f.payload, f.status, f.decidido_por, f.decidido_em, f.motivo, f.created_at
  FROM public.fila_revisao f
  WHERE (p_tipo IS NULL OR f.tipo = p_tipo)
    AND (p_status IS NULL OR f.status = p_status)
  ORDER BY (f.status = 'pendente') DESC,
           (f.status = 'pendente' AND EXISTS (SELECT 1 FROM public.lead_vinculo_revisao v WHERE v.caso_id = f.id AND v.acao = 'nenhum')),
           f.created_at ASC, f.id
  LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_lead_do_caso(uuid)', 'fn_contato_retrato(uuid, uuid)', 'fn_lead_vinculo_aplicar(uuid, uuid, text)', 'fn_fila_revisao_ligar_lead()', 'fn_revisao_lead_abrir(uuid)',
    'revisao_lead_candidatos(uuid)', 'revisao_lead_vincular(uuid, uuid, text)', 'revisao_lead_nenhum(uuid, text)', 'revisao_lead_desfazer(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
  FOREACH f IN ARRAY ARRAY['revisao_lead_candidatos(uuid)', 'revisao_lead_vincular(uuid, uuid, text)', 'revisao_lead_nenhum(uuid, text)', 'revisao_lead_desfazer(uuid)'] LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; não desfaz ligações já gravadas: para isso, revisao_lead_desfazer; lead_vinculo_revisao fica):
-- DROP TRIGGER IF EXISTS trg_fila_revisao_ligar_lead ON public.fila_revisao;
-- DROP FUNCTION IF EXISTS public.fn_fila_revisao_ligar_lead(), public.revisao_lead_vincular(uuid, uuid, text), public.revisao_lead_nenhum(uuid, text),
--   public.revisao_lead_desfazer(uuid), public.revisao_lead_candidatos(uuid), public.fn_lead_vinculo_aplicar(uuid, uuid, text),
--   public.fn_revisao_lead_abrir(uuid), public.fn_contato_retrato(uuid, uuid), public.fn_lead_do_caso(uuid);
-- (fila_revisao_guarda e revisao_fila_listar: recriar a partir da 20261231121500.)
