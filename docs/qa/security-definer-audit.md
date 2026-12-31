# Auditoria SECURITY DEFINER — Rodada 01/11

> Objetivo: confirmar que **toda** função `SECURITY DEFINER` em `public.*` (a) trava `search_path`; e que nenhum DEFINER **exposto a `anon`** lê `auth.uid()` — combinação perigosa: `anon` sem JWT resulta em `auth.uid() = NULL` e o DEFINER escreve linhas órfãs ou cross-tenant.

<<<<<<< HEAD
## Baseline atual — 232 DEFINERs (195 em 2026-12-13, +3 kit de eventos 0.15.5, +4 em 2026-12-17, +1 carteira em 2026-12-16, +1 atribuição de landing page em 2026-12-22, +1 nutrição do formulário em 2026-12-22, +2 A4-002 em 2026-12-21, +1 A4-016 em 2026-12-21, +1 teto de IA por usuário em 2026-12-22, +1 fila de revisão em 2026-12-25: `revisao_decidir(uuid, text, text)`, +1 `verify_mcp_connection` em 2026-12-26, +9 kit de eventos 0.23.0 e painel em 2026-12-26, +8 papéis, vínculos e CNPJ único em 2026-12-26, +5 entrada de leads em 2026-12-27)

Os +5 de 2026-12-27 (`20261231220000`):

- `lead_distribuir(uuid, uuid)`, `lead_triar(uuid, text, text)` e `lead_vendedores()`: fila de leads do gestor. A primeira
  linha recusa quem não é gestor nem admin com segundo fator. `EXECUTE` para `authenticated`, sem `anon`.
- `lead_contato(uuid)`: o contato do lead, para quem o recebeu: só nome, cargo, empresa, telefone e e-mail comerciais. É a
  única porta que o lead abre; a linha do contato segue fechada. `EXECUTE` para `authenticated`, sem `anon`.
- `fn_lead_acao_do_vendedor()`: gatilho de `leads` que registra a ação do vendedor em `lead_entradas`, onde ninguém escreve
  pela API. Sem `EXECUTE` para `anon`/`authenticated`.

Os +8 de 2026-12-26:

- `empresa_contatos_vinculados(uuid)` (`20261226200000`): contatos ligados a uma empresa. Confere no corpo se quem chama
  enxerga a empresa e devolve só nome, cargo, empresa, telefone e e-mail comerciais. `EXECUTE` para `authenticated`, sem `anon`.
- `validate_entity_relationship()` e `fn_entity_relationships_um_principal()` (`20261226200000`): gatilhos de
  `entity_relationships`; conferem existência das pontas e mantêm um só principal. Sem `EXECUTE` para `anon`/`authenticated`.
- `trg_fn_sync_company_supplier()` e `trg_fn_sync_company_carrier()` (`20261226200000`): criam a ficha quando a empresa
  ganha o papel. Quem pode mudar a empresa é a RLS de `companies`. Sem `EXECUTE` para `anon`/`authenticated`.
- `fn_companies_cnpj_unico()` (`20261231210500`): gatilho da trava. DEFINER porque precisa enxergar o CNPJ de outra
  carteira para recusar; a mensagem não diz de quem é. Sem `EXECUTE` para `anon`/`authenticated`.
- `empresa_juntar_duplicada(uuid, uuid, text, uuid)` e `empresa_fusao_desfazer(uuid)` (`20261231210500`): `EXECUTE` só
  para `service_role`; pela tela, só acontecem quando admin, gestor ou IC aprova o caso em `revisao_decidir`.
||||||| 5a87a3c59
## Baseline atual — 210 DEFINERs (195 em 2026-12-13, +3 kit de eventos 0.15.5, +4 em 2026-12-17, +1 carteira em 2026-12-16, +1 atribuição de landing page em 2026-12-22, +1 nutrição do formulário em 2026-12-22, +2 A4-002 em 2026-12-21, +1 A4-016 em 2026-12-21, +1 teto de IA por usuário em 2026-12-22, +1 fila de revisão em 2026-12-25: `revisao_decidir(uuid, text, text)`)
## Baseline atual — 210 DEFINERs (195 em 2026-12-13, +3 kit de eventos 0.15.5, +4 em 2026-12-17, +1 carteira em 2026-12-16, +1 atribuição de landing page em 2026-12-22, +1 nutrição do formulário em 2026-12-22, +2 A4-002 em 2026-12-21, +1 A4-016 em 2026-12-21, +1 teto de IA por usuário em 2026-12-22, +1 verify_mcp_connection em 2026-12-26)
=======
## Baseline atual — 233 DEFINERs (195 em 2026-12-13, +3 kit de eventos 0.15.5, +4 em 2026-12-17, +1 carteira em 2026-12-16, +1 atribuição de landing page em 2026-12-22, +1 nutrição do formulário em 2026-12-22, +2 A4-002 em 2026-12-21, +1 A4-016 em 2026-12-21, +1 teto de IA por usuário em 2026-12-22, +1 fila de revisão em 2026-12-25: `revisao_decidir(uuid, text, text)`, +1 `verify_mcp_connection` em 2026-12-26, +9 kit de eventos 0.23.0 e painel em 2026-12-26, +8 papéis, vínculos e CNPJ único em 2026-12-26, +5 entrada de leads em 2026-12-27, +1 resumo do Fator X em 2026-12-24)

Os +5 de 2026-12-27 (`20261231220000`):

- `lead_distribuir(uuid, uuid)`, `lead_triar(uuid, text, text)` e `lead_vendedores()`: fila de leads do gestor. A primeira
  linha recusa quem não é gestor nem admin com segundo fator. `EXECUTE` para `authenticated`, sem `anon`.
- `lead_contato(uuid)`: o contato do lead, para quem o recebeu: só nome, cargo, empresa, telefone e e-mail comerciais. É a
  única porta que o lead abre; a linha do contato segue fechada. `EXECUTE` para `authenticated`, sem `anon`.
- `fn_lead_acao_do_vendedor()`: gatilho de `leads` que registra a ação do vendedor em `lead_entradas`, onde ninguém escreve
  pela API. Sem `EXECUTE` para `anon`/`authenticated`.

Os +8 de 2026-12-26:

- `empresa_contatos_vinculados(uuid)` (`20261226200000`): contatos ligados a uma empresa. Confere no corpo se quem chama
  enxerga a empresa e devolve só nome, cargo, empresa, telefone e e-mail comerciais. `EXECUTE` para `authenticated`, sem `anon`.
- `validate_entity_relationship()` e `fn_entity_relationships_um_principal()` (`20261226200000`): gatilhos de
  `entity_relationships`; conferem existência das pontas e mantêm um só principal. Sem `EXECUTE` para `anon`/`authenticated`.
- `trg_fn_sync_company_supplier()` e `trg_fn_sync_company_carrier()` (`20261226200000`): criam a ficha quando a empresa
  ganha o papel. Quem pode mudar a empresa é a RLS de `companies`. Sem `EXECUTE` para `anon`/`authenticated`.
- `fn_companies_cnpj_unico()` (`20261231210500`): gatilho da trava. DEFINER porque precisa enxergar o CNPJ de outra
  carteira para recusar; a mensagem não diz de quem é. Sem `EXECUTE` para `anon`/`authenticated`.
- `empresa_juntar_duplicada(uuid, uuid, text, uuid)` e `empresa_fusao_desfazer(uuid)` (`20261231210500`): `EXECUTE` só
  para `service_role`; pela tela, só acontecem quando admin, gestor ou IC aprova o caso em `revisao_decidir`.

O +1 de 2026-12-24 é `fator_x_resumo_institucional()` (`20261224190000_fator_x_resumo_institucional`): leitura para a
aba Fatos do Fator X. DEFINER porque `anon` não lê `companies`, `customers` nem `config_regras_negocio`; devolve só 3
totais e as 18 chaves fixas de `config_regras_negocio` (lista literal no corpo). `search_path = ''`, sem parâmetro, sem
`auth.uid()`; `EXECUTE` para `anon`/`authenticated`/`service_role` por decisão do dono de expor esses totais à chave anon.
||||||| 47a5f93ef
Os +5 de 2026-12-27 (`20261231220000`):

- `lead_distribuir(uuid, uuid)`, `lead_triar(uuid, text, text)` e `lead_vendedores()`: fila de leads do gestor. A primeira
  linha recusa quem não é gestor nem admin. `EXECUTE` para `authenticated`, sem `anon`.
- `fn_leads_meus_contatos()`: helper da policy de `contacts`; devolve só os contatos dos leads que o gestor entregou a quem
  chama. DEFINER para não reentrar na RLS de `leads`. `EXECUTE` para `authenticated`, sem `anon`.
- `fn_lead_acao_do_vendedor()`: gatilho de `leads` que registra a ação do vendedor em `lead_entradas`, onde ninguém escreve
  pela API. Sem `EXECUTE` para `anon`/`authenticated`.

Os +8 de 2026-12-26:

- `empresa_contatos_vinculados(uuid)` (`20261226200000`): contatos ligados a uma empresa. Confere no corpo se quem chama
  enxerga a empresa e devolve só nome, cargo, empresa, telefone e e-mail comerciais. `EXECUTE` para `authenticated`, sem `anon`.
- `validate_entity_relationship()` e `fn_entity_relationships_um_principal()` (`20261226200000`): gatilhos de
  `entity_relationships`; conferem existência das pontas e mantêm um só principal. Sem `EXECUTE` para `anon`/`authenticated`.
- `trg_fn_sync_company_supplier()` e `trg_fn_sync_company_carrier()` (`20261226200000`): criam a ficha quando a empresa
  ganha o papel. Quem pode mudar a empresa é a RLS de `companies`. Sem `EXECUTE` para `anon`/`authenticated`.
- `fn_companies_cnpj_unico()` (`20261231210500`): gatilho da trava. DEFINER porque precisa enxergar o CNPJ de outra
  carteira para recusar; a mensagem não diz de quem é. Sem `EXECUTE` para `anon`/`authenticated`.
- `empresa_juntar_duplicada(uuid, uuid, text, uuid)` e `empresa_fusao_desfazer(uuid)` (`20261231210500`): `EXECUTE` só
  para `service_role`; pela tela, só acontecem quando admin, gestor ou IC aprova o caso em `revisao_decidir`.
 origin/claude/feat-lead-do-site-261227-0105
>>>>>>> origin/claude/lote5-restante-261229-1800

Os +4 de 2026-12-22 desta rodada pertencem à A4-002/A4-016:

- `carteira_sem_dono_resumo()` (`20261221140000_carteira_sem_dono_resumo`): leitura do cabeçalho da aba
  Redistribuição. DEFINER porque conta `companies`/`customers` que o vendedor não lê; `search_path = public,
  pg_catalog`; `EXECUTE` revogado de `PUBLIC` e concedido a `authenticated`/`service_role`, com checagem de
  `has_role(..., 'admin')` no corpo.
- `user_id_existente()` (`20261221183000_a4_016_orfaos_user_id`): trigger `BEFORE INSERT OR UPDATE OF user_id`
  em `contacts`/`interactions` que recusa vínculo com conta inexistente. DEFINER porque precisa de `auth.users`;
  `search_path = public, pg_catalog`; só o trigger executa (sem `EXECUTE` para `anon`/`authenticated`).


O +1 de 2026-12-22 é `form_submissions_inscreve_nurturing()` (`20261222110000_mark044_formulario_nutricao`):
trigger `AFTER INSERT` em `form_submissions` que inscreve o contato no fluxo de nutrição do formulário;
`search_path = public, pg_temp`; `EXECUTE` revogado de `PUBLIC`, `anon` e `authenticated` (só o trigger executa).

O +1 de 2026-12-22 é `check_ai_gateway_budget(text, uuid)` (`20261222120000_ai_gateway_budget_por_usuario`, IA_I-107): cobra o
teto diário de IA por usuário de forma atômica. `search_path` travado e `EXECUTE` só para `service_role` (as edges
chamam pelo cliente admin; usuário comum não dispara a cobrança).

O +1 de 2026-12-22 é `landing_page_submissions_touchpoint()` (`20261221230000_atribuicao_touchpoint_landing_page`, MARK-063):
trigger `AFTER INSERT` que grava o touchpoint da submissão de landing page. `search_path = public` travado e `EXECUTE`
revogado de `PUBLIC`/`anon`/`authenticated` (só dispara como trigger).


O +1 de 2026-12-16 é `fn_carteira_minhas_empresas()` (`20261216220000_carteira_visibilidade_do_vendedor`): helper
de RLS que devolve só os ids das empresas da carteira do próprio chamador (`customers.vendedor_id =
fn_usuario_app_id()` e proteções ativas). DEFINER porque `customers` e `carteira_protecoes` não são legíveis
pelo vendedor; `search_path = public, pg_catalog`; `EXECUTE` só para `authenticated`/`service_role`; na
allowlist de `tests/rls/functions_authenticated_allowlist.sql`.

O +4 de 2026-12-17 é medição, não DEFINER novo desta branch: em 13/12 a produção tinha 167 DEFINERs, e hoje
ela já responde com objetos de migrations que continuam **pendentes** no ledger (parado em
`20261210213000`) — `restore_contact`, `rodizio_tetos` e `eventos_painel_resumo` existem no banco com a
versão ainda não registrada. A contagem no estado "banco + as 47 pendentes" é 202 antes e depois de
aplicá-las, então o número vem da produção, não de trabalho desta branch.


O +17 de 2026-12-13 é dívida de contagem, não DEFINER novo: as três PRs que entraram na main às 17:07
de 12/12 (#662 `1124ec9`, #694 `c302115`, #701 `b76c255`) trouxeram DEFINERs que não foram somados aqui.
O gate não acusava porque reprovava antes, na allowlist de `anon`
(`tests/rls/functions_authenticated_allowlist.sql`), e o bloco `DO` aborta na primeira violação.
Com a allowlist corrigida, o contador apareceu.

Medido em produção em 2026-12-13: `count(*) from pg_proc where prosecdef and pronamespace='public'::regnamespace`
= **167**. As 16 migrations pendentes declaram **28** DEFINERs (167 + 28 = **195**); o baseline 178 contava
apenas 11 deles (7 do painel do barramento, 3 da busca semântica, 1 `fn_sou_dono_do_contato`). Os 17 restantes:

| Quantidade | Origem | Funções | Exposição |
|---|---|---|---|
| 14 | `20261209174600_vendas_desempenho_e_historico_do_negocio.sql` (#739/#662 SalesPro) | as 8 RPCs `fn_vendas_*`, `fn_vendas_meu_vendedor()`, `fn_vendas_garantir_conta`, `fn_xp_conceder` e os 4 gatilhos de XP (`fn_sales_historico_estagio`, `fn_sales_desfecho_e_xp`, `fn_sales_activities_xp`, `fn_achievements_xp`) | RPCs na allowlist de `authenticated`, com `auth.uid()` e a ponte `salespeople.auth_user_id` checados por dentro; gatilhos e motor de XP com `EXECUTE` revogado de `public`/`anon`/`authenticated`, rodando só como dono |
| 2 | `20261209190000_barramento_produtor_cadastro.sql` (#662) | `trg_companies_eventos_cadastro`, `trg_contacts_eventos_cadastro` | `REVOKE ALL ... FROM PUBLIC, anon, authenticated` nas linhas 249 e 315 da própria migration |
| 1 | `20261209173000_habilita_compartilhamento_de_contato.sql` (#701) | `fn_listar_colegas()` | DEFINER de propósito: devolve só `id` e `nome` dos colegas ativos, nunca o próprio chamador, para não abrir `SELECT` em `profiles` (que exporia `email`, porque RLS é por linha e não por coluna). `REVOKE` de `PUBLIC`, `GRANT EXECUTE` só para `authenticated` |

As duas invariantes seguem valendo para as **195**, verificadas pelo gate no mesmo run: `search_path`
travado em todas, e nenhuma DEFINER com `EXECUTE` para `anon` lendo `auth.uid()` no corpo.


O +3 e o +1 de 2026-12-12 saíram da mesma causa: a policy de `contacts` lendo `user_contacts_link`, que lê
`contacts`, e o dado pessoal lendo `contacts` — ciclo de policies que estourava o limite do Postgres
(`infinite recursion detected in policy for relation "contacts"`).
`search_contacts_semantic`, `search_companies_semantic` e `search_exact_semantic`
(`20261212190000_busca_semantica_nao_derruba_o_gate.sql`) viraram DEFINER com `p_user_id` amarrado a
`auth.uid()`; `fn_sou_dono_do_contato(uuid)` (`20261212200000_compartilhamento_de_contato_sem_recursao.sql`)
tirou o `EXISTS` em `contacts` de dentro da policy de `user_contacts_link`. As quatro respondem só sim/não
ou já filtram por dono, têm `search_path` travado e `anon` revogado.
Medido em produção: 174 em 2026-12-11; a produção ainda não tem as duas migrations de 2026-12-12.
O número do gate conta o que está no banco onde ele roda (produção + migrations do branch), então
a produção passa a 178 quando as duas migrations forem aplicadas.

O +1 de 2026-12-10 é `tg_mprl_touch_updated_at()`
(`20261207270000_cria_log_de_reset_de_senha.sql`): função de trigger que só mantém `updated_at` do
log de reset de senha. Roda pelo trigger; `EXECUTE` revogado de `PUBLIC`/`anon`/`authenticated`.

O +7 de 2026-12-11 é o painel do barramento
(`20261209123000_barramento_painel_rpc.sql`): `eventos_painel_resumo`, `eventos_painel_destinos`,
`eventos_painel_fila`, `eventos_painel_entrada`, `eventos_reenfileirar` (desde 20261213231500,
`eventos_painel_reenfileirar`; o kit 0.15.5 usa o nome antigo para o RPC de service_role), `eventos_painel_destino_salvar` e
`eventos_painel_destino_ativar`. Todas `SECURITY DEFINER` com `search_path` travado, `anon` revogado e
`has_role_interno(auth.uid(),'admin')` na primeira linha; entram na allowlist de `authenticated`
(`tests/rls/functions_authenticated_allowlist.sql`). Medido no banco do preview da PR #662 em
2026-12-11: `count(*) from pg_proc where prosecdef and pronamespace='public'::regnamespace` = **174**;
em produção o número só muda quando a migration for aplicada.

O -1 de 2026-12-09 é a sobrecarga `execute_readonly_query(text, uuid, text)`
(`20261209170000_unifica_execute_readonly_query.sql`, resgatada da #612): ficou uma única assinatura,
`execute_readonly_query(text)`, só para `service_role`. A de 3 argumentos coexistia por overload e dava
PGRST203 no `ask-crm`; além disso fazia `set_config('role', ...)` dentro de DEFINER, que o Postgres recusa.

O +1 de 2026-12-09 é `predict_churn(uuid)` (`20261209130000_corrige_predict_churn_e_update_goal_progress.sql`): passou a
`SECURITY DEFINER` porque grava em `churn_predictions`, cuja RLS só permite escrita a admin/service_role. Trava
`search_path`, exige `assert_contact_access` na entrada e não é executável por `anon`.

Reconciliação de 2026-12-07 (166):

O baseline anterior era 143. O delta de **+23** é o lote de migrations que existia apenas nas branches
absorvidas pelo agregado e só passou a valer em produção em 2026-12-07 — o ledger de
`supabase_migrations.schema_migrations` estava 45 versões atrás do repositório (1153 contra 1194) e as
migrations de carteira já contabilizadas no 143 estavam entre elas. Conferido em produção:
`select count(*) from pg_proc where prosecdef and pronamespace='public'::regnamespace` = **166**, e
`count(*) filter (where proconfig is null)` = **0** (nenhum DEFINER sem `search_path` travado).

Os 23 novos, por origem:

- captura de contatos (`20261205200000`, `20261205210000`) — 5: `upsert_contact_from_capture`,
  `contacts_evaluate_nurturing_triggers` e as funções de trigger `form_submissions_link_contact`,
  `form_submissions_touchpoint_contact`, `landing_page_submissions_link_contact`. As três de trigger
  nasceram com o `EXECUTE` default de `PUBLIC` (heredado por `anon`) e tiveram `REVOKE ALL` de
  `PUBLIC`/`anon`/`authenticated` em `20261207120000_revoga_execute_funcoes_de_trigger.sql`;
- nurturing — 1: `enroll_contact_in_workflow_for`;
- RFM — 1: `trg_rfm_analysis_consolida`;
- playbook — 2: `seed_playbook_defaults(uuid)`, `seed_playbook_defaults_on_profile()`;
- cadastro publicado pelo Promo Champions — 1: `upsert_company_from_champion(...)`. É o ponto de entrada
  da edge function `publish-client-to-singu` com `service_role`; `authenticated` continuava com `EXECUTE`
  por causa do `ALTER DEFAULT PRIVILEGES` de `public` e foi revogado em
  `20261207121000_revoga_authenticated_upsert_company_from_champion.sql`;
- leitura de plataforma — 4: `check_ai_gateway_budget(text)`, `execute_readonly_query(text)`,
  `execute_readonly_query(text, uuid, text)` (as duas sobrecargas) e `rate_limit_hit(text, integer, integer)`;
- auditoria de tags de contato — 1: `log_contact_tag_changes`;
- eventos promo-tarefas (`20261207015200`) — 4: `eventos_publicar`, `eventos_reservar_lote`,
  `eventos_finalizar`, `eventos_receber`;
- internos da chave PIX (os cinco RPC e o helper já estavam no 143) — 2: `fn_chave_pix_publicar_evento`,
  `trg_pix_accounts_historico_e_eventos`;
- RBAC — 1: `has_role_interno(uuid, app_role)`, o DEFINER que as policies usam enquanto `has_role` ficou
  `SECURITY INVOKER` em `20261204120000`;
- retenção LGPD — 1: `apply_retention_policies(boolean)`, que o 143 listava como "não aplicada em
  produção" e agora está aplicada (5+1+1+2+1+4+1+4+2+1+1 = 23).

> **Armadilha conhecida:** `public` tem `ALTER DEFAULT PRIVILEGES` concedendo `EXECUTE` a `authenticated` e
> `service_role` em toda função nova (grantor `postgres`). Um `REVOKE ... FROM PUBLIC` numa migration **não
> remove** esse grant — a função continua executável por `authenticated`. Quem cria RPC que não deve ser
> chamada pelo app precisa revogar explicitamente de `authenticated`, como em
> `20261207121000_revoga_authenticated_upsert_company_from_champion.sql`.

### Delta de +11 da rodada de 2026-12-07 (chave PIX do fornecedor, RB-015)

As migrations `20261207015200` (fila de saída do kit promo-tarefas) e `20261207015300` (chave PIX do
fornecedor). Todas com `search_path = ''` e sem `EXECUTE` para `anon`:
- kit de eventos, `EXECUTE` só para `service_role`: `eventos_publicar`, `eventos_reservar_lote`,
  `eventos_finalizar`, `eventos_receber`;
- RPCs da ficha, `EXECUTE` para `authenticated` (allowlist): `chave_pix_cadastrar` (Compras ou
  Financeiro; titular = CNPJ do fornecedor), `chave_pix_registrar_gravacao` (só Compras),
  `chave_pix_validar` (só Financeiro; não quem cadastrou nem quem registrou a gravação; após 24 h),
  `chave_pix_bloquear` (Compras ou Financeiro, com motivo); helper de RLS `fn_chave_pix_tem_papel(text[])`
  (booleano sobre o papel do próprio chamador);
- internas, `EXECUTE` revogado de `PUBLIC`/`anon`/`authenticated`: `fn_chave_pix_publicar_evento` e a
  função de trigger `trg_pix_accounts_historico_e_eventos()` (AFTER INSERT/UPDATE em `pix_accounts`).

### Telas da carteira — +8 DEFINERs (2026-12-06)

O delta de +8 vem das migrations `20261206220000` a `20261206220200` (pesquisa de existência, selos,
"Minha carteira", fila da IC e alertas). Todas com `search_path = public, pg_catalog`, `EXECUTE` só para
`authenticated`/`service_role` (nunca `anon`) e na allowlist de `tests/rls/functions_authenticated_allowlist.sql`:

- `carteira_pesquisar_existencia(text)`: exige `auth.uid()`; devolve só o veredito por empresa (nome e id
  só quando a empresa é da carteira de quem pesquisou); grava auditoria; 30 consultas/10 min por usuário;
- `carteira_selos(uuid[])`, `carteira_minha_listar(...)`, `carteira_minhas_vagas()`, `carteira_alertas_listar()`:
  vendedor vê só `customers.vendedor_id = fn_usuario_app_id()`; admin/gestor veem todos;
- `carteira_protecoes_listar(boolean)`: só admin/gestor (`fn_eh_gestor_ou_admin()`);
- `ic_fila_listar(boolean)`: só IC, gestor e admin (`fn_pode_ver_reprovadas_ic()`);
- `fn_eh_gestor_ou_admin()`: helper de RLS, booleano sobre o papel do próprio chamador.

`carteira_gerar_alertas()` (cron) é INVOKER e só roda como service role, como `carteira_expirar_protecoes()`.

### Contatos de empresa reprovada — +2 DEFINERs (2026-12-06)

+2 de `20261206231000`: `fn_empresa_reprovada_ic(uuid)` e `fn_contato_de_empresa_reprovada_ic(uuid)`,
helpers de RLS com `search_path = public, pg_catalog`, `EXECUTE` só para `authenticated`/`service_role`
(revogado de `PUBLIC`/`anon`). Só respondem sim/não se a empresa (ou a empresa do contato) do id
informado está reprovada; são DEFINER porque a empresa reprovada é invisível ao vendedor e a policy
precisa enxergá-la para esconder os contatos dela.

### Rodada 2026-12-06 — 132 DEFINERs (migrations de carteira e rodízio)

O delta de +11 sobre a rodada de 2026-12-01 é a frente de carteira e rodízio. Ficam fora da contagem enquanto a migration não for aplicada:

- **retenção LGPD (não aplicada em produção)** — `apply_retention_policies(boolean)` (migration
  `20261203120500_retencao_lgpd_restaura_e_corrige_politicas.sql`, G30 / ADR-015-1). `SECURITY DEFINER`
  porque roda pelo `pg_cron` e precisa de `DELETE` em tabelas cujo dono é o usuário, não o agendador:
  `search_path = public, pg_temp`, `REVOKE ALL` de `PUBLIC`, `anon` e `authenticated` e `EXECUTE` só para
  `service_role`. Sem exposição a `anon`, logo fora da invariante 2. Recebe `p_dry_run` para contagem antes
  de apagar;
- **+11 carteira e rodízio** — regras do dono de 06/12/2026 (migrations `20261206210000` a
  `20261206210500`). Todas com `search_path = public, pg_catalog` e sem `EXECUTE` para `anon`:
  - RPCs de escrita, `EXECUTE` para `authenticated` (allowlist): `rodizio_definir_liberado(boolean)`
    (só admin/gestor), `carteira_proteger(uuid)` e `carteira_desproteger(uuid)` (vendedor dono da
    carteira; gestor/admin retiram), `ic_aprovar(uuid)` e `ic_reprovar(uuid, text)` (só Inteligência
    Comercial ou admin). Cada uma checa `auth.uid()` e o papel em `user_roles` antes de escrever;
  - helpers de RLS, `EXECUTE` para `authenticated` (allowlist): `fn_usuario_app_id()` (devolve só o
    `users.id` do próprio chamador), `fn_pode_ver_reprovadas_ic()` e `fn_eh_inteligencia_comercial()`
    (devolvem só um booleano sobre o papel do próprio chamador);
  - funções de trigger, `EXECUTE` revogado de `PUBLIC`/`anon`/`authenticated`:
    `trg_fn_carteira_protecao_compra()`, `trg_fn_validacao_ic_compra()` (AFTER INSERT em
    `customer_purchases`) e `trg_fn_empresa_nova_vendedor()` (AFTER INSERT em `companies`).

A rodada de 2026-12-01 contém, entre 121 e 132, a rotina de retenção LGPD
`apply_retention_policies()` (migration `20261202134740_retencao_lgpd_tabela_funcao_e_cron.sql`):
percorre `data_retention_policies` ativas e apaga linhas além do prazo em cada tabela.
`SECURITY DEFINER` porque precisa apagar em tabelas cuja RLS é por dono e a execução é do
`pg_cron`, sem usuário logado. `SET search_path = public, pg_temp`, `REVOKE ALL` de
`PUBLIC`/`anon`/`authenticated` e `EXECUTE` só para `service_role` — sem exposição a `anon`,
logo fora da invariante 2. O nome da tabela e a coluna de data vêm de `format('%I', ...)` sobre
`data_retention_policies`, cuja escrita é restrita a `admin` e `service_role`.

### Rodada 2026-12-01 — 121 DEFINERs (banco canônico `pgxfvjmuubtbowutlide`)

O delta de +1 sobre a rodada de 2026-11-26 é `_connection_encryption_key()`
(migration `20261201015644_connection_encryption_key_via_vault.sql`), que lê a chave simétrica
de `connection_configs.encrypted_config` do Supabase Vault. `SECURITY DEFINER` justamente para
que ninguém leia a chave direto: `search_path = public, vault, pg_temp`, `REVOKE ALL` de
`PUBLIC`/`anon`/`authenticated` e `EXECUTE` só para `service_role`. Sem exposição a `anon`,
logo fora da invariante 2. A função já era chamada pelo gatilho
`trg_connection_configs_encrypt` e pelas funções `encrypt_connection_config` /
`decrypt_connection_config`, mas **não existia** no banco (IA-030 / SEG-048).

### Rodada 2026-11-26 — 120 DEFINERs

O delta de +1 sobre a rodada de 2026-11-25 é `sync_social_insight_from_analysis()`
(migration `20261126114500_social_insights_from_behavior_analysis.sql`), função de trigger
`AFTER INSERT OR UPDATE` em `social_behavior_analysis` que projeta a análise em `social_insights`.
`SECURITY DEFINER` com `search_path = public` e `EXECUTE` revogado de `PUBLIC`/`anon`/`authenticated`:
só o trigger e `service_role` executam.

O delta de +3 sobre a rodada de 2026-11-24 são as funções do motor social automático
(migration `20261125190000_social_sync_automatico_enqueue_dispatch.sql`), todas `SECURITY DEFINER`
com `search_path = public` e `EXECUTE` revogado de `PUBLIC`/`anon`/`authenticated` — só `service_role`
e `postgres` executam: `enqueue_social_sync(integer, integer)`, `dispatch_social_sync(integer)` e
`requeue_social_sync_stuck(integer)`.

Total verificado no gate de 2026-11-24: **116 DEFINERs**. O delta de +5 sobre a rodada de 2026-11-18
são os stubs legados de ciclo de vida do cliente, todos `SECURITY DEFINER` com `search_path` travado e
`EXECUTE` **revogado de `anon`** (migration `20261121154000_revoke_anon_exec_stubs_crm.sql`) e também
**revogado de `authenticated`** em 2026-11-24 (migration `20261124143000_revoke_authenticated_exec_stubs_crm.sql`):

| Função | Situação |
|---|---|
| `ativar_cliente(uuid, integer, text)` | `anon` e `authenticated` revogados; só `service_role` |
| `inativar_cliente(uuid, text, integer, text)` | `anon` e `authenticated` revogados; só `service_role` |
| `registrar_compra(uuid, numeric, text, text)` | `anon` e `authenticated` revogados; só `service_role` |
| `sdr_qualificar_cliente(uuid, integer, integer, text, text)` | `anon` e `authenticated` revogados; só `service_role` |
| `transferir_cliente(uuid, integer, text, integer, text)` | `anon` e `authenticated` revogados; só `service_role` |

Hardening concluído em 2026-11-24: nenhuma tela, edge function ou tipo gerado do frontend invoca as cinco,
e o `EXECUTE` de `authenticated` só existia por herança da compat de janeiro. Continuam contando na
baseline DEFINER (120) porque seguem `SECURITY DEFINER`. O trigger `trg_customer_purchases_after_insert`
(`public.trg_after_purchase`, SECURITY INVOKER) chama `ativar_cliente`, mas roda como `postgres`/`service_role`
— `customer_purchases` não tem policy de INSERT para `authenticated`. Um consumidor externo de ERP/CRM,
se existir, passa a precisar de chave `service_role`.

## Baseline anterior (24/11) — 111 DEFINERs (banco canônico `pgxfvjmuubtbowutlide`, 2026-11-18)

Total verificado no gate de 2026-11-18: **111 DEFINERs**. A diferença para a baseline anterior é
`guard_contact_relation_write()`, da migration `20261027220000_serialize_contact_relation_writes.sql`.

Atenção ao histórico: a seção de 06/11 abaixo já descrevia essa função como parte de uma baseline de
110, mas a migration **nunca havia sido aplicada ao banco** — estava só no repositório, enquanto o
`CHANGELOG.md` da main já anunciava a proteção de concorrência como pronta. A baseline de 110 que o
gate media vinha, na verdade, de `cleanup_cron_job_run_details`. A migration foi de fato aplicada em
2026-11-18, levando o inventário real de 110 para 111.

Conferido no banco após aplicar: `prosecdef = true`, `proconfig = {search_path=""}`, `EXECUTE`
revogado de `PUBLIC`, `anon`, `authenticated` e `service_role`, e os 4 triggers instalados em
`contact_emails`, `contact_phones`, `contact_addresses` e `contact_social_media`. Comportamento
testado em produção: dono escrevendo na própria linha é liberado; o mesmo usuário escrevendo em
contato de outro dono é recusado com `42501`.

## Baseline anterior (11/11) — 110 DEFINERs (banco canônico `pgxfvjmuubtbowutlide` com migrations pendentes, 2026-11-11)

Total verificado no gate de 2026-11-11: 110 DEFINERs. A função `update_company_fields(uuid, jsonb)` — criada direto no banco, sem arquivo no repositório, e removida pela migration `20261029120000_drop_update_company_fields.sql` — não faz parte da baseline (comentário da própria migration: "devolve o inventário DEFINER à baseline de 109"). A migration `20261108190000_cron_job_run_details_retention.sql` acrescenta `cleanup_cron_job_run_details(_dias integer)` (DEFINER de manutenção; EXECUTE revogado explicitamente de PUBLIC, `anon` e `authenticated` — somente `service_role` pode chamar; agendada pelo pg_cron diariamente às 04:37 UTC). A função foi aplicada de fato no banco em 2026-11-11 (subindo a baseline de 109 para 110; antes estava registrada no ledger mas ausente do banco).

| Função | Escopo e proteção |
|---|---|
| `cleanup_cron_job_run_details(_dias integer)` | Somente `service_role`; `anon`/`authenticated` explicitamente revogados; apaga `cron.job_run_details` com mais de `_dias` dias; `search_path = public` fixo |
| `guard_contact_relation_write()` | Trigger DEFINER; EXECUTE revogado de todos os roles; chamado apenas pelo sistema de triggers; aplica lock no contato pai e valida ownership ou trusted_service antes de permitir INSERT/UPDATE/DELETE nas tabelas de relação (contact_emails, contact_phones, contact_addresses, contact_social_media); `search_path = ''` fixo |
| `merge_records_atomically(text, uuid, uuid, jsonb)` | `auth.role() = 'authenticated'`, `auth.uid()` presente, ambos os registros do dono, relações com dono verificável, overrides limitados, locks ordenados, auditoria e dados na mesma transação |
| `merge_companies(uuid, uuid)` | Alias; delega à RPC central sem contornar a validação |
| `merge_duplicate_companies(uuid, uuid)` | Alias; delega à RPC central sem contornar a validação |
| `merge_contacts(uuid, uuid)` | Alias; delega à RPC central sem contornar a validação |
| `merge_duplicate_contacts(uuid, uuid)` | Alias; delega à RPC central sem contornar a validação |

Todas as funções acima fixam `search_path` e revogam EXECUTE de roles não autorizados. A lista pública não muda. As verificações de função extra, grant ausente, `search_path` e exposição insegura a anon permanecem integrais.

### Baseline anterior (06/11) — 110 DEFINERs

Medido no banco canônico com as migrations pendentes até `20261027220000` aplicadas em transação revertida.
A migration `20261027220000_serialize_contact_relation_writes.sql` acrescenta `guard_contact_relation_write()` (DEFINER trigger; EXECUTE revogado de PUBLIC, anon, authenticated e service_role — somente postgres/supabase_admin chamam via trigger), passando de 109 para 110. Total verificado no gate de 2026-11-06.

### Baseline anterior (10/11) — 109 DEFINERs

Medido no banco canônico com as migrations pendentes até `20261013033435` aplicadas em transação revertida.
A migration `20261013033431_merge_records_atomically.sql` acrescentou uma RPC central DEFINER e transformou quatro aliases legados INVOKER em DEFINER, passando de 104 para 109.

### Baseline anterior — 104 DEFINERs

Medido no banco canônico com as migrations pendentes até `20261011140000` aplicadas em transação revertida (`tests/rls/run.sh`).
O baseline anterior (63) refletia o histórico local de migrations, não o banco real (93 DEFINERs antes desta rodada; +3 RPCs públicas novas).

As RPCs transacionais `persist_company_composite`, `persist_lead_score_results` e `enroll_sequence_contact` usam `SECURITY INVOKER`: as permissões canônicas já permitem as gravações necessárias. Empresas e inscrições obedecem à RLS do chamador, além da validação explícita do dono; pontuações exigem `service_role` e validam o tenant de cada contato. As fixtures de atomicidade, retry, bloqueio entre usuários e as duas allowlists foram executadas com as migrations pendentes em transação revertida. Não foi necessário ampliar a allowlist nem o baseline de DEFINERs.

- **Total DEFINER em `public.*`**: 104 (`20261006130000` remove o overload quebrado `move_deal_atomic(uuid, text, numeric)`; `20261006140000` adiciona 8 do AI Gateway; `20261007100000` passa `get_instant_kpis(uuid)` a INVOKER; `20261011140000` restringe o gatilho de histórico de relacionamento a `service_role`/owner; `20261012223000` adiciona a confirmação manual de sequência)
- **Executáveis por `anon`**: 12 — exatamente a allowlist pública de `tests/rls/functions_authenticated_allowlist.sql` (Deal Room ×5, Forms ×2, Lead Magnets ×2, Landing Page ×1, CSAT ×2); nenhuma usa `auth.uid()`.
- **Executáveis por `authenticated`**: 19 — `has_role(uuid, app_role)` + as 15 RPCs do frontend abaixo + `get_ai_gateway_health(integer)` e `get_ai_gateway_partition_stats()` (painel admin; ambas exigem `has_role(auth.uid(), 'admin')`) + `confirm_sequence_manual_step(uuid, uuid, text)` (somente usuário autenticado, exige ownership de inscrição, sequência, etapa e contato; bloqueia a inscrição e confirma evento e avanço atomicamente).
- **Somente `service_role`/owner**: 73 (triggers, jobs, RPCs administrativas; inclui os 6 jobs/helpers do AI Gateway de `20261006140000`).
- **DEFINERs sem `search_path` travado**: **0** ✅

### RPCs do frontend com sessão de usuário — resolvido em `20261006130000`

Estas DEFINERs eram chamadas com sessão de usuário em `src/` mas só `service_role` as executava (`42501` no app). Cada corpo foi revisado antes do `GRANT EXECUTE ... TO authenticated`:

| Função | Escopo do chamador | Correção além do GRANT |
|---|---|---|
| `cleanup_behavioral_regen_queue` | exige admin | `search_path` com `pg_temp` |
| `publish_mtta_sla_breach_alert` | no-op sem admin | `search_path` com `pg_temp` |
| `get_connection_metrics` | exige admin | — |
| `compute_account_health`, `cs_renewal_pipeline` | `auth.uid()` = dono | — |
| `compute_attribution`, `dismiss_revops_alert` | filtram por `auth.uid()` | — |
| `compute_revops_kpis` | `auth.uid() = _user_id` | lia `deal_forecasts.amount` (inexistente) → `forecasted_amount` |
| `evaluate_mql` | contato de `auth.uid()` | lia `contacts.lead_score` (inexistente) → `lead_scores.total_score` |
| `enroll_contact_in_workflow` | workflow e contato de `auth.uid()` | gravava `enrolled_count` (inexistente) → `total_enrolled`, só na primeira inscrição |
| `get_marketing_funnel_stats` | `auth.uid() = _user_id` | lia `marketing_forms` (inexistente) → `forms`; período inclui o último dia |
| `get_score_explicability` | contato de `auth.uid()` | — |
| `move_deal_atomic(uuid, text, integer)` | deal de `auth.uid()` | overload `numeric` removido (lia `is_allowed`, inexistente) |
| `seed_conversation_topics`, `seed_forecast_period` | `auth.uid() = _user_id` | — |

O gatilho `log_deal_status_change` também foi corrigido: gravava `interactions` só com `company_id` e violava `chk_interaction_target` ao mover deal sem empresa.
Contrato verificado por `tests/rls/frontend_rpcs_authenticated.sql` (dono executa as 15; outro usuário é recusado; `anon` não executa).

## DEFINERs expostos a `anon` — inspeção manual detalhada (4 críticos)

| Função | search_path travado | Usa `auth.uid()`? | Fonte de identidade | Status |
|---|---|---|---|---|
| `buyer_add_comment(text, text, text)` | ✅ `public, pg_temp` | ❌ | `share_token` + `deal_rooms.user_id` | OK |
| `buyer_toggle_milestone(text, uuid, boolean, text)` | ✅ `public, pg_temp` | ❌ | `share_token` + `deal_rooms.user_id` | OK |
| `submit_public_form(text, jsonb, jsonb, text, text)` | ✅ `public, pg_temp` | ❌ | `slug` + `forms.user_id` | OK |
| `track_magnet_download(text, text, text, jsonb)` | ✅ `public, pg_temp` | ❌ | `slug` + `lead_magnets.user_id` | OK |
| `fator_x_resumo_institucional()` | ✅ `''` | ❌ | nenhuma: sem parâmetro, só totais e lista fixa de chaves (decisão do dono, 2026-12-24) | OK |

**Resultado**: nenhuma anomalia. Todas as funções expostas a `anon` derivam ownership do recurso público (token/slug) ou de parâmetro explícito, nunca de `auth.uid()` dentro do corpo DEFINER — padrão correto.

> Os DEFINERs restantes são acessíveis apenas por `service_role` (jobs, triggers, RPCs administrativas). Vários usam `auth.uid()` de forma legítima porque só rodam sob sessão autenticada válida, e todos têm `search_path` travado. Não são inspecionados um-a-um aqui — a invariante coletiva é validada por `tests/rls/security_definer_hardening.sql`.

## Invariantes

1. Todo DEFINER: `proconfig` contém `search_path=...` (pinned).
2. DEFINER com `EXECUTE` a `anon`: corpo (`prosrc`) **não** pode conter `auth.uid()`.
3. Novo DEFINER exige revisão manual, atualização deste doc e ajuste do baseline em `tests/rls/security_definer_hardening.sql`.

## Cenários de gap prevenidos

- ❌ DEFINER com `search_path` mutável → hijack via schema shadow (`pg_temp.deal_rooms`).
- ❌ DEFINER que lê `auth.uid()` e cai em NULL quando chamado por `anon` sem JWT → escreve linhas órfãs.
- ❌ DEFINER que insere sem validar ownership do token → escrita cross-tenant.
- ❌ Novo DEFINER adicionado sem revoke de `PUBLIC` → escalada silenciosa.
