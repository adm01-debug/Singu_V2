-- Allowlist de funções expostas — ver docs/qa/functions-authenticated-allowlist.md.
-- Invariante 1: anon executa EXATAMENTE as RPCs públicas listadas.
-- Invariante 2: authenticated executa, entre as SECURITY DEFINER (que ignoram RLS), EXATAMENTE as
--               RPCs públicas + has_role + as 15 RPCs do frontend
--               com escopo por auth.uid() (20261006130000) + 2 RPCs admin do AI Gateway (20261006140000).
--               Inclui a confirmação manual de sequência e a mesclagem com seus quatro aliases.
--               Funções SECURITY INVOKER rodam sob RLS e não entram aqui.
-- Falha se aparecer função extra ou se alguma da allowlist perder o grant.

BEGIN;

CREATE TEMP TABLE _public_rpc(sig text PRIMARY KEY);
INSERT INTO _public_rpc(sig) VALUES
  ('buyer_add_comment(_token text, _body text, _label text)'),
  ('buyer_toggle_milestone(_token text, _milestone_id uuid, _done boolean, _label text)'),
  ('get_buyer_document_path(_token text, _document_id uuid)'),
  ('get_deal_room_by_token(_token text)'),
  ('get_public_csat_survey(_token uuid)'),
  ('increment_form_view(_slug text)'),
  ('increment_landing_page_view(page_id uuid)'),
  ('increment_magnet_view(_slug text)'),
  ('record_buyer_view(_token text, _label text)'),
  ('submit_public_csat_survey(_token uuid, _score integer, _feedback text)'),
  ('submit_public_form(_slug text, _data jsonb, _utms jsonb, _page_url text, _user_agent text)'),
  ('track_magnet_download(_slug text, _email text, _name text, _utms jsonb)');

CREATE TEMP TABLE _definer_auth(sig text PRIMARY KEY);
INSERT INTO _definer_auth SELECT sig FROM _public_rpc;
-- has_role virou SECURITY INVOKER (20261204120000_rbac_has_role_nao_expoe_papeis):
-- fica na lista apenas para nao regredir caso alguem a torne DEFINER de novo, e continua
-- exigindo EXECUTE para authenticated.
INSERT INTO _definer_auth(sig) VALUES ('has_role(_user_id uuid, _role app_role)');
-- has_role_interno e o DEFINER que as policies usam. A condicao da policy e avaliada
-- com o privilegio de quem consulta, entao authenticated precisa de EXECUTE.
INSERT INTO _definer_auth(sig) VALUES ('has_role_interno(_user_id uuid, _role app_role)');
INSERT INTO _definer_auth(sig) VALUES
  ('cleanup_behavioral_regen_queue(_retention_days integer, _max_attempts integer, _dead_letter_backoff_days integer)'),
  ('compute_account_health(_account_id uuid)'),
  ('compute_attribution(_deal_id text, _model text, _deal_value numeric)'),
  ('compute_revops_kpis(_user_id uuid, _period_start date, _period_end date)'),
  ('cs_renewal_pipeline(_user_id uuid, _days_ahead integer)'),
  ('dismiss_revops_alert(_alert_id uuid)'),
  ('enroll_contact_in_workflow(_workflow_id uuid, _contact_id uuid)'),
  ('evaluate_mql(_contact_id uuid)'),
  ('get_connection_metrics(_connection_id uuid)'),
  ('get_marketing_funnel_stats(_user_id uuid, _start_date date, _end_date date)'),
  ('get_score_explicability(p_contact_id uuid)'),
  ('predict_churn(p_contact_id uuid)'),
  ('move_deal_atomic(p_deal_id uuid, p_new_stage text, p_new_probability integer)'),
  ('publish_mtta_sla_breach_alert(_mtta_minutes integer, _sla_minutes integer)'),
  ('seed_conversation_topics(_user_id uuid)'),
  ('seed_forecast_period(_user_id uuid, _type text)');
-- RPCs criadas depois da 20261006130000 que o frontend chama e que, SEM a entrada aqui,
-- nascem inalcancaveis: SECURITY DEFINER nao roda sob RLS, e sem EXECUTE para authenticated a
-- tela recebe 42501. Cada uma tem o escopo por auth.uid() checado por dentro.
INSERT INTO _definer_auth(sig) VALUES
  ('seed_win_loss_defaults(_user_id uuid)'),
  ('fn_contatos_de_empresa_reprovada_ic()');
-- rodizio_tetos e rodizio_teto_definir (20261216090000) entram abaixo como
-- pg_get_function_identity_arguments devolve, nomes de parametro incluidos. Sem o nome o
-- gate acusa "authenticated executa SECURITY DEFINER fora da allowlist".
INSERT INTO _definer_auth(sig) VALUES
  ('confirm_sequence_manual_step(p_enrollment_id uuid, p_step_id uuid, p_note text)'),
  ('get_ai_gateway_health(_hours integer)'),
  ('get_ai_gateway_partition_stats()');
INSERT INTO _definer_auth(sig) VALUES
  ('merge_records_atomically(p_entity text, p_primary_id uuid, p_secondary_id uuid, p_field_overrides jsonb)'),
  ('merge_companies(p_company_keep uuid, p_company_remove uuid)'),
  ('merge_duplicate_companies(p_keep_id uuid, p_merge_id uuid)'),
  ('merge_contacts(p_keep_contact_id uuid, p_merge_contact_id uuid)'),
  ('merge_duplicate_contacts(p_keep_id uuid, p_merge_id uuid)');
-- Carteira e rodízio (dono, 06/12/2026; migrations 20261206210000..210500): RPCs de escrita que
-- checam auth.uid()/papel por dentro e helpers de RLS que só devolvem dado do próprio chamador.
INSERT INTO _definer_auth(sig) VALUES
  ('rodizio_definir_liberado(p_liberado boolean)'),
  -- Tetos ajustáveis (migration 20261216090000): RPC de leitura (INVOKER, mas com grant a
  -- authenticated), helper de autorização e RPC de escrita. As duas primeiras checam
  -- auth.uid()/papel internamente; todas revogam PUBLIC e anon.
  ('rodizio_tetos()'),
  ('fn_rodizio_teto_pode_alterar(p_uid uuid)'),
  ('rodizio_teto_definir(p_chave text, p_valor integer)'),
  ('fn_usuario_app_id()'),
  ('carteira_proteger(p_customer_id uuid)'),
  ('carteira_desproteger(p_customer_id uuid)'),
  ('fn_pode_ver_reprovadas_ic()'),
  ('fn_eh_inteligencia_comercial()'),
  ('ic_aprovar(p_validacao_id uuid)'),
  ('ic_reprovar(p_validacao_id uuid, p_motivo text)');
-- Telas da carteira (dono, 06/12/2026; migrations 20261206220000..220200): leitura escopada por
-- fn_usuario_app_id() (vendedor) ou papel admin/gestor/IC, e a pesquisa de existência (só veredito).
INSERT INTO _definer_auth(sig) VALUES
  ('carteira_pesquisar_existencia(p_termo text)'),
  ('fn_eh_gestor_ou_admin()'),
  ('carteira_selos(p_company_ids uuid[])'),
  ('carteira_minha_listar(p_busca text, p_filtro text, p_limit integer, p_offset integer)'),
  ('carteira_minhas_vagas()'),
  ('carteira_protecoes_listar(p_incluir_encerradas boolean)'),
  ('ic_fila_listar(p_incluir_decididas boolean)'),
  ('carteira_alertas_listar()');
-- Cliente com problema na Receita (20270101190000): vendedor ve e decide os dele (manter/CNPJ novo);
-- gestor ve todos; sair/devolver so gestor (ou admin com segundo fator). Search_path travado; anon fora.
INSERT INTO _definer_auth(sig) VALUES
  ('carteira_receita_listar(p_pendentes boolean, p_limite integer, p_offset integer)'),
  ('carteira_receita_cnpj_novo(p_customer_id uuid)'),
  ('carteira_receita_decidir(p_customer_id uuid, p_acao text, p_motivo text, p_nova_empresa_id uuid)');
-- Visibilidade por carteira (20261216220000): helper de RLS que devolve só os ids das empresas da
-- carteira do próprio chamador (fn_usuario_app_id()); as policies de companies/contacts precisam dele.
INSERT INTO _definer_auth(sig) VALUES
  ('fn_carteira_minhas_empresas()');
-- 20261226200000: contatos ligados a uma empresa que o chamador enxerga; só nome, cargo, empresa e contato comercial.
INSERT INTO _definer_auth(sig) VALUES ('empresa_contatos_vinculados(p_company_id uuid)');
-- Fila de revisão dos casos duvidosos (20261231121500): a única escrita do usuário; checa por dentro
-- se auth.uid() é admin, gestor ou IC (fn_pode_ver_reprovadas_ic) e só decide caso pendente. As RPCs
-- de leitura (revisao_fila_listar, revisao_fila_contagem) são SECURITY INVOKER e não entram aqui.
INSERT INTO _definer_auth(sig) VALUES
  ('revisao_decidir(p_id uuid, p_decisao text, p_motivo text)');
-- Entrada de leads (20261231220000): distribuir, triar e a lista de vendedores exigem gestor ou admin na primeira linha;
-- lead_contato mostra a quem recebeu o lead só nome, cargo, empresa e contato comercial.
INSERT INTO _definer_auth(sig) VALUES
  ('lead_distribuir(p_lead_id uuid, p_vendedor uuid)'),
  ('lead_triar(p_lead_id uuid, p_destino text, p_motivo text)'),
  ('lead_vendedores()'),
  ('lead_contato(p_lead_id uuid)');
-- Juntar cadastro pendente (20270101170000): as três exigem gestor, ou admin com segundo fator, na primeira linha.
INSERT INTO _definer_auth(sig) VALUES
  ('contato_pendente_parecidos(p_contact_id uuid)'),
  ('contato_juntar_pendente(p_pendente uuid, p_certo uuid, p_motivo text, p_saida_vale boolean, p_saida_motivo text)'),
  ('contato_fusao_desfazer(p_fusao_id uuid)');
-- Fila de revisão que liga o lead (20270101180000): as quatro conferem quem decide a fila na primeira linha.
INSERT INTO _definer_auth(sig) VALUES
  ('revisao_lead_candidatos(p_caso_id uuid)'),
  ('revisao_lead_vincular(p_caso_id uuid, p_escolha uuid, p_motivo text)'),
  ('revisao_lead_nenhum(p_caso_id uuid, p_motivo text)'),
  ('revisao_lead_desfazer(p_caso_id uuid)');
-- Empresas sem carteira (A4-002, 20261221140000_carteira_sem_dono_resumo): so contadores, exige
-- has_role(auth.uid(),'admin') no corpo, search_path travado, EXECUTE so para authenticated/service_role.
-- A irma de escrita, carteira_materializar_empresas(p_limite), fica FORA: e service_role only e roda
-- pela edge carteira-admin.
INSERT INTO _definer_auth(sig) VALUES
  ('carteira_sem_dono_resumo()');
-- Contatos de empresa reprovada pela IC (20261206231000): helpers de RLS que só respondem sim/não
-- se o id informado (empresa ou contato) pertence a empresa reprovada.
INSERT INTO _definer_auth(sig) VALUES
  ('fn_empresa_reprovada_ic(p_company_id uuid)'),
  ('fn_contato_de_empresa_reprovada_ic(p_contact_id uuid)');
-- Compartilhamento de contato (20261212200000): a policy de `user_contacts_link` parou de ler
-- `contacts` por EXISTs e passou a perguntar por esta funcao, que so responde sim/nao se o contato e
-- do auth.uid() do chamador. Ler `contacts` de dentro da policy fechava o ciclo de policies que
-- estourava a profundidade ("infinite recursion") em toda gravacao de dado pessoal.
INSERT INTO _definer_auth(sig) VALUES
  ('fn_sou_dono_do_contato(p_contact_id uuid)');
-- Escolher o colega com quem compartilhar (20261209173000_habilita_compartilhamento_de_contato):
-- `fn_listar_colegas()` e DEFINER de proposito. A policy de `profiles` so deixa o usuario comum ver
-- a propria linha; abrir SELECT em `profiles` para authenticated exporia todas as colunas do GRANT,
-- `email` incluso, porque RLS e por linha e nao por coluna. A funcao devolve APENAS id e nome dos
-- ativos, nunca o proprio chamador, nao recebe argumento e tem search_path fixo. Chamada pelo
-- frontend em src/hooks/useCompartilharContato.ts, entao authenticated precisa de EXECUTE; anon foi
-- revogado na propria migration (REVOKE ALL ... FROM PUBLIC) e e testado acima.
INSERT INTO _definer_auth(sig) VALUES
  ('fn_listar_colegas()');
-- Chave PIX do fornecedor (RB-015, migration 20261207015300): RPCs da ficha que checam auth.uid() e
-- o papel (compras/financeiro) por dentro, e o helper de RLS que só responde sobre o próprio chamador.
INSERT INTO _definer_auth(sig) VALUES
  ('fn_chave_pix_tem_papel(p_papeis text[])'),
  ('chave_pix_cadastrar(p_company_id uuid, p_pix_tipo text, p_pix_chave text, p_favorecido text, p_titular_documento text)'),
  ('chave_pix_registrar_gravacao(p_pix_id uuid, p_plataforma text, p_realizada_em timestamp with time zone, p_gravacao_url text, p_gravacao_arquivo text)'),
  ('chave_pix_validar(p_pix_id uuid)'),
  ('chave_pix_bloquear(p_pix_id uuid, p_motivo text)');
-- Painel do barramento (20261209123000_barramento_painel_rpc): RPCs admin com
-- has_role_interno(auth.uid(),'admin') na primeira linha (SECURITY DEFINER, mas só
-- servem o painel de operação; revogadas de anon). O reenfileirar do painel passou a
-- eventos_painel_reenfileirar em 20261213231500: o kit 0.15.5 usa eventos_reenfileirar para o RPC
-- de service_role, que authenticated NÃO executa. O mesmo com salvar/ativar destino em
-- 20261226190000: o kit 0.23.0 usa eventos_destino_salvar/ativar; os do painel ganharam o prefixo.
INSERT INTO _definer_auth(sig) VALUES
  ('eventos_painel_resumo()'),
  ('eventos_painel_destinos()'),
  ('eventos_painel_fila(p_status text, p_limite integer)'),
  ('eventos_painel_entrada(p_pendentes boolean, p_limite integer)'),
  ('eventos_painel_reenfileirar(p_evento_id uuid, p_destino text)'),
  ('eventos_painel_destino_salvar(p_nome text, p_url text, p_tipos text[], p_segredo_env text, p_ativo boolean, p_max_tentativas integer)'),
  ('eventos_painel_destino_ativar(p_nome text, p_ativo boolean)');

-- Desempenho do vendedor (migration 20261209174600): as 8 tabelas do SalesPro saíram do schema
-- `_dormant` e a escrita delas não passa por `authenticated` (só SELECT). Estas RPCs checam
-- auth.uid() e a ponte salespeople.auth_user_id por dentro; fn_vendas_meu_vendedor é o helper que
-- as policies usam, então authenticated precisa de EXECUTE. As funções de gatilho
-- (fn_sales_historico_estagio, fn_sales_desfecho_e_xp, fn_sales_activities_xp, fn_achievements_xp),
-- o motor de XP (fn_xp_conceder) e os ajudantes de curva ficam fora de propósito: foram revogados
-- de public/anon/authenticated e rodam só como dono.
INSERT INTO _definer_auth(sig) VALUES
  ('fn_vendas_meu_vendedor()'),
  ('fn_vendas_desempenho_painel()'),
  ('fn_vendas_definir_metas_atividade(p_calls integer, p_emails integer, p_meetings integer, p_linkedin integer, p_whatsapp integer)'),
  ('fn_vendas_definir_preferencias(p_sound_enabled boolean, p_sound_volume numeric, p_celebration_sound text, p_notification_sound text)'),
  ('fn_vendas_registrar_desfecho(p_sale uuid, p_outcome text, p_reason text, p_notes text)'),
  ('fn_vendas_registrar_pergunta(p_sale uuid, p_question text)'),
  ('fn_vendas_responder_pergunta(p_id uuid, p_response text)'),
  ('fn_vendas_metricas_categoria_recalcular(p_data date)');
-- Busca semântica (20261212190000_busca_semantica_nao_derruba_o_gate): as três saíram de INVOKER
-- para DEFINER porque a avaliação das policies de `contacts` estourava o limite de profundidade
-- dentro da consulta ("infinite recursion detected in policy"). A fronteira continua no usuário:
-- p_user_id só vale se for auth.uid() (service_role segue passando) e o filtro user_id = p_user_id
-- fica na consulta, então nem authenticated nem service_role leem carteira de outro. O que importa
-- aqui é: anon não executa (testado acima) e o teste de isolamento de busca_semantica.sql prova que
-- passar o p_user_id do dono não devolve linha dele.
INSERT INTO _definer_auth(sig) VALUES
  ('search_contacts_semantic(p_user_id uuid, p_query text, p_limit integer, p_min_similarity real)'),
  ('search_companies_semantic(p_user_id uuid, p_query text, p_limit integer, p_min_similarity real)'),
  ('search_interactions_semantic(p_user_id uuid, p_query text, p_limit integer, p_min_similarity real)');
-- Retenção LGPD fica FORA da allowlist de propósito: apply_retention_policies(p_dry_run boolean)
-- é destrutiva e roda por cron; 20261203120500 a revogou de anon/authenticated e só o
-- service_role executa. Se alguém conceder EXECUTE a authenticated, este teste falha.
-- Stubs legados de ciclo de vida do cliente: `anon` foi revogado em
-- 20261121154000_revoke_anon_exec_stubs_crm.sql e `authenticated` em
-- 20261124143000_revoke_authenticated_exec_stubs_crm.sql. Ficam fora da allowlist de propósito:
-- se voltarem a ter EXECUTE para `authenticated`, este teste falha.
-- Desfazer a exclusão de contato (20261212150000_restore_contact): o Undo do toast destrutivo
-- chama a RPC em src/hooks/useRestoreEntity.ts quando a policy de UPDATE esconde a linha
-- excluída. O corpo trava o escopo em user_id = auth.uid() (negando quando o contato é de outro)
-- e só limpa deleted_at: não copia dado nem recebe argumento fora do id. Revogada de PUBLIC e anon.
INSERT INTO _definer_auth(sig) VALUES
  ('restore_contact(p_contact_id uuid)');

CREATE TEMP TABLE _fn AS
SELECT p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ')' AS sig,
       p.prosecdef,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_exec,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_exec
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.prokind = 'f'
  AND NOT EXISTS (
    SELECT 1 FROM pg_depend d
    WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.deptype = 'e'
  );

DO $$
DECLARE
  extra text;
  missing text;
BEGIN
  SELECT string_agg(sig, ', ' ORDER BY sig) INTO extra
  FROM _fn WHERE anon_exec AND sig NOT IN (SELECT sig FROM _public_rpc);
  IF extra IS NOT NULL THEN
    RAISE EXCEPTION 'anon executa função(ões) fora da allowlist pública: %', extra;
  END IF;

  SELECT string_agg(w.sig, ', ' ORDER BY w.sig) INTO missing
  FROM _public_rpc w WHERE NOT EXISTS (SELECT 1 FROM _fn f WHERE f.sig = w.sig AND f.anon_exec);
  IF missing IS NOT NULL THEN
    RAISE EXCEPTION 'RPC(s) pública(s) sem EXECUTE para anon: %', missing;
  END IF;

  SELECT string_agg(sig, ', ' ORDER BY sig) INTO extra
  FROM _fn WHERE prosecdef AND auth_exec AND sig NOT IN (SELECT sig FROM _definer_auth);
  IF extra IS NOT NULL THEN
    RAISE EXCEPTION 'authenticated executa SECURITY DEFINER fora da allowlist: %', extra;
  END IF;

  SELECT string_agg(w.sig, ', ' ORDER BY w.sig) INTO missing
  FROM _definer_auth w WHERE NOT EXISTS (SELECT 1 FROM _fn f WHERE f.sig = w.sig AND f.auth_exec);
  IF missing IS NOT NULL THEN
    RAISE EXCEPTION 'allowlist declara função(ões) sem EXECUTE para authenticated: %', missing;
  END IF;

  RAISE NOTICE 'OK — anon: % RPCs públicas; authenticated: % assinaturas da allowlist.',
    (SELECT count(*) FROM _public_rpc), (SELECT count(*) FROM _definer_auth);
END $$;

ROLLBACK;
