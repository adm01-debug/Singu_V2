# Workflows de CI — o que cada um faz

> **Gerado por `scripts/ci/render-workflow-docs.mjs`.** Não edite à mão: `--check` falha se
> este arquivo divergir do bloco `# docs:` de cada workflow. Para mudar o texto daqui, mude o
> bloco no YAML.

**15 workflows, 13 com bloco `# docs:`.**

| Workflow | Arquivo | Gatilho | O que prova | Quando falha | Quem é avisado | Custo/sem (min) | Falha (7 d) |
|---|---|---|---|---|---|---|---|
| Automação local | [`automation-local.yml`](../../.github/workflows/automation-local.yml) | PR para main e push em main que toquem scripts/, .github/, .husky/, package.json, lockfiles, graphify.local.json ou os arquivos de supabase/ que as suites leem; e execução manual. | Contratos estáticos e suites locais de automação em fixtures isoladas. | O job falha; nenhum patch, commit, publicação ou deploy é executado. | O check fica vermelho no GitHub para o autor da PR e mantenedores. | — | — |
| Contexto para agentes de IA (10 min) | [`contexto.yml`](../../.github/workflows/contexto.yml) | push em main que toque código, banco, scripts das automações ou docs/contexto/regras/manual/; a cada 10 min (minuto 3); dispatch | branch contexto com docs/contexto/{codigo,supabase,regras}/ regerados das três fontes de verdade (código em main, banco oficial, código+migrations+manual/) e docs/contexto/00-INDEX.md montado a partir dos manifests | falha fatal de produtor reprova o workflow; fontes com artefato publicam e as demais mantêm a última versão; erro de download impede a publicação | ninguém (a branch contexto é a prova; errors.md em supabase/ e erros_do_gerador em codigo/ listam seções com falha) | — | — |
| Deploy edge functions | [`deploy-edge-functions.yml`](../../.github/workflows/deploy-edge-functions.yml) | so manual (workflow_dispatch) — Actions, Deploy edge functions, Run workflow | as funcoes de supabase/functions ficam publicadas em pgxfvjmuubtbowutlide; apos publicar, voice-ai-health responde com a mensagem do codigo atual (DEEPSEEK_API_KEY) e nao com a antiga (LOVABLE_API_KEY), provando que a defasagem de build acabou | preflight vermelho quando SUPABASE_ACCESS_TOKEN esta ausente, revogado ou sem acesso ao projeto (o log diz o HTTP e como renovar); publicacao parcial fica vermelha e o resumo nomeia quem falhou | ninguem — quem disparou le o resumo do run | — | — |
| Documentação sem drift | [`docs-ci.yml`](../../.github/workflows/docs-ci.yml) | pull_request e push em main que toquem workflows, scripts/ci/, scripts/docs/, qualquer .md, src/ ou supabase/ | docs/ci/README.md e a projecao exata dos blocos "# docs:" dos workflows, e nenhuma citacao arquivo:linha nova quebrada nos .md | PR vermelha nomeando o comando a rodar (render-workflow-docs.mjs ou verificar-citacoes.mjs) | ninguem — o check da PR e o aviso | — | — |
| Estado real do repositório | [`estado-real.yml`](../../.github/workflows/estado-real.yml) | pull_request e push em main que toquem workflows, scripts/, AGENTS.md, CLAUDE.md, docs/agentes/ ou supabase/functions/ | todo teste do disco e executado por algum workflow, os invariantes do ci.yml valem, e as instrucoes para agentes nao foram esvaziadas | a PR fica vermelha nomeando o arquivo orfao, o invariante violado ou o arquivo de instrucoes que encolheu | ninguem — o check da PR e o aviso | — | — |
| Fix JWT proxies externas | [`fix-jwt-proxies-externas.yml`](../../.github/workflows/fix-jwt-proxies-externas.yml) | so manual (workflow_dispatch) — Actions, Fix JWT proxies externas, Run workflow | as 21 proxies externas deployadas sem codigo no repositorio ficam com verify_jwt = false fechado, e a conferencia final sai vazia | alguma proxy nao aceitou a mudanca; o job fica vermelho e o estado final lista quem sobrou | ninguem — quem disparou le o resumo do run | — | — |
| Higiene semanal do repositório | [`higiene-semanal.yml`](../../.github/workflows/higiene-semanal.yml) | agendado (segunda 08:41 UTC) e dispatch | relatorio semanal com branches podaveis, PRs paradas, KPI de uso do Actions, SLA dos alertas de code scanning e toolchain desatualizada | SLA de alerta de seguranca vencido deixa o job vermelho; o resto e informativo | issues `[branch-hygiene]` e `[kpi-actions]`, sempre as mesmas (atualizadas, nunca duplicadas) | — | — |
| Inventário do estado real (semanal) | [`inventario-estado-semanal.yml`](../../.github/workflows/inventario-estado-semanal.yml) | agendado (seg 10:23 UTC) e dispatch | inventario/estado (banco, edge functions, uso de tabelas, rotas do front, alcance das edges) regerado do banco oficial e do codigo | o job fica vermelho e o inventario nao e atualizado | PR automation/inventario-estado com o inventario novo | — | — |
| monitoring-lint | [`monitoring-lint.yml`](../../.github/workflows/monitoring-lint.yml) | push e pull_request que toquem monitoring/, docs/runbooks/, scripts/monitoring/ ou este workflow | regras do Prometheus (promtool) e config do Alertmanager (amtool) validas, todo alerta com runbook e nenhum segredo no exporter | PR vermelha no job correspondente (promtool, amtool, runbook-coverage ou secret-leak-scan) | ninguem — o proprio check da PR e o aviso | — | — |
| Teste de restauração lógica | [`restore-drill.yml`](../../.github/workflows/restore-drill.yml) | pull_request que toque o workflow, os scripts de DR ou o teste de integracao; e dispatch | copia logica do banco restaura em PostgreSQL efemero, os bloqueios funcionam e a instancia e removida no fim | o job fica vermelho; a evidencia e preservada inclusive nas falhas de preparacao e a instancia efemera nao removida tambem derruba o run | ninguem — evidencia fica no artifact do run, sem dados do banco | — | — |
| RLS exposure guard | [`rls-exposure-guard.yml`](../../.github/workflows/rls-exposure-guard.yml) | pull_request e push em main que toquem supabase/migrations/ ou scripts/rls-matrix/; agendado (seg 06:00 UTC); dispatch | a exposicao real de RLS medida com a anon key e com um usuario logado sem role bate com scripts/rls-matrix/rls-baseline.json | o job fica vermelho e aponta a tabela que passou a expor mais do que o baseline | ninguem — o check da PR e o run agendado vermelho sao o aviso | — | — |
| Smoke das edges pendentes | [`smoke-edges-pendentes.yml`](../../.github/workflows/smoke-edges-pendentes.yml) | so manual (workflow_dispatch) -- Actions, Smoke das edges pendentes, Run workflow | as tres validacoes fim-a-fim antes bloqueadas rodam contra o projeto real e cada uma confirma o EFEITO no banco -- generate-insights (persisted>0 e linha em public.insights), external-data (403 e outcome=denied em external_data_audit_log) e send-push-notification (200 com VAPID configurado, 503 quando ausente) | qualquer uma das tres nao comprova o efeito real no banco; o step fica vermelho com o motivo e o valor observado | quem disparou o workflow, lendo o resumo do run | — | — |
| Varredura de seguranca | [`varredura-seguranca.yml`](../../.github/workflows/varredura-seguranca.yml) | pull_request para main, push na main, agendado (seg 07:00 UTC) e dispatch | nenhum segredo novo (gitleaks) e nenhum achado novo de codigo (semgrep) no intervalo de commits | o job fica vermelho e aponta arquivo e regra | ninguem — o check da PR e o run agendado vermelho sao o aviso | — | — |

## Detalhe

### Automação local (`automation-local.yml`)

- **Gatilho:** PR para main e push em main que toquem scripts/, .github/, .husky/, package.json, lockfiles, graphify.local.json ou os arquivos de supabase/ que as suites leem; e execução manual.
- **O que prova:** Contratos estáticos e suites locais de automação em fixtures isoladas.
- **Quando falha:** O job falha; nenhum patch, commit, publicação ou deploy é executado.
- **Quem é avisado:** O check fica vermelho no GitHub para o autor da PR e mantenedores.

### Contexto para agentes de IA (10 min) (`contexto.yml`)

- **Gatilho:** push em main que toque código, banco, scripts das automações ou docs/contexto/regras/manual/; a cada 10 min (minuto 3); dispatch
- **O que prova:** branch contexto com docs/contexto/{codigo,supabase,regras}/ regerados das três fontes de verdade (código em main, banco oficial, código+migrations+manual/) e docs/contexto/00-INDEX.md montado a partir dos manifests
- **Quando falha:** falha fatal de produtor reprova o workflow; fontes com artefato publicam e as demais mantêm a última versão; erro de download impede a publicação
- **Quem é avisado:** ninguém (a branch contexto é a prova; errors.md em supabase/ e erros_do_gerador em codigo/ listam seções com falha)

### Deploy edge functions (`deploy-edge-functions.yml`)

- **Gatilho:** so manual (workflow_dispatch) — Actions, Deploy edge functions, Run workflow
- **O que prova:** as funcoes de supabase/functions ficam publicadas em pgxfvjmuubtbowutlide; apos publicar, voice-ai-health responde com a mensagem do codigo atual (DEEPSEEK_API_KEY) e nao com a antiga (LOVABLE_API_KEY), provando que a defasagem de build acabou
- **Quando falha:** preflight vermelho quando SUPABASE_ACCESS_TOKEN esta ausente, revogado ou sem acesso ao projeto (o log diz o HTTP e como renovar); publicacao parcial fica vermelha e o resumo nomeia quem falhou
- **Quem é avisado:** ninguem — quem disparou le o resumo do run

### Documentação sem drift (`docs-ci.yml`)

- **Gatilho:** pull_request e push em main que toquem workflows, scripts/ci/, scripts/docs/, qualquer .md, src/ ou supabase/
- **O que prova:** docs/ci/README.md e a projecao exata dos blocos "# docs:" dos workflows, e nenhuma citacao arquivo:linha nova quebrada nos .md
- **Quando falha:** PR vermelha nomeando o comando a rodar (render-workflow-docs.mjs ou verificar-citacoes.mjs)
- **Quem é avisado:** ninguem — o check da PR e o aviso

### Estado real do repositório (`estado-real.yml`)

- **Gatilho:** pull_request e push em main que toquem workflows, scripts/, AGENTS.md, CLAUDE.md, docs/agentes/ ou supabase/functions/
- **O que prova:** todo teste do disco e executado por algum workflow, os invariantes do ci.yml valem, e as instrucoes para agentes nao foram esvaziadas
- **Quando falha:** a PR fica vermelha nomeando o arquivo orfao, o invariante violado ou o arquivo de instrucoes que encolheu
- **Quem é avisado:** ninguem — o check da PR e o aviso

### Fix JWT proxies externas (`fix-jwt-proxies-externas.yml`)

- **Gatilho:** so manual (workflow_dispatch) — Actions, Fix JWT proxies externas, Run workflow
- **O que prova:** as 21 proxies externas deployadas sem codigo no repositorio ficam com verify_jwt = false fechado, e a conferencia final sai vazia
- **Quando falha:** alguma proxy nao aceitou a mudanca; o job fica vermelho e o estado final lista quem sobrou
- **Quem é avisado:** ninguem — quem disparou le o resumo do run

### Higiene semanal do repositório (`higiene-semanal.yml`)

- **Gatilho:** agendado (segunda 08:41 UTC) e dispatch
- **O que prova:** relatorio semanal com branches podaveis, PRs paradas, KPI de uso do Actions, SLA dos alertas de code scanning e toolchain desatualizada
- **Quando falha:** SLA de alerta de seguranca vencido deixa o job vermelho; o resto e informativo
- **Quem é avisado:** issues `[branch-hygiene]` e `[kpi-actions]`, sempre as mesmas (atualizadas, nunca duplicadas)

### Inventário do estado real (semanal) (`inventario-estado-semanal.yml`)

- **Gatilho:** agendado (seg 10:23 UTC) e dispatch
- **O que prova:** inventario/estado (banco, edge functions, uso de tabelas, rotas do front, alcance das edges) regerado do banco oficial e do codigo
- **Quando falha:** o job fica vermelho e o inventario nao e atualizado
- **Quem é avisado:** PR automation/inventario-estado com o inventario novo

### monitoring-lint (`monitoring-lint.yml`)

- **Gatilho:** push e pull_request que toquem monitoring/, docs/runbooks/, scripts/monitoring/ ou este workflow
- **O que prova:** regras do Prometheus (promtool) e config do Alertmanager (amtool) validas, todo alerta com runbook e nenhum segredo no exporter
- **Quando falha:** PR vermelha no job correspondente (promtool, amtool, runbook-coverage ou secret-leak-scan)
- **Quem é avisado:** ninguem — o proprio check da PR e o aviso

### Teste de restauração lógica (`restore-drill.yml`)

- **Gatilho:** pull_request que toque o workflow, os scripts de DR ou o teste de integracao; e dispatch
- **O que prova:** copia logica do banco restaura em PostgreSQL efemero, os bloqueios funcionam e a instancia e removida no fim
- **Quando falha:** o job fica vermelho; a evidencia e preservada inclusive nas falhas de preparacao e a instancia efemera nao removida tambem derruba o run
- **Quem é avisado:** ninguem — evidencia fica no artifact do run, sem dados do banco

### RLS exposure guard (`rls-exposure-guard.yml`)

- **Gatilho:** pull_request e push em main que toquem supabase/migrations/ ou scripts/rls-matrix/; agendado (seg 06:00 UTC); dispatch
- **O que prova:** a exposicao real de RLS medida com a anon key e com um usuario logado sem role bate com scripts/rls-matrix/rls-baseline.json
- **Quando falha:** o job fica vermelho e aponta a tabela que passou a expor mais do que o baseline
- **Quem é avisado:** ninguem — o check da PR e o run agendado vermelho sao o aviso

### Smoke das edges pendentes (`smoke-edges-pendentes.yml`)

- **Gatilho:** so manual (workflow_dispatch) -- Actions, Smoke das edges pendentes, Run workflow
- **O que prova:** as tres validacoes fim-a-fim antes bloqueadas rodam contra o projeto real e cada uma confirma o EFEITO no banco -- generate-insights (persisted>0 e linha em public.insights), external-data (403 e outcome=denied em external_data_audit_log) e send-push-notification (200 com VAPID configurado, 503 quando ausente)
- **Quando falha:** qualquer uma das tres nao comprova o efeito real no banco; o step fica vermelho com o motivo e o valor observado
- **Quem é avisado:** quem disparou o workflow, lendo o resumo do run

### Varredura de seguranca (`varredura-seguranca.yml`)

- **Gatilho:** pull_request para main, push na main, agendado (seg 07:00 UTC) e dispatch
- **O que prova:** nenhum segredo novo (gitleaks) e nenhum achado novo de codigo (semgrep) no intervalo de commits
- **Quando falha:** o job fica vermelho e aponta arquivo e regra
- **Quem é avisado:** ninguem — o check da PR e o run agendado vermelho sao o aviso

## O que NÃO é bug

> Comportamento que parece erro mas é intencional. Cada item vem do bloco `# nao-e-bug:` do YAML.

| Workflow | Situação | Por quê não é bug |
|---|---|---|
| [`contexto.yml`](../../.github/workflows/contexto.yml) | **sem-commit** | "nada mudou" no publicar significa que nenhuma das três fontes mudou desde a última publicação |
| [`contexto.yml`](../../.github/workflows/contexto.yml) | **metricas** | métricas/manifests do banco aguardam 60 min desde a coleta publicada; commits de código não reiniciam o prazo; data ausente/inválida/futura e mudanças de saúde/estado do índice publicam sem espera |
| [`contexto.yml`](../../.github/workflows/contexto.yml) | **banco-pulado** | sem o secret SUPABASE_DB_URL o job do banco sai verde com aviso e a pasta supabase/ fica como estava |
| [`deploy-edge-functions.yml`](../../.github/workflows/deploy-edge-functions.yml) | **verify_jwt nao vem de flag** | e lido de supabase/config.toml (fonte unica), para nao abrir nem fechar funcao por engano |
| [`deploy-edge-functions.yml`](../../.github/workflows/deploy-edge-functions.yml) | **sem gatilho em push** | deploy de edge em producao e sempre manual e deliberado |
| [`docs-ci.yml`](../../.github/workflows/docs-ci.yml) | **catraca-citacoes** | as 184 citacoes já quebradas em 2026-11-08 estao no baseline e nao reprovam ninguem; a lista so pode encolher |
| [`estado-real.yml`](../../.github/workflows/estado-real.yml) | **allowlist-deno** | os 15 testes Deno que ja estavam fora do CI em 2026-11-08 estao na ALLOWLIST_DENO de check-test-inventory.mjs e nao reprovam ninguem; a lista so pode encolher |
| [`higiene-semanal.yml`](../../.github/workflows/higiene-semanal.yml) | **nada-apagado** | o bloco `git push origin --delete` e so texto na issue; nenhum passo apaga branch |
| [`higiene-semanal.yml`](../../.github/workflows/higiene-semanal.yml) | **sem-comando** | entrada indisponivel (lista de PRs ou de branches protegidas) faz o script recusar gerar comando, de proposito |
| [`smoke-edges-pendentes.yml`](../../.github/workflows/smoke-edges-pendentes.yml) | **push-200-sem-entrega** | o usuario de teste QA nao tem assinatura push registrada; aqui se prova que o par VAPID esta configurado (503 = ausente) e que a edge aceita a chamada autenticada |
| [`smoke-edges-pendentes.yml`](../../.github/workflows/smoke-edges-pendentes.yml) | **leitura-por-psql** | a policy de SELECT de external_data_audit_log e admin_only, entao a conferencia das linhas usa psql com os secrets PG* (role postgres) e nao o token do usuario |

## Sem bloco `# docs:`

> Estes workflows rodam sem declarar gatilho, prova, falha e quem é avisado. Quem for mexer
> em um deles acrescenta o bloco no topo do YAML e roda o gerador de novo.

- [`ci.yml`](../../.github/workflows/ci.yml) — CI
- [`dependency-review.yml`](../../.github/workflows/dependency-review.yml) — Dependency Review
