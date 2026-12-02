# Reconciliação do ledger de migrations — 2026-12-02

Projeto: `pgxfvjmuubtbowutlide` (confirmado via `get_project_url`).
Base da comparação: `origin/main` em `4530f911`.

## Resultado

| | antes | depois |
|---|---|---|
| arquivos em `supabase/migrations/*.sql` | 1140 | 1140 |
| linhas em `supabase_migrations.schema_migrations` | 769 | 1140 |
| versões no ledger sem arquivo no repo | 0 | 0 |
| versões no repo fora do ledger | **371** | **0** |

Prova de identidade (md5 das versões ordenadas, separadas por vírgula):

- repositório (`origin/main`, 1140 arquivos): `902a09f206696ea48a79231ed9caaad9`
- ledger após a reconciliação (1140 linhas): `902a09f206696ea48a79231ed9caaad9`

As 371 linhas foram inseridas com `version` + `name` tirados do próprio nome do
arquivo (mesmo formato das linhas que já existiam), `statements` nulo — é o que
`supabase migration repair --status applied` faz. Nenhum DDL foi executado nesta
reconciliação. Reversível com
`DELETE FROM supabase_migrations.schema_migrations WHERE version IN (...)`.

Também preenchido o `name` de `20261124120000`, que estava nulo (`create_social_insights`).
Fica uma única divergência cosmética, pré-existente e intencional:
`20261118182753` tem `name = get_activity_overview_direcao` no ledger e
`get_activity_overview` no arquivo — não alterado para evitar churn.

## Por que isso estava quebrado

Nenhum workflow aplica migrations (`grep -rn 'db push\|supabase db' .github/workflows/`
não retorna nada). Migration só chega à produção quando um agente chama
`apply_migration` (que registra no ledger) ou `execute_sql` / o editor SQL do
Supabase (que **não** registra). As 371 vieram desse segundo caminho — ou de
arquivos reconstruídos a posteriori a partir do ledger, como dizem os cabeçalhos
dos `salespro_mig_*`.

Consequência prática antes da reconciliação: um `supabase db push` tentaria
reaplicar 371 migrations, entre elas 33 `UPDATE`, 4 `INSERT`, 1 `DELETE` e
`DROP TABLE` — reexecução de DML em produção. Era isso que travava a esteira.

## Classificação das 371 (evidência: objeto declarado existe na produção?)

O catálogo de produção (432 tabelas, 137 views, 1269 índices, 1506 policies,
442 triggers, 8000 colunas) foi comparado com os objetos declarados pelas
migrations, considerando o estado líquido das 1140 (criação menos remoção).

| classe | qtde | leitura |
|---|---|---|
| `aplicada` — todos os objetos ainda esperados existem | 186 | aplicada |
| `parcial` — parte dos objetos existe | 71 | aplicada com desvio |
| `nao_aplicada` — nenhum objeto existe | 6 | ver fila abaixo |
| `sem_objeto` — só `GRANT`/`REVOKE`/`DROP`/DML | 108 | ver checagens de estado |

Das 108 sem objeto criável, 7 foram confirmadas aplicadas pelo caminho inverso
(o que elas removem está ausente da produção) e 4 têm resíduo (abaixo).

Checagens de estado que confirmam que a onda de hardening `20260719`–`20260722`
(92 migrations, todas fora do ledger) **rodou** na produção:

- materialized views em `public`: 0 · schema `reporting` existe → `materialized_views_to_reporting_schema`
- funções `SECURITY DEFINER` em `public` sem `search_path`: 0 → `security_definer_search_path`
- tabelas em `public` com RLS desligada: 0 → `missing_rls_policies` / `rls_missing_user_tables`
- views de `public` com `security_invoker`: 137/137 (126 gravam `=true`, 11 gravam `=on`; são equivalentes) → `fix_security_definer_views`

## Fila de desvio (o que a produção realmente não tem)

Nada aqui foi corrigido nesta tarefa — a reconciliação não cria nem apaga objeto.
A lista é o que sobrou de divergência real entre repositório e produção.

### Tabelas declaradas e ausentes — 11 de 96
Das 96 tabelas declaradas e ausentes, 85 são as "salespro shell tables" que
`20260321125212_cleanup_drop_salespro_shell_tables_batch3.sql` e irmãs derrubaram
de propósito (e nenhuma é referenciada em `src/`). Sobram 11:

- `data_retention_policies` — retenção LGPD; já é o objeto da PR #440
- `audit_log_default` — partição default de `audit_log`; o particionamento nunca foi aplicado
- `lalamove_drivers`, `lalamove_position_log`, `lalamove_route_cache`, `lalamove_dead_letter`
- `staging_bitrix_companies`, `stg_bcb_sicoob`, `stg_portal_sicoob`, `stg_site_sicoob_pacs`, `stg_pesquisa_singulares`

### Resíduo de migrations de limpeza que não terminaram
- `20260721000033` / `20260721000047` deveriam ter removido índices; 11 ainda existem:
  `idx_activities_created_at`, `idx_client_values_contact`, `idx_company_addresses_cidade_ibge`,
  `idx_company_rfm_scores_segment_id`, `idx_contact_addresses_updated_by`,
  `idx_decision_criteria_contact`, `idx_disc_analysis_history_contact`,
  `idx_disc_analysis_history_user`, `idx_disc_communication_logs_contact`,
  `idx_interactions_usuario_responsavel_id`, `idx_sales_tasks_deleted_by`
- `20260720000004` deveria ter removido a sobrecarga antiga de `public.create_deal`; ela existe
- `20260720000022` deveria ter removido 5 policies duplicadas; elas existem — **sem risco**:
  as cinco são `(SELECT auth.uid()) = user_id` em `contacts`/`deals` para `authenticated`,
  já no formato otimizado; são redundantes, não permissivas

### Triggers declarados e ausentes — 12
`automation_rules:set_updated_at_automation_rules`, `client_values:update_client_values_updated_at`,
`compatibility_settings:update_compatibility_settings_updated_at`,
`contact_cadence:update_contact_cadence_updated_at`,
`contact_preferences:update_contact_preferences_updated_at`,
`contact_relatives:update_contact_relatives_updated_at`,
`decision_criteria:update_decision_criteria_updated_at`,
`health_alert_settings:update_health_alert_settings_updated_at`
— nessas 8 o `updated_at` nunca muda. Além delas:
`deals:tr_validate_deal_stage_transition` (regra de negócio de mudança de etapa não é
aplicada no banco), `contacts:tr_aggregate_nlp_on_contact_change`,
`contacts:tr_contact_family_history_versioning`, `companies:trg_singu_reverse_sync_company_address`.

### Colunas declaradas e ausentes — 16
`companies`: `cnae_principal`, `cnae_principal_desc`, `external_id`, `instagram`, `lat`, `lng`,
`name`, `strategic_roadmap` · `contacts`: `external_id`, `predictive_roadmap`, `rapport_metadata` ·
`interactions`: `nlp_analysis`, `transcription_metadata` · `lead_score_history`: `breakdown` ·
`lead_scores`: `computed_at` · `sequence_enrollments`: `last_step_sent_at`.

`companies.name` é renomeação (a produção usa `nome_crm`), não falta.
`contacts.rapport_metadata` não existe em nenhuma tabela e tem 5 referências em
`src/`/`supabase/functions/` — candidato a quebra real.

### Pendências de hardening medidas direto na produção
- 7 tabelas com RLS ligada e nenhuma policy (nega tudo; `explicit_deny_rls_no_policy_tables` incompleta)
- 12 funções `SECURITY DEFINER` de `public` ainda executáveis por `anon`
- 202 policies ainda usando `auth.uid()` sem `(SELECT auth.uid())` — custo por linha (initplan)
- 254 índices e 166 policies declarados no repositório e ausentes da produção, em tabelas que
  existem. Boa parte é renomeação (a produção tem 1506 policies contra 1100 declaradas),
  então esse bloco exige comparação semântica — definição, não nome — antes de virar correção.

## Como reproduzir / impedir que volte a divergir

`scripts/migration/verify/ledger-sync.mjs` compara os dois lados e sai com 1 em
qualquer divergência. Usa as mesmas variáveis `PG*` dos outros guards de
`scripts/migration/verify/`; sem `PGHOST`, apenas avisa e sai 0.

```
node scripts/migration/verify/ledger-sync.mjs
```

Ainda **não** está ligado no CI: `ci.yml` é regra 8 (workflow) e vai em PR própria.
