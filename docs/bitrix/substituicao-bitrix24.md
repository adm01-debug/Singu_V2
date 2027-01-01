# Substituição do Bitrix24 — estado em 29/12/2026

Registro do desligamento, item por item, com a prova de produção ao lado. Atualizado depois do
encerramento da etapa **E182** do plano de 200 etapas (decisão **D52**).

## O que já não existe

| Dependência | Estado | Prova |
|---|---|---|
| Edge functions `bitrix-outbound`, `bitrix24-webhook`, `evolution-bitrix-connector` | Removidas | Nenhuma pasta `bitrix*` em `supabase/functions`; só aparecem em `inventario/estado/edges.json` como históricas |
| Webhooks / chamadas `bitrix24.com` `/rest/` | Nenhuma | Varredura em `src/` e `supabase/` sem chamada de rede real; resta só `docs/arquivo/functions-prod-only/` (arquivo morto) |
| RPCs `importar_apelidos_bitrix`, `sync_bitrix_company` | Removidas | `20261221100000_remove_rpcs_legadas_bitrix.sql` |
| `connection_type = 'bitrix24'` | Fora do CHECK | `20261222050000` (FNC-007) |
| `connection_configs` | Vazia | 0 linhas em produção em 29/12/2026 |
| Cron e triggers do Bitrix | Nenhum | `cron.job` e `pg_trigger` com "bitrix" = 0 |
| `zapp_history.runtime_config` `BITRIX_PORTAL`, `BITRIX_CONNECTOR_ID`, `BITRIX_LINE_ID` | Removidas | `20261229120000_remove_conf_credenciais_bitrix.sql` (PR #1137); nenhum arquivo de código as lia |
| View `v_bitrix_coverage` | Removida | `20261229120000`; substituta `v_cobertura_vinculo_legado` desde `20261225182000`, 0 dependentes |

## O que o nosso sistema passou a fazer no lugar

| Função que era do Bitrix | Substituto | Onde |
|---|---|---|
| Identidade do usuário | `public.users.id` com identidade própria + `handle_new_user()` gravando pelo e-mail do Auth | `20261229130000_identidade_propria_do_usuario_sem_bitrix.sql` |
| Carteira e rodízio do vendedor | `fn_usuario_app_id()` com duas fontes: vínculo legado e ficha ativa casada pelo e-mail | mesma migration (resgate da #1123) |
| Ingestão de ligações | Edge `telefonia-webhook` (HMAC-SHA256, idempotência por `external_id`) gravando em `public.call_logs` | `supabase/functions/telefonia-webhook/` |
| Ficha do contato com o responsável | Card "Origem do cadastro" (vínculo importado + responsável) | `src/components/contact-detail/data-tab/ExtraDataCards.tsx` |
| Indicador de cobertura do vínculo | `v_cobertura_vinculo_legado` | `src/hooks/useQualidadeCadastral.ts` |

## O que fica de propósito

- Colunas `bitrix_*` (`leads`, `contacts`, `companies`, `profiles`, `interactions`, `sync_log`, `users`,
  `grupos_economicos`, `connector_log`) e **todo** o dado importado. São histórico: nenhuma tela nova
  depende delas, mas apagá-las perderia a rastreabilidade da migração.
- `scripts/bitrix/` (24 arquivos Python, one-shot) registrados como gates `manual-bitrix-*` em
  `scripts/automation.config.json`: ficam como registro do que foi importado.
- `get_integration_config(text)` mantém o ramo `bitrix24` por compatibilidade de assinatura; não tem
  chamador no código.

## Como conferir de novo

Em produção (`pgxfvjmuubtbowutlide`):

```sql
SELECT count(*) FROM public.connection_configs WHERE connection_type::text = 'bitrix24';  -- 0
SELECT count(*) FROM cron.job WHERE command ILIKE '%bitrix%';                             -- 0
SELECT count(*) FROM pg_trigger WHERE tgname ILIKE '%bitrix%';                             -- 0
SELECT to_regclass('public.v_bitrix_coverage');                                            -- NULL
SELECT key FROM zapp_history.runtime_config WHERE key ILIKE 'BITRIX%';                      -- 0 linhas
```
