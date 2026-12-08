-- RB-015 · Chave PIX do fornecedor na ficha do Singu (DD-43, DD-120; REGRAS-PAGAMENTO A10 e C3).
--
-- O Singu é o dono da chave PIX do fornecedor e do registro da validação. Reaproveita a tabela
-- public.pix_accounts que já existe (20260319185913; RLS religada em 20261127000000 com a regra
-- "dono do registro da empresa"), vazia e sem uso (inventario/estado/banco.json, 30/11: 0 linhas), e
-- completa o que faltava:
--   * titular = CNPJ do fornecedor (chave de CPF recusada; chave CNPJ tem de ser o próprio CNPJ);
--   * espera de 24 h: toda chave nova (inclusive a troca) só pode ser validada 24 h depois de cadastrada;
--   * videochamada gravada (Google Meet ou vídeo do WhatsApp): link e/ou arquivo no bucket privado
--     fornecedor-gravacoes-pix, quem registrou e quando; sem gravação a chave não vira "validada";
--   * dupla checagem: Compras cadastra e registra a gravação; Financeiro valida; quem cadastrou ou
--     registrou a gravação não valida (A10; DEC-19 proposta);
--   * estados: cadastrada → em_validacao → validada; qualquer um → bloqueada (fim, sem volta);
--   * cada ação toca UMA chave (o legado "PIX - Validacao", N3-219, validava todas com UPDATE sem filtro);
--   * histórico de troca que não se apaga (pix_accounts_historico, gravado por gatilho) e chave que não
--     se apaga nem muda de valor (a troca é uma chave nova);
--   * eventos fornecedor.chave_pix.validada / fornecedor.chave_pix.bloqueada na outbox do Singu
--     (kit promo-tarefas, migration 20261207015200), na mesma transação da mudança, para o Finance
--     manter a cópia fornecedor_chaves_pix (Finance PR #772) e só pagar na cópia validada (trava T1).
--
-- Acesso (K2-02: nada de chave pública nem USING (true)): leitura só para admin, compras e financeiro;
-- escrita só pelas funções abaixo (SECURITY DEFINER com search_path vazio e checagem de papel); anon sem
-- nenhum grant. A policy antiga pix_accounts_owner_access (dono da empresa = vendedor da carteira) sai:
-- vendedor não lê nem grava chave PIX de fornecedor.

-- ---------------------------------------------------------------------------------------------------
-- 0. Papel do usuário logado (compara como texto: os valores novos do enum são da migration anterior)
-- ---------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_chave_pix_tem_papel(p_papeis text[])
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles ur
     WHERE ur.user_id = auth.uid() AND ur.role::text = ANY (p_papeis)
  );
$$;
REVOKE ALL ON FUNCTION public.fn_chave_pix_tem_papel(text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_chave_pix_tem_papel(text[]) TO authenticated, service_role;

-- ---------------------------------------------------------------------------------------------------
-- 1. Colunas e regras da chave
-- ---------------------------------------------------------------------------------------------------
ALTER TABLE public.pix_accounts
  ADD COLUMN IF NOT EXISTS status                  text NOT NULL DEFAULT 'cadastrada',
  ADD COLUMN IF NOT EXISTS titular_documento       text,
  ADD COLUMN IF NOT EXISTS liberada_em             timestamptz,
  ADD COLUMN IF NOT EXISTS gravacao_url            text,
  ADD COLUMN IF NOT EXISTS gravacao_arquivo        text,
  ADD COLUMN IF NOT EXISTS gravacao_plataforma     text,
  ADD COLUMN IF NOT EXISTS gravacao_realizada_em   timestamptz,
  ADD COLUMN IF NOT EXISTS gravacao_registrada_por uuid,
  ADD COLUMN IF NOT EXISTS gravacao_registrada_em  timestamptz,
  ADD COLUMN IF NOT EXISTS validada_por            uuid,
  ADD COLUMN IF NOT EXISTS validada_em             timestamptz,
  ADD COLUMN IF NOT EXISTS bloqueada_por           uuid,
  ADD COLUMN IF NOT EXISTS bloqueada_em            timestamptz,
  ADD COLUMN IF NOT EXISTS motivo_bloqueio         text;

COMMENT ON COLUMN public.pix_accounts.status IS
  'cadastrada → em_validacao (gravação registrada pelo Compras) → validada (Financeiro, após 24 h); bloqueada é final.';
COMMENT ON COLUMN public.pix_accounts.liberada_em IS 'Cadastro + 24 h: antes disso a chave não pode ser validada (A10, C3).';
COMMENT ON COLUMN public.pix_accounts.gravacao_url IS 'Link da videochamada gravada (Google Meet ou vídeo do WhatsApp). Guardado para sempre.';
COMMENT ON COLUMN public.pix_accounts.gravacao_arquivo IS 'Caminho do arquivo no bucket privado fornecedor-gravacoes-pix (<company_id>/...).';

ALTER TABLE public.pix_accounts DROP CONSTRAINT IF EXISTS pix_accounts_status_chk;
ALTER TABLE public.pix_accounts ADD CONSTRAINT pix_accounts_status_chk
  CHECK (status IN ('cadastrada', 'em_validacao', 'validada', 'bloqueada'));

ALTER TABLE public.pix_accounts DROP CONSTRAINT IF EXISTS pix_accounts_titular_cnpj_chk;
ALTER TABLE public.pix_accounts ADD CONSTRAINT pix_accounts_titular_cnpj_chk
  CHECK (titular_documento IS NULL OR titular_documento ~ '^[0-9]{14}$');

ALTER TABLE public.pix_accounts DROP CONSTRAINT IF EXISTS pix_accounts_gravacao_chk;
ALTER TABLE public.pix_accounts ADD CONSTRAINT pix_accounts_gravacao_chk
  CHECK (
    (gravacao_url IS NULL OR gravacao_url ~ '^https://')
    AND (gravacao_plataforma IS NULL OR gravacao_plataforma IN ('google_meet', 'whatsapp_video', 'outro'))
    AND (status NOT IN ('em_validacao', 'validada')
         OR ((gravacao_url IS NOT NULL OR gravacao_arquivo IS NOT NULL)
             AND gravacao_plataforma IS NOT NULL AND gravacao_realizada_em IS NOT NULL
             AND gravacao_registrada_por IS NOT NULL AND gravacao_registrada_em IS NOT NULL))
  );

-- Validada só com tudo: titular, 24 h cumpridas, gravação e validador diferente de quem cadastrou
-- e de quem registrou a gravação. Vale até para service_role (é constraint, não tela).
ALTER TABLE public.pix_accounts DROP CONSTRAINT IF EXISTS pix_accounts_validada_chk;
ALTER TABLE public.pix_accounts ADD CONSTRAINT pix_accounts_validada_chk
  CHECK (
    status <> 'validada'
    OR (titular_documento IS NOT NULL
        AND liberada_em IS NOT NULL
        AND validada_por IS NOT NULL AND validada_em IS NOT NULL
        AND validada_em >= liberada_em
        AND validada_por IS DISTINCT FROM created_by
        AND validada_por IS DISTINCT FROM gravacao_registrada_por)
  );

ALTER TABLE public.pix_accounts DROP CONSTRAINT IF EXISTS pix_accounts_bloqueada_chk;
ALTER TABLE public.pix_accounts ADD CONSTRAINT pix_accounts_bloqueada_chk
  CHECK (
    status <> 'bloqueada'
    OR (NOT is_active AND bloqueada_em IS NOT NULL AND length(btrim(coalesce(motivo_bloqueio, ''))) >= 5)
  );

CREATE INDEX IF NOT EXISTS idx_pix_accounts_status ON public.pix_accounts (company_id, status);

-- Chave não se apaga e não muda de dono, tipo, valor nem titular (trocar = cadastrar outra);
-- bloqueada não volta; validada só pode ser bloqueada.
CREATE OR REPLACE FUNCTION public.trg_pix_accounts_imutavel()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'chave PIX de fornecedor não se apaga (histórico guardado para sempre); bloqueie a chave'
      USING ERRCODE = '42501';
  END IF;
  IF NEW.company_id IS DISTINCT FROM OLD.company_id
     OR NEW.pix_tipo IS DISTINCT FROM OLD.pix_tipo
     OR NEW.pix_chave IS DISTINCT FROM OLD.pix_chave
     OR NEW.titular_documento IS DISTINCT FROM OLD.titular_documento
     OR NEW.created_by IS DISTINCT FROM OLD.created_by
     OR NEW.created_at IS DISTINCT FROM OLD.created_at
     OR NEW.liberada_em IS DISTINCT FROM OLD.liberada_em THEN
    RAISE EXCEPTION 'chave PIX não muda depois de cadastrada; para trocar, cadastre uma chave nova'
      USING ERRCODE = '42501';
  END IF;
  IF OLD.status = 'bloqueada' AND (NEW.status <> 'bloqueada' OR NEW.is_active) THEN
    RAISE EXCEPTION 'chave PIX bloqueada não volta a valer; cadastre uma chave nova' USING ERRCODE = '42501';
  END IF;
  IF OLD.status = 'validada' AND NEW.status NOT IN ('validada', 'bloqueada') THEN
    RAISE EXCEPTION 'chave PIX validada só pode ser bloqueada' USING ERRCODE = '42501';
  END IF;
  -- Gravação registrada fica para sempre.
  IF OLD.gravacao_registrada_em IS NOT NULL
     AND (NEW.gravacao_url IS DISTINCT FROM OLD.gravacao_url
          OR NEW.gravacao_arquivo IS DISTINCT FROM OLD.gravacao_arquivo
          OR NEW.gravacao_registrada_por IS DISTINCT FROM OLD.gravacao_registrada_por
          OR NEW.gravacao_registrada_em IS DISTINCT FROM OLD.gravacao_registrada_em) THEN
    RAISE EXCEPTION 'gravação da videochamada já registrada não se altera' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.trg_pix_accounts_imutavel() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS pix_accounts_imutavel ON public.pix_accounts;
CREATE TRIGGER pix_accounts_imutavel
  BEFORE UPDATE OR DELETE ON public.pix_accounts
  FOR EACH ROW EXECUTE FUNCTION public.trg_pix_accounts_imutavel();

-- ---------------------------------------------------------------------------------------------------
-- 2. Histórico que não se apaga (gatilho: nenhuma mudança de estado escapa, nem por service_role)
-- ---------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.pix_accounts_historico (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pix_account_id  uuid NOT NULL REFERENCES public.pix_accounts (id) ON DELETE RESTRICT,
  company_id      uuid NOT NULL,
  acao            text NOT NULL CHECK (acao IN ('cadastrada', 'gravacao_registrada', 'validada', 'bloqueada')),
  status_anterior text,
  status_novo     text NOT NULL,
  detalhes        jsonb NOT NULL DEFAULT '{}'::jsonb,
  feito_por       uuid,
  feito_em        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_pix_accounts_historico_company
  ON public.pix_accounts_historico (company_id, feito_em DESC);

COMMENT ON TABLE public.pix_accounts_historico IS
  'Histórico das chaves PIX de fornecedor (cadastro, gravação, validação, bloqueio). Só cresce: não se altera nem se apaga.';

CREATE OR REPLACE FUNCTION public.trg_pix_accounts_historico_somente_insere()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  RAISE EXCEPTION 'histórico de chave PIX não se altera nem se apaga' USING ERRCODE = '42501';
END;
$$;
REVOKE ALL ON FUNCTION public.trg_pix_accounts_historico_somente_insere() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS pix_accounts_historico_somente_insere ON public.pix_accounts_historico;
CREATE TRIGGER pix_accounts_historico_somente_insere
  BEFORE UPDATE OR DELETE ON public.pix_accounts_historico
  FOR EACH ROW EXECUTE FUNCTION public.trg_pix_accounts_historico_somente_insere();

-- Evento para a outbox do Singu (kit promo-tarefas). Envelope: ids da Parte 2.5 + dados que o Finance
-- precisa para a cópia fornecedor_chaves_pix (#772): tipo_chave no vocabulário do Finance/Asaas.
CREATE OR REPLACE FUNCTION public.fn_chave_pix_publicar_evento(p_row public.pix_accounts, p_tipo text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_cnpj text;
BEGIN
  SELECT regexp_replace(coalesce(c.cnpj, ''), '\D', '', 'g') INTO v_cnpj
    FROM public.companies c WHERE c.id = p_row.company_id;
  RETURN public.eventos_publicar(
    p_tipo,
    'singu',
    jsonb_build_object(
      'cnpj', v_cnpj,
      'titular_documento', p_row.titular_documento,
      'pix_tipo', p_row.pix_tipo,
      'tipo_chave', CASE p_row.pix_tipo WHEN 'cnpj' THEN 'CNPJ' WHEN 'cpf' THEN 'CPF' WHEN 'email' THEN 'EMAIL'
                                        WHEN 'telefone' THEN 'PHONE' WHEN 'aleatoria' THEN 'EVP' END,
      'chave_pix', p_row.pix_chave,
      'favorecido', p_row.pix_favorecido,
      'status', p_row.status,
      'cadastrada_em', p_row.created_at,
      'cadastrada_por', p_row.created_by,
      'liberada_em', p_row.liberada_em,
      'video_validacao_ref', coalesce(p_row.gravacao_url, p_row.gravacao_arquivo),
      'gravacao_url', p_row.gravacao_url,
      'gravacao_arquivo', p_row.gravacao_arquivo,
      'gravacao_plataforma', p_row.gravacao_plataforma,
      'gravacao_realizada_em', p_row.gravacao_realizada_em,
      'gravacao_registrada_por', p_row.gravacao_registrada_por,
      'validada_por', p_row.validada_por,
      'validada_em', p_row.validada_em,
      'bloqueada_por', p_row.bloqueada_por,
      'bloqueada_em', p_row.bloqueada_em,
      'motivo_bloqueio', p_row.motivo_bloqueio
    ),
    jsonb_build_object('singu_fornecedor_id', p_row.company_id::text, 'singu_chave_pix_id', p_row.id::text),
    'chave_pix:' || p_row.id::text || ':' || split_part(p_tipo, '.', 3)
  );
END;
$$;
REVOKE ALL ON FUNCTION public.fn_chave_pix_publicar_evento(public.pix_accounts, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_chave_pix_publicar_evento(public.pix_accounts, text) TO service_role;

CREATE OR REPLACE FUNCTION public.trg_pix_accounts_historico_e_eventos()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_acao text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    v_acao := 'cadastrada';
  ELSIF NEW.status IS DISTINCT FROM OLD.status THEN
    v_acao := CASE NEW.status WHEN 'em_validacao' THEN 'gravacao_registrada' ELSE NEW.status END;
  ELSE
    RETURN NEW;
  END IF;

  INSERT INTO public.pix_accounts_historico
    (pix_account_id, company_id, acao, status_anterior, status_novo, detalhes, feito_por)
  VALUES (
    NEW.id, NEW.company_id, v_acao,
    CASE WHEN TG_OP = 'UPDATE' THEN OLD.status END,
    NEW.status,
    jsonb_strip_nulls(jsonb_build_object(
      'pix_tipo', NEW.pix_tipo, 'pix_chave', NEW.pix_chave, 'titular_documento', NEW.titular_documento,
      'liberada_em', NEW.liberada_em,
      'gravacao_url', CASE WHEN v_acao = 'gravacao_registrada' THEN NEW.gravacao_url END,
      'gravacao_arquivo', CASE WHEN v_acao = 'gravacao_registrada' THEN NEW.gravacao_arquivo END,
      'gravacao_plataforma', CASE WHEN v_acao = 'gravacao_registrada' THEN NEW.gravacao_plataforma END,
      'motivo', CASE WHEN v_acao = 'bloqueada' THEN NEW.motivo_bloqueio END
    )),
    auth.uid()
  );

  IF v_acao = 'validada' THEN
    PERFORM public.fn_chave_pix_publicar_evento(NEW, 'fornecedor.chave_pix.validada');
  ELSIF v_acao = 'bloqueada' THEN
    PERFORM public.fn_chave_pix_publicar_evento(NEW, 'fornecedor.chave_pix.bloqueada');
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.trg_pix_accounts_historico_e_eventos() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS pix_accounts_historico_e_eventos ON public.pix_accounts;
CREATE TRIGGER pix_accounts_historico_e_eventos
  AFTER INSERT OR UPDATE ON public.pix_accounts
  FOR EACH ROW EXECUTE FUNCTION public.trg_pix_accounts_historico_e_eventos();

-- ---------------------------------------------------------------------------------------------------
-- 3. GRANT + RLS + policy (pix_accounts, histórico, view antiga)
-- ---------------------------------------------------------------------------------------------------
ALTER TABLE public.pix_accounts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.pix_accounts FROM anon, authenticated;
GRANT SELECT ON public.pix_accounts TO authenticated;
GRANT ALL ON public.pix_accounts TO service_role;
DROP POLICY IF EXISTS pix_accounts_owner_access ON public.pix_accounts;
DROP POLICY IF EXISTS pix_accounts_leitura_papeis ON public.pix_accounts;
CREATE POLICY pix_accounts_leitura_papeis ON public.pix_accounts
  FOR SELECT TO authenticated
  USING ((SELECT public.fn_chave_pix_tem_papel(ARRAY['admin', 'compras', 'financeiro'])));
DROP POLICY IF EXISTS service_role_full_pix_accounts ON public.pix_accounts;
CREATE POLICY service_role_full_pix_accounts ON public.pix_accounts
  FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.pix_accounts_historico ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.pix_accounts_historico FROM anon, authenticated;
GRANT SELECT ON public.pix_accounts_historico TO authenticated;
GRANT SELECT, INSERT ON public.pix_accounts_historico TO service_role;
DROP POLICY IF EXISTS pix_accounts_historico_leitura_papeis ON public.pix_accounts_historico;
CREATE POLICY pix_accounts_historico_leitura_papeis ON public.pix_accounts_historico
  FOR SELECT TO authenticated
  USING ((SELECT public.fn_chave_pix_tem_papel(ARRAY['admin', 'compras', 'financeiro'])));
DROP POLICY IF EXISTS pix_accounts_historico_service_role ON public.pix_accounts_historico;
CREATE POLICY pix_accounts_historico_service_role ON public.pix_accounts_historico
  FOR ALL TO service_role USING (true) WITH CHECK (true);

-- A view antiga (20260319185913) lia a tabela com os privilégios do dono: passa a respeitar o RLS acima.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_class WHERE oid = to_regclass('public.vw_pix_accounts') AND relkind = 'v') THEN
    EXECUTE 'ALTER VIEW public.vw_pix_accounts SET (security_invoker = true)';
    EXECUTE 'REVOKE ALL ON public.vw_pix_accounts FROM anon';
  END IF;
END $$;

-- ---------------------------------------------------------------------------------------------------
-- 4. Gravações: bucket privado; Compras envia; admin/compras/financeiro leem; ninguém troca nem apaga
-- ---------------------------------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit)
VALUES ('fornecedor-gravacoes-pix', 'fornecedor-gravacoes-pix', false, 524288000)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS fornecedor_gravacoes_pix_leitura ON storage.objects;
CREATE POLICY fornecedor_gravacoes_pix_leitura ON storage.objects
  FOR SELECT TO authenticated
  USING (bucket_id = 'fornecedor-gravacoes-pix'
         AND (SELECT public.fn_chave_pix_tem_papel(ARRAY['admin', 'compras', 'financeiro'])));
DROP POLICY IF EXISTS fornecedor_gravacoes_pix_envio ON storage.objects;
CREATE POLICY fornecedor_gravacoes_pix_envio ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'fornecedor-gravacoes-pix'
              AND (SELECT public.fn_chave_pix_tem_papel(ARRAY['compras'])));
-- Sem policy de UPDATE/DELETE: a gravação fica guardada para sempre.

-- ---------------------------------------------------------------------------------------------------
-- 5. Funções da tela (uma chave por chamada)
-- ---------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.chave_pix_cadastrar(
  p_company_id uuid,
  p_pix_tipo text,
  p_pix_chave text,
  p_favorecido text,
  p_titular_documento text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_cnpj    text;
  v_titular text := regexp_replace(coalesce(p_titular_documento, ''), '\D', '', 'g');
  v_chave   text := btrim(coalesce(p_pix_chave, ''));
  v_id      uuid;
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['compras', 'financeiro']) THEN
    RAISE EXCEPTION 'só Compras ou Financeiro cadastram chave PIX de fornecedor' USING ERRCODE = '42501';
  END IF;

  SELECT regexp_replace(coalesce(c.cnpj, ''), '\D', '', 'g') INTO v_cnpj
    FROM public.companies c
   WHERE c.id = p_company_id
     AND (coalesce(c.is_supplier, false)
          OR EXISTS (SELECT 1 FROM public.suppliers s WHERE s.company_id = c.id));
  IF NOT FOUND THEN
    RAISE EXCEPTION 'empresa não encontrada ou não é fornecedor' USING ERRCODE = 'P0002';
  END IF;
  IF v_cnpj !~ '^[0-9]{14}$' THEN
    RAISE EXCEPTION 'fornecedor sem CNPJ válido na ficha: corrija o CNPJ antes de cadastrar a chave'
      USING ERRCODE = '22023';
  END IF;
  IF v_titular <> v_cnpj THEN
    RAISE EXCEPTION 'o titular da chave tem de ser o CNPJ do fornecedor (%)', v_cnpj USING ERRCODE = '22023';
  END IF;

  CASE p_pix_tipo
    WHEN 'cnpj' THEN
      v_chave := regexp_replace(v_chave, '\D', '', 'g');
      IF v_chave <> v_cnpj THEN
        RAISE EXCEPTION 'chave do tipo CNPJ tem de ser o CNPJ do próprio fornecedor' USING ERRCODE = '22023';
      END IF;
    WHEN 'email' THEN
      v_chave := lower(v_chave);
      IF v_chave !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
        RAISE EXCEPTION 'e-mail inválido' USING ERRCODE = '22023';
      END IF;
    WHEN 'telefone' THEN
      v_chave := '+' || regexp_replace(v_chave, '\D', '', 'g');
      IF v_chave !~ '^\+[0-9]{12,13}$' THEN
        RAISE EXCEPTION 'telefone inválido: use DDI + DDD + número (ex.: +5511999998888)' USING ERRCODE = '22023';
      END IF;
    WHEN 'aleatoria' THEN
      v_chave := lower(v_chave);
      IF v_chave !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        RAISE EXCEPTION 'chave aleatória inválida' USING ERRCODE = '22023';
      END IF;
    WHEN 'cpf' THEN
      RAISE EXCEPTION 'chave CPF não é aceita: o titular tem de ser o CNPJ do fornecedor' USING ERRCODE = '22023';
    ELSE
      RAISE EXCEPTION 'tipo de chave inválido' USING ERRCODE = '22023';
  END CASE;

  BEGIN
    INSERT INTO public.pix_accounts
      (company_id, pix_tipo, pix_chave, pix_favorecido, titular_documento, status, liberada_em,
       is_active, created_by, updated_by)
    VALUES
      (p_company_id, p_pix_tipo, v_chave, nullif(btrim(coalesce(p_favorecido, '')), ''), v_titular,
       'cadastrada', now() + interval '24 hours', true, auth.uid(), auth.uid())
    RETURNING id INTO v_id;
  EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'esta chave já está cadastrada e ativa para o fornecedor' USING ERRCODE = '23505';
  END;
  RETURN v_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.chave_pix_registrar_gravacao(
  p_pix_id uuid,
  p_plataforma text,
  p_realizada_em timestamptz,
  p_gravacao_url text DEFAULT NULL,
  p_gravacao_arquivo text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_row  public.pix_accounts;
  v_url  text := nullif(btrim(coalesce(p_gravacao_url, '')), '');
  v_arq  text := nullif(btrim(coalesce(p_gravacao_arquivo, '')), '');
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['compras']) THEN
    RAISE EXCEPTION 'só o Compras registra a gravação da videochamada' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_row FROM public.pix_accounts WHERE id = p_pix_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'chave PIX não encontrada' USING ERRCODE = 'P0002';
  END IF;
  IF v_row.status <> 'cadastrada' THEN
    RAISE EXCEPTION 'a gravação só é registrada em chave recém-cadastrada (estado atual: %)', v_row.status
      USING ERRCODE = '55000';
  END IF;
  IF v_url IS NULL AND v_arq IS NULL THEN
    RAISE EXCEPTION 'informe o link ou o arquivo da videochamada gravada' USING ERRCODE = '22023';
  END IF;
  IF v_url IS NOT NULL AND v_url !~ '^https://' THEN
    RAISE EXCEPTION 'o link da gravação tem de começar com https://' USING ERRCODE = '22023';
  END IF;
  IF v_arq IS NOT NULL THEN
    IF split_part(v_arq, '/', 1) <> v_row.company_id::text THEN
      RAISE EXCEPTION 'o arquivo da gravação tem de estar na pasta do fornecedor' USING ERRCODE = '22023';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM storage.objects o
                    WHERE o.bucket_id = 'fornecedor-gravacoes-pix' AND o.name = v_arq) THEN
      RAISE EXCEPTION 'arquivo da gravação não encontrado no armazenamento' USING ERRCODE = 'P0002';
    END IF;
  END IF;
  IF p_plataforma IS NULL OR p_plataforma NOT IN ('google_meet', 'whatsapp_video', 'outro') THEN
    RAISE EXCEPTION 'plataforma da videochamada inválida' USING ERRCODE = '22023';
  END IF;
  -- A videochamada valida ESTA chave: não pode ser de antes do cadastro (folga de 1 dia para o caso de
  -- a chamada ter acontecido e a chave ter sido digitada logo depois) nem do futuro.
  IF p_realizada_em IS NULL OR p_realizada_em > now() OR p_realizada_em < v_row.created_at - interval '1 day' THEN
    RAISE EXCEPTION 'data da videochamada inválida: entre a véspera do cadastro e agora' USING ERRCODE = '22023';
  END IF;

  UPDATE public.pix_accounts
     SET status = 'em_validacao',
         gravacao_url = v_url,
         gravacao_arquivo = v_arq,
         gravacao_plataforma = p_plataforma,
         gravacao_realizada_em = p_realizada_em,
         gravacao_registrada_por = auth.uid(),
         gravacao_registrada_em = now(),
         updated_by = auth.uid()
   WHERE id = p_pix_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.chave_pix_validar(p_pix_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_row public.pix_accounts;
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['financeiro']) THEN
    RAISE EXCEPTION 'só o Financeiro valida chave PIX de fornecedor' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_row FROM public.pix_accounts WHERE id = p_pix_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'chave PIX não encontrada' USING ERRCODE = 'P0002';
  END IF;
  IF v_row.status <> 'em_validacao' THEN
    RAISE EXCEPTION 'só valida chave com a gravação da videochamada registrada (estado atual: %)', v_row.status
      USING ERRCODE = '55000';
  END IF;
  IF auth.uid() = v_row.created_by OR auth.uid() = v_row.gravacao_registrada_por THEN
    RAISE EXCEPTION 'quem cadastrou a chave ou registrou a gravação não pode validá-la (dupla checagem)'
      USING ERRCODE = '42501';
  END IF;
  IF now() < v_row.liberada_em THEN
    RAISE EXCEPTION 'chave em espera de 24 h: pode ser validada a partir de %', v_row.liberada_em
      USING ERRCODE = '55000';
  END IF;

  -- WHERE id = p_pix_id: valida esta chave e nenhuma outra (defeito do legado N3-219).
  UPDATE public.pix_accounts
     SET status = 'validada', validada_por = auth.uid(), validada_em = now(), updated_by = auth.uid()
   WHERE id = p_pix_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.chave_pix_bloquear(p_pix_id uuid, p_motivo text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_row    public.pix_accounts;
  v_motivo text := btrim(coalesce(p_motivo, ''));
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['compras', 'financeiro']) THEN
    RAISE EXCEPTION 'só Compras ou Financeiro bloqueiam chave PIX de fornecedor' USING ERRCODE = '42501';
  END IF;
  IF length(v_motivo) < 5 THEN
    RAISE EXCEPTION 'informe o motivo do bloqueio' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_row FROM public.pix_accounts WHERE id = p_pix_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'chave PIX não encontrada' USING ERRCODE = 'P0002';
  END IF;
  IF v_row.status = 'bloqueada' THEN
    RAISE EXCEPTION 'chave já bloqueada' USING ERRCODE = '55000';
  END IF;

  UPDATE public.pix_accounts
     SET status = 'bloqueada', is_active = false, bloqueada_por = auth.uid(), bloqueada_em = now(),
         motivo_bloqueio = v_motivo, updated_by = auth.uid()
   WHERE id = p_pix_id;
END;
$$;

-- Leitura da ficha (SECURITY INVOKER: o RLS acima decide quem vê).
CREATE OR REPLACE FUNCTION public.chave_pix_listar(p_company_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT jsonb_build_object(
    'pode_ler', public.fn_chave_pix_tem_papel(ARRAY['admin', 'compras', 'financeiro']),
    'pode_cadastrar', public.fn_chave_pix_tem_papel(ARRAY['compras', 'financeiro']),
    'pode_registrar_gravacao', public.fn_chave_pix_tem_papel(ARRAY['compras']),
    'pode_validar', public.fn_chave_pix_tem_papel(ARRAY['financeiro']),
    'usuario_id', auth.uid(),
    'agora', now(),
    'chaves', coalesce((
      SELECT jsonb_agg(to_jsonb(p) ORDER BY p.created_at DESC)
        FROM public.pix_accounts p WHERE p.company_id = p_company_id), '[]'::jsonb),
    'historico', coalesce((
      SELECT jsonb_agg(to_jsonb(h) ORDER BY h.feito_em DESC, h.id DESC)
        FROM public.pix_accounts_historico h WHERE h.company_id = p_company_id), '[]'::jsonb)
  );
$$;

DO $$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY[
    'public.chave_pix_cadastrar(uuid, text, text, text, text)',
    'public.chave_pix_registrar_gravacao(uuid, text, timestamptz, text, text)',
    'public.chave_pix_validar(uuid)',
    'public.chave_pix_bloquear(uuid, text)',
    'public.chave_pix_listar(uuid)'
  ] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END LOOP;
END $$;

-- DOWN MIGRATION (rollback manual; não roda sozinho — o histórico é para sempre, então desfazer
-- não apaga dado: só tira as regras novas)
--   DROP FUNCTION IF EXISTS public.chave_pix_listar(uuid);
--   DROP FUNCTION IF EXISTS public.chave_pix_bloquear(uuid, text);
--   DROP FUNCTION IF EXISTS public.chave_pix_validar(uuid);
--   DROP FUNCTION IF EXISTS public.chave_pix_registrar_gravacao(uuid, text, timestamptz, text, text);
--   DROP FUNCTION IF EXISTS public.chave_pix_cadastrar(uuid, text, text, text, text);
--   DROP POLICY IF EXISTS fornecedor_gravacoes_pix_envio ON storage.objects;
--   DROP POLICY IF EXISTS fornecedor_gravacoes_pix_leitura ON storage.objects;
--   DROP TRIGGER IF EXISTS pix_accounts_historico_e_eventos ON public.pix_accounts;
--   DROP TRIGGER IF EXISTS pix_accounts_imutavel ON public.pix_accounts;
--   DROP POLICY IF EXISTS pix_accounts_leitura_papeis ON public.pix_accounts;
--   (recriar pix_accounts_owner_access como em 20261127000000_legado_dormant_reativado.sql:136-140)
--   As colunas novas e pix_accounts_historico ficam (guardam o histórico).
