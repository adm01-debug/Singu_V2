# Dimensões 11 a 15

Lógica de Negócio · Manutenibilidade · Operacionalidade · Performance · Qualidade de Código

Escalas de prioridade, esforço e tipo: ver [00_LEIA_PRIMEIRO.md](00_LEIA_PRIMEIRO.md).

---

## 11. Lógica de Negócio — nota 4,0 (peso ×1)

**Justificativa.** As regras que o dono decidiu em dezembro estão no lugar certo: carteira, validação
da inteligência comercial, comissão única por negócio e interações que não se apagam vivem no banco,
com teste. Fora desse núcleo a lógica está espalhada e duplicada com resultado diferente: lead score
em três camadas, churn em cinco hooks, RFM calculado no navegador sobre leitura limitada e gravado
no banco, fechamento de negócio decidido no navegador e status de negócio em dois idiomas.

**Calibragem pelo uso real.** A tabela `deals` tem 3 linhas e `customer_purchases` tem 0 (ao vivo).
Funil, comissão, forecast e RFM por compra quase não têm dado hoje, então o dano atual desses
defeitos é pequeno. O risco aparece quando o módulo entrar em uso; a nota mede a regra, não o
volume.

**Evidências.**
- Regras do dono no banco e testadas: visão por carteira (`tests/rls/carteira_visibilidade_vendedor.sql:26-52`); uma comissão por negócio (`tests/rls/commissions_deal_unico.sql:39-48`); interações nunca apagadas (gatilhos ativos, ao vivo).
- Lead score em três implementações: navegador (`src/hooks/useLeadScore.ts:41`), função (`supabase/functions/lead-scorer/index.ts:38`, chamada por `src/hooks/useLeadScoring.ts:152`) e gatilho SQL (`supabase/migrations/20261207310000_recupera_triggers_producao.sql:37`); pesos fixos no código (`src/domain/leadScoring.ts:55-60`).
- Churn calculado no navegador (`src/hooks/useChurnPrediction.ts:27-35`), entre 5 hooks de churn (contagem estática).
- RFM no navegador: carrega todos os contatos e as interações limitadas (`src/hooks/useRFMAnalysis.ts:37-38`, `src/hooks/useInteractions.ts:15`, `src/hooks/useInteractions.ts:30`), calcula e grava (`src/hooks/useRFMAnalysis.ts:105`, `src/hooks/useRFMAnalysis.ts:166`). Na função de RFM a leitura também é limitada e a ordem das regras deixa segmentos inalcançáveis (`supabase/functions/rfm-analyzer/index.ts:108-109`, `supabase/functions/rfm-analyzer/index.ts:183-193`).
- Fechar negócio é um `UPDATE` montado no navegador (`src/lib/dealClosing.ts:25-34`); o gatilho que registrava a transição de etapa foi removido (`supabase/migrations/20261217190000_alinha_estrutura_com_a_producao.sql:186-187`).
- Status do negócio em dois idiomas: o CHECK de `deals.status` aceita `aberto`, `ganho`, `perdido`, `open`, `won`, `lost` e outros (ao vivo; `supabase/migrations/20261207340000_alinhamento_constraints_divergentes.sql:39`).
- Uma das funções de comissão usa a data de atualização do cadastro como data da venda (`supabase/migrations/20261207192000_funcoes_metricas_alertas_interacao.sql:41`).
- "Hoje" em UTC dentro de regra: `supabase/functions/automation-runner/index.ts:257`; 46 usos de `toISOString().slice(0, 10)` no front (contagem estática). Entre 21h e meia-noite de Brasília o dia já virou em UTC.
- Saúde da conta: o estado de risco não volta quando a nota recupera, e o alerta se repete (`supabase/functions/cs-health-recalc/index.ts:74-97`).
- Sem teste para o cálculo de comissão, para o cálculo do lead score e para a função de RFM (ver dimensão Testes).

**Gaps para 10/10.** Uma implementação por regra, no servidor · toda transição de estado validada no
banco · vocabulário único · parâmetros em tabela com histórico · datas calculadas no fuso de
Brasília num lugar só · teste para cada regra de dinheiro e de priorização.

**Caminho.** 4,0 → 6 (LN-2, LN-3) → 8 (LN-1, LN-5) → 10 (LN-4 e todas as regras com teste).

**Ações corretivas.**

**[🟠 P1] [LÓGICA DE NEGÓCIO] LN-1 — Uma implementação por regra**
- Impacto: a mesma empresa deixa de ter notas diferentes em telas diferentes.
- Esforço: G.
- Tipo: código + migration.
- Arquivos: `src/hooks/useLeadScore.ts`; `src/hooks/useChurnPrediction.ts`; `src/hooks/useRFMAnalysis.ts`; funções `lead-scorer` e `rfm-analyzer`.
- Descrição técnica: para lead score, churn e RFM, eleger a implementação do servidor, fazer as telas lerem o resultado gravado e remover os cálculos do navegador e os gatilhos concorrentes; tabela "regra, implementação, teste" no documento de regras.
- Critério de aceite: para cada regra, a busca no código encontra uma implementação; o navegador não grava resultado de cálculo.

**[🟠 P1] [LÓGICA DE NEGÓCIO] LN-2 — Fechar e mover negócio no servidor, com status em um idioma**
- Impacto: ninguém fecha negócio com data adulterada, sem motivo de perda ou em estado inválido.
- Esforço: M.
- Tipo: migration + código (DDL em produção: precisa do ok do dono).
- Arquivos: migration nova; `src/lib/dealClosing.ts`.
- Descrição técnica: função `fechar_negocio` que trava a linha, valida o resultado, exige motivo na perda, usa o relógio do servidor e é idempotente; revogar `UPDATE` das colunas `status` e `closed_at` para o usuário; converter `open`, `won` e `lost` para `aberto`, `ganho` e `perdido` e reduzir o CHECK. Com 3 linhas na tabela, a conversão é trivial agora e cara depois.
- Critério de aceite: `UPDATE` direto de `status` pela API falha; perder sem motivo falha; fechar duas vezes devolve o mesmo resultado; `SELECT DISTINCT status FROM deals` só devolve valores em português.

**[🟠 P1] [LÓGICA DE NEGÓCIO] LN-3 — Um fuso para "hoje"**
- Impacto: tarefa que vence hoje não aparece como atrasada às 21h.
- Esforço: M.
- Tipo: código + migration.
- Arquivos: `supabase/functions/automation-runner/index.ts`; os 46 pontos do front; migration nova.
- Descrição técnica: função SQL `hoje_brt()` com `now() AT TIME ZONE 'America/Sao_Paulo'`; utilitário equivalente para as funções e para o front; regra de lint que proíbe `toISOString().slice(0, 10)` fora de uma lista de exceções.
- Critério de aceite: teste com o relógio em 25/12 às 23h30 de Brasília: tarefa do dia 25 não é atrasada e o fechamento cai no dia 25.

**[🟡 P2] [LÓGICA DE NEGÓCIO] LN-4 — Parâmetros de negócio em tabela**
- Impacto: mudar um peso ou um limiar deixa de exigir deploy.
- Esforço: M.
- Tipo: migration + código.
- Arquivos: `src/domain/leadScoring.ts`; `supabase/functions/lead-scorer/index.ts`; tabela `config_regras_negocio`.
- Descrição técnica: mover os pesos e limiares fixos para chaves tipadas em `config_regras_negocio`, com o valor padrão igual ao atual e histórico de mudança.
- Critério de aceite: alterar um limiar pela tela muda o cálculo sem deploy; valor inválido é recusado na gravação.

**[🟠 P1] [LÓGICA DE NEGÓCIO] LN-5 — Cálculos sem leitura cortada e sem estado preso**
- Impacto: RFM e saúde da conta passam a refletir todos os dados.
- Esforço: M.
- Tipo: código.
- Arquivos: `supabase/functions/rfm-analyzer/index.ts`; `supabase/functions/cs-health-recalc/index.ts`.
- Descrição técnica: paginar até esgotar e falhar se a quantidade lida for menor que a contagem exata, ou mover o cálculo para SQL; corrigir a ordem das regras de segmento; a conta sai de risco quando a nota recupera, e o alerta só é criado na mudança de estado.
- Critério de aceite: teste com 2.500 compras de um usuário dá o mesmo resultado da consulta SQL de referência; os 11 segmentos são alcançáveis em teste; conta com nota baixa por 5 dias gera 1 alerta.

---

## 12. Manutenibilidade — nota 5,0 (peso ×1)

**Justificativa.** Há bons mecanismos contra apodrecimento: catraca de arquivo órfão, Dependabot,
CI extenso, convenção de commits e de branch. O problema central é o volume frente ao time: 427 mil
linhas em `src`, 162 rotas e 470 tabelas para 18 usuários, um dono que não programa e agentes de IA.
O mesmo conceito tem de 2 a 7 implementações, a configuração se repete em vários lugares, e quase
nenhuma tela tem chave de desligar.

**Evidências.**
- Volume: 2.490 arquivos e 427.263 linhas em `src`; 122 funções; 1.340 migrations (medido).
- Conceitos duplicados (contagem estática): 5 hooks de churn; 7 de notificação; 2 sistemas de aviso de tela montados juntos (`src/app/AppProviders.tsx:61-62`); 18 formatadores de moeda locais (exemplo em `src/pages/Pipeline.tsx:40`); 3 cópias do formatador de CNPJ (uma em `src/lib/formatters.ts:242`).
- Configuração repetida: a CSP está escrita 4 vezes (HTML, dois blocos do `vercel.json` e `vite.config.ts`); a página de produção entrega a CSP no cabeçalho e também numa meta tag (ao vivo).
- Endereços de outros sistemas como padrão no código: `src/lib/zappWeb.ts:20`, `src/lib/helloWeb.ts:19`; ícones de mapa servidos de repositório de terceiro (`src/pages/mapa/MapMarkerCluster.tsx:9`).
- Chave de desligar: o mecanismo existe (`src/hooks/useFeatureFlag.ts:1`), com 1 consumidor real (`src/pages/DealRooms.tsx:21`); a tabela `feature_flags` tem 1 linha (ao vivo).
- Tipos gerados com 70.259 linhas em um arquivo (`src/integrations/supabase/types.ts:69681-69688` é o trecho do enum de papéis).
- Dependências (contagem estática): 4 pacotes sem nenhum import; bibliotecas de teste em `dependencies`; nome do pacote genérico e versão `0.0.0` (`package.json:2`, `package.json:4`); 4 alertas do Dependabot abertos (ao vivo).
- Banco: 186 tabelas em `_dormant`, 792 índices sem uso e 425 tabelas de `public` nunca analisadas, quase todas vazias (ao vivo): muita estrutura sem uso.
- A favor: amostra de 30 arquivos de hooks e componentes sem nenhum arquivo morto; fluxo de branch e de PR claro em `AGENTS.md:65`.

**Gaps para 10/10.** Tamanho proporcional ao uso · uma implementação por conceito · configuração em
uma fonte · toda tela nova com chave de desligar · dependências limpas e atuais.

**Caminho.** 5,0 → 6,5 (MAN-2, MAN-3) → 8 (MAN-1) → 10 (MAN-4 e um semestre sem conceito duplicado novo).

**Ações corretivas.**

**[🟡 P2] [MANUTENIBILIDADE] MAN-1 — Inventário de uso e poda**
- Impacto: menos código para proteger, testar e entender; build menor.
- Esforço: G.
- Tipo: procedimento + código (remover módulo: decisão do dono).
- Arquivos: `src/app/AppRoutes.tsx`; páginas sem uso.
- Descrição técnica: cruzar as 162 rotas com acesso real dos últimos 90 dias; classificar em núcleo, uso raro e sem uso; o que não tem uso vai para trás de chave desligada e, 60 dias depois, é removido.
- Critério de aceite: planilha "rota, acessos, decisão"; pelo menos 20% das rotas desligadas ou removidas.

**[🟡 P2] [MANUTENIBILIDADE] MAN-2 — Uma implementação por conceito de interface**
- Impacto: correção feita uma vez vale para o sistema inteiro.
- Esforço: M.
- Tipo: código.
- Arquivos: `src/lib/formatters.ts`; `src/app/AppProviders.tsx`; hooks de notificação.
- Descrição técnica: um formatador de moeda e um de CNPJ; um só sistema de aviso de tela; um hook de notificação com opções. Um conceito por PR.
- Critério de aceite: 1 definição de formatador de moeda no código; 1 componente de aviso montado.

**[🟡 P2] [MANUTENIBILIDADE] MAN-3 — CSP e endereços em uma fonte**
- Impacto: mudar a política de segurança deixa de exigir 4 edições que podem divergir.
- Esforço: P.
- Tipo: código + config.
- Arquivos: `vercel.json`; `vite.config.ts`; `index.html`.
- Descrição técnica: um módulo exporta a política; o `vite.config.ts` importa; o `vercel.json` é gerado por script; teste de paridade no CI; endereços de sistemas vizinhos só por variável de ambiente.
- Critério de aceite: teste de paridade verde; nenhuma URL de sistema vizinho como padrão no código.

**[🟢 P3] [MANUTENIBILIDADE] MAN-4 — Dependências limpas**
- Impacto: instalação menor e menos alerta de segurança.
- Esforço: M.
- Tipo: config (subir versão principal de biblioteca: avisar na PR).
- Arquivos: `package.json`.
- Descrição técnica: remover os 4 pacotes sem uso; mover bibliotecas de teste para `devDependencies`; nome real do pacote; uma issue por versão principal atrasada, com critério de teste; fechar os 4 alertas do Dependabot.
- Critério de aceite: 0 pacote sem uso; 0 alerta do Dependabot aberto.

---

## 13. Operacionalidade — nota 4,5 (peso ×1)

**Justificativa.** Há mecanismo para os casos comuns: voltar o front em minutos pela Vercel,
desligar algumas integrações por chave, filas com DLQ, limites de tempo no banco e uma restauração
lógica provada uma vez. Falta o que dá previsibilidade: o ensaio de restauração não tem agenda, o
rollback nunca foi ensaiado, o deploy não é reprodutível, as três camadas sobem em momentos
diferentes sem regra de compatibilidade, e parte das migrations não tem caminho de volta.

**Evidências.**
- Rollback do front: deployments anteriores disponíveis como candidatos na Vercel (ao vivo); tempos declarados no manual, sem ensaio registrado (`docs/RUNBOOK.md:127-137`).
- Ensaio de restauração: workflow sem agenda (só manual ou em PR que toca os arquivos de DR); 1 execução registrada (`docs/dr-drills/2026-12-restore.md:11`); o roteiro ainda manda restaurar pelo painel de um fornecedor antigo (`docs/dr-drills/README.md:37`).
- Deploy não reprodutível: CLI em `latest` no deploy de funções (`.github/workflows/deploy-edge-functions.yml:90`); `supabase-js@2` sem versão fixa em 124 arquivos de funções; `deno` do CI sempre com `--no-lock` (contagem estática).
- Três camadas, três ritmos: front automático a cada merge, funções por disparo manual, banco à mão (`docs/RUNBOOK.md:98`, `docs/RUNBOOK.md:110-114`).
- Caminho de volta das migrations: 26 das 60 mais recentes não têm comentário de rollback; o modelo de migration não é seguido (`supabase/migration_template.sql:1`) (contagem estática).
- Chave de desligar: 5 funções leem a chave de integração, que por desenho libera quando a leitura falha (`supabase/functions/_shared/integration-flags.ts:10-12`); IA, voz, e-mail e os sistemas vizinhos não têm chave.
- Disjuntor só no front (`src/lib/circuitBreaker.ts:1`); nenhuma função usa (contagem estática).
- Procedimento de correção urgente exige um aprovador que não existe no time (`docs/HOTFIX_PROCEDURE.md:12`).
- Jobs chamam a URL de produção escrita na migration (34 ocorrências em 15 migrations, contagem estática).
- A favor: `statement_timeout` de 8 s para usuário e 3 s para anônimo (ao vivo); filas com DLQ agendadas (`supabase/migrations/20261111210500_agenda_edge_functions_cron.sql:28`); tela de erro que trata pedaço de código antigo depois de deploy (`src/components/feedback/ErrorBoundary.tsx:46-54`).

**Gaps para 10/10.** Restauração e rollback ensaiados com agenda e tempo medido · deploy bit a bit
reprodutível · toda migration com volta · chave de desligar para toda integração · regra de ordem
entre front, funções e banco.

**Caminho.** 4,5 → 6,5 (OPE-1, OPE-3) → 8 (OPE-2, OPE-4) → 10 (três meses de ensaio com evidência automática).

**Ações corretivas.**

**[🟠 P1] [OPERACIONALIDADE] OPE-1 — Ensaio de restauração mensal e automático**
- Impacto: saber, todo mês, que o backup volta e em quanto tempo.
- Esforço: P.
- Tipo: config (CI: decisão do dono).
- Arquivos: `.github/workflows/restore-drill.yml`; `docs/dr-drills/README.md`.
- Descrição técnica: `schedule` mensal; passo final que abre PR com o registro do ensaio preenchido a partir do resultado; corrigir o roteiro que cita o painel antigo.
- Critério de aceite: 3 meses seguidos com registro novo sem ação manual.

**[🟠 P1] [OPERACIONALIDADE] OPE-2 — Ensaiar o rollback das três camadas**
- Impacto: na hora do incidente o caminho de volta já foi percorrido.
- Esforço: M.
- Tipo: procedimento.
- Arquivos: `docs/RUNBOOK.md`; pasta `docs/dr-drills`.
- Descrição técnica: um exercício por camada: promover o deployment anterior na Vercel; publicar funções de um commit anterior (depende de CI-4); desfazer uma migration em banco descartável. Anotar os tempos.
- Critério de aceite: a tabela de tempos do manual cita a execução real de cada exercício.

**[🟠 P1] [OPERACIONALIDADE] OPE-3 — Deploy reprodutível**
- Impacto: publicar o mesmo commit duas vezes gera o mesmo resultado.
- Esforço: M.
- Tipo: config + código.
- Arquivos: funções que importam `supabase-js@2`; `deno.lock`; `.github/workflows/ci.yml`.
- Descrição técnica: mapa de imports com a versão exata do `supabase-js`; `deno.lock` versionado e `--frozen` no CI no lugar de `--no-lock`; CLI fixa (CI-4).
- Critério de aceite: nenhuma importação com versão flutuante nas funções; nenhum `--no-lock` no CI.

**[🟡 P2] [OPERACIONALIDADE] OPE-4 — Chave de desligar e proteção de saída para toda integração**
- Impacto: quando um fornecedor cai ou encarece, desliga-se a integração sem deploy.
- Esforço: M.
- Tipo: código.
- Arquivos: `supabase/functions/_shared/integration-flags.ts`; `supabase/functions/_shared/fetch-utils.ts`.
- Descrição técnica: chave para IA, voz, e-mail e sistemas vizinhos; tempo limite obrigatório e disjuntor simples por fornecedor nas chamadas de saída; política escrita de "expandir, migrar, contrair" para mudança de coluna usada pelo front.
- Critério de aceite: desligar cada chave em ambiente de teste devolve erro 503 claro; teste Deno por fornecedor.

---

## 14. Performance — nota 5,0 (peso ×1)

**Justificativa.** O front tem os fundamentos: todas as páginas carregadas sob demanda, orçamento
de bundle cobrado no CI, entrega por CDN com compressão. O gargalo está no dado: as consultas das
listagens centrais têm média de 0,8 a 2,5 segundos em produção, há telas que carregam a tabela
inteira, e a combinação de repetições automáticas pode multiplicar por 12 uma requisição que falha.
O que mediria a experiência (Lighthouse, métricas reais, teste de carga) não reprova nem é executado.

**Evidências.**
- Consultas lentas em produção (`pg_stat_statements`, ao vivo): `companies` 2.522 ms de média em 22.447 chamadas e 1.366 ms em 14.302; `contacts` 834 ms em 10.366; `get_overdue_tasks()` 2.093 ms em 24.382. O limite de tempo do usuário é 8 s.
- Varredura completa: 54.791 em `interactions` e 49.354 em `companies` (ao vivo).
- Tempo real: a consulta de mudanças do Realtime teve 668.910 chamadas com média de 54 ms; 17 tabelas na publicação (ao vivo).
- Carga da tabela inteira no navegador: `fetchAll: true` em 14 lugares, inclusive na página inicial (`src/pages/Index.tsx:55`); 112 de 683 leituras sem limite (contagem estática).
- Repetição em cascata: o `fetch` do client repete até 2 vezes as leituras (`src/lib/resilientFetch.ts:28`) e o TanStack Query repete por cima (`src/app/queryClient.ts:13-25`); somadas, chegam a 12 requisições para uma consulta que falha (leitura do código).
- Lista virtualizada em 1 tela; biblioteca de animação importada de forma estática em 228 arquivos (contagem estática).
- Gates: bundle com teto de 350 KB comprimidos na entrada (`scripts/check-bundle-size.mjs:24-25`); Lighthouse com as 7 asserções em `warn` (`lighthouserc.json:13-19`). No envio de 24/12 esses dois passos nem rodaram, porque o job falhou antes.
- Teste de carga: 4 roteiros existem, um deles sobe a 500 usuários virtuais (`tests/load/pool-saturation.js:14-25`); nenhuma execução registrada nem agendada (`docs/LOAD_TESTING.md:1`).
- Geocodificação do mapa chama um serviço que a CSP não libera (`src/pages/mapa/geocoding.ts:21`); em produção a chamada é bloqueada pelo navegador.
- Entrega (ao vivo): HTML servido pela CDN da Vercel com compressão `br` e cache; 8 pacotes de biblioteca pré-carregados na página inicial.
- Tamanho real do bundle e nota real do Lighthouse: NÃO VERIFICADO (não foi feito build nesta auditoria).

**Gaps para 10/10.** Listagens centrais abaixo de 300 ms · nenhuma tela carregando tabela inteira ·
repetição controlada em um lugar · métricas de usuário real com meta · gate de performance que
reprova · teste de carga periódico com resultado guardado.

**Caminho.** 5,0 → 6,5 (PERF-1) → 8 (PERF-2, PERF-3) → 10 (PERF-4 e um trimestre dentro das metas).

**Ações corretivas.**

**[🔴 P0] [PERFORMANCE] PERF-1 — Consultas centrais abaixo de 300 ms**
- É a ação BD-1 em [02_DIMENSOES_01_A_05.md](02_DIMENSOES_01_A_05.md). Fica registrada aqui porque é a maior alavanca de velocidade percebida pelo vendedor.

**[🟠 P1] [PERFORMANCE] PERF-2 — Paginação no servidor no lugar de carregar tudo**
- Impacto: a página inicial deixa de baixar 25 mil contatos para mostrar um resumo.
- Esforço: G.
- Tipo: código + migration.
- Arquivos: `src/pages/Index.tsx` e os outros 13 pontos com `fetchAll`; hooks com leitura sem limite.
- Descrição técnica: trocar a carga total por funções SQL de resumo (contagens e somas no banco) e por listagem paginada; regra de lint que proíbe `fetchAll: true` fora de uma lista que só encolhe.
- Critério de aceite: 0 uso de `fetchAll: true` em página; a página inicial faz no máximo 5 requisições de dado, todas com limite.

**[🟠 P1] [PERFORMANCE] PERF-3 — Uma camada de repetição**
- Impacto: uma falha do banco não vira 12 requisições por tela aberta, o que piora o próprio incidente.
- Esforço: P.
- Tipo: código.
- Arquivos: `src/lib/resilientFetch.ts`; `src/app/queryClient.ts`.
- Descrição técnica: manter a repetição só no TanStack Query (com espera crescente e sem repetir erro 4xx) e tirar a do `fetch`, ou o contrário; nunca as duas.
- Critério de aceite: teste que simula erro 503 conta no máximo 3 requisições por consulta.

**[🟡 P2] [PERFORMANCE] PERF-4 — Medir a experiência e cobrar no CI**
- Impacto: regressão de velocidade passa a ser vista antes do usuário.
- Esforço: M.
- Tipo: config + código.
- Arquivos: `lighthouserc.json`; `src/hooks/useWebVitals.ts`; workflow novo de carga.
- Descrição técnica: Lighthouse com limiar de performance que reprova e 3 execuções; métricas de usuário real gravadas com percentil 75 por rota (ver OBS-3); teste de carga mensal em ambiente de teste, com o resumo versionado; carregar a biblioteca de animação sob demanda nas telas que a usam pouco.
- Critério de aceite: PR que derruba a nota de performance reprova; 1 resultado de carga versionado por mês.

---

## 15. Qualidade de Código — nota 6,5 (peso ×1)

**Justificativa.** O rigor de lint é acima da média: ESLint com zero aviso tolerado no CI, `any`
proibido, catraca de 400 linhas para arquivo novo, registrador próprio sem `console` vazando,
telas de erro em três níveis e zero marcador de pendência no código. Tiram pontos os 101 arquivos
acima de 400 linhas com a regra desligada para eles, a complexidade tolerada até 50, as supressões
sem motivo, os erros engolidos em telas de segurança e a falta de lint ciente de tipos.

**Evidências.**
- Regras: `no-explicit-any` como erro (`eslint.config.js:62`); complexidade cognitiva como aviso com teto 50 (`eslint.config.js:67`); 400 linhas por arquivo (`eslint.config.js:167`), desligada para os arquivos do baseline (`eslint.config.js:171`).
- CI: ESLint com `--max-warnings=0` e typecheck passaram no envio de 24/12 (API do Actions).
- Tamanho (contagem estática): 101 arquivos de produção acima de 400 linhas, 22 acima de 600; 24 arquivos do baseline cresceram depois de congelados.
- Supressões (contagem estática): 132 `eslint-disable` em 85 arquivos, 58 sem motivo escrito; 68 são da regra de dependências de hooks; 1 hook chamado dentro de laço (`src/hooks/useFicha360FilterShortcuts.ts:254`).
- Tratamento de erro (contagem estática): 0 `catch` vazio; 160 `catch` só com comentário; 57 leituras que ignoram o erro devolvido; 11 consultas que transformam erro em lista vazia, inclusive em telas de segurança (`src/hooks/useAllowedIPs.ts:20`, `src/hooks/useGeoBlocking.ts:20`, `src/hooks/useWebAuthn.ts:30`, `src/pages/AdminDashboard.tsx:129`).
- Sem lint ciente de tipos: promessa solta não é detectada (leitura de `eslint.config.js`).
- Sem `StrictMode` na raiz do React (`src/main.tsx:90-96`); sem verificação antes do commit (`package.json` não tem husky nem lint-staged).
- Cores fora do padrão de tokens: 1.202 classes de paleta crua e 266 cores em hexadecimal (contagem estática).
- Lixo versionado: `tmp_view_check.js` na raiz (script que consulta a produção por API, sem segredo no arquivo; não é analisado pelo lint) e `visita.pdf`.
- A favor: registrador que silencia o console fora de desenvolvimento e envia erro para tabela; 3 telas de erro aplicadas na raiz, por rota e na moldura; 0 marcador `FIXME` ou `HACK` (contagem estática).

**Gaps para 10/10.** Nenhum arquivo acima do teto · complexidade com teto de 25 · supressão sempre
com motivo · promessa solta detectada · erro nunca mudo em tela de dado ou de segurança · tokens de
cor em todo lugar.

**Caminho.** 6,5 → 7,5 (QC-3, QC-4) → 8,5 (QC-1, QC-2) → 10 (baseline zerado e um trimestre sem supressão nova sem motivo).

**Ações corretivas.**

**[🟡 P2] [QUALIDADE DE CÓDIGO] QC-1 — Baseline com teto por arquivo e complexidade em degraus**
- Impacto: os arquivos grandes param de crescer.
- Esforço: P.
- Tipo: config.
- Arquivos: `eslint.config.js`; `eslint-max-lines-baseline.json`.
- Descrição técnica: trocar o `off` do baseline por um limite por arquivo igual ao tamanho de hoje; complexidade cognitiva de 50 para 35 e depois 25, como erro, com supressão justificada nas funções que estouram.
- Critério de aceite: aumentar qualquer arquivo do baseline reprova o lint; a soma do baseline só cai.

**[🟡 P2] [QUALIDADE DE CÓDIGO] QC-2 — Lint ciente de tipos para promessas, e supressão com motivo**
- Impacto: promessa sem `await` e erro não tratado deixam de passar.
- Esforço: M.
- Tipo: config + código.
- Arquivos: `eslint.config.js`; pastas `src/hooks` e `src/lib` primeiro.
- Descrição técnica: ligar `no-floating-promises` e `no-misused-promises` com o serviço de projeto do TypeScript; exigir descrição em toda supressão, com baseline de 58 que só cai.
- Critério de aceite: lint verde com as duas regras nas duas pastas; 0 supressão sem motivo.

**[🟠 P1] [QUALIDADE DE CÓDIGO] QC-3 — Erro nunca mudo em tela de segurança**
- Impacto: a tela de IPs permitidos não mostra "lista vazia" quando a consulta falhou.
- Esforço: P.
- Tipo: código.
- Arquivos: `src/hooks/useAllowedIPs.ts`; `src/hooks/useGeoBlocking.ts`; `src/hooks/useWebAuthn.ts`; `src/pages/AdminDashboard.tsx`; os outros 7 pontos.
- Descrição técnica: trocar "em erro, devolve vazio" por lançar o erro e mostrar estado de erro na tela.
- Critério de aceite: teste em que a consulta falha mostra o erro na tela nas telas de IP, de bloqueio por país e de chaves de acesso.

**[🟢 P3] [QUALIDADE DE CÓDIGO] QC-4 — Faxina e verificação antes do commit**
- Impacto: menos ruído e erro de lint barrado antes de chegar ao CI de 38 minutos.
- Esforço: P.
- Tipo: config (dependência nova de desenvolvimento: avisar na PR).
- Arquivos: `tmp_view_check.js`; `visita.pdf`; `package.json`; `src/main.tsx`.
- Descrição técnica: remover os dois arquivos soltos (conferir antes o conteúdo do PDF; se tiver dado de cliente, avaliar limpar o histórico); incluir `.js` no lint; verificação de lint e de tipos nos arquivos alterados antes do commit; `StrictMode` na raiz.
- Critério de aceite: nenhum arquivo temporário rastreado; commit com erro de lint é barrado localmente.
