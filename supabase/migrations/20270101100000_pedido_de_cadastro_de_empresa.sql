-- Pedido de cadastro de empresa (pedido do Finance, 27/12/2026): quem precisa pede, quem cuida do cadastro aprova.
--
-- Usa a fila de revisão que já existe (fila_revisao), com um tipo novo: 'cadastro_empresa'. Nenhum caso de hoje muda.
--   * cadastro_pedir: qualquer pessoa com acesso ativo pede. CNPJ já cadastrado ou já pedido é avisado na hora.
--   * Decide quem já decide a fila: admin, gestor ou Inteligência Comercial (revisao_decidir, sem mudança).
--   * Aprovar cria a empresa na mesma transação. Havendo parecida, aprovar exige dizer por que não é a mesma.
--   * Quem pediu é avisado nos dois casos, com o motivo da recusa, e acompanha em cadastro_meus_pedidos.
--
-- Quando o Singu adotar o módulo de tarefas do kit, o pedido pode gerar a tarefa de quem aprova; a decisão continua aqui.

SET lock_timeout TO '5s';

-- O que a aprovação criou. Só o tipo novo preenche.
ALTER TABLE public.fila_revisao ADD COLUMN IF NOT EXISTS resultado_id uuid;
COMMENT ON COLUMN public.fila_revisao.resultado_id IS 'Registro criado pela aprovação (cadastro_empresa: companies.id). Nulo nos demais tipos.';
CREATE INDEX IF NOT EXISTS idx_fila_revisao_solicitante ON public.fila_revisao ((payload->>'solicitante_id'), created_at DESC)
  WHERE tipo = 'cadastro_empresa';

-- ── 1. parecidas ──
-- DEFINER: quem decide precisa enxergar a parecida de qualquer carteira, e só quem decide chama.
CREATE OR REPLACE FUNCTION public.fn_cadastro_parecidas(p_nome text, p_cnpj text, p_email text)
RETURNS TABLE (company_id uuid, nome text, razao_social text, cnpj text, papeis text, arquivada boolean, por text[])
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $fn$
DECLARE
  v_cnpj text := public.fn_cnpj_chave(p_cnpj);
  v_nome text := nullif(btrim(p_nome), '');
  v_chave text := public.fn_nome_chave(p_nome);
  v_dominio text := nullif(split_part(lower(btrim(coalesce(p_email, ''))), '@', 2), '');
BEGIN
  IF length(coalesce(v_cnpj, '')) <> 14 THEN v_cnpj := NULL; END IF;
  -- Provedor aberto não diz de que empresa a pessoa é (mesma lista da triagem de contatos, 20261221214000).
  IF v_dominio = ANY (ARRAY['gmail.com','googlemail.com','hotmail.com','hotmail.com.br','outlook.com','outlook.com.br','live.com',
     'live.com.br','msn.com','yahoo.com','yahoo.com.br','ymail.com','bol.com.br','uol.com.br','terra.com.br','ig.com.br','globo.com',
     'globomail.com','icloud.com','me.com','mac.com','aol.com','protonmail.com','proton.me','zipmail.com.br','r7.com','oi.com.br',
     'superig.com.br','pop.com.br','gmx.com','mail.com','yandex.com','zoho.com','tutanota.com','brturbo.com.br','click21.com.br',
     'estadao.com.br','veloxmail.com.br']) THEN v_dominio := NULL; END IF;
  RETURN QUERY
  WITH achadas AS (
    SELECT c.id, 1 AS peso, 'CNPJ'::text AS por FROM public.companies c
     WHERE v_cnpj IS NOT NULL AND c.deleted_at IS NULL AND public.fn_cnpj_chave(c.cnpj) = v_cnpj
    UNION ALL
    SELECT c.id, 1, 'CNPJ' FROM public.companies c WHERE v_cnpj IS NOT NULL AND c.deleted_at IS NOT NULL AND public.fn_cnpj_chave(c.cnpj) = v_cnpj
    UNION ALL
    SELECT c.id, 2, 'mesma raiz de CNPJ' FROM public.companies c
     WHERE v_cnpj IS NOT NULL AND c.deleted_at IS NULL AND left(public.fn_cnpj_chave(c.cnpj), 8) = left(v_cnpj, 8) AND public.fn_cnpj_chave(c.cnpj) <> v_cnpj
    UNION ALL
    -- % usa o índice de trigramas; o corte de 0,45 vem depois
    SELECT c.id, CASE WHEN public.fn_nome_chave(c.nome_crm) = v_chave OR public.fn_nome_chave(c.razao_social) = v_chave THEN 1 ELSE 3 END, 'nome'
      FROM public.companies c
     WHERE v_nome IS NOT NULL AND c.deleted_at IS NULL AND (c.nome_crm % v_nome OR c.razao_social % v_nome)
       AND (greatest(similarity(c.nome_crm, v_nome), similarity(coalesce(c.razao_social, ''), v_nome)) >= 0.45
            OR public.fn_nome_chave(c.nome_crm) = v_chave OR public.fn_nome_chave(c.razao_social) = v_chave)
    UNION ALL
    SELECT m.company_id, 2, 'domínio do e-mail' FROM public.company_emails m
     WHERE v_dominio IS NOT NULL AND split_part(lower(m.email::text), '@', 2) = v_dominio
    UNION ALL
    SELECT ct.company_id, 2, 'domínio do e-mail' FROM public.contact_emails m JOIN public.contacts ct ON ct.id = m.contact_id AND ct.deleted_at IS NULL
     WHERE v_dominio IS NOT NULL AND ct.company_id IS NOT NULL AND split_part(lower(m.email::text), '@', 2) = v_dominio
  ), juntas AS (
    SELECT a.id, min(a.peso) AS peso, array_agg(DISTINCT a.por ORDER BY a.por) AS por FROM achadas a GROUP BY a.id
  )
  SELECT c.id, coalesce(c.nome_crm, c.nome_fantasia, 'Sem nome'), c.razao_social, c.cnpj,
         concat_ws(', ', CASE WHEN c.is_customer THEN 'cliente' END, CASE WHEN c.is_supplier THEN 'fornecedor' END, CASE WHEN c.is_carrier THEN 'transportadora' END),
         c.deleted_at IS NOT NULL, j.por
    FROM juntas j JOIN public.companies c ON c.id = j.id
   ORDER BY j.peso, cardinality(j.por) DESC, c.nome_crm LIMIT 10;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.cadastro_pedido_parecidas(p_id uuid)
RETURNS TABLE (company_id uuid, nome text, razao_social text, cnpj text, papeis text, arquivada boolean, por text[])
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_pode_ver_reprovadas_ic() THEN
    RAISE EXCEPTION 'Só admin, gestor ou Inteligência Comercial decidem pedidos de cadastro' USING ERRCODE = '42501';
  END IF;
  RETURN QUERY SELECT x.* FROM public.fila_revisao f,
    LATERAL public.fn_cadastro_parecidas(f.payload->'dados'->>'nome', f.payload->'dados'->>'cnpj', f.payload->'dados'->>'email') x
   WHERE f.id = p_id AND f.tipo = 'cadastro_empresa';
END;
$fn$;

-- ── 2. pedir ──
CREATE OR REPLACE FUNCTION public.cadastro_pedir(p_nome text, p_papel text, p_cnpj text DEFAULT NULL, p_email text DEFAULT NULL, p_motivo text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_uid uuid := auth.uid();
  v_nome text := nullif(btrim(regexp_replace(coalesce(p_nome, ''), '\s+', ' ', 'g')), '');
  -- Sem o "?": a trava de CNPJ aceita letra (CNPJ alfanum?rico) e esta fun??o recusaria o CNPJ que ela mesma aprova.
  v_cnpj text := nullif(upper(regexp_replace(coalesce(p_cnpj, ''), '[^0-9A-Za-z]', '', 'g')), '');
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
  v_quem text;
  v_id uuid;
BEGIN
  SELECT coalesce(nullif(btrim(p.full_name), ''), p.email) INTO v_quem FROM public.profiles p WHERE p.id = v_uid AND p.is_active IS TRUE;
  IF v_quem IS NULL THEN
    RAISE EXCEPTION 'Entre com a sua conta para pedir um cadastro' USING ERRCODE = '42501';
  END IF;
  IF v_nome IS NULL OR length(v_nome) NOT BETWEEN 2 AND 200 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NOME_INVALIDO', 'message', 'Informe o nome da empresa.');
  END IF;
  IF p_papel IS NULL OR p_papel NOT IN ('cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro') THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'PAPEL_INVALIDO', 'message', 'Diga o que a empresa é para nós.');
  END IF;
  IF v_cnpj IS NOT NULL AND length(v_cnpj) <> 14 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CNPJ_INVALIDO', 'message', 'O CNPJ tem 14 caracteres. Confira ou deixe em branco.');
  END IF;
  IF v_email IS NOT NULL AND (length(v_email) > 255 OR v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$') THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'EMAIL_INVALIDO', 'message', 'Confira o e-mail da empresa ou deixe em branco.');
  END IF;
  IF length(v_motivo) > 500 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'MOTIVO_LONGO', 'message', 'O motivo pode ter até 500 caracteres.');
  END IF;

  -- Dois pedidos iguais ao mesmo tempo: o segundo espera e encontra o primeiro.
  PERFORM pg_advisory_xact_lock(hashtextextended('cadastro_pedir:' || coalesce(v_cnpj, public.fn_nome_chave(v_nome), v_nome), 0));
  IF v_cnpj IS NOT NULL AND EXISTS (SELECT 1 FROM public.companies c WHERE c.deleted_at IS NULL AND public.fn_cnpj_chave(c.cnpj) = v_cnpj) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_CADASTRADA',
      'message', 'Já existe empresa com este CNPJ. Pesquise pelo CNPJ ou fale com o gestor.');
  END IF;
  SELECT f.id INTO v_id FROM public.fila_revisao f
   WHERE f.tipo = 'cadastro_empresa' AND f.status = 'pendente'
     AND CASE WHEN v_cnpj IS NOT NULL THEN f.payload->'dados'->>'cnpj' = v_cnpj
              ELSE f.payload->>'solicitante_id' = v_uid::text AND public.fn_nome_chave(f.payload->'dados'->>'nome') = public.fn_nome_chave(v_nome) END
   LIMIT 1;
  IF v_id IS NOT NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_PEDIDA', 'message', 'Este cadastro já foi pedido e está esperando aprovação.');
  END IF;

  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload)
  VALUES ('cadastro_empresa', coalesce(v_cnpj, 'sem-cnpj') || ':' || gen_random_uuid(), 'pedido na tela', jsonb_strip_nulls(jsonb_build_object(
    'titulo', 'Cadastrar: ' || v_nome, 'motivo_revisao', 'pedido_de_cadastro', 'motivo_texto', 'Pedido de ' || v_quem,
    'proposta', jsonb_strip_nulls(jsonb_build_object('Nome', v_nome, 'CNPJ', v_cnpj, 'Papel', p_papel, 'E-mail', v_email)),
    'prova', jsonb_strip_nulls(jsonb_build_object('Quem pediu', v_quem, 'Para quê', v_motivo)),
    'dados', jsonb_strip_nulls(jsonb_build_object('nome', v_nome, 'cnpj', v_cnpj, 'papel', p_papel, 'email', v_email)),
    'solicitante_id', v_uid)))
  RETURNING id INTO v_id;
  INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id, action_url)
  SELECT DISTINCT p.id, 'Pedido de cadastro', v_quem || ' pediu o cadastro de ' || v_nome || '.', 'action_required', 'fila_revisao', v_id, '/fila-revisao?tipo=cadastro_empresa'
    FROM public.profiles p JOIN public.user_roles ur ON ur.user_id = p.id
   WHERE p.is_active IS TRUE AND ur.role IN ('admin', 'manager', 'inteligencia_comercial') AND p.id <> v_uid;
  RETURN jsonb_build_object('status', 'success', 'id', v_id);
END;
$fn$;

CREATE OR REPLACE FUNCTION public.cadastro_meus_pedidos()
RETURNS TABLE (id uuid, nome text, cnpj text, papel text, status text, motivo text, company_id uuid, pedido_em timestamptz, decidido_em timestamptz)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT f.id, f.payload->'dados'->>'nome', f.payload->'dados'->>'cnpj', f.payload->'dados'->>'papel', f.status,
         CASE WHEN f.status = 'recusada' THEN f.motivo END, f.resultado_id, f.created_at, f.decidido_em
    FROM public.fila_revisao f
   WHERE f.tipo = 'cadastro_empresa' AND f.payload->>'solicitante_id' = auth.uid()::text
   ORDER BY f.created_at DESC LIMIT 20
$fn$;

-- ── 3. decidir ──
-- Roda dentro de revisao_decidir, que já conferiu o papel de quem decide: ou a decisão e a empresa valem, ou nenhuma das duas.
CREATE OR REPLACE FUNCTION public.fn_fila_revisao_aplicar_cadastro()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  d jsonb := OLD.payload->'dados';
  v_solicitante uuid := (OLD.payload->>'solicitante_id')::uuid;
  v_papel jsonb;
  v_parecidas integer;
BEGIN
  IF NEW.status = 'aprovada' THEN
    SELECT count(*) INTO v_parecidas FROM public.fn_cadastro_parecidas(d->>'nome', d->>'cnpj', d->>'email');
    IF v_parecidas > 0 AND length(btrim(coalesce(NEW.motivo, ''))) < 3 THEN
      RAISE EXCEPTION 'Há % empresa(s) parecida(s). Diga por que esta não é nenhuma delas.', v_parecidas USING ERRCODE = '22023';
    END IF;
    -- CNPJ que já está cadastrado não vira empresa: dizer onde ele está devolve o caso, e recusar sem enxergar
    -- isso prendia o pedido, porque pedir de novo o mesmo CNPJ já está barrado.
    -- (Em lista, "p.arquivada IS NOT TRUE" dentro de subconsulta deixava escapar a linha do CNPJ: conferido em ensaio.)
    SELECT count(*) INTO v_parecidas FROM public.fn_cadastro_parecidas(d->>'nome', d->>'cnpj', d->>'email') p
     WHERE 'CNPJ' = ANY (p.por) AND p.arquivada = false;
    IF v_parecidas > 0 THEN
      RAISE EXCEPTION 'Este CNPJ já está cadastrado em outra empresa. Pesquise pelo CNPJ ou fale com o gestor.'
        USING ERRCODE = 'unique_violation', CONSTRAINT = 'companies_cnpj_unico', TABLE = 'companies';
    END IF;
    -- Sem dono: vai para o cadastro geral, como as empresas que já existem. A trava de CNPJ vale aqui também.
    INSERT INTO public.companies (nome_crm, cnpj, status) VALUES (d->>'nome', d->>'cnpj', 'ativo') RETURNING id INTO NEW.resultado_id;
    v_papel := public.empresa_papel_definir(NEW.resultado_id, d->>'papel', true);
    IF v_papel->>'status' <> 'success' THEN
      RAISE EXCEPTION 'Não foi possível marcar o papel da empresa: %', v_papel->>'message' USING ERRCODE = '22023';
    END IF;
    IF d->>'email' IS NOT NULL THEN
      INSERT INTO public.company_emails (company_id, email, is_primary) VALUES (NEW.resultado_id, d->>'email', true) ON CONFLICT DO NOTHING;
    END IF;
  END IF;
  INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id, action_url)
  SELECT p.id,
         CASE NEW.status WHEN 'aprovada' THEN 'Empresa cadastrada' ELSE 'Pedido de cadastro recusado' END,
         CASE NEW.status WHEN 'aprovada' THEN (d->>'nome') || ' já está no cadastro.' ELSE (d->>'nome') || ': ' || NEW.motivo END,
         CASE NEW.status WHEN 'aprovada' THEN 'success' ELSE 'warning' END, 'fila_revisao', NEW.id, '/empresas?pedidos=1'
    FROM public.profiles p WHERE p.id = v_solicitante;
  RETURN NEW;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_fila_revisao_aplicar_cadastro ON public.fila_revisao;
CREATE TRIGGER trg_fila_revisao_aplicar_cadastro BEFORE UPDATE OF status ON public.fila_revisao
  FOR EACH ROW WHEN (OLD.status = 'pendente' AND NEW.status <> 'pendente' AND NEW.tipo = 'cadastro_empresa')
  EXECUTE FUNCTION public.fn_fila_revisao_aplicar_cadastro();

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_cadastro_parecidas(text, text, text)', 'fn_fila_revisao_aplicar_cadastro()', 'cadastro_pedido_parecidas(uuid)',
    'cadastro_pedir(text, text, text, text, text)', 'cadastro_meus_pedidos()'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
  FOREACH f IN ARRAY ARRAY['cadastro_pedido_parecidas(uuid)', 'cadastro_pedir(text, text, text, text, text)', 'cadastro_meus_pedidos()'] LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; pedidos, decisões e empresas já criadas ficam):
-- DROP TRIGGER IF EXISTS trg_fila_revisao_aplicar_cadastro ON public.fila_revisao;
-- DROP FUNCTION IF EXISTS public.fn_fila_revisao_aplicar_cadastro(), public.cadastro_pedir(text, text, text, text, text),
--   public.cadastro_meus_pedidos(), public.cadastro_pedido_parecidas(uuid), public.fn_cadastro_parecidas(text, text, text);
-- DROP INDEX IF EXISTS public.idx_fila_revisao_solicitante;
-- (a coluna resultado_id fica: guarda qual empresa nasceu de qual pedido.)
