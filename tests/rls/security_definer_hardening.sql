-- Rodada 50/11 · Invariantes para SECURITY DEFINER em public.*
--   1) search_path travado em TODO DEFINER
--   2) DEFINER exposto a `anon` NUNCA pode usar auth.uid() (padrão inseguro:
--      anon sem JWT resulta em auth.uid() = NULL e escreve linhas órfãs)
--   3) Baseline: 195 DEFINERs (ajuste consciente aqui + docs/qa/security-definer-audit.md)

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
  -- tg_mprl_touch_updated_at (20261206270000, log de reset de senha). Producao medida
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
  -- +17 em 2026-12-13: as migrations de 09/12 que entraram na main em 1124ec9/c302115/b76c255
  -- (PRs #662, #694 e #701) nao tinham sido contabilizadas aqui, e o gate parou nelas assim que a
  -- allowlist deixou de falhar antes. Producao medida em 2026-12-13: 167; as 16 pendentes declaram
  -- 28 DEFINERs (167+28 = 195), dos quais o baseline 178 so contava 11 (7 do painel, 3 da busca
  -- semantica, 1 fn_sou_dono_do_contato). Os 17 restantes:
  --   14 do SalesPro (20261209174600_vendas_desempenho_e_historico_do_negocio): as 8 RPCs
  --     fn_vendas_* (checam auth.uid() e a ponte salespeople.auth_user_id por dentro, allowlist de
  --     authenticated), fn_vendas_meu_vendedor() usada pelas policies, fn_vendas_garantir_conta,
  --     o motor fn_xp_conceder e os 4 gatilhos de XP (fn_sales_historico_estagio,
  --     fn_sales_desfecho_e_xp, fn_sales_activities_xp, fn_achievements_xp) -- gatilhos e motor com
  --     EXECUTE revogado de public/anon/authenticated, rodando so como dono.
  --   2 gatilhos do barramento de cadastro (20261209190000_barramento_produtor_cadastro):
  --     trg_companies_eventos_cadastro e trg_contacts_eventos_cadastro, com
  --     REVOKE ALL ... FROM PUBLIC, anon, authenticated nas linhas 249 e 315 da propria migration.
  --   1 fn_listar_colegas() (20261209173000_habilita_compartilhamento_de_contato): DEFINER de
  --     proposito para devolver so id e nome dos colegas sem abrir SELECT em profiles (que exporia
  --     email); REVOKE de PUBLIC e GRANT so para authenticated.
  -- +3 com o kit de eventos 0.15.5 (20261213231500_barramento_kit_0155_despachante): o kit traz
  --   eventos_reprocessar_entrada e eventos_reenviar_janela (service_role) e o seu eventos_reenfileirar
  --   no lugar do homonimo do painel, que volta como eventos_painel_reenfileirar (admin). Medido em
  --   Postgres 16 descartavel: 11 -> 14 DEFINERs no recorte do barramento. 195 + 3 = 198.
  -- +4 em 2026-12-17: o baseline 198 foi medido em 13/12 supondo a producao em 167 DEFINERs.
  --   A producao de hoje ja responde com objetos de migrations que continuam pendentes no ledger
  --   (parado em 20261210213000): restore_contact, rodizio_tetos e eventos_painel_resumo existem no
  --   banco com a versao ainda nao registrada, e as migrations de 12/12 a 16/12 trouxeram DEFINERs
  --   que o comentario acima nao contabilizou. Medido no estado "banco + as 47 pendentes" em
  --   2026-12-17: 202 (mesma contagem antes e depois de aplicar as pendentes, entao o numero vem da
  --   producao, nao de DEFINER novo desta branch).
  -- As duas invariantes acima valem para as 202: search_path travado em todas e nenhuma DEFINER
  -- com EXECUTE para anon usa auth.uid() no corpo.
  -- +1 em 2026-12-16: fn_carteira_minhas_empresas() (20261216220000_carteira_visibilidade_do_vendedor),
  --   helper de RLS da carteira, search_path travado, EXECUTE so para authenticated/service_role.
  -- +2 em 2026-12-21 (A4-002): carteira_materializar_empresas(p_limite) e carteira_sem_dono_resumo().
  --   A primeira e service_role only (REVOKE de public/anon/authenticated) e cria a linha em customers
  --   das empresas ativas que estao fora da carteira; a segunda e somente leitura, com search_path
  --   travado e EXECUTE so para authenticated/service_role (checa has_role(admin) no corpo).
  -- +1 em 2026-12-21 (A4-016): user_id_existente(), trava de user_id (SECURITY DEFINER porque
  --   authenticated nao tem SELECT em auth.users; EXECUTE revogado de public/anon/authenticated).
  -- +1 em 2026-12-22: form_submissions_inscreve_nurturing() (20261222110000_mark044_formulario_nutricao),
  --   trigger AFTER INSERT em form_submissions; search_path = public, pg_temp; EXECUTE revogado de PUBLIC/anon/authenticated.
  -- +1 em 2026-12-22: landing_page_submissions_touchpoint() (20261221230000_atribuicao_touchpoint_landing_page,
  --   MARK-063), trigger de atribuicao, search_path travado, EXECUTE revogado de PUBLIC/anon/authenticated.
  -- +1 em 2026-12-21 (A4-003): verify_mcp_connection(p_token) (20261221173000_corrige_criptografia_conexoes_e_auth_mcp),
  --   autentica o token do MCP contra a tabela de conexoes; search_path travado e EXECUTE revogado de
  --   public/anon/authenticated, concedido so a service_role (as edges chamam com o cliente admin).
  -- +1 em 2026-12-22: check_ai_gateway_budget(text, uuid) (20261222120000_ai_gateway_budget_por_usuario, IA_I-107), teto
  --   diario de IA por usuario; search_path travado e EXECUTE so para service_role.
  -- +2 em 2026-12-22: has_permission(uuid, text) e has_permission(text)
  --   (20261222181000_segu067_has_permission, SEGU-067), usados em policies para nao exigir
  --   leitura direta das tabelas de permissao.
  -- +1 em 2026-12-22: alert_negative_whatsapp_via_bitrix() (20261222200000_bitrix_substitui_alerta_pedido_urgente),
  --   substitui o alerta de pedido urgente que saia pelo Bitrix; trigger em public.interactions, search_path travado.
  -- Baseline medido em 2026-12-24 no banco alvo do gate (producao), que e onde tests/rls/run.sh roda:
  -- 203 DEFINER ja em producao + 6 criados pelas 19 migrations pendentes que o run.sh aplica em
  -- transacao (indices_da_tela_de_leads, alinha_estrutura_com_a_producao, cron_sync_product_catalog,
  -- admin_le_trilha_de_atividades, carteira_sem_dono_resumo, funil_entrada_contatos) + 1 desta branch
  -- (verify_mcp_connection) = 210, medido no run do CI como 209 — a diferenca e a rotina que a
  -- migration pendente substitui em vez de criar.
  -- ATENCAO: medir num replay limpo da outro numero e engana — o replay nao tem as rotinas que so
  -- existem em producao e que este arquivo tambem audita. O numero deste bloco tem de ser contado com
  -- o mesmo comando: select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
  -- where n.nspname='public' and p.prokind='f' and p.prosecdef;  — sobre producao ja com as
  -- migrations pendentes aplicadas. Ver docs/qa/security-definer-audit.md.
  RAISE NOTICE 'DEFINER total = % (baseline 209).', total;

  IF total <> 209 THEN
    RAISE EXCEPTION 'baseline DEFINER esperado = 209; atual = %. Atualize docs/qa/security-definer-audit.md se intencional.', total;
  END IF;

  RAISE NOTICE 'OK - 209/209 DEFINERs conformes (search_path pinned; nenhum exposto a anon usa auth.uid()).';
END $$;

ROLLBACK;
