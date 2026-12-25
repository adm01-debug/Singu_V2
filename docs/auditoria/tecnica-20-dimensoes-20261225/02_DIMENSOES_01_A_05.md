# Dimensões 1 a 5

Arquitetura · Autenticação · Autorização · Banco de Dados · CI/CD

Escalas de prioridade, esforço e tipo: ver [00_LEIA_PRIMEIRO.md](00_LEIA_PRIMEIRO.md).
"Contagem estática" quer dizer busca de texto no commit lido. "Ao vivo" quer dizer consulta ao banco
de produção ou à API do serviço em 25/12/2026.

---

## 1. Arquitetura — nota 5,5 (peso ×2)

**Justificativa.** SPA em React com Supabase (banco, autenticação, arquivos, tempo real e funções)
é uma arquitetura adequada ao porte, e o projeto tem boas peças compartilhadas: autenticação das
funções, CORS, proteção contra SSRF, filas com DLQ e um barramento de eventos com contrato. Perde
nota porque nenhuma fronteira de camada é imposta por ferramenta: as telas falam direto com o banco,
a mesma regra de negócio vive em até quatro lugares (navegador, função, SQL e gatilho), o volume é
desproporcional ao time, e as decisões registradas não descrevem o sistema atual.

**Evidências.**
- 162 rotas em `src/app/AppRoutes.tsx`; 157 páginas carregadas sob demanda em `src/app/lazyPages.tsx:1` (contagem estática).
- 1.076 chamadas `supabase.from(` em 351 arquivos; 195 delas em 104 arquivos de páginas e componentes. O client do banco (`src/integrations/supabase/client.ts:12-22`) é importado por 438 arquivos (contagem estática).
- `.dependency-cruiser.cjs` só tem as regras de ciclo e de arquivo órfão; não há regra de camada.
- `src/hooks` tem 549 arquivos soltos na raiz da pasta (contagem estática).
- A mesma regra em três camadas, com fórmulas diferentes: lead score no navegador (`src/hooks/useLeadScore.ts:41`), na função (`supabase/functions/lead-scorer/index.ts:38`) e em gatilho SQL (`supabase/migrations/20261207310000_recupera_triggers_producao.sql:37`).
- 26 ADRs em `docs/adr/`, com os números 010 e 020 repetidos (`docs/adr/README.md:57-59`); a ADR-018 descreve `strict` desligado, e hoje `tsconfig.app.json:17` tem `strict: true`.
- Banco com 470 tabelas em `public` e mais 186 em `_dormant` (ao vivo).
- A favor: autenticação das funções centralizada (`supabase/functions/_shared/auth.ts:121-137`), guarda de administrador (`supabase/functions/_shared/admin-guard.ts:33-56`), proteção contra SSRF (`supabase/functions/_shared/safe-http.ts:1`), filas com DLQ agendadas (`supabase/migrations/20261111210500_agenda_edge_functions_cron.sql:28`), zero ciclo de import (gate no CI).

**Gaps para 10/10.** Fronteira de camadas cobrada por ferramenta · uma casa para cada regra de
negócio · pastas por domínio · ADRs que descrevem o sistema real · banco sem peso morto.

**Caminho.** 5,5 → 7 (ARQ-1 e ARQ-3) → 8,5 (ARQ-2 e as ações LN-1 e MAN-2) → 10 (ARQ-4 e um ciclo sem nova exceção de camada).

**Ações corretivas.**

**[🟡 P2] [ARQUITETURA] ARQ-1 — Proibir acesso direto ao banco a partir de telas**
- Impacto: a regra de acesso a dado passa a ter um lugar só; trocar uma consulta deixa de exigir caçar 104 arquivos.
- Esforço: M para a regra e o baseline; GG para zerar o baseline.
- Tipo: config + código.
- Arquivos: `.dependency-cruiser.cjs`; páginas e componentes que importam `src/integrations/supabase/client.ts`.
- Descrição técnica: regra `forbidden` no dependency-cruiser de `^src/(pages|components)` para `^src/integrations/supabase/client`, com lista de exceções igual aos 104 arquivos de hoje, que só pode encolher (mesmo padrão de catraca já usado no repositório).
- Critério de aceite: arquivo novo de tela importando o client reprova o CI; a lista de exceções cai a cada ciclo.

**[🟡 P2] [ARQUITETURA] ARQ-2 — Organizar `src/hooks` por domínio**
- Impacto: reduz a recriação do que já existe (5 hooks de churn, 7 de notificação).
- Esforço: G.
- Tipo: código.
- Arquivos: `src/hooks` (549 arquivos na raiz).
- Descrição técnica: mover por domínio (contatos, empresas, carteira, pipeline, interações, admin, ia), um domínio por PR, sem mudar comportamento; teste de estrutura que recusa arquivo novo na raiz.
- Critério de aceite: 0 arquivo novo na raiz de `src/hooks`; typecheck e testes verdes a cada PR.

**[🟡 P2] [ARQUITETURA] ARQ-3 — ADRs vigentes**
- Impacto: o próximo agente para de seguir decisão que já foi revertida.
- Esforço: P.
- Tipo: procedimento.
- Arquivos: `docs/adr/README.md` e os arquivos da pasta.
- Descrição técnica: renumerar os 010 e 020 repetidos; marcar como "superada" as ADRs 001, 002, 005 e 018; escrever as que faltam: banco único canônico, DeepSeek como provedor de IA, saída do Bitrix24, barramento de eventos, hospedagem na Vercel, testes fora da produção.
- Critério de aceite: nenhum número repetido; cada ADR com estado e data; o índice bate com a pasta.

**[🟢 P3] [ARQUITETURA] ARQ-4 — Decidir o destino do schema `_dormant`**
- Impacto: 186 tabelas a menos para proteger, fazer backup e entender.
- Esforço: M.
- Tipo: migration (dado em produção: decisão do dono).
- Arquivos: migration nova.
- Descrição técnica: listar tamanho e última escrita de cada tabela; exportar para arquivo cifrado fora do banco; remover o schema depois de 30 dias sem leitura.
- Critério de aceite: decisão registrada por tabela; exportação restaurada em teste antes de qualquer `DROP`.

---

## 2. Autenticação — nota 6,0 (peso ×3)

**Justificativa.** A base é correta: Supabase Auth, sessão validada no servidor em cada função,
senha mínima de 12 caracteres, cadastro restrito por domínio dentro do banco e segundo fator
disponível. Perde nota porque o segundo fator quase não é usado e só é cobrado no navegador, a
sessão fica em `localStorage` sem PKCE, o bloqueio de tentativas de login é só local, a troca
obrigatória de senha pode ser desmarcada sem trocar a senha, e os dados em cache de um usuário não
são limpos em todos os caminhos de saída.

**Evidências.**
- Sessão validada com `auth.getUser()` nas funções (`supabase/functions/_shared/auth.ts:121-137`); comparação de segredo em tempo constante (`supabase/functions/_shared/auth.ts:28-67`).
- Cadastro restrito por domínio: gatilho `trg_valida_dominio_signup` ativo em `auth.users`; os 18 usuários são de 1 domínio; único provedor de identidade é e-mail (ao vivo). A tela de cadastro continua aberta (`src/pages/Auth.tsx:101`).
- Senha: mínimo de 12 caracteres (`src/domain/validationSchemas.ts:19-27`).
- Segundo fator: 1 usuário com fator verificado entre 18, havendo 2 administradores (ao vivo). A exigência vale só para administrador e é feita no navegador (`src/hooks/useMFAGuard.ts:75-77`, `src/hooks/useMFAGuard.ts:91-102`); nenhuma policy ou função do servidor exige nível `aal2`.
- Sessão em `localStorage`, sem `flowType: 'pkce'` (`src/integrations/supabase/client.ts:12-22`).
- Bloqueio de tentativas de login guardado em `localStorage` (`src/lib/rateLimiter.ts:12-19`); a tabela `login_attempts` teve 0 registros em 7 dias (ao vivo). Limites do próprio Supabase Auth: NÃO AUDITÁVEL (arquivo 7).
- Troca obrigatória de senha: a marca fica em `user_metadata`, que o próprio usuário pode editar (`src/hooks/useAuth.tsx:282-305`), e a função que a remove não confere se a senha mudou (`supabase/functions/clear-must-reset-flag/index.ts:56-62`).
- Cache: a limpeza do cache de consultas acontece em um caminho (`src/hooks/useAuth.tsx:332`), mas o evento `SIGNED_OUT` não limpa (`src/hooks/useAuth.tsx:142-148`); 368 chaves de consulta não levam o id do usuário (contagem estática; exemplo em `src/components/crm/RelationshipKPIsDashboard.tsx:84`).
- O `window.fetch` global é substituído para tentar renovar a sessão em 401 (`src/hooks/useAuth.tsx:192-232`).
- Passkey: o registro não tem verificação no servidor (`src/hooks/useWebAuthn.ts:41-66`).
- 46 funções com `verify_jwt = false`; 9 são públicas por desenho, entre elas `health-aggregate`, que só tem limite de requisições (leitura das 122 funções).
- **Servidor MCP com autenticação quebrada (risco latente):** ele compara o token recebido com o campo `token` da configuração (`supabase/functions/mcp-server/index.ts:228-234`), mas o gatilho da tabela troca esse campo por `***`. Com uma conexão ativa cadastrada, o texto `***` serviria de token. Hoje não há o que explorar: `connection_configs` tem 0 linhas, e o gatilho chama a cifragem sem o schema `extensions`, então cadastrar uma conexão tende a falhar (ao vivo; a falha na gravação é relatada pela PR #1037 e não foi reproduzida aqui). A PR #1037, aberta, corrige as duas coisas.

**Gaps para 10/10.** Segundo fator obrigatório para papéis sensíveis e cobrado no servidor ·
sessão com PKCE · bloqueio de tentativa no servidor · marcas de segurança fora do alcance do
usuário · troca de usuário sem resíduo em cache · token de integração conferido contra o segredo real.

**Caminho.** 6,0 → 7,5 (AUT-1 e AUT-2) → 8,5 (AUT-3 e AUT-4) → 10 (AUT-5, AUT-6 e configuração do Auth conferida no painel).

**Ações corretivas.**

**[🔴 P0] [AUTENTICAÇÃO] AUT-1 — Segundo fator obrigatório para administrador, cobrado no servidor**
- Impacto: uma senha de administrador vazada deixa de dar acesso total ao cadastro de 59.842 empresas.
- Esforço: M.
- Tipo: migration + código.
- Arquivos: `supabase/functions/_shared/admin-guard.ts`; migration nova; `src/hooks/useMFAGuard.ts`.
- Descrição técnica: no guarda de administrador das funções, recusar token cujo claim `aal` não seja `aal2`. No banco, policy restritiva nas tabelas de administração: `USING ((select auth.jwt()->>'aal') = 'aal2')` para quem tem papel `admin`. Cadastrar o fator do segundo administrador antes de ligar.
- Critério de aceite: token `aal1` de administrador recebe 403 nas funções de administração e 0 linhas nas tabelas de administração; fixture nova na pasta `tests/rls`; os 2 administradores com fator verificado.

**[🔴 P0] [AUTENTICAÇÃO] AUT-2 — Troca obrigatória de senha que não pode ser pulada**
- Impacto: usuário migrado não segue com a senha antiga.
- Esforço: P.
- Tipo: código.
- Arquivos: `supabase/functions/clear-must-reset-flag/index.ts`; `src/hooks/useAuth.tsx`.
- Descrição técnica: mover a marca para `app_metadata` (só o servidor grava) e só removê-la quando a data da última troca de senha do usuário for posterior à criação da marca.
- Critério de aceite: teste Deno em que chamar a função sem trocar a senha mantém a marca; `updateUser` pelo cliente não altera a marca.

**[🟠 P1] [AUTENTICAÇÃO] AUT-3 — Sair ou trocar de usuário limpa tudo**
- Impacto: o próximo usuário no mesmo navegador não vê dado do anterior.
- Esforço: P.
- Tipo: código.
- Arquivos: `src/hooks/useAuth.tsx`; `src/app/queryClient.ts`.
- Descrição técnica: chamar a limpeza do cache no evento `SIGNED_OUT` e quando o id do usuário mudar; incluir o id do usuário como prefixo das chaves de consulta por um wrapper único.
- Critério de aceite: teste que entra como A, sai, entra como B e não encontra dado de A no cache.

**[🟠 P1] [AUTENTICAÇÃO] AUT-4 — PKCE e bloqueio de tentativas no servidor**
- Impacto: fecha roubo de sessão por link e força bruta distribuída.
- Esforço: M.
- Tipo: código + config.
- Arquivos: `src/integrations/supabase/client.ts`; `src/lib/rateLimiter.ts`; painel do Supabase Auth.
- Descrição técnica: `flowType: 'pkce'` no client; conferir e registrar os limites do Auth (tentativas por IP, proteção de senha vazada, tempo de sessão); manter o contador local só como aviso de tela.
- Critério de aceite: login e recuperação de senha funcionando com PKCE no E2E; limites do Auth registrados em documento versionado.

**[🟡 P2] [AUTENTICAÇÃO] AUT-5 — Remover a passkey que não protege**
- Impacto: tira da tela um recurso de segurança que não autentica nada.
- Esforço: P.
- Tipo: código.
- Arquivos: `src/hooks/useWebAuthn.ts` e a tela de segurança.
- Descrição técnica: retirar a opção até existir verificação no servidor; o segundo fator por aplicativo já cobre a necessidade.
- Critério de aceite: nenhuma tela oferece passkey sem verificação no servidor.

**[🟠 P1] [AUTENTICAÇÃO] AUT-6 — Token do servidor MCP conferido no banco**
- Impacto: quando a primeira conexão for cadastrada, só o token verdadeiro abre o servidor MCP.
- Esforço: P (já existe PR aberta).
- Tipo: código + migration.
- Arquivos: `supabase/functions/mcp-server/index.ts`.
- Descrição técnica: concluir a PR #1037 (token comparado dentro do banco com o segredo cifrado; vazio e `***` recusados) e limitar por IP antes de procurar o token. Não cadastrar conexão do MCP antes disso.
- Critério de aceite: chamada com `***` recebe 401; cadastrar conexão funciona; teste de isolamento verde.

---

## 3. Autorização — nota 5,0 (peso ×3)

**Justificativa.** O modelo certo está montado e testado: RLS em todas as tabelas, papéis em tabela
própria que só administrador grava, funções privilegiadas com `search_path` fixo, visão por
carteira com teste. A nota cai porque há três caminhos de escalada ou de leitura indevida abertos
em produção (perfil editável pelo próprio usuário, "Pergunte ao CRM" e tarefas globais disparáveis
por qualquer usuário logado), 137 policies liberam leitura a qualquer usuário logado, e no front
a maioria das rotas só exige login.

**Evidências.**
- RLS ligada em 470 de 470 tabelas de `public`; forçada em 0; 1 tabela com RLS e nenhuma policy (`_stg_pac_nums`) (ao vivo).
- Papéis: gravação em `user_roles` só por administrador, coberta por teste (`tests/rls/user_roles_own_row.sql:57-66`); usuário novo nasce sem papel (`supabase/migrations/20261120153000_fix_handle_new_user_trigger_email.sql:7-22`).
- **Perfil editável (confirmado na configuração ao vivo, não explorado):** `authenticated` tem `UPDATE` nas 26 colunas de `profiles`; as policies "Users can update their own profile" e `singu_profiles_update` são `USING (auth.uid() = id)`, sem `WITH CHECK` e sem restrição de coluna; os gatilhos da tabela só cuidam de `updated_at`. A função `fn_usuario_app_id()` devolve `profiles.bitrix_user_id` do usuário e é a base da visão por carteira. Um vendedor pode gravar ali o identificador de outro vendedor.
- **"Pergunte ao CRM":** o SQL gerado pela IA roda com a chave de serviço (`supabase/functions/ask-crm/index.ts:149-156`) por `execute_readonly_query`, que é `SECURITY DEFINER` (`supabase/migrations/20261209170000_unifica_execute_readonly_query.sql:37-41`). Detalhe na dimensão Segurança, SEG-1.
- **Tarefas globais:** `requireCronSecretOrAuth` aceita qualquer usuário logado no lugar do segredo do agendador (`supabase/functions/_shared/auth.ts:513-526`); assim `check-health-alerts` (`supabase/functions/check-health-alerts/index.ts:194`) e `social-events-detector` (`supabase/functions/social-events-detector/index.ts:35`) podem ser disparadas por qualquer vendedor.
- 137 policies com `USING (true)` e 102 com `WITH CHECK (true)` (ao vivo). Leitura liberada a qualquer usuário logado em `users`, `user_goals`, `user_badges`, `commission_rules`, `sla_violations`, `territory_assignments`, `cadence_enrollments`, `system_config`, `feature_flags`, `automations`, `alert_rules`, entre outras.
- `vw_supplier_ranking` não tem `security_invoker` e tem `SELECT`, `INSERT`, `UPDATE` e `DELETE` concedidos a `authenticated` (ao vivo).
- Front: `RequirePermission` deixa passar quando a consulta de permissão falha (`src/components/auth/RequirePermission.tsx:26`); 92 das 109 rotas protegidas exigem só login (contagem estática); o papel `inteligencia_comercial` não está no enum gerado (`src/integrations/supabase/types.ts:69681-69688`).
- A favor: 0 funções `SECURITY DEFINER` sem `search_path`; `exec_sql` e `execute_readonly_query` só executáveis por `service_role`; as 12 funções privilegiadas abertas sem login são todas de página pública por token; acesso sem login a tabelas limitado a 2 (ao vivo).

**Gaps para 10/10.** Nenhuma coluna de vínculo ou papel gravável pelo próprio usuário · nenhuma
leitura com chave de serviço guiada por texto de usuário · toda policy aberta com justificativa
escrita · tarefas globais só por agendador ou administrador · permissão por rota com falha fechada.

**Caminho.** 5,0 → 7 (AZ-1, AZ-2, AZ-4, AZ-6) → 8,5 (AZ-3 e AZ-5) → 10 (matriz de RLS cobrindo todas as tabelas com dado de negócio).

**Ações corretivas.**

**[🔴 P0] [AUTORIZAÇÃO] AZ-1 — Travar as colunas sensíveis de `profiles`**
- Impacto: o vendedor deixa de poder trocar a própria carteira; protege a regra de visão por carteira decidida em dezembro.
- Esforço: P.
- Tipo: migration (DDL em produção: precisa do ok do dono).
- Arquivos: migration nova; fixture nova na pasta `tests/rls`.
- Descrição técnica:
  ```sql
  REVOKE UPDATE ON public.profiles FROM authenticated;
  GRANT UPDATE (first_name, last_name, avatar_url, phone, preferences) ON public.profiles TO authenticated;
  -- ajustar a lista às colunas que a tela de perfil realmente grava
  DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
  ALTER POLICY singu_profiles_update ON public.profiles
    USING ((select auth.uid()) = id) WITH CHECK ((select auth.uid()) = id);
  -- Rollback: GRANT UPDATE ON public.profiles TO authenticated; recriar a policy removida.
  ```
  Mudança de `bitrix_user_id` e de campos de vínculo passa a ser feita só por função de administrador.
- Critério de aceite: `UPDATE profiles SET bitrix_user_id = ...` como vendedor falha com erro de permissão; a tela de perfil continua salvando nome e preferências; fixture de RLS cobre os dois casos.

**[🔴 P0] [AUTORIZAÇÃO] AZ-2 — "Pergunte ao CRM" lendo com a identidade do usuário**
- Ver SEG-1 em [05_DIMENSOES_16_A_20.md](05_DIMENSOES_16_A_20.md). É a mesma ação; fica registrada aqui porque o efeito é de autorização.

**[🟠 P1] [AUTORIZAÇÃO] AZ-3 — Revisar as 137 policies abertas**
- Impacto: metas, regras de comissão, violações de SLA e dados de outros usuários deixam de ser legíveis por qualquer login.
- Esforço: G.
- Tipo: migration.
- Arquivos: migrations novas; `scripts/rls-matrix/rls-baseline.json`.
- Descrição técnica: classificar cada policy `USING (true)` em "catálogo interno" (fica, com comentário na policy) ou "dado de pessoa ou de dinheiro" (passa a filtrar por dono, carteira ou papel). Começar por `users`, `user_goals`, `commission_rules`, `sla_violations`, `territory_assignments` e `cadence_enrollments`.
- Critério de aceite: consulta em `pg_policies` por `qual = 'true'` devolve só tabelas da lista de catálogo; cada uma com `COMMENT ON POLICY`.

**[🟠 P1] [AUTORIZAÇÃO] AZ-4 — Tarefas globais só por agendador ou administrador**
- Impacto: um vendedor não consegue disparar varredura de todos os contatos nem gerar alertas em massa.
- Esforço: P.
- Tipo: código.
- Arquivos: `supabase/functions/_shared/auth.ts`; as funções que usam `requireCronSecretOrAuth`.
- Descrição técnica: quando não vier o segredo do agendador, exigir papel `admin` (reusar o guarda de administrador) em vez de qualquer usuário.
- Critério de aceite: teste Deno em que um usuário comum recebe 403 e o administrador e o agendador recebem 200.

**[🟡 P2] [AUTORIZAÇÃO] AZ-5 — Permissão por rota com falha fechada**
- Impacto: a tela deixa de abrir para quem não deveria quando a consulta de permissão falha.
- Esforço: M.
- Tipo: código.
- Arquivos: `src/components/auth/RequirePermission.tsx`; `src/app/AppRoutes.tsx`.
- Descrição técnica: em erro, mostrar estado de erro com botão de tentar de novo em vez dos filhos; declarar a permissão exigida nas 92 rotas que hoje só pedem login; regenerar os tipos para incluir o papel `inteligencia_comercial`.
- Critério de aceite: teste da rota com consulta de permissão falhando não renderiza o conteúdo; toda rota protegida declara permissão ou está numa lista explícita de "qualquer usuário".

**[🔴 P0] [AUTORIZAÇÃO] AZ-6 — Views sem `security_invoker`**
- Impacto: fecha leitura que ignora a RLS das tabelas de origem.
- Esforço: P.
- Tipo: migration (DDL em produção: precisa do ok do dono).
- Arquivos: migration nova.
- Descrição técnica: `ALTER VIEW public.vw_supplier_ranking SET (security_invoker = true); REVOKE INSERT, UPDATE, DELETE ON public.vw_supplier_ranking FROM authenticated;` e o mesmo `security_invoker` em `evento_fila_saude`.
- Critério de aceite: 142 de 142 views com `security_invoker`; nenhuma view com escrita concedida a `authenticated`.

---

## 4. Banco de Dados — nota 4,5 (peso ×2)

**Justificativa.** Os fundamentos de modelagem estão certos: chave primária em todas as tabelas,
chaves estrangeiras validadas, 567 CHECKs, `timestamptz` e `numeric` em todo lugar, limites de
tempo por papel, extensões de diagnóstico carregadas. A nota fica abaixo da metade pelo estado
operacional: consultas centrais com média acima de 2 segundos, mais da metade dos índices sem uso,
uma tabela de auditoria que ocupa 65% do banco, 24 gatilhos em `contacts` com duplicatas, um
histórico de migrations que não bate com o repositório, e a produção usada como banco de teste.

**Evidências (ao vivo, salvo indicação).**
- Modelo: 470 PK; 459 FK, nenhuma não validada (ação ao apagar: cascade 222, no action 164, set null 65, restrict 8); 0 colunas `timestamp` sem fuso; valores monetários em `numeric` (23 colunas `double precision` no banco todo).
- Limites: `statement_timeout` de 8 s para usuário logado e 3 s para anônimo; SSL ligado; senhas em `scram-sha-256`; `pg_stat_statements`, `pgaudit` e `auto_explain` carregados. `log_min_duration_statement` está em -1 (consulta lenta não vai para o log).
- Conexões: `max_connections` 60, com 40 em uso no momento da leitura.
- Consultas mais caras (`pg_stat_statements`): listagem de `companies` pela API com 22.447 chamadas e média de 2.522 ms; segunda consulta de `companies` com 14.302 chamadas e média de 1.366 ms; `contacts` com 10.366 chamadas e média de 834 ms; `get_overdue_tasks()` com 24.382 chamadas e média de 2.093 ms; `pg_advisory_xact_lock` com 2.583 chamadas e média de 11,1 s.
- Leitura sequencial: `interactions` com 54.791 varreduras completas (2,67 bilhões de linhas lidas); `companies` com 49.354 (2,42 bilhões); `interactions_audit` com 25.998 varreduras completas contra 541 por índice.
- Índices: 792 de 1.410 nunca usados (76 MB) e 20 grupos duplicados. O contador de estatísticas não tem data de reinício registrada, então o "nunca" vale para todo o período disponível.
- `audit_log`: 2.632 MB de 4.053 MB, cerca de 402.700 linhas, tabela comum (não particionada), registro mais antigo de 12/04/2026.
- `contacts` tem 24 gatilhos: dois incrementam `version` (`tr_increment_contact_version` e `contacts_increment_version`), a mesma função de sincronização está ligada duas vezes, e há 4 gatilhos de `updated_at`. `companies` tem 16 e `interactions` 18.
- Migrations: 1.343 linhas no ledger contra 1.340 arquivos; 89 nomes repetidos no ledger; 3 arquivos com a versão `20261222120000` no repositório; a migration `supabase/migrations/20261222120000_ai_gateway_budget_por_usuario.sql:1` não está no ledger, mas seus objetos existem em produção (coluna `max_calls_per_user_day` e a função com a nova assinatura). As PRs #1021, #1023 e #1040, abertas, tratam partes disso.
- O verificador de sincronia usa um conjunto por versão e não roda no CI (`scripts/migration/verify/ledger-sync.mjs:22`). Aplicar migration é manual (`docs/RUNBOOK.md:110-114`).
- Produção como banco de teste: blocos `DO` das fixtures de teste aparecem no `pg_stat_statements` (416 chamadas com média de 16 s; 296 com média de 13 s), assim como `SELECT pg_sleep` com 5.584 chamadas de cerca de 30 s. O script confirma (`tests/rls/run.sh:115-143`).
- 425 tabelas de `public` nunca passaram por `ANALYZE` (quase todas pequenas ou vazias).
- A favor: reconstruir o banco do zero a partir das migrations funciona (`scripts/ci/banco-descartavel.sh:4-6` descreve o banco descartável usado no CI).

**Gaps para 10/10.** Consultas centrais abaixo de 300 ms · índices só os usados · trilha de
auditoria particionada e com retenção · um gatilho por finalidade · ledger igual ao repositório,
aplicado por pipeline · nenhum teste dentro da produção.

**Caminho.** 4,5 → 6 (BD-1 e BD-4) → 8 (BD-2, BD-3, BD-5) → 10 (BD-6 e CI-1, com três meses de ledger sem divergência).

**Ações corretivas.**

**[🔴 P0] [BANCO DE DADOS] BD-1 — Consultas lentas de empresas, contatos e tarefas atrasadas**
- Impacto: as telas mais usadas pelo vendedor deixam de esperar de 1 a 2,5 segundos por consulta e param de encostar no limite de 8 segundos.
- Esforço: M.
- Tipo: migration + código (índice em produção: precisa do ok do dono).
- Arquivos: migrations novas; hooks de listagem de empresas e de contatos.
- Descrição técnica: tirar o plano das 4 consultas do topo com `EXPLAIN (ANALYZE, BUFFERS)`; criar índice composto para o filtro e a ordenação da listagem (`CREATE INDEX CONCURRENTLY`); reescrever `get_overdue_tasks()` para usar índice parcial em tarefas abertas; conferir se a policy de leitura chama função por linha e envolver em `(select ...)`. A PR #1039, aberta, já trata das funções de Contatos.
- Critério de aceite: média das 4 consultas abaixo de 300 ms no `pg_stat_statements` uma semana depois; nenhuma varredura completa nova em `companies` e `interactions` nas listagens.

**[🟠 P1] [BANCO DE DADOS] BD-2 — `audit_log` particionado e com retenção**
- Impacto: o banco para de crescer 65% por conta de uma tabela; backup e restauração ficam mais rápidos.
- Esforço: G.
- Tipo: migration (dado em produção: decisão do dono sobre o prazo de guarda).
- Arquivos: migration nova.
- Descrição técnica: nova tabela particionada por mês; mover em lotes; job mensal que exporta e remove partição vencida; gatilho de auditoria que não grava a linha inteira quando só mudaram colunas derivadas (ver DI-4).
- Critério de aceite: `audit_log` particionada; tamanho total menor que 30% do banco; consulta de histórico de uma entidade usando índice.

**[🟠 P1] [BANCO DE DADOS] BD-3 — Limpeza de índices**
- Impacto: escrita mais barata em `companies`, `contacts` e `interactions`; 76 MB a menos.
- Esforço: M.
- Tipo: migration (DDL em produção: precisa do ok do dono).
- Arquivos: migrations novas.
- Descrição técnica: remover primeiro os 20 grupos duplicados (risco zero); para os 792 sem uso, registrar a data de hoje como marco, observar 30 dias e remover em lotes com `DROP INDEX CONCURRENTLY`, preservando os que sustentam PK, UNIQUE e FK.
- Critério de aceite: 0 grupos duplicados; índices sem uso abaixo de 10% do total.

**[🟠 P1] [BANCO DE DADOS] BD-4 — Ledger igual ao repositório**
- Impacto: fim da dúvida sobre o que está aplicado em produção; o `db push` volta a funcionar.
- Esforço: M.
- Tipo: procedimento + config.
- Arquivos: `scripts/migration/verify/ledger-sync.mjs`; workflow de CI; migrations com versão repetida.
- Descrição técnica: concluir as PRs #1021, #1023 e #1040; corrigir o verificador para comparar versão e nome; rodar o verificador no CI em toda PR que toque migrations; gate que recusa versão repetida. Ver CI-5.
- Critério de aceite: relatório "ledger contra repositório" com diferença 0 por 4 semanas; PR com versão repetida reprova.

**[🟡 P2] [BANCO DE DADOS] BD-5 — Um gatilho por finalidade nas tabelas quentes**
- Ver DI-4 em [03_DIMENSOES_06_A_10.md](03_DIMENSOES_06_A_10.md).

**[🟡 P2] [BANCO DE DADOS] BD-6 — Folga de conexões e log de consulta lenta**
- Impacto: evita repetir o esgotamento de conexões de 09 e 10/12.
- Esforço: P.
- Tipo: config.
- Arquivos: configuração do projeto Supabase; workflows que usam `PGHOST`.
- Descrição técnica: usar o pooler em modo transação para CI e scripts; `log_min_duration_statement` em 1000 ms; alerta quando as conexões em uso passarem de 80%.
- Critério de aceite: pico de conexões abaixo de 70% em uma semana; consultas acima de 1 s aparecendo no log.

---

## 5. CI/CD — nota 4,5 (peso ×1)

**Justificativa.** A parte de verificação é acima da média para o tamanho do time: lint sem avisos,
typecheck estrito, cobertura com piso, `deno check` nas 122 funções, auditoria de dependências,
orçamento de bundle e guardas sobre a própria esteira. A nota cai por quatro motivos: a esteira de
PR executa código não revisado com credencial administrativa do banco de produção; não há portão
entre o merge e a produção; a `main` ficou vermelha em 5 envios seguidos e o site continuou sendo
publicado; e a entrega de funções e de banco é manual, sem aprovação formal nem versão fixa.

**Evidências.**
- Gates do job `build-and-test` em `.github/workflows/ci.yml`: varredura de segredos (linhas 25-38), depcruise, `deno test` e `deno check` (109-137), typecheck (198-206), ESLint com `--max-warnings=0` (208-217), `npm audit` (219-220), build, Playwright (228-252), Vitest com cobertura (264-265), matriz de RLS (267-278), tamanho de bundle (290-291), Lighthouse (293-295).
- **Teste dentro da produção:** a matriz de RLS abre uma transação no banco de produção, aplica nela as migrations pendentes da PR com espera de lock de 90 s e roda 81 fixtures (`tests/rls/run.sh:115-143`), com as credenciais `PG*` do repositório (`.github/workflows/ci.yml:267-278`). O próprio código registra o incidente de disputa de conexão e de lock (`scripts/ci/banco-descartavel.sh:4-6`, `tests/rls/run.sh:172-173`). O substituto em banco descartável existe, mas é só informativo (`continue-on-error: true` em `.github/workflows/ci.yml:306`).
- **`main` vermelha:** o CI falhou em 5 envios seguidos, de `f32fbc5` (24/12) a `fd6c929` (25/12). Em `73f86a6` a falha foi no E2E; em `95ff461` e `fd6c929`, na matriz de RLS (API do Actions). A Vercel publicou `73f86a6` e `fd6c929` em produção mesmo assim: o deploy é disparado pelo merge, não pelo CI (`AGENTS.md:23`).
- Proteção da `main`: 1 check obrigatório, 0 aprovações (API). `AGENTS.md:68` manda o agente autor mergear a própria PR; `CONTRIBUTING.md:49` diz que toda PR precisa de 1 aprovação.
- Deploy de funções: só manual, sem `environment`, sem `timeout`, com a CLI em `version: latest` (`.github/workflows/deploy-edge-functions.yml:90`). Última execução: 24/12 14h05.
- Migrations: aplicadas à mão (`docs/RUNBOOK.md:110-114`); nenhum workflow aplica.
- Lighthouse não reprova: as 7 asserções são `warn` (`lighthouserc.json:13-19`).
- 33 de 52 referências a actions usam tag e não SHA; `build-and-test` não tem `timeout-minutes` (contagem estática).
- 12 arquivos de teste Deno (130 casos) ficam fora do CI porque o guarda de inventário só enxerga o sufixo `_test.ts` (`scripts/ci/check-test-inventory.mjs:110`).
- O workflow "Contexto para agentes de IA" roda de hora em hora (`.github/workflows/contexto.yml:44`) e falhou em cerca de 17 das últimas 18 execuções (API). A PR #1012, aberta, trata disso.
- Nenhum workflow avisa alguém quando falha; os cabeçalhos dos próprios arquivos dizem "avisa: ninguém".
- Sem tag de versão e sem release (API); `package.json:4` em `0.0.0`.

**Gaps para 10/10.** Nenhum job de PR toca a produção · produção só recebe o que passou no CI ·
entrega de funções e de banco com aprovação registrada, versão fixa e caminho de volta · falha na
`main` e nos agendados chega ao dono · todos os testes do disco rodando · versão e changelog por
entrega.

**Caminho.** 4,5 → 6,5 (CI-1, CI-2) → 8 (CI-3, CI-4, CI-5) → 10 (CI-6, CI-7 e três meses de `main` verde com entrega rastreável).

**Ações corretivas.**

**[🔴 P0] [CI/CD] CI-1 — Tirar a produção da esteira de PR**
- Impacto: uma PR com erro, ou maliciosa, deixa de poder travar ou alterar o banco de produção antes de qualquer revisão (INFR-048, INFR-049).
- Esforço: M.
- Tipo: config (CI e segredos: decisão do dono).
- Arquivos: `.github/workflows/ci.yml`; `tests/rls/run.sh`; `scripts/ci/banco-descartavel.sh`.
- Descrição técnica: o job em banco descartável vira o gate (remover `continue-on-error`); os passos que usam `secrets.PG*` saem do evento `pull_request` e ficam só em `push` na `main`, agendados e manuais; `tests/rls/run.sh` recusa rodar quando o host for o de produção e o evento for PR; trocar a senha do usuário de banco usado no CI depois da mudança.
- Critério de aceite: busca por `secrets.PG` nos workflows só encontra jobs com condição de push, agenda ou disparo manual; matriz de RLS verde em 10 execuções seguidas no banco descartável; `pg_stat_statements` sem bloco `DO` de fixture novo em produção.

**[🔴 P0] [CI/CD] CI-2 — `main` vermelha vira aviso, e a matriz de RLS volta a passar**
- Impacto: o dono fica sabendo no mesmo dia que a esteira quebrou; hoje são 5 envios vermelhos em silêncio.
- Esforço: P.
- Tipo: config (CI: decisão do dono).
- Arquivos: `.github/workflows/ci.yml`.
- Descrição técnica: ler o resumo das falhas da matriz de RLS e do E2E e corrigir a causa; passo final `if: failure() && github.ref == 'refs/heads/main'` que abre ou atualiza uma issue fixa e manda mensagem ao dono (e-mail pelo Resend ou WhatsApp pelo Zapp).
- Critério de aceite: falha proposital em branch de teste gera a issue e a mensagem; CI da `main` verde.

**[🟠 P1] [CI/CD] CI-3 — Portão antes da produção**
- Impacto: código com teste vermelho não chega ao usuário.
- Esforço: M.
- Tipo: config (CI e deploy: decisão do dono).
- Arquivos: `vercel.json`; workflow novo de deploy do front.
- Descrição técnica: desligar o deploy automático da `main` na Vercel e promover por workflow disparado quando o CI da `main` termina com sucesso, seguido de uma verificação simples da página e do endpoint de saúde. Alternativa sem mudar o disparo: exigir os checks do GitHub na Vercel antes de promover.
- Critério de aceite: um commit com teste vermelho na `main` não muda o deployment de produção; o tempo de merge até produção fica medido.

**[🟠 P1] [CI/CD] CI-4 — Endurecer o deploy de funções**
- Impacto: publicar função passa a ter aprovação, versão reprodutível e caminho de volta.
- Esforço: P.
- Tipo: config (CI: decisão do dono).
- Arquivos: `.github/workflows/deploy-edge-functions.yml`.
- Descrição técnica: `environment: producao` com aprovação do dono; `timeout-minutes: 30`; CLI em versão fixa; entrada `ref` para publicar um commit anterior (rollback); passar entradas por `env:` em vez de interpolar no shell; verificação de cada função publicada.
- Critério de aceite: rollback ensaiado uma vez com `ref` anterior e tempo anotado; nenhuma ocorrência de `version: latest` nos workflows.

**[🟠 P1] [CI/CD] CI-5 — Migrations por pipeline, com guardas**
- Impacto: fim das migrations aplicadas à mão e fora do registro.
- Esforço: M.
- Tipo: config + procedimento (DDL em produção: aprovação do dono em cada execução).
- Arquivos: workflow novo; `.github/workflows/estado-real.yml`.
- Descrição técnica: gate em toda PR que toque migrations: versão única, nome no padrão, bloco de rollback comentado. Workflow manual com `environment: producao` que aplica só as versões ausentes do ledger e falha se o ledger tiver versão que o repositório não tem.
- Critério de aceite: segunda migration com a mesma versão reprova; toda aplicação em produção fica registrada numa execução aprovada.

**[🟡 P2] [CI/CD] CI-6 — Higiene da esteira**
- Impacto: CI mais rápido e menos exposto a action alterada por terceiros.
- Esforço: M.
- Tipo: config.
- Arquivos: os 14 workflows; `lighthouserc.json`; `scripts/ci/check-test-inventory.mjs`.
- Descrição técnica: fixar por SHA as 33 referências por tag; `timeout-minutes` em todo job; separar `build-and-test` em jobs paralelos, com testes unitários antes do E2E; uma versão de Node para todos; Lighthouse com limiar que reprova ou fora da lista de gates; incluir os 12 arquivos `.test.ts` de funções no `deno test` (sufixo `/(_test|\.test)\.ts$/` no guarda).
- Critério de aceite: 0 action por tag; tempo de CI de PR medido antes e depois; 672 de 672 casos `Deno.test` executados.

**[🟠 P1] [CI/CD] CI-7 — Consertar ou desligar o workflow "Contexto"**
- Impacto: fim de 24 falhas por dia que escondem as falhas que importam.
- Esforço: P (PR #1012 aberta).
- Tipo: config.
- Arquivos: `.github/workflows/contexto.yml`.
- Descrição técnica: concluir a PR #1012; se o snapshot continuar instável, reduzir para 1 vez por dia e corrigir o texto que diz "10 minutos".
- Critério de aceite: 7 dias com taxa de sucesso acima de 95%.
