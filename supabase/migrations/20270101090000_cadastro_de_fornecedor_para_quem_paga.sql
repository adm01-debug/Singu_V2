-- O cadastro de quem recebe pagamento, avisado ao Finance (pedido do Finance, 27/12/2026).
--
-- Antes: empresa.criada e empresa.atualizada saem para as 54 mil empresas, clientes inclusive, com muito mais do que
-- quem paga precisa. O kit escolhe destino por tipo de aviso, não por papel nem por campo.
--
-- Agora: `fornecedor.cadastro.alterado`, só de fornecedor, prestador e transportadora, com o necessário para pagar: nome,
-- razão social, CNPJ, papéis e situação. Sai quando a empresa vira, muda ou deixa de ser, e quando é arquivada (com a que
-- ficou no lugar, se foi junção). A carga inicial usa o mesmo aviso.
--
-- Nada sai enquanto nenhum destino assinar o tipo: a mudança não se acumula na fila, porque a carga manda o estado atual.
-- Ligar o destino e rodar a carga são passos separados, com autorização.

SET lock_timeout TO '5s';

-- O último retrato que saiu de cada empresa. É ele que diz se algo que interessa a quem paga mudou.
CREATE TABLE IF NOT EXISTS public.fornecedor_cadastro_publicado (
  company_id uuid PRIMARY KEY REFERENCES public.companies(id) ON DELETE RESTRICT,
  versao integer NOT NULL CONSTRAINT fornecedor_cadastro_versao_valida CHECK (versao >= 1),
  retrato jsonb NOT NULL,
  publicado_em timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.fornecedor_cadastro_publicado IS
  'Último fornecedor.cadastro.alterado de cada empresa: versão e conteúdo. Só o banco escreve.';
ALTER TABLE public.fornecedor_cadastro_publicado ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.fornecedor_cadastro_publicado FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE ON TABLE public.fornecedor_cadastro_publicado TO service_role;
DROP POLICY IF EXISTS fornecedor_cadastro_publicado_servico ON public.fornecedor_cadastro_publicado;
CREATE POLICY fornecedor_cadastro_publicado_servico ON public.fornecedor_cadastro_publicado FOR ALL TO service_role USING (true) WITH CHECK (true);

INSERT INTO public.contratos_produzidos (tipo, versao, dono, chave_negocio)
VALUES ('fornecedor.cadastro.alterado', 1, 'Singu_V2', 'fornecedor:{singu_empresa_id}:cadastro:{versao_registro}')
ON CONFLICT (tipo) DO NOTHING;

-- Papéis de quem recebe pagamento. Prestador só existe em company_roles; os outros, também nos marcadores.
CREATE OR REPLACE FUNCTION public.fn_papeis_de_quem_recebe(p_empresa public.companies)
RETURNS text[]
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT array_remove(ARRAY[
    CASE WHEN p_empresa.is_supplier IS TRUE
           AND (r.papeis IS NULL OR 'fornecedor' = ANY (r.papeis) OR NOT 'prestador' = ANY (r.papeis)) THEN 'fornecedor' END,
    CASE WHEN 'prestador' = ANY (r.papeis) THEN 'prestador' END,
    CASE WHEN p_empresa.is_carrier IS TRUE THEN 'transportadora' END], NULL)
  FROM (SELECT array_agg(x.papel) AS papeis FROM public.company_roles x WHERE x.company_id = p_empresa.id AND x.encerrado_em IS NULL) r
$fn$;

CREATE OR REPLACE FUNCTION public.fn_fornecedor_publicar_cadastro(p_company_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  c_tipo constant text := 'fornecedor.cadastro.alterado';
  c public.companies;
  v_antes public.fornecedor_cadastro_publicado;
  v_papeis text[];
  v_cnpj text;
  v_retrato jsonb;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.evento_destinos d WHERE d.ativo AND (c_tipo = ANY (d.tipos) OR '*' = ANY (d.tipos))) THEN
    RETURN false;
  END IF;
  -- Duas mudanças ao mesmo tempo na mesma empresa: a segunda espera e compara com o que a primeira publicou.
  PERFORM pg_advisory_xact_lock(hashtextextended('fornecedor.cadastro:' || p_company_id, 0));
  SELECT * INTO c FROM public.companies WHERE id = p_company_id;
  SELECT * INTO v_antes FROM public.fornecedor_cadastro_publicado WHERE company_id = p_company_id;
  v_papeis := public.fn_papeis_de_quem_recebe(c);
  IF c.id IS NULL OR (v_antes.company_id IS NULL AND (cardinality(v_papeis) = 0 OR c.deleted_at IS NOT NULL)) THEN
    RETURN false;  -- nunca foi fornecedor para quem paga
  END IF;
  v_cnpj := public.fn_cnpj_chave(c.cnpj);
  v_retrato := jsonb_strip_nulls(jsonb_build_object(
    'nome', coalesce(nullif(btrim(c.nome_crm), ''), c.razao_social, 'Sem nome'),
    'razao_social', nullif(btrim(c.razao_social), ''),
    'cnpj', CASE WHEN length(v_cnpj) = 14 THEN v_cnpj END,  -- incompleto ou CPF não vai
    'papeis', to_jsonb(v_papeis),
    'situacao', CASE WHEN c.deleted_at IS NOT NULL THEN 'arquivado' WHEN cardinality(v_papeis) = 0 THEN 'deixou_de_ser_fornecedor'
                     ELSE coalesce(c.status::text, 'ativo') END,
    'substituida_por', CASE WHEN c.deleted_at IS NOT NULL THEN c.merge_notes->>'merged_into' END));
  IF v_retrato = v_antes.retrato THEN
    RETURN false;
  END IF;
  INSERT INTO public.fornecedor_cadastro_publicado AS f (company_id, versao, retrato) VALUES (c.id, 1, v_retrato)
  ON CONFLICT (company_id) DO UPDATE SET versao = f.versao + 1, retrato = EXCLUDED.retrato, publicado_em = now()
  RETURNING f.versao INTO v_antes.versao;
  PERFORM public.eventos_publicar(c_tipo, 'singu',
    v_retrato || jsonb_build_object('versao_registro', v_antes.versao, 'alterado_em', to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')),
    jsonb_build_object('singu_empresa_id', c.id::text),
    'fornecedor:' || c.id || ':cadastro:' || v_antes.versao, 1);
  RETURN true;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.fn_fornecedor_cadastro_mudou()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  -- Carga em massa não publica linha a linha: quem carrega chama fornecedores_publicar_cadastro no fim.
  IF NOT public.fn_evento_cadastro_em_carga() THEN
    PERFORM public.fn_fornecedor_publicar_cadastro(CASE TG_TABLE_NAME WHEN 'companies' THEN (to_jsonb(NEW)->>'id')::uuid ELSE (to_jsonb(NEW)->>'company_id')::uuid END);
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS zz_companies_fornecedor_cadastro_novo ON public.companies;
CREATE TRIGGER zz_companies_fornecedor_cadastro_novo AFTER INSERT ON public.companies
  FOR EACH ROW WHEN (NEW.is_supplier IS TRUE OR NEW.is_carrier IS TRUE) EXECUTE FUNCTION public.fn_fornecedor_cadastro_mudou();
DROP TRIGGER IF EXISTS zz_companies_fornecedor_cadastro_mudou ON public.companies;
CREATE TRIGGER zz_companies_fornecedor_cadastro_mudou
  AFTER UPDATE OF nome_crm, razao_social, cnpj, status, is_supplier, is_carrier, deleted_at, merge_notes ON public.companies
  FOR EACH ROW WHEN (NEW.is_supplier IS TRUE OR NEW.is_carrier IS TRUE OR OLD.is_supplier IS TRUE OR OLD.is_carrier IS TRUE)
  EXECUTE FUNCTION public.fn_fornecedor_cadastro_mudou();
DROP TRIGGER IF EXISTS zz_company_roles_fornecedor_cadastro ON public.company_roles;
CREATE TRIGGER zz_company_roles_fornecedor_cadastro AFTER INSERT OR UPDATE OF encerrado_em ON public.company_roles
  FOR EACH ROW WHEN (NEW.papel IN ('fornecedor', 'prestador', 'transportadora')) EXECUTE FUNCTION public.fn_fornecedor_cadastro_mudou();

-- Carga inicial e conferência: publica quem ainda não saiu ou mudou por fora dos gatilhos. Repetir não reenvia nada.
CREATE OR REPLACE FUNCTION public.fornecedores_publicar_cadastro(p_limite integer DEFAULT 500, p_simular boolean DEFAULT true)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  r record;
  v_n integer := 0;
  v_faltam integer;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  SELECT count(*) INTO v_faltam FROM public.companies c
   WHERE (c.is_supplier IS TRUE OR c.is_carrier IS TRUE) AND c.deleted_at IS NULL
     AND NOT EXISTS (SELECT 1 FROM public.fornecedor_cadastro_publicado f WHERE f.company_id = c.id);
  IF p_simular THEN
    RETURN jsonb_build_object('simulacao', true, 'nunca_publicados', v_faltam);
  END IF;
  FOR r IN SELECT c.id FROM public.companies c LEFT JOIN public.fornecedor_cadastro_publicado f ON f.company_id = c.id
            WHERE (c.deleted_at IS NULL AND (c.is_supplier IS TRUE OR c.is_carrier IS TRUE)) OR f.company_id IS NOT NULL
            ORDER BY f.company_id IS NOT NULL, c.id
  LOOP
    EXIT WHEN v_n >= greatest(p_limite, 1);
    v_n := v_n + public.fn_fornecedor_publicar_cadastro(r.id)::int;
  END LOOP;
  RETURN jsonb_build_object('simulacao', false, 'publicados', v_n, 'nunca_publicados', (SELECT count(*) FROM public.companies c
    WHERE (c.is_supplier IS TRUE OR c.is_carrier IS TRUE) AND c.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM public.fornecedor_cadastro_publicado f WHERE f.company_id = c.id)));
END;
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_papeis_de_quem_recebe(public.companies)', 'fn_fornecedor_publicar_cadastro(uuid)',
    'fn_fornecedor_cadastro_mudou()', 'fornecedores_publicar_cadastro(integer, boolean)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; o retrato do que já saiu fica):
-- DROP TRIGGER IF EXISTS zz_companies_fornecedor_cadastro_novo ON public.companies;
-- DROP TRIGGER IF EXISTS zz_companies_fornecedor_cadastro_mudou ON public.companies;
-- DROP TRIGGER IF EXISTS zz_company_roles_fornecedor_cadastro ON public.company_roles;
-- DROP FUNCTION IF EXISTS public.fornecedores_publicar_cadastro(integer, boolean), public.fn_fornecedor_cadastro_mudou(),
--   public.fn_fornecedor_publicar_cadastro(uuid), public.fn_papeis_de_quem_recebe(public.companies);
