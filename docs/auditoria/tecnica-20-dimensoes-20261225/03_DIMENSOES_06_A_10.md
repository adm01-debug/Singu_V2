# Dimensões 6 a 10

Data Integrity · Documentação · Infraestrutura/DevOps · Logging/Monitoring · Observabilidade

Escalas de prioridade, esforço e tipo: ver [00_LEIA_PRIMEIRO.md](00_LEIA_PRIMEIRO.md).

---

## 6. Data Integrity — nota 4,5 (peso ×3)

**Justificativa.** Há proteção real onde o dono decidiu regra: interações não podem ser apagadas
nem truncadas (gatilhos ativos, conferidos ao vivo), contatos e empresas têm trava otimista, as
integrações usam chave de idempotência, e todas as chaves estrangeiras estão validadas. A nota fica
abaixo da metade porque os fundamentos de um cadastro central falham: não há unicidade de CNPJ e já
existem 433 CNPJs repetidos entre empresas ativas; a trilha de auditoria não diz quem alterou; 28 pontos do front gravam
em várias tabelas sem transação; e a recuperação de desastre não tem cópia fora do provedor nem
recuperação a um ponto no tempo provada.

**Evidências.**
- **CNPJ sem unicidade (ao vivo):** 59.842 empresas, 51.698 com CNPJ, 433 CNPJs repetidos entre empresas ativas (870 linhas); contando as excluídas logicamente são 505 (1.014 linhas). Os únicos índices únicos de `companies` são a chave primária e `bitrix_company_id`. `contacts` só tem a chave primária como única.
- **Interações nunca apagadas (ao vivo):** gatilhos `bloqueia_exclusao` e `bloqueia_truncate` presentes e habilitados em `interactions`, `interactions_audit`, `whatsapp_messages` e `call_logs`; políticas de retenção dessas 4 tabelas inativas. Não existe teste de regressão para essa regra (contagem estática em `tests/rls`).
- **Trava otimista:** coluna `version` só em `contacts` e `companies` (ao vivo). Em `contacts` há dois gatilhos incrementando a versão na mesma gravação (`tr_increment_contact_version` e `contacts_increment_version`), e a chegada de uma interação atualiza o contato e sobe a versão, o que pode devolver conflito a quem está editando.
- **Auditoria sem autor:** os gatilhos de escrita gravam o dono do registro, não quem fez a alteração (`supabase/migrations/20261005230000_fix_contacts_companies_write_triggers.sql:20-41`). Quando o gestor altera a empresa de um vendedor, a trilha aponta o vendedor.
- **Gravação em várias tabelas sem transação:** 28 arquivos do front (contagem estática). Exemplos: `src/hooks/useNextBestAction.ts:149-168`, `src/hooks/useSequences.ts:241-270`, `src/hooks/useDocumentTemplates.ts:208-230`, `src/hooks/useEmailCampaigns.ts:163-171`, `src/components/contact-detail/MetricOverrideFlow.tsx:48-58`. Falha no meio deixa metade gravada.
- **Exclusão lógica parcial:** `deleted_at` existe em 12 tabelas (ao vivo); as policies de leitura do dono não escondem o excluído (leitura das migrations).
- **Dado calculado no navegador e gravado no banco:** o RFM é calculado sobre leitura limitada e persistido (`src/hooks/useRFMAnalysis.ts:105`, `src/hooks/useRFMAnalysis.ts:166`); a tela de notificações regrava o objeto inteiro de preferências (`src/pages/Notificacoes.tsx:70`).
- **Webhook sem idempotência:** reentrega do Lux cria contato repetido (`supabase/functions/lux-webhook/index.ts:119-131`).
- **LGPD:** a anonimização é por empresa e não alcança trilhas e tabelas satélite do titular (`supabase/migrations/20261209140000_corrige_lgpd.sql:44-98`).
- **Ação ao apagar:** 222 de 459 chaves estrangeiras são `ON DELETE CASCADE` (ao vivo); apagar um usuário ou uma empresa pode levar histórico junto.
- **Backup e recuperação:** `wal_level` lógico e `archive_mode` ligado (ao vivo). O documento de desastre diz que a recuperação a um ponto no tempo está desligada e nunca foi provada (`docs/DISASTER_RECOVERY.md:21`, `docs/DISASTER_RECOVERY.md:83`); existe 1 ensaio de restauração registrado (`docs/dr-drills/2026-12-restore.md:11`); não há cópia fora do provedor (INFR-098, INFR-099). O estado atual no painel: NÃO AUDITÁVEL (arquivo 7).
- **A favor:** 470 de 470 tabelas com chave primária; 0 chave estrangeira não validada; 567 CHECKs; webhook de entrada com assinatura HMAC e nonce; e-mail com chave de idempotência; fila de eventos com DLQ.

**Gaps para 10/10.** Chave natural única no cadastro central · trilha com autor, papel e origem ·
toda gravação em 2 ou mais tabelas numa transação · um gatilho por finalidade · cópia externa e
recuperação a um ponto no tempo provadas · regra "nunca apagar" com teste · exclusão lógica imposta
pela RLS · LGPD por titular.

**Caminho.** 4,5 → 6 (DI-1, DI-7) → 8 (DI-2, DI-3, DI-4, DI-5) → 10 (DI-6, DI-8 e dois ensaios de restauração seguidos com evidência).

**Ações corretivas.**

**[🔴 P0] [DATA INTEGRITY] DI-1 — CNPJ único em `companies`**
- Impacto: o cadastro central para de aceitar a mesma empresa duas vezes; hoje 870 empresas ativas disputam 433 CNPJs, o que divide histórico, carteira e métricas.
- Esforço: M (a mesclagem é a parte longa).
- Tipo: migration + procedimento (mescla dado em produção: decisão do dono).
- Arquivos: migration nova; fixture nova na pasta `tests/rls`; formulário de empresa.
- Descrição técnica: listar os 433 grupos ativos; mesclar com a função atômica de mesclagem que já existe, um lote por vez; depois criar o índice:
  ```sql
  CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS companies_cnpj_digitos_unico
    ON public.companies ((regexp_replace(cnpj, '\D', '', 'g')))
    WHERE cnpj IS NOT NULL AND btrim(cnpj) <> '' AND deleted_at IS NULL;
  -- Rollback: DROP INDEX CONCURRENTLY IF EXISTS public.companies_cnpj_digitos_unico;
  ```
  Na tela, tratar o erro 23505 como "empresa já cadastrada".
- Critério de aceite: a consulta de duplicados devolve 0; inserir o mesmo CNPJ com e sem máscara falha com 23505; fixture de RLS cobrindo o caso.

**[🟠 P1] [DATA INTEGRITY] DI-2 — Auditoria com autor, papel e origem**
- Impacto: passa a ser possível responder "quem mudou isto".
- Esforço: M.
- Tipo: migration.
- Arquivos: migration nova alterando as funções de gatilho de auditoria; tela de histórico.
- Descrição técnica: colunas `actor_id`, `actor_role` e `origem` em `audit_log` e `interactions_audit`; o gatilho grava `(select auth.uid())`, o papel do token e a origem (`api`, `edge:<nome>`, `cron:<job>`); `user_id` passa a significar só o dono do registro; unificar as funções de auditoria em uma.
- Critério de aceite: gestor altera empresa do vendedor A e a trilha mostra o gestor como autor e A como dono; alteração por job mostra origem `cron:` e autor nulo.

**[🟠 P1] [DATA INTEGRITY] DI-3 — Gravações em várias tabelas dentro de função transacional**
- Impacto: fim de registro pela metade quando a rede cai no meio.
- Esforço: G.
- Tipo: migration + código.
- Arquivos: os 28 pontos do front, a começar por `src/hooks/useNextBestAction.ts`, `src/hooks/useSequences.ts`, `src/hooks/useDocumentTemplates.ts`, `src/hooks/useEmailCampaigns.ts` e `src/components/contact-detail/MetricOverrideFlow.tsx`.
- Descrição técnica: uma função SQL `SECURITY INVOKER` por fluxo, com `FOR UPDATE` na linha principal e retorno idempotente quando o estado final já foi atingido; o front troca as chamadas em sequência por uma chamada à função.
- Critério de aceite: teste do front que simula falha no meio não deixa resíduo; contagem dos pontos sem transação cai de 28 para 0 nos fluxos que criam ou alteram entidade de negócio.

**[🟠 P1] [DATA INTEGRITY] DI-4 — Um gatilho por finalidade em `contacts`, `companies` e `interactions`**
- Impacto: editar um contato enquanto chega mensagem deixa de dar conflito; menos linhas de auditoria inúteis.
- Esforço: M.
- Tipo: migration (DDL em produção: precisa do ok do dono).
- Arquivos: migration nova.
- Descrição técnica: remover o gatilho de versão repetido e a segunda ligação da função de sincronização; manter um só gatilho de `updated_at`; a versão só sobe quando muda coluna editável por pessoa; recálculo derivado só grava quando o valor mudou (`IS DISTINCT FROM`).
- Critério de aceite: inserir 1 interação gera no máximo 1 `UPDATE` em `contacts`, nenhuma mudança de `version` e 1 linha de auditoria.

**[🟠 P1] [DATA INTEGRITY] DI-5 — Cópia externa e recuperação a um ponto no tempo**
- Impacto: perda máxima de dado deixa de ser "desde o último backup diário do provedor" e deixa de depender de um único fornecedor.
- Esforço: M.
- Tipo: config + procedimento (custo: decisão do dono).
- Arquivos: `.github/workflows/restore-drill.yml`; `docs/DISASTER_RECOVERY.md`.
- Descrição técnica: contratar a recuperação a um ponto no tempo no Supabase; workflow diário com `pg_dump`, cifragem e envio para armazenamento com retenção travada em outra conta; ensaio mensal agendado que restaura e compara contagens.
- Critério de aceite: restauração de um ponto histórico registrada; arquivo do dia anterior presente e não apagável; 3 meses seguidos de ensaio com evidência.

**[🟡 P2] [DATA INTEGRITY] DI-6 — LGPD por titular**
- Impacto: pedido de anonimização de uma pessoa passa a ser atendível de ponta a ponta.
- Esforço: G.
- Tipo: migration + código.
- Arquivos: migration nova; função de administração do sistema.
- Descrição técnica: função que, numa transação, anonimiza o contato e as tabelas satélite, troca por `UPDATE` o texto das interações daquele titular (sem apagar, respeitando a regra do dono), limpa os dados antigos da trilha mantendo o esqueleto, e grava quem pediu e quando.
- Critério de aceite: depois da chamada, a busca pelo e-mail, telefone, CPF ou nome do titular em todas as tabelas com `contact_id` devolve 0; a contagem de interações não muda.

**[🔴 P0] [DATA INTEGRITY] DI-7 — Teste de regressão para "interações nunca são apagadas"**
- Impacto: a regra mais forte do dono deixa de depender de ninguém remover um gatilho por engano.
- Esforço: P.
- Tipo: código (teste).
- Arquivos: fixture nova na pasta `tests/rls`.
- Descrição técnica: fixture que confere a presença e o estado dos dois gatilhos nas 4 tabelas, tenta `DELETE` e `TRUNCATE` esperando erro e falha se houver política de retenção ativa nelas.
- Critério de aceite: remover o gatilho numa branch de prova reprova a matriz.

**[🟡 P2] [DATA INTEGRITY] DI-8 — Exclusão lógica imposta pela RLS**
- Impacto: registro excluído some de todas as leituras do vendedor, e `DELETE` direto pela API deixa de existir para contato e empresa.
- Esforço: M.
- Tipo: migration.
- Arquivos: migration nova.
- Descrição técnica: policy restritiva de leitura `deleted_at IS NULL` (administrador vê tudo) em `contacts`, `companies` e `customers`; remover as policies de `DELETE` do dono; restauração só por função.
- Critério de aceite: `DELETE` direto falha para quem não é administrador; excluído não aparece em nenhuma listagem; restaurar funciona.

---

## 7. Documentação — nota 5,0 (peso ×1)

**Justificativa.** O que um operador precisa na hora do aperto existe e está em dia: o manual de
operação foi revisado em 22/12, o plano de desastre é honesto sobre o que não funciona, e há guarda
automática de citações quebradas. Em volta disso há cerca de 99 documentos de estado e de auditoria
com afirmações incompatíveis entre si, a API documentada em 25%, o dicionário de dados em 56% e o
histórico de mudanças parado em abril.

**Evidências.**
- Manual de operação atual: versão de 22/12/2026 (`docs/RUNBOOK.md:11`). Erros pontuais: cita agendamentos de snapshot de saúde que não existem no banco (`docs/RUNBOOK.md:558-559`; a lista de jobs ao vivo não tem nenhum deles) e atribui a `check-health-alerts` um papel que ela não tem (`docs/RUNBOOK.md:517`).
- API: o documento cobre 30 das 122 funções e se apresenta como completo (`docs/EDGE_FUNCTIONS_API.md:3`).
- Dicionário de dados: 262 tabelas, gerado em maio (`docs/data-dictionary.md:3`); a produção tem 470.
- `CHANGELOG.md`: última versão datada de 20/04/2026; a `main` recebe commits todos os dias.
- `README.md` com nome de repositório antigo, contagem de funções antiga e sem seção de deploy (leitura do arquivo).
- Contradições: `docs/qa/CERTIFICATION_10_10.md:26` marca como cobertas 3 jornadas de E2E que nunca rodam (`e2e/support/auth.ts:13-17`); `docs/agentes/banco-edge-ci.md:23` diz que o deploy de funções é automático, e ele é manual; `CONTRIBUTING.md:49` exige 1 aprovação por PR e `AGENTS.md:68` manda mergear sem aprovação; `docs/DISASTER_RECOVERY.md:84` fala em restauração mensal e o workflow não tem agenda.
- Backlog: o resumo fala em 943 itens abertos (`docs/auditoria/atualizacao-2026-12-14/README.md:3`); a planilha ao lado soma 899 não resolvidos (contagem do levantamento).
- Raiz do repositório com 10 documentos de estado ou auditoria de datas diferentes, um script solto que consulta a produção (`tmp_view_check.js`) e um PDF sem referência no código (`visita.pdf`, conteúdo não verificado).
- Um documento de dívida técnica menciona um token pessoal do GitHub pendente de revogação, com o valor truncado (`docs/TECH_DEBT.md:31`). Estado da revogação: NÃO VERIFICADO.
- A favor: os documentos antigos de "10/10" receberam aviso de registro histórico; a guarda de citações roda em toda PR (`scripts/docs/verificar-citacoes.mjs:1`); há 1 análise de incidente real (`docs/incidents/2026-10-12-ask-crm-leitura-de-papeis.md:3-4`).

**Gaps para 10/10.** Uma fonte por assunto · números gerados, não digitados · API e dicionário em
100% por geração · histórico separado do vigente · zero contradição entre os documentos de processo.

**Caminho.** 5,0 → 6,5 (DOC-1, DOC-2) → 8,5 (DOC-3, DOC-4) → 10 (um trimestre sem contradição nova).

**Ações corretivas.**

**[🟠 P1] [DOCUMENTAÇÃO] DOC-1 — Corrigir o que está errado nos documentos que as pessoas seguem**
- Impacto: o próximo agente não age com base em instrução falsa.
- Esforço: P.
- Tipo: procedimento.
- Arquivos: `README.md`; `docs/RUNBOOK.md`; `docs/agentes/banco-edge-ci.md`; `docs/qa/CERTIFICATION_10_10.md`; `docs/DISASTER_RECOVERY.md`; `CONTRIBUTING.md`.
- Descrição técnica: corrigir os pontos listados nas evidências; acrescentar ao README a seção "Deploy" (3 camadas, quem dispara, como voltar).
- Critério de aceite: cada contradição listada some; a contagem de funções do README bate com a pasta.

**[🟡 P2] [DOCUMENTAÇÃO] DOC-2 — Arquivar o histórico**
- Impacto: uma fonte por assunto; menos leitura errada.
- Esforço: M.
- Tipo: procedimento.
- Arquivos: os 10 documentos de estado da raiz; relatórios datados em `docs/`.
- Descrição técnica: mover para uma pasta de arquivo com aviso de registro histórico; deixar na raiz só README, AGENTS, CLAUDE, ARCHITECTURE, CONTRIBUTING e CHANGELOG; remover `tmp_view_check.js` e, depois de conferir o conteúdo, `visita.pdf`.
- Critério de aceite: no máximo 6 arquivos `.md` na raiz; nenhum script solto que acesse a produção.

**[🟡 P2] [DOCUMENTAÇÃO] DOC-3 — Documentação de API gerada**
- Impacto: 122 de 122 funções documentadas sem trabalho manual.
- Esforço: M.
- Tipo: código.
- Arquivos: script novo na pasta `scripts/docs`; `docs/EDGE_FUNCTIONS_API.md`; `.github/workflows/docs-ci.yml`.
- Descrição técnica: script que lê cada função (tipo de autenticação usada, esquema de entrada, método) e `supabase/config.toml`, gera o documento e tem modo de conferência no CI.
- Critério de aceite: PR que cria função sem regenerar o documento reprova.

**[🟢 P3] [DOCUMENTAÇÃO] DOC-4 — Dicionário de dados e changelog por geração**
- Impacto: dicionário sempre igual ao banco; histórico de entregas legível pelo dono.
- Esforço: M.
- Tipo: código + config.
- Arquivos: `docs/data-dictionary.md`; `CHANGELOG.md`; workflow do inventário semanal.
- Descrição técnica: regerar o dicionário a partir do inventário semanal do banco; gerar o changelog dos títulos das PRs (já seguem Conventional Commits) a cada entrega.
- Critério de aceite: contagem de tabelas do dicionário igual à do banco; última entrada do changelog com no máximo 7 dias.

---

## 8. Infraestrutura/DevOps — nota 4,0 (peso ×1)

**Justificativa.** A borda está bem configurada (HTTPS com HSTS, CSP, cabeçalhos corretos, banco
com SSL e senha forte por protocolo) e os segredos do código estão no lugar certo. A nota é baixa
porque existe um único ambiente, a produção, que também serve de banco de teste e de CI; o projeto
do site na Vercel guarda chave de serviço e senha do banco que um site estático não usa; quase nada
da produção é descrito por código; e a recuperação de desastre está pela metade.

**Evidências.**
- **Cabeçalhos em produção (ao vivo, resposta de `singu-v2.vercel.app`):** `strict-transport-security: max-age=63072000; includeSubDomains; preload`; CSP com `script-src 'self'` mais um hash, `object-src 'none'`, `frame-ancestors 'none'`; `x-frame-options: DENY`; `x-content-type-options: nosniff`; `referrer-policy` e `permissions-policy` restritivas.
- **Segredos de servidor no projeto do site (Vercel, só nomes lidos):** `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_SECRET_KEY`, `SUPABASE_JWT_SECRET`, `POSTGRES_PASSWORD`, `POSTGRES_URL`, `POSTGRES_URL_NON_POOLING` e `POSTGRES_PRISMA_URL` estão cadastradas em produção e também para o preview da branch `claude/feat-carteira-visibilidade-261216-1135`, onde não estão marcadas como "sensitive". O projeto é um site estático em Vite, sem funções de servidor, e o Vite só expõe ao navegador variáveis `VITE_*`, então elas não vão para o bundle. Mas ficam disponíveis ao build de produção e ao dessa branch, que executam código do repositório e de dependências. São 63 variáveis; o conector cortou o nome de 21 delas (não verificadas).
- **Um ambiente só:** não existe segundo projeto Supabase; os previews existem por PR; o CI lê e escreve na produção (ver CI-1). Para qual banco os previews apontam: NÃO VERIFICADO (nomes cortados pelo conector).
- **Firewall da Vercel:** sem configuração própria; proteção por senha, SSO e lista de IP desligadas (esperado para um app público com login próprio).
- **Produção como código:** `supabase/config.toml:1` declara 46 das 122 funções; não há seção de autenticação versionada; buckets e jobs vêm de migrations; não há Terraform nem compose.
- **Endereço de produção fixo em código:** 34 ocorrências em 15 migrations chamam a URL do projeto de produção nos jobs (contagem estática).
- **Versão de ferramenta:** Node 20, 22 e 24 misturados nos workflows; Vercel em Node 24; sem `.nvmrc` (contagem estática).
- **Custo:** a produção foi pausada pela Vercel em 14/12 por limite de gasto, segundo o backlog (NOVO-07); não há alerta de orçamento registrado.
- **Banco:** `max_connections` 60 com 40 em uso; papéis com `BYPASSRLS` são os de serviço do provedor (ao vivo). O papel usado pelo CI não pôde ser identificado (o valor do secret não é legível).
- **A favor:** rollback do front por promoção de deployment anterior disponível (deployments anteriores marcados como candidatos); permissões mínimas no topo dos 14 workflows; nenhum segredo escrito em código.

**Gaps para 10/10.** Ambiente de teste separado · nenhum segredo de servidor onde não é usado ·
produção descrita por código e conferida por máquina · credencial de CI de menor privilégio ·
ferramentas em versão fixa · alerta de custo antes do corte · recuperação de desastre completa.

**Caminho.** 4,0 → 5,5 (INF-1) → 7,5 (INF-2, INF-3) → 10 (INF-4, INF-5 e DI-5 provados).

**Ações corretivas.**

**[🔴 P0] [INFRAESTRUTURA] INF-1 — Tirar da Vercel os segredos que o site não usa, e trocar as chaves**
- Impacto: uma dependência maliciosa no build, um membro do time na Vercel ou um vazamento do projeto deixam de alcançar a chave que ignora toda a RLS e a senha do banco.
- Esforço: P.
- Tipo: config (segredos: decisão do dono).
- Arquivos: variáveis de ambiente do projeto `singu-v2` na Vercel; integração Supabase da Vercel.
- Descrição técnica: remover de produção e de preview as variáveis `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_SECRET_KEY`, `SUPABASE_JWT_SECRET` e todas as `POSTGRES_*`; desligar a sincronização automática da integração que as recria; como a cópia de preview não estava protegida, trocar a chave de serviço e a senha do banco depois da remoção e atualizar os lugares que realmente usam (funções e CI).
- Critério de aceite: a lista de variáveis do projeto só tem as `VITE_*` necessárias ao front; build e login funcionando; chaves antigas recusadas.

**[🟠 P1] [INFRAESTRUTURA] INF-2 — Ambiente de teste separado**
- Impacto: teste, preview e CI deixam de tocar dado real (INFR-048).
- Esforço: M.
- Tipo: config (custo: decisão do dono).
- Arquivos: workflows de CI; variáveis de Preview na Vercel; arquivo novo de dados de teste.
- Descrição técnica: banco descartável no próprio runner para o CI (já existe o script) e um projeto Supabase de homologação para os previews, com dados de teste carregados por SQL.
- Critério de aceite: nenhuma variável de Preview aponta para a produção; o E2E de escrita roda no ambiente de teste.

**[🟠 P1] [INFRAESTRUTURA] INF-3 — Menor privilégio no CI**
- Impacto: o que ainda precisar ler a produção no CI não consegue escrever.
- Esforço: P.
- Tipo: migration + config (segredos: decisão do dono).
- Arquivos: migration nova; secrets do repositório.
- Descrição técnica: papel `ci_readonly` só com `SELECT` em catálogo; a credencial administrativa fica num Environment do GitHub com aprovação, restrito à `main`.
- Critério de aceite: no job de PR, a consulta ao próprio papel mostra que ele não é superusuário nem cria papel, e um `INSERT` de teste falha.

**[🟡 P2] [INFRAESTRUTURA] INF-4 — Produção descrita por código**
- Impacto: dá para reconstruir e conferir a produção sem depender de memória.
- Esforço: M.
- Tipo: config.
- Arquivos: `supabase/config.toml`; workflow do inventário semanal.
- Descrição técnica: declarar as 122 funções e a seção de autenticação no arquivo de configuração; o inventário semanal compara publicado contra versionado e falha em divergência; `.nvmrc` e uma versão de Node para todos os workflows.
- Critério de aceite: inventário sem função publicada fora do repositório nem função do repositório sem publicar.

**[🟡 P2] [INFRAESTRUTURA] INF-5 — Alerta de custo e limite básico na borda**
- Impacto: a produção não é pausada de surpresa por gasto, como em 14/12.
- Esforço: P.
- Tipo: config (custo: decisão do dono).
- Arquivos: painel da Vercel; painel do provedor de IA.
- Descrição técnica: alerta de orçamento em 50%, 75% e 90% na Vercel e no provedor de IA; regra de limite de requisições no firewall da Vercel para as rotas públicas; análise escrita do incidente de 14/12.
- Critério de aceite: aviso recebido em simulação antes do corte; análise do incidente publicada.

---

## 9. Logging/Monitoring — nota 3,5 (peso ×1)

**Justificativa.** As peças de coleta existem: registro de erro do front em tabela, telemetria de
consulta, funções de saúde, cálculo de orçamento de erro e retenção de 90 dias. O circuito não
fecha: nada de fora verifica se o site responde, nenhum alerta sai do banco para uma pessoa, a pasta
de monitoramento descreve uma pilha que não está no ar, e os jobs que falham ficam só na tabela do
agendador. Hoje uma queda é descoberta pelo usuário.

**Evidências.**
- **Sem sonda externa:** nas duas organizações do Sentry da conta existe 1 monitor de disponibilidade, de outro sistema; nenhum do Singu (ao vivo). O plano de desastre cita um serviço de monitoramento sem configuração (`docs/DISASTER_RECOVERY.md:56`).
- **Alertas sem destino:** os receptores do Alertmanager são marcadores de exemplo (`monitoring/alertmanager/alertmanager.yml:31`); não há Prometheus no ar. `system_alerts` recebeu 109 linhas em 30 dias e só aparece em tela de administrador (ao vivo).
- **Amostra de saúde:** `system_health_snapshots` recebe de 24 a 32 linhas por dia, cerca de 1 por hora (ao vivo). O manual fala em 1 a cada 5 minutos (`docs/RUNBOOK.md:558-559`), e a função só grava quando é chamada (`supabase/functions/system-health/index.ts:225-233`); não há job agendado para ela.
- **Jobs falhando (ao vivo, 7 dias):** `singu-eventos-despachante-1min` 119 falhas em 10.080 execuções; `singu-edge-zapp-messages-sync` 37 em 3.360; `auto_resolve_ai_gateway_alerts` 32 em 1.512; `ai-gateway-alerts-eval` 31 em 2.016; `validation-queue-worker` 29 em 2.016; `process-behavioral-regen-queue` 27 em 1.680; `singu-social-dispatch` 26 em 1.848; `sequence-processor` 19 em 1.344. Ninguém é avisado.
- **Ruído:** `health_alerts` recebeu 144.731 linhas em 30 dias e ocupa 164 MB (ao vivo).
- **Log das funções:** 287 chamadas `console.*` em 114 arquivos; registrador estruturado com identificador de rastreio em 15 das 122 funções (`supabase/functions/_shared/tracing.ts:1`; contagem estática). Dado pessoal em log sem máscara: `supabase/functions/evolution-webhook/events.ts:104` e `supabase/functions/ask-crm/index.ts:133`.
- **Log do front:** erros vão para `error_logs` (58 linhas em 7 dias, ao vivo); avisos são descartados em produção (`src/lib/logger.ts:91-100`), inclusive os de controle de acesso.
- **Banco:** `log_min_duration_statement` em -1, então consulta lenta não vai para o log (ao vivo).
- **A favor:** função de saúde pública com limite por IP (`supabase/functions/health/index.ts:21-40`); cálculo de orçamento de erro com meta de 99,5% (`supabase/functions/error-budget/index.ts:9`); `pgaudit` e `auto_explain` carregados; o registrador do front não grava erro de teste local em produção (`src/lib/logger.ts:18-21`).

**Gaps para 10/10.** Sonda externa com alerta entregue · amostra de saúde periódica · job falhando
vira aviso · log estruturado e sem dado pessoal em 100% das funções · alertas sem ruído · prova de
um alerta de teste recebido.

**Caminho.** 3,5 → 5,5 (LOG-1) → 7,5 (LOG-2, LOG-3) → 10 (LOG-4, LOG-5 e um mês de alertas com ação registrada).

**Ações corretivas.**

**[🔴 P0] [LOGGING/MONITORING] LOG-1 — Sonda externa e alerta que chega ao dono**
- Impacto: queda do site ou das funções é avisada em minutos, não descoberta pelo vendedor.
- Esforço: P.
- Tipo: config.
- Arquivos: workflow novo agendado ou monitor de disponibilidade no Sentry (a conta já existe); função nova que notifica.
- Descrição técnica: verificação a cada 5 a 15 minutos da página inicial e do endpoint público de saúde; em falha, e-mail pelo Resend e mensagem no WhatsApp do dono. No banco, job de 5 minutos que envia pelos mesmos canais toda linha nova de `system_alerts` com severidade alta ou crítica.
- Critério de aceite: derrubar a sonda de propósito (endereço errado em execução manual) gera mensagem ao dono em menos de 20 minutos; alerta de teste recebido nos dois canais, com registro.

**[🟠 P1] [LOGGING/MONITORING] LOG-2 — Job falhando vira aviso, e os 8 jobs com falha são investigados**
- Impacto: fila de eventos e sincronização de mensagens param de falhar em silêncio.
- Esforço: M.
- Tipo: migration + código.
- Arquivos: migration nova com job de vigia; funções dos jobs listados.
- Descrição técnica: job horário que lê `cron.job_run_details`, calcula a taxa de falha por job na última hora e grava alerta quando passar de 5%; ler a mensagem de erro dos 8 jobs listados e corrigir a causa de cada um.
- Critério de aceite: os 8 jobs com taxa de falha abaixo de 1% em 7 dias; falha provocada gera aviso.

**[🟠 P1] [LOGGING/MONITORING] LOG-3 — Log estruturado e sem dado pessoal em todas as funções**
- Impacto: dá para seguir uma requisição e o log deixa de guardar telefone e conteúdo de pergunta.
- Esforço: G.
- Tipo: código.
- Arquivos: `supabase/functions/_shared/tracing.ts`; as 122 funções.
- Descrição técnica: invólucro único que cria o identificador de rastreio, registra entrada e saída com duração e código de resposta e mascara e-mail, telefone e documento; regra de lint que proíbe `console.*` fora do invólucro.
- Critério de aceite: 122 de 122 funções usando o invólucro; busca por `console.` nos arquivos principais das funções devolve 0; teste que confere a máscara.

**[🟡 P2] [LOGGING/MONITORING] LOG-4 — Alertas sem ruído**
- Impacto: 144 mil alertas por mês viram uma lista que alguém consegue ler.
- Esforço: M.
- Tipo: migration + código.
- Arquivos: função `check-health-alerts`; migration nova.
- Descrição técnica: chave de deduplicação (contato, tipo e dia); gerar alerta só na mudança de estado; retenção de 90 dias para alertas resolvidos.
- Critério de aceite: volume mensal de `health_alerts` cai pelo menos 90%; nenhum alerta repetido para o mesmo contato e tipo no mesmo dia.

**[🟡 P2] [LOGGING/MONITORING] LOG-5 — Decidir a pasta `monitoring/` e ligar o log de consulta lenta**
- Impacto: o repositório para de descrever um monitoramento que não existe.
- Esforço: P.
- Tipo: config (custo, se a opção for provisionar: decisão do dono).
- Arquivos: pasta `monitoring`; `.github/workflows/monitoring-lint.yml`; configuração do banco.
- Descrição técnica: ou provisionar a pilha e trocar os marcadores por secrets, ou remover a pasta e o workflow que valida a sintaxe dela; `log_min_duration_statement` em 1000 ms.
- Critério de aceite: nenhum marcador de exemplo no repositório; consultas acima de 1 s no log do banco.

---

## 10. Observabilidade — nota 3,5 (peso ×1)

**Justificativa.** Dá para investigar um erro quando alguém sabe onde olhar (`error_logs`, logs do
Supabase, `pg_stat_statements`), mas nenhuma ferramenta agrupa erros, mostra em qual versão o erro
apareceu, segue uma requisição do clique até o banco ou diz se a meta de disponibilidade do mês foi
cumprida. O erro do front chega sem mapa de código e sem versão, e o cálculo de impressão digital
do erro quebra com caracteres comuns do português.

**Evidências.**
- Sem ferramenta de erros: não há SDK do Sentry no código (contagem estática) e não existe projeto do Singu nas duas organizações do Sentry da conta (ao vivo).
- Sem mapa de código: `sourcemap: false` em `vite.config.ts:93`; a pilha gravada é a minificada.
- Sem versão: o relatório usa uma variável que não é definida em lugar nenhum e cai no valor fixo (`src/lib/errorReporting.ts:102`).
- Erro antes do login é descartado (`src/lib/errorReporting.ts:129`): falhas nas telas de entrada e nas páginas públicas não chegam a lugar nenhum.
- Impressão digital do erro calculada com `btoa` sobre a mensagem (`src/lib/errorReporting.ts:43`): `btoa` lança exceção para caracteres acima de U+00FF (travessão, reticências, emoji), e o erro original se perde.
- A URL completa é gravada, com parâmetros (`src/lib/errorReporting.ts:78`).
- Rastreio: a função que injeta o identificador nas chamadas existe (`src/lib/supabaseInvoke.ts:26-53`), mas é usada em 1 arquivo, contra 92 chamadas diretas às funções (contagem estática); as chamadas à API do banco não levam identificador.
- Métricas de experiência: só as amostras acima do limite são enviadas, e como erro (`src/hooks/useWebVitals.ts:44-56`); não há distribuição nem percentil. O Web Analytics da Vercel está desligado (ao vivo).
- Metas de serviço escritas (`docs/RUNBOOK.md:259-266`), sem consulta ou painel que as calcule; a amostra que alimentaria o cálculo é horária (ver dimensão 9).
- A favor: `pg_stat_statements` ligado e útil (foi a fonte das consultas lentas desta auditoria); telas de administrador para erros e orçamento de erro; limpeza do buffer de erros ao trocar de usuário.

**Gaps para 10/10.** Erros agrupados, com versão e mapa de código · rastreio ponta a ponta em 100%
das chamadas · 3 a 5 metas com indicador calculado por máquina · métricas de experiência de usuário
real · alerta automático de pico de erro.

**Caminho.** 3,5 → 5,5 (OBS-1, OBS-4) → 8 (OBS-2, OBS-3) → 10 (um trimestre com metas medidas e revisadas).

**Ações corretivas.**

**[🟠 P1] [OBSERVABILIDADE] OBS-1 — Erros com versão e mapa de código**
- Impacto: um erro em produção passa a apontar o arquivo e a linha do código-fonte e o deploy em que surgiu.
- Esforço: M.
- Tipo: código + config (dependência nova e eventual custo: decisão do dono).
- Arquivos: `vite.config.ts`; `src/lib/errorReporting.ts`; `src/main.tsx`.
- Descrição técnica: caminho recomendado: criar o projeto no Sentry (a conta já existe), SDK no front com `release` igual ao SHA do deploy e envio dos mapas de código no build. Caminho sem fornecedor: `sourcemap: 'hidden'`, mapas guardados em armazenamento privado e a versão do build gravada em cada linha de `error_logs`.
- Critério de aceite: erro forçado em preview aparece agrupado, com versão e com a pilha apontando o código-fonte, em menos de 1 minuto.

**[🟡 P2] [OBSERVABILIDADE] OBS-2 — Rastreio do clique até o banco**
- Impacto: a partir de um erro do usuário acha-se o log da função e a consulta correspondente.
- Esforço: M.
- Tipo: código.
- Arquivos: `src/lib/resilientFetch.ts`; `supabase/functions/_shared/tracing.ts`.
- Descrição técnica: o `fetch` único do client injeta um identificador novo por requisição; as funções registram e devolvem o identificador (LOG-3); o relatório de erro do front inclui o identificador da última requisição que falhou.
- Critério de aceite: dado um erro em `error_logs`, encontra-se o log da função pelo mesmo identificador.

**[🟡 P2] [OBSERVABILIDADE] OBS-3 — Metas de serviço medidas**
- Impacto: o dono passa a ter um número mensal de disponibilidade e de lentidão, com fonte.
- Esforço: M.
- Tipo: migration + código.
- Arquivos: migration nova (job de amostra e view mensal); tela de orçamento de erro.
- Descrição técnica: job de 5 minutos chamando a função de saúde com o segredo do agendador; view mensal com disponibilidade, percentil 95 de leitura e taxa de erro; dia sem amostra aparece como "sem dado", não como 100%; métricas de experiência gravadas como métrica, com percentil 75 por rota.
- Critério de aceite: pelo menos 280 amostras de saúde por dia; 3 metas com número do mês reproduzível por SQL.

**[🔴 P0] [OBSERVABILIDADE] OBS-4 — Corrigir a impressão digital do erro**
- Impacto: erros com acento longo, travessão ou emoji deixam de sumir.
- Esforço: P.
- Tipo: código.
- Arquivos: `src/lib/errorReporting.ts`.
- Descrição técnica: trocar o `btoa` por um hash numérico simples sobre a mesma cadeia e envolver a captura em `try/catch`; gravar só origem e caminho da URL, sem parâmetros.
- Critério de aceite: teste com uma mensagem contendo travessão e emoji gera o relatório sem lançar; nenhuma linha nova de `error_logs` com parâmetros na URL.
