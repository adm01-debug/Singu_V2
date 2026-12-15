-- Rodízio: tetos por closer e por execução passam a ser ajustáveis pela tela (DD-125, dono 14/12/2026).
--
-- Situação encontrada: o teto por closer já morava em config_regras_negocio
-- (RODIZIO_MAX_POR_CLOSER_POR_ONDA = 100 desde 20261206210200) e rodizio_closer_executar /
-- rodizio_sugerir_distribuicao já liam essa chave. Faltavam três coisas:
--   1. o teto POR EXECUÇÃO (250) estava fixo dentro de cron_rodizio_closer_tick/cron_rodizio_sdr_tick;
--   2. nenhuma tela alterava os números — só UPDATE direto no banco;
--   3. nenhum histórico de quem mudou o quê.
--
-- O que entra aqui:
--   a. chave RODIZIO_MAX_POR_EXECUCAO (250) e descrição honesta das duas chaves;
--   b. tabela rodizio_teto_historico, só de acréscimo (trigger bloqueia UPDATE e DELETE);
--   c. rodizio_teto_alterar_disponivel(): quem pode alterar, por CARGO (admin, gestor ou
--      cargo de coordenador) — não por pessoa;
--   d. rodizio_teto_definir(chave, valor): valida, grava config + histórico e devolve o estado novo;
--   e. os dois ticks de cron passam a ler o teto por execução da tabela (nada fixo no código).

DO $migration$
BEGIN
  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
      ('RODIZIO_MAX_POR_EXECUCAO', '250',
       'Quantos clientes uma execucao do rodizio pode rotacionar. Lido a cada tick do cron.'),
      ('RODIZIO_MAX_POR_CLOSER_POR_ONDA', '100',
       'Teto de clientes novos por closer na mesma onda/execucao. Lido a cada execucao.')
    ON CONFLICT (chave) DO NOTHING;

    UPDATE public.config_regras_negocio
    SET descricao = 'Teto de clientes novos por closer na mesma onda/execucao. Editavel pela tela Acoes do rodizio (DD-125).'
    WHERE chave = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA'
      AND descricao IS DISTINCT FROM 'Teto de clientes novos por closer na mesma onda/execucao. Editavel pela tela Acoes do rodizio (DD-125).';
  END IF;
END;
$migration$;

-- Histórico de alteração dos tetos: só INSERT. O trigger abaixo recusa UPDATE e DELETE para que a
-- trilha nunca seja reescrita, nem por service_role.
CREATE TABLE IF NOT EXISTS public.rodizio_teto_historico (
  id bigserial PRIMARY KEY,
  chave text NOT NULL,
  valor_anterior text,
  valor_novo text NOT NULL,
  alterado_por uuid,
  alterado_por_nome text,
  alterado_em timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.rodizio_teto_historico ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "rodizio_teto_historico_read_authenticated" ON public.rodizio_teto_historico;
CREATE POLICY "rodizio_teto_historico_read_authenticated" ON public.rodizio_teto_historico
  FOR SELECT TO authenticated USING (true);

GRANT SELECT ON public.rodizio_teto_historico TO authenticated;
GRANT SELECT, INSERT ON public.rodizio_teto_historico TO service_role;

CREATE OR REPLACE FUNCTION public.rodizio_teto_historico_so_acrescimo()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  RAISE EXCEPTION 'rodizio_teto_historico e append-only: % nao permitido', TG_OP
    USING ERRCODE = 'restrict_violation';
END;
$function$;

-- Função de trigger não é RPC: sem o REVOKE ela nasce com EXECUTE para PUBLIC
-- (inclui anon) e o fixture functions_authenticated_allowlist do gate de RLS
-- recusa o bloco inteiro.
REVOKE ALL ON FUNCTION public.rodizio_teto_historico_so_acrescimo() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_rodizio_teto_historico_append_only ON public.rodizio_teto_historico;
CREATE TRIGGER trg_rodizio_teto_historico_append_only
  BEFORE UPDATE OR DELETE ON public.rodizio_teto_historico
  FOR EACH ROW EXECUTE FUNCTION public.rodizio_teto_historico_so_acrescimo();

-- Quem altera o teto: admin, gestor (role 'manager'), cargo de coordenador/gestor no cadastro
-- interno ou Diretoria. Cadastro real (26 usuários, 16/12/2026): os cargos existentes são
-- Vendedora, Compradora, Analista Financeiro, Administrativo, Designer, Diretor, entre outros —
-- nenhum diz "coordenador". Sem a Diretoria, só os 2 admins conseguiriam mexer no teto e a regra
-- de cargo seria letra morta. A regra é por CARGO, não por pessoa: sem lista de e-mails.
CREATE OR REPLACE FUNCTION public.fn_rodizio_teto_pode_alterar(p_uid uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_email text;
BEGIN
  IF p_uid IS NULL THEN
    RETURN false;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = p_uid AND ur.role::text IN ('admin', 'manager')
  ) THEN
    RETURN true;
  END IF;

  v_email := lower(btrim(COALESCE(auth.jwt() ->> 'email', '')));
  IF v_email = '' THEN
    RETURN false;
  END IF;

  RETURN EXISTS (
    SELECT 1 FROM public.users u
    WHERE lower(btrim(COALESCE(u.email, ''))) = v_email
      AND COALESCE(u.is_active, true)
      AND (u.cargo ILIKE '%coordenador%' OR u.cargo ILIKE '%gestor%' OR u.cargo ILIKE '%diretor%')
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_rodizio_teto_pode_alterar(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_rodizio_teto_pode_alterar(uuid) TO authenticated, service_role;

-- Lê os dois tetos vigentes (uma linha por chave). SECURITY INVOKER: quem não enxerga a tabela
-- recebe lista vazia, e a tela mostra o estado de erro.
CREATE OR REPLACE FUNCTION public.rodizio_tetos()
RETURNS TABLE (chave text, valor integer, descricao text, updated_at timestamptz)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT c.chave, NULLIF(btrim(c.valor), '')::integer, c.descricao, c.updated_at
  FROM public.config_regras_negocio c
  WHERE c.chave IN ('RODIZIO_MAX_POR_CLOSER_POR_ONDA', 'RODIZIO_MAX_POR_EXECUCAO')
  ORDER BY c.chave;
$function$;

REVOKE ALL ON FUNCTION public.rodizio_tetos() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rodizio_tetos() TO authenticated, service_role;

-- Altera um teto. Regras: só as duas chaves conhecidas; inteiro > 0 e <= 10000; grava histórico
-- com valor anterior, autor e nome. Devolve o estado novo para a tela atualizar sem nova leitura.
CREATE OR REPLACE FUNCTION public.rodizio_teto_definir(p_chave text, p_valor integer)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_email text;
  v_nome text;
  v_anterior text;
BEGIN
  IF NOT public.fn_rodizio_teto_pode_alterar(v_uid) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só admin, gestor, coordenador ou diretoria altera o teto do rodízio');
  END IF;

  IF p_chave NOT IN ('RODIZIO_MAX_POR_CLOSER_POR_ONDA', 'RODIZIO_MAX_POR_EXECUCAO') THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CHAVE_INVALIDA');
  END IF;

  IF p_valor IS NULL OR p_valor <= 0 OR p_valor > 10000 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALOR_INVALIDO',
      'message', 'O teto precisa ser um número inteiro entre 1 e 10000');
  END IF;

  SELECT c.valor INTO v_anterior
  FROM public.config_regras_negocio c WHERE c.chave = p_chave FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CHAVE_AUSENTE');
  END IF;

  UPDATE public.config_regras_negocio
  SET valor = p_valor::text, updated_at = now()
  WHERE chave = p_chave;

  v_email := lower(btrim(COALESCE(auth.jwt() ->> 'email', '')));
  SELECT u.name INTO v_nome FROM public.users u
  WHERE lower(btrim(COALESCE(u.email, ''))) = v_email LIMIT 1;

  INSERT INTO public.rodizio_teto_historico
    (chave, valor_anterior, valor_novo, alterado_por, alterado_por_nome)
  VALUES (p_chave, v_anterior, p_valor::text, v_uid, COALESCE(v_nome, v_email, 'desconhecido'));

  RETURN jsonb_build_object('status', 'success', 'chave', p_chave,
    'valor_anterior', v_anterior, 'valor', p_valor);
END;
$function$;

REVOKE ALL ON FUNCTION public.rodizio_teto_definir(text, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.rodizio_teto_definir(text, integer) TO authenticated, service_role;

-- Os ticks do cron deixam de passar 250 fixo: leem RODIZIO_MAX_POR_EXECUCAO a cada rodada.
-- O resto do corpo é o mesmo de 20261206210000 (trava gravada em rodizio_execucoes).
CREATE OR REPLACE FUNCTION public.cron_rodizio_closer_tick()
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $$
DECLARE
  v_ativo boolean;
  v_trava text;
  v_limit integer;
BEGIN
  v_trava := public.fn_rodizio_trava_motivo(true);
  IF v_trava IS NOT NULL THEN
    INSERT INTO public.rodizio_execucoes
      (tipo, modo, parametros, total_elegiveis, total_rotacionados, finalizado_em, erros)
    VALUES ('CLOSER', 'TRAVADO', jsonb_build_object('origem', 'cron', 'motivo', v_trava), 0, 0, now(),
      jsonb_build_array(jsonb_build_object('motivo', v_trava)));
    RETURN;
  END IF;

  SELECT COALESCE(valor,'false')='true' INTO v_ativo
    FROM public.config_regras_negocio WHERE chave='RODIZIO_CLOSER_ATIVO';
  IF v_ativo THEN
    SELECT COALESCE(NULLIF(btrim(valor), '')::integer, 250) INTO v_limit
      FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_POR_EXECUCAO';
    PERFORM public.rodizio_closer_executar('REAL', COALESCE(v_limit, 250));
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.cron_rodizio_sdr_tick()
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $$
DECLARE
  v_ativo boolean;
  v_trava text;
  v_limit integer;
BEGIN
  v_trava := public.fn_rodizio_trava_motivo(true);
  IF v_trava IS NOT NULL THEN
    INSERT INTO public.rodizio_execucoes
      (tipo, modo, parametros, total_elegiveis, total_rotacionados, finalizado_em, erros)
    VALUES ('SDR', 'TRAVADO', jsonb_build_object('origem', 'cron', 'motivo', v_trava), 0, 0, now(),
      jsonb_build_array(jsonb_build_object('motivo', v_trava)));
    RETURN;
  END IF;

  SELECT COALESCE(valor,'false')='true' INTO v_ativo
    FROM public.config_regras_negocio WHERE chave='RODIZIO_SDR_ATIVO';
  IF v_ativo THEN
    SELECT COALESCE(NULLIF(btrim(valor), '')::integer, 250) INTO v_limit
      FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_POR_EXECUCAO';
    PERFORM public.rodizio_sdr_executar('REAL', COALESCE(v_limit, 250));
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.cron_rodizio_closer_tick() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.cron_rodizio_sdr_tick() FROM PUBLIC, anon, authenticated;