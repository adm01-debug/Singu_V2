-- Fila de revisão genérica (pedido do dono, 25/12/2026): a equipe aprova ou recusa os casos duvidosos
-- das importações (leads do Bitrix sem vínculo, empresas citadas nas conversas do WhaTicket, nomes de PA
-- "prováveis" etc.). Um caso = uma linha; o `tipo` é livre (snake_case) para outros fluxos usarem a mesma
-- fila sem migration nova.
--
-- O que esta migration faz:
--   1. public.fila_revisao: tipo, chave_origem (única por tipo: a carga é idempotente), origem, payload
--      (proposta + prova + dados de exibição), status pendente/aprovada/recusada, quem decidiu, quando e
--      o motivo (obrigatório na recusa).
--   2. Ninguém apaga: DELETE e TRUNCATE são recusados por gatilho (inclusive service_role/postgres).
--      Decisão é definitiva: linha decidida não muda mais; payload, tipo e chave nunca mudam.
--   3. Leitura só para admin, gestor (manager) e Inteligência Comercial (policy + RPCs de leitura);
--      escrita do usuário só pela RPC revisao_decidir (SECURITY DEFINER, checa o papel). A carga entra
--      pelo script scripts/revisao/carregar_fila_revisao.py (conexão de serviço, INSERT ... ON CONFLICT
--      DO NOTHING).
--   4. APROVAR NÃO GRAVA NADA em contacts/companies/leads: só registra a decisão. Aplicar os aprovados
--      é PR futura, avisada antes no mural aos outros chats do Singu.
-- Papéis: reaproveita public.fn_pode_ver_reprovadas_ic() (20261206210500), que responde exatamente
-- "admin, manager ou inteligencia_comercial" para auth.uid() a partir de public.user_roles.

CREATE TABLE IF NOT EXISTS public.fila_revisao (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tipo text NOT NULL CONSTRAINT fila_revisao_tipo_formato CHECK (tipo ~ '^[a-z][a-z0-9_]{2,62}$'),
  chave_origem text NOT NULL CONSTRAINT fila_revisao_chave_tamanho CHECK (length(btrim(chave_origem)) BETWEEN 1 AND 300),
  origem text NOT NULL CONSTRAINT fila_revisao_origem_tamanho CHECK (length(btrim(origem)) BETWEEN 1 AND 120),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb CONSTRAINT fila_revisao_payload_objeto CHECK (jsonb_typeof(payload) = 'object'),
  status text NOT NULL DEFAULT 'pendente' CONSTRAINT fila_revisao_status_valido CHECK (status IN ('pendente', 'aprovada', 'recusada')),
  decidido_por uuid,
  decidido_em timestamptz,
  motivo text CONSTRAINT fila_revisao_motivo_tamanho CHECK (motivo IS NULL OR length(motivo) <= 1000),
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT fila_revisao_tipo_chave_unica UNIQUE (tipo, chave_origem),
  CONSTRAINT fila_revisao_decisao_coerente CHECK (
    (status = 'pendente' AND decidido_por IS NULL AND decidido_em IS NULL)
    OR (status <> 'pendente' AND decidido_por IS NOT NULL AND decidido_em IS NOT NULL)
  ),
  CONSTRAINT fila_revisao_recusa_com_motivo CHECK (status <> 'recusada' OR length(btrim(COALESCE(motivo, ''))) >= 3)
);

COMMENT ON TABLE public.fila_revisao IS
  'Fila genérica de casos duvidosos para a equipe aprovar ou recusar (dono, 25/12/2026). Aprovar NÃO aplica a proposta: só registra a decisão. Ninguém apaga linha.';
COMMENT ON COLUMN public.fila_revisao.tipo IS
  'Fluxo do caso, em snake_case (ex.: lead_bitrix_vinculo, empresa_conversa_whaticket, pa_nome_padrao).';
COMMENT ON COLUMN public.fila_revisao.chave_origem IS
  'Identificador estável do caso na origem; único por tipo (a carga é idempotente).';
COMMENT ON COLUMN public.fila_revisao.payload IS
  'Objeto: titulo, motivo_revisao (código), motivo_texto, proposta {rótulo: valor}, prova {rótulo: valor}, referencias {company_id, contact_id, ...}.';
COMMENT ON COLUMN public.fila_revisao.motivo IS
  'Motivo da decisão (obrigatório na recusa, opcional na aprovação).';

CREATE INDEX IF NOT EXISTS idx_fila_revisao_pendentes ON public.fila_revisao (tipo, created_at) WHERE status = 'pendente';
CREATE INDEX IF NOT EXISTS idx_fila_revisao_status_tipo ON public.fila_revisao (status, tipo);

-- Gatilho de guarda: sem DELETE/TRUNCATE para ninguém; linha decidida é imutável; só a transição
-- pendente -> aprovada/recusada é aceita, e ela não pode mexer em tipo, chave, origem, payload ou created_at.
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
  IF OLD.status <> 'pendente' THEN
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

REVOKE ALL ON FUNCTION public.fila_revisao_guarda() FROM PUBLIC, anon, authenticated;

-- Só libera a troca de quem já travou a linha por SELECT FOR UPDATE (public.fila_revisao_travar): a coluna é escrita
-- no mesmo comando da decisão, e o estado gravado aqui é o que a transação concorrente lê ao tentar escrever.
CREATE OR REPLACE FUNCTION public.fila_revisao_guarda_trava() RETURNS trigger
  LANGUAGE plpgsql SET search_path TO '' AS $function$
BEGIN
  IF OLD.status = 'pendente' AND NEW.status <> 'pendente' AND NEW.travada THEN
    NEW.travada := false;
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'Caso % só muda por public.revisao_decidir, que trava a linha antes de decidir.', OLD.id
    USING ERRCODE = 'insufficient_privilege';
END;
$function$;

REVOKE ALL ON FUNCTION public.fila_revisao_guarda_trava() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_fila_revisao_guarda_linha ON public.fila_revisao;
CREATE TRIGGER trg_fila_revisao_guarda_linha
  BEFORE UPDATE OR DELETE ON public.fila_revisao
  FOR EACH ROW EXECUTE FUNCTION public.fila_revisao_guarda();
DROP TRIGGER IF EXISTS trg_fila_revisao_sem_truncate ON public.fila_revisao;
CREATE TRIGGER trg_fila_revisao_sem_truncate
  BEFORE TRUNCATE ON public.fila_revisao
  FOR EACH STATEMENT EXECUTE FUNCTION public.fila_revisao_guarda();

-- A trava acima só vê a linha depois da troca, então não impede a segunda transação de escrever por cima do caso que
-- já foi decidido (ela não vê a decisão da primeira, que ainda não fez commit). Quem lê a fila para decidir trava a
-- linha antes; a coluna abaixo guarda essa trava e a linha não aceita troca que não a tenha pedido.
ALTER TABLE public.fila_revisao ADD COLUMN IF NOT EXISTS travada boolean NOT NULL DEFAULT false;
DROP TRIGGER IF EXISTS trg_fila_revisao_travada ON public.fila_revisao;
CREATE TRIGGER trg_fila_revisao_travada
  BEFORE UPDATE ON public.fila_revisao
  FOR EACH ROW WHEN (NOT OLD.travada) EXECUTE FUNCTION public.fila_revisao_guarda_trava();

-- Acesso: usuário só lê (policy por papel); a carga entra por service_role; decidir só pela RPC.
ALTER TABLE public.fila_revisao ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.fila_revisao FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.fila_revisao TO authenticated;
REVOKE ALL ON TABLE public.fila_revisao FROM service_role;
GRANT SELECT, INSERT ON TABLE public.fila_revisao TO service_role;

DROP POLICY IF EXISTS fila_revisao_leitura_por_papel ON public.fila_revisao;
CREATE POLICY fila_revisao_leitura_por_papel ON public.fila_revisao
  FOR SELECT TO authenticated
  USING (public.fn_pode_ver_reprovadas_ic());

-- Lista (INVOKER: a policy acima decide quem vê; quem não tem papel recebe lista vazia).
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
  ORDER BY (f.status = 'pendente') DESC, f.created_at ASC, f.id
  LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

REVOKE ALL ON FUNCTION public.revisao_fila_listar(text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.revisao_fila_listar(text, text, integer, integer) TO authenticated, service_role;

-- Contador por tipo (INVOKER, mesma policy).
CREATE OR REPLACE FUNCTION public.revisao_fila_contagem()
RETURNS TABLE (tipo text, pendentes bigint, aprovadas bigint, recusadas bigint)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT f.tipo,
         count(*) FILTER (WHERE f.status = 'pendente'),
         count(*) FILTER (WHERE f.status = 'aprovada'),
         count(*) FILTER (WHERE f.status = 'recusada')
  FROM public.fila_revisao f
  GROUP BY f.tipo
  ORDER BY f.tipo;
$function$;

REVOKE ALL ON FUNCTION public.revisao_fila_contagem() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.revisao_fila_contagem() TO authenticated, service_role;

-- Decidir (única escrita do usuário). Só admin, gestor ou IC; só caso pendente; recusa exige motivo.
-- NÃO aplica a proposta em contacts/companies/leads: só registra a decisão (aplicação = PR futura).
CREATE OR REPLACE FUNCTION public.revisao_decidir(p_id uuid, p_decisao text, p_motivo text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_status text;
  v_decisao text := lower(btrim(COALESCE(p_decisao, '')));
  v_motivo text := NULLIF(btrim(COALESCE(p_motivo, '')), '');
BEGIN
  IF v_uid IS NULL OR NOT public.fn_pode_ver_reprovadas_ic() THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só admin, gestor ou Inteligência Comercial decidem casos da fila de revisão.');
  END IF;
  IF v_decisao NOT IN ('aprovada', 'recusada') THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'DECISAO_INVALIDA',
      'message', 'Decisão deve ser "aprovada" ou "recusada".');
  END IF;
  IF v_decisao = 'recusada' AND length(COALESCE(v_motivo, '')) < 3 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'MOTIVO_OBRIGATORIO',
      'message', 'Informe o motivo da recusa.');
  END IF;
  IF length(COALESCE(v_motivo, '')) > 1000 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'MOTIVO_LONGO',
      'message', 'O motivo pode ter até 1000 caracteres.');
  END IF;

  SELECT f.status INTO v_status FROM public.fila_revisao f WHERE f.id = p_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_ENCONTRADO', 'message', 'Caso não encontrado.');
  END IF;
  IF v_status <> 'pendente' THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_DECIDIDO',
      'message', 'Este caso já foi decidido por outra pessoa.');
  END IF;

  UPDATE public.fila_revisao
     SET status = v_decisao, decidido_por = v_uid, decidido_em = now(), motivo = v_motivo, travada = true
   WHERE public.fila_revisao.id = p_id;

  RETURN jsonb_build_object('status', 'success', 'decisao', v_decisao);
END;
$function$;

REVOKE ALL ON FUNCTION public.revisao_decidir(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.revisao_decidir(uuid, text, text) TO authenticated, service_role;

-- DOWN MIGRATION (rollback manual; não roda sozinho). Antes de derrubar, guarde as decisões:
-- a tabela não aceita DELETE/TRUNCATE de propósito.
-- BEGIN;
-- DROP FUNCTION IF EXISTS public.revisao_decidir(uuid, text, text);
-- DROP FUNCTION IF EXISTS public.revisao_fila_contagem();
-- DROP FUNCTION IF EXISTS public.revisao_fila_listar(text, text, integer, integer);
-- DROP TABLE IF EXISTS public.fila_revisao;  -- DROP não passa pelo gatilho de TRUNCATE/DELETE
-- DROP FUNCTION IF EXISTS public.fila_revisao_guarda();
-- COMMIT;
