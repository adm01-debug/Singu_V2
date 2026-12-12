-- Rodada 50/11 · Invariantes para SECURITY DEFINER em public.*
--   1) search_path travado em TODO DEFINER
--   2) DEFINER exposto a `anon` NUNCA pode usar auth.uid() (padrão inseguro:
--      anon sem JWT resulta em auth.uid() = NULL e escreve linhas órfãs)
--   3) Baseline: 178 DEFINERs (ajuste consciente aqui + docs/qa/security-definer-audit.md)

BEGIN;

DO $$
DECLARE
  r record;
  bad_searchpath text[] := ARRAY[]::text[];
  uses_authuid   text[] := ARRAY[]::text[];
  total int := 0;
BEGIN
  FOR r IN
    SELECT p.oid,
           p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ')' AS sig,
           p.proconfig,
           p.prosrc,
           has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_exec
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prokind = 'f'
      AND p.prosecdef
  LOOP
    total := total + 1;

    IF r.proconfig IS NULL
       OR NOT EXISTS (
         SELECT 1 FROM unnest(r.proconfig) c
         WHERE c ILIKE 'search_path=%'
       ) THEN
      bad_searchpath := bad_searchpath || r.sig;
    END IF;

    IF r.anon_exec AND position('auth.uid()' in r.prosrc) > 0 THEN
      uses_authuid := uses_authuid || r.sig;
    END IF;
  END LOOP;

  IF array_length(bad_searchpath, 1) > 0 THEN
    RAISE EXCEPTION 'DEFINER sem search_path travado: %', bad_searchpath;
  END IF;

  IF array_length(uses_authuid, 1) > 0 THEN
    RAISE EXCEPTION 'DEFINER exposto a anon usando auth.uid() (padrao inseguro): %', uses_authuid;
  END IF;

  -- baseline 167: +23 DEFINERs entram com as migrations de carteira, captura de
  -- contatos, RFM, promo_eventos e chave_pix, +1 com predict_churn (20261209130000),
  -- -1 com a remocao da sobrecarga execute_readonly_query(text, uuid, text)
  -- (20261209170000, que deixa uma unica assinatura) e +1 com
  -- tg_mprl_touch_updated_at (20261207270000, log de reset de senha). Producao medida
  -- em 2026-12-10: 167, +7 com o painel do barramento (20261209123000_barramento_painel_rpc:
  -- eventos_painel_resumo/destinos/fila/entrada, eventos_reenfileirar, eventos_destino_salvar/
  -- ativar -- todos admin-only) = 174 (ver docs/qa/security-definer-audit.md).
  -- +3 com a busca semântica (20261212190000_busca_semantica_nao_derruba_o_gate: as três
  -- search_*_semantic saíram de INVOKER para DEFINER porque a avaliação da policy de `contacts`
  -- estourava o limite de profundidade dentro da consulta). Todas com search_path travado, sem
  -- EXECUTE para anon, e com p_user_id amarrado a auth.uid() na primeira condição do WHERE.
  -- +1 com o compartilhamento de contato (20261212200000_compartilhamento_de_contato_sem_recursao:
  -- fn_sou_dono_do_contato tira o EXISTs em `contacts` de dentro da policy de user_contacts_link,
  -- que fechava o ciclo de policies e derrubava toda gravacao de dado pessoal).
  RAISE NOTICE 'DEFINER total = % (baseline 178).', total;

  IF total <> 178 THEN
    RAISE EXCEPTION 'baseline DEFINER esperado = 178; atual = %. Atualize docs/qa/security-definer-audit.md se intencional.', total;
  END IF;

  RAISE NOTICE 'OK - 178/178 DEFINERs conformes (search_path pinned; nenhum exposto a anon usa auth.uid()).';
END $$;

ROLLBACK;
