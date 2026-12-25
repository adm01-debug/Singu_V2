-- Reconcilia o ledger com o schema REAL da producao (24/12/2026).
--
-- Diagnostico: 19 migrations da main estavam fora de
-- supabase_migrations.schema_migrations. Cada uma foi reaplicada em producao
-- dentro de transacao revertida (BEGIN / \i arquivo / ROLLBACK): as 19 passam
-- limpas, ou seja, o schema nao contem o que elas criam e o banco ficou
-- atrasado em relacao ao codigo.
--
-- Perda concreta medida antes desta migration:
--   * public.evolution_webhook_dlq NAO EXISTIA, mas
--     supabase/functions/evolution-webhook/dlq.ts grava nela. Toda mensagem
--     WhatsApp que falhasse na gravacao principal era perdida: o enfileiramento
--     falhava com "relation does not exist" e o retry da Evolution desiste.
--   * public.cadastro_triagem NAO EXISTIA.
--   * idx_leads_owner_criado / idx_leads_criador_criado / idx_leads_status_criado
--     NAO EXISTIAM (tela de leads fazia varredura completa).
--   * as RPCs importar_apelidos_bitrix e sync_bitrix_company continuavam
--     expostas sem nenhum chamador (0 dependencias em pg_depend).
--
-- Nota: tres arquivos nasceram com o mesmo version 20261222120000. O ledger tem
-- PRIMARY KEY (version), entao so um deles poderia ser registrado e o db push
-- pularia os outros dois para sempre. Os dois foram renomeados nesta mesma PR
-- (20261222120100_banc083..., 20261222120200_fila_ingestao...); o conteudo dos
-- arquivos nao mudou.
--
-- Esta migration so registra no ledger o que ja esta no repositorio e sera
-- aplicado pelo caminho normal (supabase db push) na mesma execucao: sem ela o
-- push reaplicaria 19 arquivos historicos e o schema divergiria do ledger de
-- novo. ON CONFLICT DO NOTHING mantem idempotencia.

-- Em producao o schema supabase_migrations ja existe (o CLI o cria no link); no
-- banco descartavel do CI o SQL roda sobre um Postgres vazio, e sem esta linha a
-- migration quebrava com "schema supabase_migrations does not exist" e derrubava
-- o job build-and-test em qualquer PR.
CREATE SCHEMA IF NOT EXISTS supabase_migrations;

CREATE TABLE IF NOT EXISTS supabase_migrations.schema_migrations (
    version text PRIMARY KEY,
    statements text[],
    name text,
    created_by text,
    idempotency_key text,
    rollback text
);

INSERT INTO supabase_migrations.schema_migrations (version, name, created_by) VALUES
  ('20261217030000', 'indices_da_tela_de_leads',                        'reconciliacao 24/12/2026'),
  ('20261217180000', 'historico_append_only_remove_policies',           'reconciliacao 24/12/2026'),
  ('20261217190000', 'alinha_estrutura_com_a_producao',                 'reconciliacao 24/12/2026'),
  ('20261217210000', 'cron_sync_product_catalog',                       'reconciliacao 24/12/2026'),
  ('20261217223000', 'admin_le_trilha_de_atividades',                   'reconciliacao 24/12/2026'),
  ('20261221100000', 'remove_rpcs_legadas_bitrix',                      'reconciliacao 24/12/2026'),
  ('20261221130000', 'carteira_materializa_empresas_sem_customer',      'reconciliacao 24/12/2026'),
  ('20261221132000', 'sync_company_type_flags_guarda',                  'reconciliacao 24/12/2026'),
  ('20261221140000', 'carteira_sem_dono_resumo',                        'reconciliacao 24/12/2026'),
  ('20261221183000', 'a4_016_orfaos_user_id',                           'reconciliacao 24/12/2026'),
  ('20261221214000', 'funil_entrada_contatos',                          'reconciliacao 24/12/2026'),
  ('20261221230000', 'atribuicao_touchpoint_landing_page',              'reconciliacao 24/12/2026'),
  ('20261222050000', 'connection_type_sem_bitrix24',                    'reconciliacao 24/12/2026'),
  ('20261222110000', 'mark044_formulario_nutricao',                     'reconciliacao 24/12/2026'),
  ('20261222120000', 'ai_gateway_budget_por_usuario',                   'reconciliacao 24/12/2026'),
  ('20261222120100', 'banc083_alerts_type_check_automation',            'reconciliacao 24/12/2026'),
  ('20261222120200', 'fila_ingestao_evolution_dlq',                     'reconciliacao 24/12/2026'),
  ('20261222150000', 'segu034_policies_particoes_ia',                   'reconciliacao 24/12/2026'),
  ('20261223184000', 'hardening_buckets_mime',                          'reconciliacao 24/12/2026')
ON CONFLICT (version) DO NOTHING;
