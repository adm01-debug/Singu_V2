-- CNPJ único no cadastro e junção das empresas repetidas (regras do dono: nada é apagado; caso duvidoso
-- vai para a fila de decisão, nunca automático; juntar é arquivar com ligação para a que fica).
--
-- Medido em produção em 26/12/2026 (só leitura): 433 CNPJs em 870 cadastros vivos, 7.763 sem CNPJ e
-- 50 só com a raiz de 8 dígitos. Nada impedia gravar o mesmo CNPJ outra vez.
--
-- O que faz:
--   1. Trava: não entra cadastro vivo com CNPJ que outro cadastro vivo já tem. Os repetidos de hoje
--      continuam editáveis até serem resolvidos.
--   2. empresa_juntar_duplicada: move o que está ligado à repetida, preenche só o que está vazio na que
--      fica, arquiva a repetida apontando para ela e guarda o retrato das duas em empresa_fusoes.
--      empresa_fusao_desfazer volta atrás.
--   3. Pares repetidos: classificados em claro ou duvidoso. Duvidoso entra em fila_revisao; aprovar junta
--      na mesma transação, recusar exige motivo, que é a justificativa.
--   4. Empresas sem CNPJ: cada uma com uma classe e a ação que cabe.
-- Esta migration NÃO junta nem enfileira nada: as cargas são chamadas depois, em separado.

-- Espera no máximo 5 s por trava: melhor falhar e repetir do que parar a fila do banco. Volta ao padrão no fim.
SET lock_timeout TO '5s';

-- ── 1. trava ──
-- Aceita o CNPJ com letras (novo formato da Receita): tira a pontuação, não as letras.
CREATE OR REPLACE FUNCTION public.fn_cnpj_chave(p_cnpj text)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path TO 'pg_catalog'
AS $fn$ SELECT nullif(upper(regexp_replace(p_cnpj, '[^0-9A-Za-z]', '', 'g')), '') $fn$;
REVOKE ALL ON FUNCTION public.fn_cnpj_chave(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_cnpj_chave(text) TO authenticated, service_role;

CREATE INDEX IF NOT EXISTS idx_companies_cnpj_chave ON public.companies (public.fn_cnpj_chave(cnpj)) WHERE deleted_at IS NULL;

-- DEFINER: precisa enxergar o cadastro de outra carteira para recusar. A mensagem não diz de quem é.
CREATE OR REPLACE FUNCTION public.fn_companies_cnpj_unico()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_chave text := public.fn_cnpj_chave(NEW.cnpj);
BEGIN
  IF NEW.deleted_at IS NOT NULL OR length(coalesce(v_chave, '')) <> 14 THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND OLD.deleted_at IS NULL AND public.fn_cnpj_chave(OLD.cnpj) IS NOT DISTINCT FROM v_chave THEN
    RETURN NEW;
  END IF;
  IF coalesce(current_setting('singu.desfazendo_fusao', true), '') = NEW.id::text THEN
    RETURN NEW;
  END IF;
  -- Dois cadastros do mesmo CNPJ ao mesmo tempo: o segundo espera o primeiro terminar.
  PERFORM pg_advisory_xact_lock(hashtextextended('companies.cnpj:' || v_chave, 0));
  IF EXISTS (SELECT 1 FROM public.companies c
              WHERE public.fn_cnpj_chave(c.cnpj) = v_chave AND c.deleted_at IS NULL AND c.id <> NEW.id) THEN
    RAISE EXCEPTION 'Este CNPJ já está cadastrado em outra empresa. Pesquise pelo CNPJ ou fale com o gestor.'
      USING ERRCODE = 'unique_violation', CONSTRAINT = 'companies_cnpj_unico', TABLE = 'companies';
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_companies_cnpj_unico() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_companies_cnpj_unico ON public.companies;
CREATE TRIGGER trg_companies_cnpj_unico BEFORE INSERT OR UPDATE OF cnpj, deleted_at ON public.companies
  FOR EACH ROW EXECUTE FUNCTION public.fn_companies_cnpj_unico();

-- ── 2. junção ──
CREATE TABLE IF NOT EXISTS public.empresa_fusoes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  -- Sem FK de propósito: merge_records_atomically redireciona toda FK de companies ao mesclar pela tela, e isso
  -- reescreveria o histórico das junções. Empresa não se apaga (deleted_at).
  empresa_arquivada_id uuid NOT NULL,
  empresa_fica_id uuid NOT NULL,
  cnpj text,
  motivo text NOT NULL CONSTRAINT empresa_fusoes_motivo CHECK (length(btrim(motivo)) >= 3),
  caso_revisao_id uuid,  -- fila_revisao.id; sem FK porque a fila já recusa DELETE e TRUNCATE
  feita_por uuid,
  feita_em timestamptz NOT NULL DEFAULT now(),
  retrato_arquivada jsonb NOT NULL,
  retrato_fica jsonb NOT NULL,
  campos_preenchidos jsonb NOT NULL DEFAULT '{}'::jsonb,
  carteira jsonb NOT NULL DEFAULT '{}'::jsonb,
  papeis_abertos jsonb NOT NULL DEFAULT '[]'::jsonb,
  principais_desmarcados jsonb NOT NULL DEFAULT '[]'::jsonb,
  movidos jsonb NOT NULL DEFAULT '[]'::jsonb,
  nao_movidos jsonb NOT NULL DEFAULT '[]'::jsonb,
  desfeita_em timestamptz,
  desfeita_por uuid,
  CONSTRAINT empresa_fusoes_diferentes CHECK (empresa_arquivada_id <> empresa_fica_id)
);
COMMENT ON TABLE public.empresa_fusoes IS
  'Junção de cadastros repetidos: quem ficou, quem foi arquivada, retrato das duas antes, o que mudou de lugar (tabela, coluna, chave, ids), os papéis que a junção abriu na que fica e o que não pôde mudar.';
CREATE UNIQUE INDEX IF NOT EXISTS uq_empresa_fusoes_ativa ON public.empresa_fusoes (empresa_arquivada_id) WHERE desfeita_em IS NULL;
-- Única referência a companies em tabela grande sem índice: sem ele a junção lê leads inteira.
CREATE INDEX IF NOT EXISTS idx_leads_company_id ON public.leads (company_id) WHERE company_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_empresa_fusoes_fica ON public.empresa_fusoes (empresa_fica_id);
CREATE INDEX IF NOT EXISTS idx_empresa_fusoes_caso ON public.empresa_fusoes (caso_revisao_id) WHERE caso_revisao_id IS NOT NULL;
ALTER TABLE public.empresa_fusoes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.empresa_fusoes FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.empresa_fusoes TO authenticated, service_role;
DROP POLICY IF EXISTS empresa_fusoes_leitura_por_papel ON public.empresa_fusoes;
CREATE POLICY empresa_fusoes_leitura_por_papel ON public.empresa_fusoes FOR SELECT TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()));

-- Onde existe referência a uma empresa: FK, coluna company_id, entity_id com entity_type de empresa e as pontas de
-- entity_relationships. `chave` é a coluna que identifica a linha (id ou, sem ela, a chave primária de uma coluna só):
-- é o que permite registrar e devolver. company_roles fica de fora: papel é da empresa e a junção o trata à parte.
CREATE OR REPLACE FUNCTION public.fn_empresa_referencias()
RETURNS TABLE (tabela text, coluna text, tipo text, filtro text, chave text)
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $fn$
  SELECT c.relname::text, a.attname::text, a.atttypid::regtype::text,
         CASE WHEN a.attname = 'entity_id' THEN 'entity_type::text IN (''company'', ''companies'')'
              WHEN c.relname = 'entity_relationships' AND a.attname = 'from_id' THEN 'from_type = ''company'''
              WHEN c.relname = 'entity_relationships' AND a.attname = 'to_id' THEN 'to_type = ''company'''
              ELSE 'true' END,
         CASE WHEN EXISTS (SELECT 1 FROM pg_attribute i WHERE i.attrelid = c.oid AND i.attname = 'id' AND NOT i.attisdropped) THEN 'id'
              ELSE (SELECT pk.attname::text FROM pg_index x JOIN pg_attribute pk ON pk.attrelid = c.oid AND pk.attnum = x.indkey[0]
                     WHERE x.indrelid = c.oid AND x.indisprimary AND x.indnkeyatts = 1) END
    FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
   WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('r', 'p') AND NOT c.relispartition
     AND c.relname NOT IN ('audit_log', 'sync_log', 'empresa_fusoes', 'fila_revisao', 'company_roles')
     AND (   (a.attname = 'company_id' AND a.atttypid = 'uuid'::regtype)
          OR EXISTS (SELECT 1 FROM pg_constraint k WHERE k.contype = 'f' AND k.conrelid = c.oid
                      AND k.confrelid = 'public.companies'::regclass AND cardinality(k.conkey) = 1 AND k.conkey[1] = a.attnum)
          OR (c.relname = 'entity_relationships' AND a.attname IN ('from_id', 'to_id'))
          OR (a.attname = 'entity_id' AND a.atttypid IN ('uuid'::regtype, 'text'::regtype)
              AND EXISTS (SELECT 1 FROM pg_attribute t WHERE t.attrelid = c.oid AND t.attname = 'entity_type' AND NOT t.attisdropped)))
   ORDER BY 1, 2
$fn$;
REVOKE ALL ON FUNCTION public.fn_empresa_referencias() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_empresa_referencias() TO service_role;

CREATE OR REPLACE FUNCTION public.empresa_juntar_duplicada(
  p_fica uuid,
  p_arquiva uuid,
  p_motivo text,
  p_caso_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_fica public.companies;
  v_arq public.companies;
  v_jf jsonb;
  v_ja jsonb;
  v_novos jsonb;
  v_colunas text;
  v_carteira jsonb := '{}'::jsonb;
  v_papeis_antes uuid[];
  v_papeis jsonb;
  v_principais uuid[];
  v_desmarcados jsonb;
  v_movidos jsonb := '[]'::jsonb;
  v_parados jsonb := '[]'::jsonb;
  v_ids text[];
  v_id text;
  v_set text;
  v_fusao uuid := gen_random_uuid();
  r record;
  -- Identidade, controle e cálculo: não se copiam de uma empresa para a outra.
  c_fora constant text[] := ARRAY['id', 'cnpj', 'cnpj_base', 'nome_crm', 'user_id', 'status', 'created_at', 'updated_at',
    'created_by_id', 'version', 'search_vector', 'merge_notes', 'deleted_at', 'deleted_by', 'lead_score', 'lead_status',
    'lead_score_updated_at', 'ic_reprovada_em', 'ic_reprovada_motivo', 'ic_reprovada_por', 'nome_crm_atualizado_em',
    'empresa_atualizada_em', 'cnpj_normalizado_em', 'verificado_em', 'is_customer', 'is_supplier', 'is_carrier',
    'bitrix_company_id'];
BEGIN
  IF p_fica IS NULL OR p_arquiva IS NULL OR p_fica = p_arquiva OR length(btrim(coalesce(p_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Informe duas empresas diferentes e o motivo' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM public.companies WHERE id IN (p_fica, p_arquiva) ORDER BY id FOR UPDATE;
  SELECT * INTO v_fica FROM public.companies WHERE id = p_fica;
  SELECT * INTO v_arq FROM public.companies WHERE id = p_arquiva;
  IF v_fica.id IS NULL OR v_arq.id IS NULL OR v_fica.deleted_at IS NOT NULL OR v_arq.deleted_at IS NOT NULL THEN
    RAISE EXCEPTION 'As duas empresas precisam existir e estar ativas no cadastro' USING ERRCODE = '55000';
  END IF;
  -- CNPJs diferentes são empresas diferentes, sempre.
  IF public.fn_cnpj_chave(v_arq.cnpj) IS NOT NULL AND public.fn_cnpj_chave(v_arq.cnpj) IS DISTINCT FROM public.fn_cnpj_chave(v_fica.cnpj) THEN
    RAISE EXCEPTION 'As empresas têm CNPJs diferentes' USING ERRCODE = '23514';
  END IF;
  v_jf := to_jsonb(v_fica);
  v_ja := to_jsonb(v_arq);

  -- a) o que está ligado à repetida passa para a que fica. O que uma regra única ou de histórico não
  --    deixa mudar continua na arquivada e é anotado.
  SELECT coalesce(array_agg(e.id), '{}') INTO v_principais FROM public.entity_relationships e
   WHERE e.is_primary AND ((e.from_type = 'company' AND e.from_id IN (p_fica, p_arquiva)) OR (e.to_type = 'company' AND e.to_id IN (p_fica, p_arquiva)));
  FOR r IN SELECT * FROM public.fn_empresa_referencias() LOOP
    IF r.chave IS NULL THEN
      v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'motivo', 'SEM_CHAVE');
      CONTINUE;
    END IF;
    EXECUTE format('SELECT array_agg(%1$I::text ORDER BY %1$I::text) FROM public.%2$I WHERE %3$I = $1::text::%4$s AND %5$s AND %1$I::text NOT IN ($2::text, $1::text)',
      r.chave, r.tabela, r.coluna, r.tipo, r.filtro) INTO v_ids USING p_arquiva, p_fica;
    CONTINUE WHEN v_ids IS NULL;
    v_set := format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s', r.tabela, r.chave, r.coluna, r.tipo);
    BEGIN
      EXECUTE v_set USING p_fica, v_ids, p_arquiva;
      v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', to_jsonb(v_ids));
    EXCEPTION WHEN OTHERS THEN
      FOREACH v_id IN ARRAY v_ids LOOP
        BEGIN
          EXECUTE v_set USING p_fica, ARRAY[v_id], p_arquiva;
          v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', jsonb_build_array(v_id));
        EXCEPTION WHEN OTHERS THEN
          v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'ids', jsonb_build_array(v_id), 'motivo', SQLSTATE);
        END;
      END LOOP;
    END;
  END LOOP;

  -- Só cabe um vínculo principal por papel: chegando outro, o que já estava é desmarcado. Fica anotado.
  SELECT coalesce(jsonb_agg(e.id ORDER BY e.id), '[]'::jsonb) INTO v_desmarcados FROM public.entity_relationships e
   WHERE e.id = ANY (v_principais) AND NOT e.is_primary;

  -- b) carteira: a linha da repetida não pôde mudar porque a que fica já tem a sua. Se a da que fica está sem
  --    vendedor ou arquivada, assume o que está vivo na repetida; a que sobrou sai da carteira.
  SELECT jsonb_build_object('antes', jsonb_build_object('vendedor_id', f.vendedor_id, 'vendedor_nome', f.vendedor_nome,
           'data_entrada_carteira', f.data_entrada_carteira, 'deleted_at', f.deleted_at), 'herdou_de', a.vendedor_id) INTO v_carteira
    FROM public.customers f JOIN public.customers a ON a.company_id = p_arquiva
   WHERE f.company_id = p_fica AND a.deleted_at IS NULL
     AND (f.deleted_at IS NOT NULL OR (f.vendedor_id IS NULL AND a.vendedor_id IS NOT NULL));
  IF v_carteira IS NOT NULL THEN
    UPDATE public.customers f SET vendedor_id = a.vendedor_id, vendedor_nome = a.vendedor_nome,
           data_entrada_carteira = CASE WHEN f.deleted_at IS NULL THEN coalesce(f.data_entrada_carteira, a.data_entrada_carteira)
                                        ELSE a.data_entrada_carteira END,
           deleted_at = NULL
      FROM public.customers a WHERE f.company_id = p_fica AND a.company_id = p_arquiva;
  END IF;
  WITH saiu AS (
    UPDATE public.customers SET deleted_at = now() WHERE company_id = p_arquiva AND deleted_at IS NULL RETURNING id
  ) SELECT coalesce(v_carteira, '{}'::jsonb) || jsonb_build_object('arquivados', coalesce(jsonb_agg(id), '[]'::jsonb)) INTO v_carteira FROM saiu;

  -- c) arquiva a repetida, com a ligação para a que fica. O id do Bitrix é único no banco: sai daqui
  --    (continua no retrato) quando a que fica não tem.
  UPDATE public.companies c SET
      deleted_at = now(), deleted_by = auth.uid(),
      bitrix_company_id = CASE WHEN v_fica.bitrix_company_id IS NULL THEN NULL ELSE c.bitrix_company_id END,
      merge_notes = coalesce(c.merge_notes, '{}'::jsonb) || jsonb_build_object('merged_into', p_fica, 'merged_at', now(),
        'motivo', btrim(p_motivo), 'fusao_id', v_fusao)
   WHERE c.id = p_arquiva;

  -- d) papéis: a repetida guarda os dela abertos (voltam sozinhos se a junção for desfeita); a que fica ganha os que
  --    não tinha. Vem antes dos marcadores, para prestador não virar fornecedor.
  SELECT coalesce(array_agg(x.id), '{}') INTO v_papeis_antes FROM public.company_roles x WHERE x.company_id = p_fica AND x.encerrado_em IS NULL;
  INSERT INTO public.company_roles (company_id, papel, subtipo, origem, iniciado_em)
  SELECT p_fica, x.papel, x.subtipo, 'juncao', x.iniciado_em FROM public.company_roles x
   WHERE x.company_id = p_arquiva AND x.encerrado_em IS NULL
  ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;

  -- e) completa a que fica: só campo vazio. Exceção: razão social de quem tem a consulta da Receita vale
  --    sobre a digitada por quem não tem (dado fiscal vem da Receita).
  SELECT coalesce(jsonb_object_agg(a.key, a.value), '{}'::jsonb) INTO v_novos
    FROM jsonb_each(v_ja) a
   WHERE a.key <> ALL (c_fora)
     AND a.value <> ALL (ARRAY['null', '""', '[]', '{}']::jsonb[])
     AND a.value <> to_jsonb(p_fica)
     AND coalesce(v_jf->a.key, 'null'::jsonb) = ANY (ARRAY['null', '""', '[]', '{}']::jsonb[]);
  IF v_arq.situacao_rf IS NOT NULL AND v_fica.situacao_rf IS NULL AND nullif(btrim(v_arq.razao_social), '') IS NOT NULL
     AND v_arq.razao_social IS DISTINCT FROM v_fica.razao_social THEN
    v_novos := v_novos || jsonb_build_object('razao_social', v_arq.razao_social);
  END IF;
  IF v_fica.bitrix_company_id IS NULL AND v_arq.bitrix_company_id IS NOT NULL THEN
    v_novos := v_novos || jsonb_build_object('bitrix_company_id', v_arq.bitrix_company_id);
  END IF;
  IF v_arq.is_customer IS TRUE AND v_fica.is_customer IS NOT TRUE THEN v_novos := v_novos || '{"is_customer": true}'; END IF;
  IF v_arq.is_supplier IS TRUE AND v_fica.is_supplier IS NOT TRUE THEN v_novos := v_novos || '{"is_supplier": true}'; END IF;
  IF v_arq.is_carrier IS TRUE AND v_fica.is_carrier IS NOT TRUE THEN v_novos := v_novos || '{"is_carrier": true}'; END IF;
  SELECT string_agg(quote_ident(k), ', ' ORDER BY k) INTO v_colunas FROM jsonb_object_keys(v_novos) k;
  IF v_colunas IS NOT NULL THEN
    EXECUTE format('UPDATE public.companies c SET (%1$s) = (SELECT %1$s FROM jsonb_populate_record(NULL::public.companies, $1)) WHERE c.id = $2', v_colunas)
      USING v_novos, p_fica;
  END IF;
  SELECT coalesce(jsonb_agg(x.id), '[]'::jsonb) INTO v_papeis FROM public.company_roles x
   WHERE x.company_id = p_fica AND x.encerrado_em IS NULL AND x.id <> ALL (v_papeis_antes);

  INSERT INTO public.empresa_fusoes (id, empresa_arquivada_id, empresa_fica_id, cnpj, motivo, caso_revisao_id, feita_por,
      retrato_arquivada, retrato_fica, campos_preenchidos, carteira, papeis_abertos, principais_desmarcados, movidos, nao_movidos)
  VALUES (v_fusao, p_arquiva, p_fica, public.fn_cnpj_chave(v_fica.cnpj), btrim(p_motivo), p_caso_id, auth.uid(),
      v_ja, v_jf,
      (SELECT coalesce(jsonb_object_agg(n.key, jsonb_build_object('antes', v_jf->n.key, 'depois', n.value)), '{}'::jsonb) FROM jsonb_each(v_novos) n),
      v_carteira, v_papeis, v_desmarcados, v_movidos, v_parados);
  RETURN jsonb_build_object('status', 'success', 'fusao_id', v_fusao, 'fica', p_fica, 'arquivada', p_arquiva,
    'tabelas_movidas', jsonb_array_length(v_movidos), 'nao_movidos', jsonb_array_length(v_parados),
    'campos_preenchidos', (SELECT count(*) FROM jsonb_object_keys(v_novos)));
END;
$fn$;
REVOKE ALL ON FUNCTION public.empresa_juntar_duplicada(uuid, uuid, text, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.empresa_juntar_duplicada(uuid, uuid, text, uuid) TO service_role;

-- Volta atrás: devolve à arquivada o que saiu dela, fecha na que fica os papéis que a junção abriu e desfaz o
-- preenchimento que ninguém alterou depois. O que alguém mudou de lugar nesse meio-tempo não é arrastado: vem em
-- `nao_devolvidos`. Só desfaz de trás para frente: se a que fica já foi arquivada, recusa e diz por qual começar.
CREATE OR REPLACE FUNCTION public.empresa_fusao_desfazer(p_fusao_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  f public.empresa_fusoes;
  v_depois record;
  m jsonb;
  v_atual jsonb;
  v_volta jsonb;
  v_abertos text[];
  v_colunas text;
  v_n integer;
  v_faltam jsonb := '[]'::jsonb;
BEGIN
  SELECT * INTO f FROM public.empresa_fusoes WHERE id = p_fusao_id AND desfeita_em IS NULL FOR UPDATE;
  IF f.id IS NULL THEN
    RAISE EXCEPTION 'Junção não encontrada ou já desfeita' USING ERRCODE = '55000';
  END IF;
  PERFORM 1 FROM public.companies WHERE id IN (f.empresa_fica_id, f.empresa_arquivada_id) ORDER BY id FOR UPDATE;
  SELECT to_jsonb(c) INTO v_atual FROM public.companies c WHERE c.id = f.empresa_fica_id;
  IF v_atual->>'deleted_at' IS NOT NULL THEN
    SELECT x.id, x.feita_em INTO v_depois FROM public.empresa_fusoes x
     WHERE x.empresa_arquivada_id = f.empresa_fica_id AND x.desfeita_em IS NULL;
    IF v_depois.id IS NOT NULL THEN
      RAISE EXCEPTION 'A empresa que ficou foi juntada a outra depois. Desfaça antes a junção %', v_depois.id
        USING ERRCODE = '55000', DETAIL = format('Feita em %s.', v_depois.feita_em);
    END IF;
    RAISE EXCEPTION 'A empresa que ficou está arquivada. Restaure-a antes de desfazer a junção' USING ERRCODE = '55000';
  END IF;

  -- a) papéis que a junção abriu na que fica
  UPDATE public.company_roles x SET encerrado_em = greatest(now(), x.iniciado_em)
   WHERE x.id IN (SELECT (jsonb_array_elements_text(f.papeis_abertos))::uuid) AND x.company_id = f.empresa_fica_id AND x.encerrado_em IS NULL;
  SELECT coalesce(array_agg(x.papel), '{}') INTO v_abertos FROM public.company_roles x WHERE x.company_id = f.empresa_fica_id AND x.encerrado_em IS NULL;

  -- b) campos preenchidos e não alterados depois; marcador só desliga se não sobrou papel aberto que o sustente
  SELECT coalesce(jsonb_object_agg(k.key, k.value->'antes'), '{}'::jsonb) INTO v_volta
    FROM jsonb_each(f.campos_preenchidos) k
   WHERE v_atual->k.key IS NOT DISTINCT FROM k.value->'depois'
     AND NOT (k.key = 'is_customer' AND 'cliente' = ANY (v_abertos))
     AND NOT (k.key = 'is_carrier' AND 'transportadora' = ANY (v_abertos))
     AND NOT (k.key = 'is_supplier' AND v_abertos && ARRAY['fornecedor', 'prestador']);
  SELECT string_agg(quote_ident(k), ', ' ORDER BY k) INTO v_colunas FROM jsonb_object_keys(v_volta) k;
  IF v_colunas IS NOT NULL THEN
    EXECUTE format('UPDATE public.companies c SET (%1$s) = (SELECT %1$s FROM jsonb_populate_record(NULL::public.companies, $1)) WHERE c.id = $2', v_colunas)
      USING v_volta, f.empresa_fica_id;
  END IF;

  -- c) a repetida volta ao cadastro
  PERFORM set_config('singu.desfazendo_fusao', f.empresa_arquivada_id::text, true);
  UPDATE public.companies SET deleted_at = NULL, deleted_by = NULL,
      merge_notes = nullif(f.retrato_arquivada->'merge_notes', 'null'::jsonb),
      bitrix_company_id = CASE WHEN f.campos_preenchidos ? 'bitrix_company_id' AND NOT v_volta ? 'bitrix_company_id'
                               THEN NULL ELSE (f.retrato_arquivada->>'bitrix_company_id')::integer END
   WHERE id = f.empresa_arquivada_id;
  PERFORM set_config('singu.desfazendo_fusao', '', true);

  -- d) o que saiu dela
  FOR m IN SELECT * FROM jsonb_array_elements(f.movidos) LOOP
    EXECUTE format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s',
        m->>'tabela', m->>'chave', m->>'coluna', (m->>'tipo')::regtype)
      USING f.empresa_arquivada_id, ARRAY(SELECT jsonb_array_elements_text(m->'ids')), f.empresa_fica_id;
    GET DIAGNOSTICS v_n = ROW_COUNT;
    IF v_n < jsonb_array_length(m->'ids') THEN
      v_faltam := v_faltam || jsonb_build_object('tabela', m->>'tabela', 'coluna', m->>'coluna', 'quantos', jsonb_array_length(m->'ids') - v_n);
    END IF;
  END LOOP;

  -- Vínculo principal desmarcado pela junção não é remarcado sozinho (alguém pode ter escolhido outro): avisa quais.
  SELECT jsonb_build_object('tabela', 'entity_relationships', 'coluna', 'is_primary', 'quantos', count(*), 'ids', jsonb_agg(e.id ORDER BY e.id))
    INTO m FROM public.entity_relationships e
   WHERE e.id IN (SELECT (jsonb_array_elements_text(f.principais_desmarcados))::uuid) AND NOT e.is_primary;
  IF (m->>'quantos')::integer > 0 THEN
    v_faltam := v_faltam || m;
  END IF;

  -- e) carteira
  UPDATE public.customers SET deleted_at = NULL
   WHERE id IN (SELECT (jsonb_array_elements_text(f.carteira->'arquivados'))::uuid);
  IF f.carteira ? 'antes' THEN
    UPDATE public.customers cu SET vendedor_id = v.vendedor_id, vendedor_nome = v.vendedor_nome,
           data_entrada_carteira = v.data_entrada_carteira, deleted_at = v.deleted_at
      FROM jsonb_populate_record(NULL::public.customers, f.carteira->'antes') v
     WHERE cu.company_id = f.empresa_fica_id AND cu.deleted_at IS NULL AND cu.vendedor_id::text IS NOT DISTINCT FROM f.carteira->>'herdou_de';
    IF NOT FOUND THEN
      v_faltam := v_faltam || jsonb_build_object('tabela', 'customers', 'coluna', 'vendedor_id', 'quantos', 1);
    END IF;
  END IF;
  -- A pontuação é calculada na gravação e conta conversas e negócios: recalcula com cada coisa já no lugar.
  UPDATE public.companies SET updated_at = now() WHERE id IN (f.empresa_fica_id, f.empresa_arquivada_id);
  UPDATE public.empresa_fusoes SET desfeita_em = now(), desfeita_por = auth.uid() WHERE id = f.id;
  RETURN jsonb_build_object('status', 'success', 'fusao_id', f.id, 'campos_devolvidos', (SELECT count(*) FROM jsonb_object_keys(v_volta)),
    'nao_devolvidos', v_faltam);
END;
$fn$;
REVOKE ALL ON FUNCTION public.empresa_fusao_desfazer(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.empresa_fusao_desfazer(uuid) TO service_role;

-- ── 3. pares repetidos ──
CREATE OR REPLACE FUNCTION public.fn_nome_chave(p_nome text)
RETURNS text
LANGUAGE sql
STABLE
SET search_path TO 'public', 'extensions', 'pg_catalog'
AS $fn$ SELECT nullif(lower(regexp_replace(unaccent(coalesce(p_nome, '')), '[^a-zA-Z0-9]', '', 'g')), '') $fn$;
REVOKE ALL ON FUNCTION public.fn_nome_chave(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_nome_chave(text) TO authenticated, service_role;

-- Fica a que tem vendedor; depois a que tem mais contatos e conversas; depois a do Bitrix; depois a mais antiga.
-- Claro = mesmo CNPJ inteiro, só dois cadastros, no máximo um vendedor, mesmo tipo e nomes que batem:
-- idênticos ou, fora das cooperativas, um contido no outro ("Volus" e "Volus Instituição de Pagamento").
-- Razão social igual não basta e nome com cidade precisa ser idêntico: há filiais de cidades diferentes com
-- o CNPJ repetido por engano ("Alfa - Pato Branco/PR" e "Alfa - Curitiba/PR"; "PAC X" e "PAC X II").
-- 'decidido' = uma pessoa já desfez a junção do par, recusou-o na fila ou ainda vai decidir. Esse par nunca mais entra
-- no lote automático nem volta para a fila, ainda que nome, vendedor ou ordem mudem depois.
CREATE OR REPLACE FUNCTION public.cnpj_repetido_pares()
RETURNS TABLE (cnpj text, fica_id uuid, arquiva_id uuid, classe text, motivo_codigo text, detalhe jsonb)
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  WITH dec AS MATERIALIZED (
    SELECT least(x.a, x.b) AS a, greatest(x.a, x.b) AS b,
           CASE min(x.ordem) WHEN 1 THEN 'juncao_desfeita' WHEN 2 THEN 'recusado_na_fila' ELSE 'aguardando_na_fila' END AS codigo
      FROM (SELECT f.empresa_fica_id AS a, f.empresa_arquivada_id AS b, 1 AS ordem FROM public.empresa_fusoes f WHERE f.desfeita_em IS NOT NULL
            UNION ALL
            SELECT (q.payload->'referencias'->>'company_id')::uuid, (q.payload->'referencias'->>'arquiva_id')::uuid, CASE q.status WHEN 'recusada' THEN 2 ELSE 3 END
              FROM public.fila_revisao q
             WHERE q.tipo IN ('cnpj_repetido', 'empresa_sem_cnpj_repetida') AND q.status IN ('recusada', 'pendente')) x
     GROUP BY 1, 2
  ), rep AS MATERIALIZED (
    SELECT public.fn_cnpj_chave(c.cnpj) AS chave FROM public.companies c
     WHERE c.deleted_at IS NULL AND length(public.fn_cnpj_chave(c.cnpj)) = 14
     GROUP BY 1 HAVING count(*) > 1
  ), emp AS MATERIALIZED (
    SELECT rep.chave, c.id, c.nome_crm, c.razao_social, c.tipo_cooperativa, c.ic_reprovada_em, c.bitrix_company_id, c.created_at,
           public.fn_nome_chave(c.nome_crm) AS n1,
           cu.vendedor_id, cu.vendedor_nome,
           (SELECT count(*) FROM public.contacts x WHERE x.company_id = c.id AND x.deleted_at IS NULL) AS contatos,
           (SELECT count(*) FROM public.interactions x WHERE x.company_id = c.id) AS conversas
      FROM rep JOIN public.companies c ON public.fn_cnpj_chave(c.cnpj) = rep.chave AND c.deleted_at IS NULL
      LEFT JOIN public.customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  ), ord AS (
    SELECT emp.*, row_number() OVER w AS pos, count(*) OVER (PARTITION BY chave) AS total
      FROM emp WINDOW w AS (PARTITION BY chave ORDER BY (vendedor_id IS NOT NULL) DESC, contatos + conversas DESC,
                                                       (bitrix_company_id IS NOT NULL) DESC, created_at, id)
  ), par AS (
    SELECT f.chave, f.id AS f_id, a.id AS a_id, f.total,
           (f.vendedor_id IS NOT NULL AND a.vendedor_id IS NOT NULL AND f.vendedor_id <> a.vendedor_id) AS vendedores_diferentes,
           (f.tipo_cooperativa IS DISTINCT FROM a.tipo_cooperativa) AS tipos_diferentes,
           (f.ic_reprovada_em IS NOT NULL OR a.ic_reprovada_em IS NOT NULL) AS reprovada,
           coalesce(f.n1 = a.n1 OR (
             f.tipo_cooperativa IS NULL AND f.nome_crm !~ '/ *[A-Za-z]{2} *$' AND a.nome_crm !~ '/ *[A-Za-z]{2} *$'
             AND least(length(f.n1), length(a.n1)) >= 5
             AND (position(f.n1 IN a.n1) > 0 OR position(a.n1 IN f.n1) > 0)), false) AS nomes_batem,
           jsonb_build_object(
             'fica', jsonb_build_object('nome', f.nome_crm, 'razao_social', f.razao_social, 'tipo', f.tipo_cooperativa,
               'vendedor', f.vendedor_nome, 'contatos', f.contatos, 'conversas', f.conversas),
             'arquiva', jsonb_build_object('nome', a.nome_crm, 'razao_social', a.razao_social, 'tipo', a.tipo_cooperativa,
               'vendedor', a.vendedor_nome, 'contatos', a.contatos, 'conversas', a.conversas)) AS det
      FROM ord f JOIN ord a ON a.chave = f.chave AND a.pos > 1 WHERE f.pos = 1
  )
  SELECT chave, f_id, a_id, CASE WHEN dec.codigo IS NOT NULL THEN 'decidido' WHEN m.codigo = 'nomes_batem' THEN 'claro' ELSE 'duvidoso' END, m.codigo, det
    FROM par LEFT JOIN dec ON dec.a = least(par.f_id, par.a_id) AND dec.b = greatest(par.f_id, par.a_id)
   CROSS JOIN LATERAL (SELECT CASE
      WHEN dec.codigo IS NOT NULL THEN dec.codigo
      WHEN total > 2 THEN 'tres_ou_mais'
      WHEN vendedores_diferentes THEN 'vendedores_diferentes'
      WHEN reprovada THEN 'reprovada_ic'
      WHEN tipos_diferentes THEN 'tipos_diferentes'
      WHEN NOT nomes_batem THEN 'nomes_diferentes'
      ELSE 'nomes_batem' END AS codigo) m
$fn$;
REVOKE ALL ON FUNCTION public.cnpj_repetido_pares() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cnpj_repetido_pares() TO service_role;

-- Junta só os claros, em lotes. Sem p_simular = false, apenas conta.
CREATE OR REPLACE FUNCTION public.cnpj_repetido_juntar_claros(p_limite integer DEFAULT 20, p_simular boolean DEFAULT true)
RETURNS TABLE (cnpj text, fica_id uuid, arquiva_id uuid, resultado text)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT p.* FROM public.cnpj_repetido_pares() p WHERE p.classe = 'claro' ORDER BY p.cnpj LIMIT greatest(coalesce(p_limite, 20), 1) LOOP
    cnpj := r.cnpj; fica_id := r.fica_id; arquiva_id := r.arquiva_id;
    IF coalesce(p_simular, true) THEN
      resultado := 'simulado';
    ELSE
      BEGIN
        PERFORM public.empresa_juntar_duplicada(r.fica_id, r.arquiva_id, 'Mesmo CNPJ e mesmo nome');
        resultado := 'juntada';
      EXCEPTION WHEN OTHERS THEN
        resultado := 'ERRO: ' || SQLERRM;
      END;
    END IF;
    RETURN NEXT;
  END LOOP;
END;
$fn$;
REVOKE ALL ON FUNCTION public.cnpj_repetido_juntar_claros(integer, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cnpj_repetido_juntar_claros(integer, boolean) TO service_role;

CREATE OR REPLACE FUNCTION public.fn_revisao_payload_juncao(p_titulo text, p_codigo text, p_texto text, p_cnpj text, p_fica uuid, p_arquiva uuid, p_detalhe jsonb)
RETURNS jsonb
LANGUAGE sql
IMMUTABLE
SET search_path TO 'pg_catalog'
AS $fn$
  SELECT jsonb_build_object('titulo', p_titulo, 'motivo_revisao', p_codigo, 'motivo_texto', p_texto,
    'proposta', jsonb_strip_nulls(jsonb_build_object('Fica', p_detalhe->'fica'->>'nome', 'Arquiva', p_detalhe->'arquiva'->>'nome', 'CNPJ', p_cnpj)),
    'prova', jsonb_strip_nulls(jsonb_build_object(
      'Razão social da que fica', p_detalhe->'fica'->>'razao_social', 'Razão social da que arquiva', p_detalhe->'arquiva'->>'razao_social',
      'Tipo da que fica', p_detalhe->'fica'->>'tipo', 'Tipo da que arquiva', p_detalhe->'arquiva'->>'tipo',
      'Vendedor da que fica', p_detalhe->'fica'->>'vendedor', 'Vendedor da que arquiva', p_detalhe->'arquiva'->>'vendedor',
      'Contatos e conversas da que fica', concat_ws(' e ', p_detalhe->'fica'->>'contatos', p_detalhe->'fica'->>'conversas'),
      'Contatos e conversas da que arquiva', concat_ws(' e ', p_detalhe->'arquiva'->>'contatos', p_detalhe->'arquiva'->>'conversas'),
      'Cidade', p_detalhe->>'cidade')),
    'referencias', jsonb_build_object('company_id', p_fica, 'arquiva_id', p_arquiva))
$fn$;
REVOKE ALL ON FUNCTION public.fn_revisao_payload_juncao(text, text, text, text, uuid, uuid, jsonb) FROM PUBLIC, anon, authenticated;

-- Põe os duvidosos na fila. Repetir não duplica: a chave é o CNPJ com o cadastro que seria arquivado.
CREATE OR REPLACE FUNCTION public.cnpj_repetido_enfileirar()
RETURNS integer
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_n integer;
BEGIN
  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload)
  SELECT 'cnpj_repetido', p.cnpj || ':' || p.arquiva_id, 'cadastro de empresas',
         public.fn_revisao_payload_juncao('CNPJ repetido: ' || coalesce(p.detalhe->'fica'->>'nome', 'sem nome'), p.motivo_codigo,
           CASE p.motivo_codigo
             WHEN 'tres_ou_mais' THEN 'Três ou mais cadastros com o mesmo CNPJ'
             WHEN 'vendedores_diferentes' THEN 'Cada cadastro está com um vendedor'
             WHEN 'reprovada_ic' THEN 'Um dos cadastros foi reprovado pela Inteligência Comercial'
             WHEN 'tipos_diferentes' THEN 'Um é cooperativa ou agência e o outro não, ou são de tipos diferentes'
             ELSE 'Mesmo CNPJ com nomes diferentes' END,
           p.cnpj, p.fica_id, p.arquiva_id, p.detalhe)
    FROM public.cnpj_repetido_pares() p WHERE p.classe = 'duvidoso'
  ON CONFLICT (tipo, chave_origem) DO NOTHING;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END;
$fn$;
REVOKE ALL ON FUNCTION public.cnpj_repetido_enfileirar() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cnpj_repetido_enfileirar() TO service_role;

-- Aprovar na fila junta na mesma transação: ou a decisão e a junção valem, ou nenhuma das duas.
CREATE OR REPLACE FUNCTION public.fn_fila_revisao_aplicar_juncao()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_fica uuid := (NEW.payload->'referencias'->>'company_id')::uuid;
  v_arquiva uuid := (NEW.payload->'referencias'->>'arquiva_id')::uuid;
BEGIN
  -- Já resolvido por outro caminho: só fica registrada a decisão.
  IF (SELECT count(*) FROM public.companies c WHERE c.id IN (v_fica, v_arquiva) AND c.deleted_at IS NULL) = 2 THEN
    PERFORM public.empresa_juntar_duplicada(v_fica, v_arquiva, coalesce(NEW.motivo, 'Aprovado na fila de revisão'), NEW.id);
  END IF;
  RETURN NULL;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_fila_revisao_aplicar_juncao() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_fila_revisao_aplicar_juncao ON public.fila_revisao;
CREATE TRIGGER trg_fila_revisao_aplicar_juncao AFTER UPDATE OF status ON public.fila_revisao
  FOR EACH ROW WHEN (OLD.status = 'pendente' AND NEW.status = 'aprovada' AND NEW.tipo IN ('cnpj_repetido', 'empresa_sem_cnpj_repetida'))
  EXECUTE FUNCTION public.fn_fila_revisao_aplicar_juncao();

-- ── 4. empresas sem CNPJ ──
CREATE OR REPLACE VIEW public.vw_empresas_sem_cnpj WITH (security_invoker = true) AS
  WITH base AS MATERIALIZED (
    SELECT c.id, c.nome_crm, c.razao_social, c.cnpj, c.tipo_cooperativa, c.singular_id, c.is_supplier, c.is_carrier,
           lower(btrim(c.nome_crm)) AS nome, length(coalesce(public.fn_cnpj_chave(c.cnpj), '')) AS digitos
      FROM public.companies c WHERE c.deleted_at IS NULL
  ), com AS MATERIALIZED (SELECT DISTINCT b.nome FROM base b WHERE b.digitos = 14)
  SELECT b.id AS company_id, b.nome_crm, b.razao_social, b.tipo_cooperativa, b.singular_id,
         CASE
           WHEN b.digitos = 8 THEN 'so_raiz'
           WHEN b.digitos > 0 THEN 'cnpj_incompleto'
           WHEN coalesce(b.nome, '') = '' OR b.nome ~ '^company #?[0-9]*$' THEN 'sem_nome'
           WHEN com.nome IS NOT NULL THEN 'mesmo_nome_com_cnpj'
           WHEN b.tipo_cooperativa = 'PAC' THEN 'agencia_de_cooperativa'
           WHEN b.tipo_cooperativa IS NOT NULL THEN 'cooperativa'
           WHEN b.is_supplier IS TRUE OR b.is_carrier IS TRUE THEN 'fornecedor_ou_transportadora'
           ELSE 'cliente'
         END AS classe
    FROM base b LEFT JOIN com ON com.nome = b.nome
   WHERE b.digitos <> 14;
REVOKE ALL ON public.vw_empresas_sem_cnpj FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.vw_empresas_sem_cnpj TO authenticated, service_role;
COMMENT ON VIEW public.vw_empresas_sem_cnpj IS
  'Empresas vivas sem CNPJ completo, cada uma com uma classe. RLS de companies: cada um vê só o que já enxerga.';

-- Sem CNPJ e com o mesmo nome E a mesma cidade de uma única empresa com CNPJ: candidata a repetida.
-- Só o nome igual não basta para propor junção.
CREATE OR REPLACE FUNCTION public.empresas_sem_cnpj_enfileirar()
RETURNS integer
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_n integer;
BEGIN
  WITH emp AS MATERIALIZED (
    SELECT c.id, c.nome_crm, c.razao_social, c.tipo_cooperativa, public.fn_cnpj_chave(c.cnpj) AS chave,
           public.fn_nome_chave(c.nome_crm) AS nome,
           (SELECT public.fn_nome_chave(a.cidade || a.estado) FROM public.company_addresses a
             WHERE a.company_id = c.id AND nullif(btrim(a.cidade), '') IS NOT NULL AND nullif(btrim(a.estado), '') IS NOT NULL
             ORDER BY a.is_primary DESC NULLS LAST, a.created_at, a.id LIMIT 1) AS cidade
      FROM public.companies c WHERE c.deleted_at IS NULL
  ), par AS (
    SELECT s.id AS arquiva_id, min(k.id::text)::uuid AS fica_id, s.cidade
      FROM emp s JOIN emp k ON k.nome = s.nome AND k.cidade = s.cidade AND length(k.chave) = 14
     WHERE s.chave IS NULL AND s.nome IS NOT NULL AND s.nome !~ '^company[0-9]*$'
       AND NOT EXISTS (SELECT 1 FROM public.empresa_fusoes x WHERE x.desfeita_em IS NOT NULL
                        AND s.id IN (x.empresa_arquivada_id, x.empresa_fica_id) AND k.id IN (x.empresa_arquivada_id, x.empresa_fica_id))
     GROUP BY s.id, s.cidade HAVING count(*) = 1
  )
  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload)
  SELECT 'empresa_sem_cnpj_repetida', 'sem_cnpj:' || p.arquiva_id, 'cadastro de empresas',
         public.fn_revisao_payload_juncao('Sem CNPJ, parece repetida: ' || a.nome_crm, 'mesmo_nome_e_cidade',
           'Sem CNPJ, com o mesmo nome e a mesma cidade de uma empresa que tem CNPJ', f.chave, p.fica_id, p.arquiva_id,
           jsonb_build_object('cidade', p.cidade,
             'fica', jsonb_build_object('nome', f.nome_crm, 'razao_social', f.razao_social, 'tipo', f.tipo_cooperativa),
             'arquiva', jsonb_build_object('nome', a.nome_crm, 'razao_social', a.razao_social, 'tipo', a.tipo_cooperativa)))
    FROM par p JOIN emp f ON f.id = p.fica_id JOIN emp a ON a.id = p.arquiva_id
  ON CONFLICT (tipo, chave_origem) DO NOTHING;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END;
$fn$;
REVOKE ALL ON FUNCTION public.empresas_sem_cnpj_enfileirar() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.empresas_sem_cnpj_enfileirar() TO service_role;

-- Resumo para a tela. INVOKER: conta o que quem chama enxerga.
CREATE OR REPLACE FUNCTION public.empresas_cnpj_resumo()
RETURNS TABLE (grupo text, classe text, total bigint)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT 'sem_cnpj', v.classe, count(*) FROM public.vw_empresas_sem_cnpj v GROUP BY v.classe
  UNION ALL
  SELECT 'cnpj_repetido', 'cadastros', coalesce(sum(x.n), 0)::bigint
    FROM (SELECT count(*) AS n FROM public.companies c
           WHERE c.deleted_at IS NULL AND length(public.fn_cnpj_chave(c.cnpj)) = 14
           GROUP BY public.fn_cnpj_chave(c.cnpj) HAVING count(*) > 1) x
$fn$;
REVOKE ALL ON FUNCTION public.empresas_cnpj_resumo() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.empresas_cnpj_resumo() TO authenticated, service_role;

RESET lock_timeout;

-- DOWN MIGRATION (rollback manual; não desfaz junções já feitas: para isso, empresa_fusao_desfazer)
-- DROP TRIGGER IF EXISTS trg_companies_cnpj_unico ON public.companies;
-- DROP TRIGGER IF EXISTS trg_fila_revisao_aplicar_juncao ON public.fila_revisao;
-- DROP VIEW IF EXISTS public.vw_empresas_sem_cnpj CASCADE;
-- empresa_fusoes fica: é o histórico das junções.
