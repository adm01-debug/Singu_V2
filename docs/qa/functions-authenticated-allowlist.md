# Allowlist — Funções `public.*` executáveis por `authenticated`

> Rodada 48/10 · Baseline histórico: 33 funções. Toda adição/remoção deve atualizar este documento e o teste `tests/rls/functions_authenticated_allowlist.sql`.
>
> **Atualização 2026-10-06 (banco canônico):** o banco real tem ~1.100 funções executáveis por `authenticated` (SECURITY INVOKER, protegidas por RLS), então o teste deixou de exigir a lista de 33. O invariante verificado agora é: `anon` executa **exatamente** as 12 RPCs públicas abaixo (9 originais + `increment_landing_page_view`, `get_public_csat_survey`, `submit_public_csat_survey`) e, entre as `SECURITY DEFINER`, `authenticated` executa só essas 12 + `has_role` + as 15 RPCs do frontend escopadas por `auth.uid()` (migration `20261006130000`) + `get_ai_gateway_health` e `get_ai_gateway_partition_stats` (admin-only, migration `20261006140000`). Ver `docs/qa/security-definer-audit.md`.

## Regra

### Mesclagem transacional — atualização autorizada em 2026-10-13

A lista autenticada do teste contém 36 assinaturas, incluindo as 12 RPCs públicas. A lista pública permanece inalterada. A migration `20261013033431_merge_records_atomically.sql` acrescenta à lista autenticada somente:

| Assinatura | Validação |
|---|---|
| `merge_records_atomically(text, uuid, uuid, jsonb)` | Exige sessão autenticada, dois registros do mesmo dono, relações com escopo verificável e campos permitidos; dados e auditoria na mesma transação |
| `merge_companies(uuid, uuid)` | Alias legado; delega à operação central |
| `merge_duplicate_companies(uuid, uuid)` | Alias legado; delega à operação central |
| `merge_contacts(uuid, uuid)` | Alias legado; delega à operação central |
| `merge_duplicate_contacts(uuid, uuid)` | Alias legado; delega à operação central |

Todas fixam `search_path = public, pg_temp`. EXECUTE é revogado de PUBLIC, anon e service_role e concedido apenas a authenticated. Os aliases mantêm a validação central de `auth.role()` e `auth.uid()`, sem permitir acesso administrativo a registros de outro dono. `tests/rls/merge_records_atomic.sql` verifica isolamento, aliases, repetição, conflitos e rollback por falha de auditoria. O teste da allowlist continua rejeitando qualquer assinatura adicional e qualquer grant esperado ausente.

### Carteira e rodízio — atualização de 2026-12-06

As migrations `20261206210000` a `20261206210500` (regras do dono de 06/12/2026) acrescentam à lista
autenticada 8 assinaturas `SECURITY DEFINER`, todas sem `EXECUTE` para `anon`:

| Assinatura | Validação |
|---|---|
| `rodizio_definir_liberado(boolean)` | Só admin ou gestor (`user_roles`); liga/desliga `RODIZIO_LIBERADO` |
| `carteira_proteger(uuid)` | Vendedor do `auth.uid()` (ponte `profiles.bitrix_user_id`), só cliente da própria carteira, máx. 20 ativas |
| `carteira_desproteger(uuid)` | Vendedor dono da proteção, ou admin/gestor |
| `ic_aprovar(uuid)` / `ic_reprovar(uuid, text)` | Só Inteligência Comercial ou admin; motivo obrigatório na reprovação |
| `fn_usuario_app_id()` | Helper de RLS: devolve só o `users.id` do próprio chamador |
| `fn_carteira_minhas_empresas()` | Helper de RLS: ids das empresas da carteira do próprio chamador (regra de 06/12/2026) |
| `fn_pode_ver_reprovadas_ic()` / `fn_eh_inteligencia_comercial()` | Helpers de RLS: booleano sobre o papel do próprio chamador |
| `fn_empresa_reprovada_ic(uuid)` / `fn_contato_de_empresa_reprovada_ic(uuid)` | Helpers de RLS (`20261206231000`): só sim/não se a empresa (ou a do contato) está reprovada pela IC |

### Telas da carteira — atualização de 2026-12-06

As migrations `20261206220000` a `20261206220200` acrescentam 8 assinaturas `SECURITY DEFINER` de leitura
(nenhuma com `EXECUTE` para `anon`):

| Assinatura | Validação |
|---|---|
| `carteira_pesquisar_existencia(text)` | `auth.uid()` obrigatório; só veredito (nome/id só da própria carteira); auditoria; 30/10 min |
| `carteira_selos(uuid[])` / `carteira_minha_listar(text, text, integer, integer)` / `carteira_minhas_vagas()` / `carteira_alertas_listar()` | Vendedor: só a própria carteira (`fn_usuario_app_id()`); admin/gestor: todos |
| `carteira_protecoes_listar(boolean)` | Só admin/gestor |
| `ic_fila_listar(boolean)` | Só IC, gestor e admin |
| `fn_eh_gestor_ou_admin()` | Helper: booleano sobre o papel do próprio chamador |

### Fila de revisão dos casos duvidosos — atualização de 2026-12-25

A migration `20261226200000` acrescenta 1 assinatura `SECURITY DEFINER` (sem `EXECUTE` para `anon`):
`empresa_contatos_vinculados(uuid)`, que confere no corpo se quem chama enxerga a empresa.

A migration `20261231121500` acrescenta 1 assinatura `SECURITY DEFINER` (sem `EXECUTE` para `anon`). As
leituras `revisao_fila_listar(text, text, integer, integer)` e `revisao_fila_contagem()` são `SECURITY
INVOKER` e ficam sob a policy de `fila_revisao` (só admin, gestor e IC leem).

| Assinatura | Validação |
|---|---|
| `revisao_decidir(uuid, text, text)` | Só admin, gestor e IC; só caso pendente; recusa exige motivo; não aplica a proposta em outras tabelas |
### Situa??o na Receita ? atualiza??o de 2027-01-01 (E244)

A migration `20270101190000` acrescenta 3 assinaturas `SECURITY DEFINER` com `EXECUTE` para `authenticated` (sem `anon`):

| Assinatura | Valida??o |
|---|---|
| `carteira_receita_listar(boolean, integer, integer)` | O vendedor v? os clientes dele que n?o est?o ativos na Receita; gestor e admin veem todos |
| `carteira_receita_cnpj_novo(uuid)` | S? o vendedor do cliente, gestor ou admin; empresas ativas parecidas, com o nome do vendedor |
| `carteira_receita_decidir(uuid, text, text, uuid)` | Vendedor do cliente ou gestor, com motivo; tirar e devolver s? gestor, ou admin com segundo fator |

As irm?s `fn_carteira_receita_cliente(uuid)` e `carteira_avisar_receita()` ficam com `EXECUTE` s? de `service_role` e n?o entram aqui.


### Entrada de leads — atualização de 2026-12-27

A migration `20261231220000` acrescenta 4 assinaturas `SECURITY DEFINER` (sem `EXECUTE` para `anon`):

| Assinatura | Validação |
|---|---|
| `lead_distribuir(uuid, uuid)` | Só gestor, ou admin com segundo fator; só vendedor ativo; confere a carteira na hora e não tira cliente de quem já o atende |
| `lead_triar(uuid, text, text)` | Só gestor, ou admin com segundo fator; só lead sem vendedor; descartar exige motivo |
| `lead_vendedores()` | Só gestor, ou admin com segundo fator; id e nome de vendedor ativo |
| `lead_contato(uuid)` | Só quem recebeu o lead; só nome, cargo, empresa e contato comercial |

### Chave PIX do fornecedor — atualização de 2026-12-07 (RB-015)

A migration `20261207015300` acrescenta à lista autenticada 5 assinaturas `SECURITY DEFINER`, todas sem
`EXECUTE` para `anon`:

| Assinatura | Validação |
|---|---|
| `chave_pix_cadastrar(uuid, text, text, text, text)` | Só Compras ou Financeiro; empresa fornecedora; titular = CNPJ dela; sem chave CPF |
| `chave_pix_registrar_gravacao(uuid, text, timestamptz, text, text)` | Só Compras; chave em `cadastrada`; link https ou arquivo no bucket privado |
| `chave_pix_validar(uuid)` | Só Financeiro; nem quem cadastrou nem quem registrou a gravação; 24 h cumpridas; toca uma chave |
| `chave_pix_bloquear(uuid, text)` | Só Compras ou Financeiro; motivo obrigatório |
| `fn_chave_pix_tem_papel(text[])` | Helper de RLS: booleano sobre o papel do próprio chamador |

As categorias abaixo conservam o inventário histórico; a lista verificável atual está em `tests/rls/functions_authenticated_allowlist.sql`.

- **Baseline atual**: lista exata de assinaturas autenticadas auditadas no teste. Novas funções nascem sem grant e devem ser explicitamente adicionadas via migração + PR revisado.
- **anon** só recebe `EXECUTE` para as 12 RPCs públicas auditadas.
- **service_role** tem grants explícitos conforme o contrato de cada função; não recebe EXECUTE nas cinco funções de mesclagem.

### Painel do barramento — atualização de 2026-12-09 (migration 20261209123000)

Sete RPCs do painel de operação do barramento são `SECURITY DEFINER` e recebem `EXECUTE` de
`authenticated`, mas **todas** abrem com `has_role_interno(auth.uid(), 'admin')` e recusam com
`42501` quem não é admin; `anon` foi revogado. A tabela lê a fila viva de `eventos_saida`
(credencial de destino nunca sai do banco: `segredo_env` é só o nome da variável).

| Assinatura | Validação |
|---|---|
| `eventos_painel_resumo()` | Admin; contagem por estado da fila |
| `eventos_painel_destinos()` | Admin; destinos cadastrados sem expor segredo |
| `eventos_painel_fila(p_status text, p_limite integer)` | Admin; fila paginada por estado |
| `eventos_painel_entrada(p_pendentes boolean, p_limite integer)` | Admin; entrada recente de eventos |
| `eventos_painel_reenfileirar(p_evento_id uuid, p_destino text)` | Admin; devolve evento morto para a fila (era `eventos_reenfileirar` até 20261213231500) |
| `eventos_painel_destino_salvar(p_nome text, p_url text, p_tipos text[], p_segredo_env text, p_ativo boolean, p_max_tentativas integer)` | Admin; cria/atualiza destino |
| `eventos_painel_destino_ativar(p_nome text, p_ativo boolean)` | Admin; liga/desliga destino |

## Categorias

### 🌐 Endpoints públicos (anon + authenticated) — 9
Callable sem sessão via token/slug; RLS por token dentro da função.

| Função | Papel | Justificativa |
|---|---|---|
| `buyer_add_comment(text, text, text)` | DEFINER | Deal Room: comentário do buyer via share_token |
| `buyer_toggle_milestone(text, uuid, boolean, text)` | DEFINER | Deal Room: marca milestone |
| `get_buyer_document_path(text, uuid)` | INVOKER | Deal Room: resolve path assinado |
| `get_deal_room_by_token(text)` | INVOKER | Deal Room: carrega snapshot público |
| `increment_form_view(text)` | INVOKER | Landing/Form: view counter |
| `increment_magnet_view(text)` | INVOKER | Lead Magnet: view counter |
| `record_buyer_view(text, text)` | INVOKER | Deal Room: telemetria de visita |
| `submit_public_form(text, jsonb, jsonb, text, text)` | DEFINER | Landing: captura de lead |
| `track_magnet_download(text, text, text, jsonb)` | DEFINER | Lead Magnet: download tracking |

### 🔐 Auth helper (authenticated) — 1
| Função | Justificativa |
|---|---|
| `has_role(uuid, app_role)` DEFINER | RBAC central; consumido por RLS policies e hooks front |

### 🔎 Busca full-text (authenticated) — 4
| Função | Consumo |
|---|---|
| `search_companies_unaccent(uuid, text, integer)` | `useGlobalSearch` |
| `search_contacts_unaccent(uuid, text, integer)` | `useGlobalSearch` |
| `search_interactions_unaccent(uuid, text, integer)` | `useGlobalSearch` |
| `search_products_semantic(uuid, text, integer, real)` | `useProductSearch` |

### 📊 Analytics/KPIs por usuário (authenticated) — 7
| Função | Consumo |
|---|---|
| `compute_account_health(uuid)` | Dashboard CS |
| `compute_revops_kpis(uuid, date, date)` | Dashboard RevOps |
| `cs_renewal_pipeline(uuid, integer)` | Renewals |
| `get_connection_metrics(uuid)` | `/admin/conexoes` |
| `get_marketing_funnel_stats(uuid, date, date)` | Marketing dashboard |
| `get_score_explicability(uuid)` | `WhyScoreDrawer` |
| `predict_churn(uuid)` | Previsão de churn do contato (DEFINER: grava em `churn_predictions`; exige `assert_contact_access`) |

### 🧠 Gaps comportamentais (authenticated) — 4
| Função | Consumo |
|---|---|
| `check_relationship_consistency(uuid)` | Ficha360 diagnóstico |
| `get_contact_behavior_gaps(uuid)` | Ficha360 → recomendações |
| `get_contact_framework_gaps(uuid)` | Ficha360 → recomendações |
| `get_contact_life_event_gaps(uuid)` | Ficha360 → recomendações |
| `validate_behavioral_consistency(uuid)` | Ficha360 diagnóstico |

### ⚙️ Mutações de negócio (authenticated) — 5
| Função | Consumo |
|---|---|
| `dismiss_revops_alert(uuid)` | Dashboard RevOps |
| `enroll_contact_in_workflow(uuid, uuid)` | Sequências |
| `confirm_sequence_manual_step(uuid, uuid, text)` | Confirmação manual pelo dono; etapa pendente, evento e avanço na mesma transação |
| `evaluate_mql(uuid)` | Lead scoring |
| `move_deal_atomic(uuid, text, integer)` + overload numeric | Pipeline drag&drop |

### 🌱 Seeds one-shot (authenticated) — 3
| Função | Consumo |
|---|---|
| `seed_conversation_topics(uuid)` | Onboarding |
| `seed_forecast_period(uuid, text)` | Onboarding |
| `seed_lead_score_defaults(uuid)` | Onboarding |

### 🔒 Stubs legados de ciclo de vida do cliente — `authenticated` revogado em 2026-11-24

Existem no banco desde a compat de janeiro (`20260110000001_compat_colunas_producao.sql`). Tiveram
`EXECUTE` revogado de `anon` em `20261121154000_revoke_anon_exec_stubs_crm.sql` e de `authenticated`
em `20261124143000_revoke_authenticated_exec_stubs_crm.sql`: são `SECURITY DEFINER` sem checagem de
papel no corpo, então qualquer usuário logado ativava cliente, registrava compra, qualificava SDR
e transferia carteira direto pela API REST. **Nenhuma** tela, edge function ou tipo gerado do frontend
as invoca; só `service_role` (e o dono) mantêm `EXECUTE`.

| Função | Consumo |
|---|---|
| `ativar_cliente(uuid, integer, text)` | Fluxo legado ERP/CRM; também é chamada pelo trigger `trg_customer_purchases_after_insert`, que roda como `postgres`/`service_role` |
| `inativar_cliente(uuid, text, integer, text)` | Fluxo legado ERP/CRM |
| `registrar_compra(uuid, numeric, text, text)` | Fluxo legado ERP/CRM |
| `sdr_qualificar_cliente(uuid, integer, integer, text, text)` | Fluxo legado ERP/CRM |
| `transferir_cliente(uuid, integer, text, integer, text)` | Fluxo legado ERP/CRM |

### ♻️ Desfazer exclusão de contato — atualização de 2026-12-12
| Assinatura | Validação |
|---|---|
| `restore_contact(p_contact_id uuid)` | `SECURITY DEFINER` com escopo `user_id = auth.uid()` no `UPDATE`: contato de outro dono volta `success=false` em vez de restaurar; só limpa `deleted_at`; revogada de `PUBLIC` e `anon`. Chamada pelo Undo do toast destrutivo (`src/hooks/useRestoreEntity.ts`) quando a policy de `UPDATE` esconde a linha excluída. |

## Governança

1. Nova função em `public.*` **não** recebe `EXECUTE` a `authenticated` por padrão.
2. Para adicionar: (a) atualizar tabela acima; (b) atualizar array em `tests/rls/functions_authenticated_allowlist.sql`; (c) migração com `GRANT EXECUTE ON FUNCTION public.<fn>(<args>) TO authenticated`.
3. Para remover: `REVOKE EXECUTE ... FROM authenticated` + remover dos dois locais acima.
4. Teste automatizado falha se aparecer função fora da allowlist ou se faltar um grant declarado. O total de DEFINERs é verificado separadamente em `tests/rls/security_definer_hardening.sql`.

### Entrada de leads e junção do cadastro pendente — atualização de 2026-12-27

A migration `20270101170000` acrescenta 3 assinaturas `SECURITY DEFINER` (sem `EXECUTE` para `anon`):

| Assinatura | Validação |
|---|---|
| `contato_pendente_parecidos(uuid)` | Só gestor, ou admin com segundo fator; só para cadastro pendente; nome, empresa e vendedor de até 10 parecidos |
| `contato_juntar_pendente(uuid, uuid, text, boolean, text)` | Só gestor, ou admin com segundo fator; só pendente com cadastro conferido; registra o que moveu em `contato_fusoes` |
| `contato_fusao_desfazer(uuid)` | Só gestor, ou admin com segundo fator; devolve o que a junção moveu, uma vez |

A `20270101180000` acrescenta as 4 da revisão que liga o lead:

| Assinatura | Validação |
|---|---|
| `revisao_lead_candidatos(uuid)` | Só quem decide a fila de revisão; nome, empresa ou CNPJ/cidade e vendedor de até 10 candidatos do caso |
| `revisao_lead_vincular(uuid, uuid, text)` | Só quem decide a fila; só caso pendente; guarda o valor anterior em `lead_vinculo_revisao` |
| `revisao_lead_nenhum(uuid, text)` | Só quem decide a fila; exige motivo; o caso continua pendente |
| `revisao_lead_desfazer(uuid)` | Só quem decide a fila; devolve o valor anterior e reabre o caso, uma vez |

