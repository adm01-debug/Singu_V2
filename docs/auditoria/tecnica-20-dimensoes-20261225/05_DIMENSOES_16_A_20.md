# Dimensões 16 a 20

Segurança · Testes · Tipagem · Validação · Operações (processos)

Escalas de prioridade, esforço e tipo: ver [00_LEIA_PRIMEIRO.md](00_LEIA_PRIMEIRO.md).

---

## 16. Segurança — nota 5,0 (peso ×3)

**Justificativa.** A superfície comum está bem tratada: cabeçalhos corretos em produção, CORS por
lista de origens, proteção contra SSRF, webhook com assinatura, comparação de segredo em tempo
constante, nenhum segredo escrito no código varrido, auditoria de dependências no CI. A nota fica
na metade por um conjunto de falhas que dão acesso a dado: o "Pergunte ao CRM" lê com a chave de
serviço, a esteira de PR usa credencial administrativa da produção, a chave de serviço e a senha do
banco estão no projeto do site, e as varreduras de segredo e de código do GitHub estão desligadas.

**Evidências.**
- **"Pergunte ao CRM" (lido no código; não explorado em produção):** o SQL devolvido pela IA é executado com a chave de serviço (`supabase/functions/ask-crm/index.ts:149-156`), por uma função `SECURITY DEFINER` que não passa pela RLS (`supabase/migrations/20261209170000_unifica_execute_readonly_query.sql:37-41`). A única barreira é um filtro de texto. Ele só recusa `OR` fora de parênteses (`supabase/functions/ask-crm/sql-guard.ts:65-91`) e só exige que apareça `user_id = '<id>'` depois de `WHERE`, `AND` ou `ON` (`supabase/functions/ask-crm/sql-guard.ts:94-97`, `sql-guard.ts`, linhas 131 a 139 da versão auditada; filtro refeito na #1096). Uma condição do tipo `WHERE (1=1 AND user_id = '<id>' OR 1=1)` passa nas duas checagens e devolveria as linhas de todos os usuários nas tabelas liberadas ao assistente (contatos, empresas, interações, negócios e tarefas). Também passam `NOT (1=2 AND user_id = '<id>')` e um `LEFT JOIN` cujo `ON` compara `companies.user_id`; com apelido de tabela o `JOIN` é recusado. As três formas foram executadas contra o filtro numa cópia local, sem tocar no banco. A função do banco tem filtros próprios (palavras proibidas, schemas do sistema, papéis), e nenhum deles confere o usuário. Os testes do filtro cobrem `OR 1=1` solto e `UNION`, não essas formas (`supabase/functions/ask-crm/sql-guard_test.ts:36-58`). A mesma função já teve um incidente grave, corrigido 54 dias depois de detectado (`docs/incidents/2026-10-12-ask-crm-leitura-de-papeis.md:3-4`).
- **Varreduras do GitHub (ao vivo):** secret scanning desligado; code scanning não habilitado. A varredura de segredos do CI é um script próprio com escopo parcial (funções, `src` e scripts de migração); a configuração do gitleaks existe, mas nenhum job a executa.
- **Credencial administrativa da produção em PR:** ver CI-1.
- **Segredos de servidor no projeto do site:** ver INF-1.
- **Redirecionamento aberto:** o rastreio de clique de e-mail redireciona para qualquer endereço `https` recebido na URL (`supabase/functions/sequence-track/index.ts:74-88`); serve para phishing com o domínio do sistema.
- **IP do cliente:** o limite de requisições e a política de IP e país confiam no primeiro valor do cabeçalho `x-forwarded-for` (`supabase/functions/_shared/auth.ts:329-330`) e liberam quando a checagem falha (`supabase/functions/_shared/auth.ts:255-267`, `supabase/functions/_shared/auth.ts:366-386`). Se o gateway do Supabase sobrescreve esse cabeçalho: NÃO VERIFICADO.
- **Webhooks:** o do Lux usa segredo fixo, sem assinatura e sem esquema de entrada (`supabase/functions/lux-webhook/index.ts:19`, `supabase/functions/lux-webhook/index.ts:26-43`); o genérico grava campos recebidos sem mapa de campos (`supabase/functions/incoming-webhook/index.ts:349`, `supabase/functions/incoming-webhook/index.ts:368-369`).
- **Mensagem interna de erro devolvida ao cliente** em cerca de 20 lugares (exemplos: `supabase/functions/external-data/index.ts:272`, `supabase/functions/external-data/index.ts:469`, `supabase/functions/_shared/write-error.ts:11`).
- **Orçamento de IA por usuário não se aplica:** as 20.316 chamadas de IA dos últimos 30 dias foram registradas sem usuário (ao vivo). O código tenta descobrir o usuário pelo cabeçalho de autorização da chamada ao provedor de IA, que leva a chave do provedor, não o token do usuário (`supabase/functions/_shared/fetch-utils.ts:51-53`). O limite diário por usuário existe no banco e nunca é atingido.
- **Saúde do sistema sem login e com escrita:** cada chamada anônima grava uma linha (`supabase/functions/system-health/index.ts:191-193`, `supabase/functions/system-health/index.ts:234-242`).
- **Assinatura de documento** sem condição de estado na gravação (`supabase/functions/submit-signature/index.ts:84-94`).
- **Arquivos:** 3 buckets públicos; `whatsapp-audio` sem limite de tamanho nem lista de tipos; `documents` sem limite de tamanho (ao vivo). Link assinado com validade de 1 ano (`src/hooks/useWhatsAppImport.ts:72-81`); um envio sem a validação de conteúdo usada no resto (`src/hooks/useChavesPix.ts:158-160`).
- **Páginas de incorporação:** o bloco `/embed` do `vercel.json` usa um valor inválido de `X-Frame-Options` e `frame-ancestors *` (`vercel.json:27`, `vercel.json:44`): qualquer site pode embutir essas páginas.
- **Filtros montados com texto do usuário:** 16 usos de `.or()` com valor interpolado (contagem estática).
- **Dependências:** 4 alertas do Dependabot (3 médios, 1 baixo, em dependência de desenvolvimento ou transitiva) (ao vivo); `npm audit` no CI só reprova de "alto" para cima, e o Dependency Review deixou de rodar enquanto o repositório for privado (PR #1041, mergeada em 25/12).
- **A favor:** HSTS, CSP e demais cabeçalhos conferidos na resposta de produção; CORS por lista (`supabase/functions/_shared/auth.ts:74-94`); SSRF (`supabase/functions/_shared/safe-http.ts:1`); 2 usos de HTML bruto, os dois passando pelo sanitizador (`src/lib/sanitize.ts:1`); validação de arquivo pelo conteúdo (`src/lib/fileValidation.ts:1`); 0 função privilegiada sem `search_path`; RLS em 100% das tabelas.

**Gaps para 10/10.** Nenhuma leitura com chave de serviço guiada por texto · nenhum segredo fora de
onde é usado · varreduras de segredo e de código ligadas e bloqueando · todo webhook com assinatura,
esquema e idempotência · limite por usuário de verdade nas chamadas pagas · erro interno nunca
devolvido · teste de segurança recorrente com registro.

**Caminho.** 5,0 → 6,5 (SEG-1, SEG-2, SEG-3, mais CI-1 e INF-1) → 8 (SEG-4, SEG-5, SEG-6) → 10 (SEG-7, SEG-8 e uma revisão trimestral com evidência).

**Ações corretivas.**

**[🔴 P0] [SEGURANÇA] SEG-1 — "Pergunte ao CRM" executando com a identidade do usuário**
- Impacto: fecha a leitura de dado de outros vendedores por uma pergunta montada de propósito; é o maior risco de vazamento encontrado.
- Esforço: M (P para a contenção).
- Tipo: código + migration (DDL em produção: precisa do ok do dono).
- Arquivos: `supabase/functions/ask-crm/index.ts`; `supabase/functions/ask-crm/sql-guard.ts`; `supabase/functions/ask-crm/sql-guard_test.ts`; migration nova.
- Descrição técnica: contenção imediata: desligar a função por chave, ou restringir a administradores, até a correção. Correção: criar o client com o token do usuário (não com a chave de serviço) e executar o SQL por uma função `SECURITY INVOKER`, em transação somente leitura e com tempo limite curto, para que a RLS decida o que cada um vê. O filtro de texto continua como segunda barreira, não como a única. Acrescentar ao teste do filtro as três formas descritas nas evidências.
- Critério de aceite: com dois usuários de teste, uma consulta com `(... OR 1=1)` executada como A devolve só linhas de A; a função não cria client com a chave de serviço; os casos novos no teste do filtro passam.

**[🔴 P0] [SEGURANÇA] SEG-2 — Ligar as varreduras de segredo e de código**
- Impacto: segredo colado por engano num commit é barrado no envio; falha de código conhecida aparece como alerta.
- Esforço: P.
- Tipo: config (repositório privado: pode ter custo de licença; decisão do dono).
- Arquivos: configuração de segurança do repositório; `.github/workflows/ci.yml`; `.gitleaks.toml`.
- Descrição técnica: ligar secret scanning com bloqueio no envio e code scanning com CodeQL. Se a licença não for contratada: rodar o gitleaks pelo binário (não depende da lista de actions permitidas) no repositório inteiro e no histórico de cada PR. Rodar uma vez no histórico completo e conferir o token citado em `docs/TECH_DEBT.md`.
- Critério de aceite: um token falso plantado em `docs/` reprova a PR; resultado da varredura do histórico registrado; token antigo confirmado como revogado.

**[🔴 P0] [SEGURANÇA] SEG-3 — Fechar o redirecionamento aberto**
- Impacto: o domínio do sistema deixa de servir de trampolim para página falsa.
- Esforço: P.
- Tipo: código.
- Arquivos: `supabase/functions/sequence-track/index.ts`; a função que monta os links dos e-mails.
- Descrição técnica: guardar o destino junto do token de rastreio no banco e redirecionar só para o destino gravado; ou assinar o destino com HMAC na geração do link e conferir a assinatura no clique.
- Critério de aceite: link com destino trocado devolve 400; teste Deno cobrindo o caso.

**[🟠 P1] [SEGURANÇA] SEG-4 — IP confiável e política que falha fechada**
- Impacto: o limite de requisições e o bloqueio por IP deixam de ser contornáveis por cabeçalho.
- Esforço: M.
- Tipo: código.
- Arquivos: `supabase/functions/_shared/auth.ts`.
- Descrição técnica: medir em produção qual cabeçalho o gateway controla e usar só esse; quando a leitura da política falhar, negar nas funções de administração e liberar só nas de leitura comum, com registro.
- Critério de aceite: requisição com `x-forwarded-for` forjado é contada pelo IP real; teste da política com falha de leitura.

**[🟠 P1] [SEGURANÇA] SEG-5 — Erro genérico para fora, detalhe só no log**
- Impacto: a resposta não revela nome de tabela, de coluna ou texto do banco.
- Esforço: M.
- Tipo: código.
- Arquivos: `supabase/functions/_shared/write-error.ts`; `supabase/functions/external-data/index.ts`; os outros pontos.
- Descrição técnica: resposta com código estável e identificador de rastreio; a mensagem original vai para o log estruturado (LOG-3).
- Critério de aceite: nenhuma resposta de erro das funções contém texto vindo do banco; teste por função alterada.

**[🟠 P1] [SEGURANÇA] SEG-6 — Webhooks com assinatura, esquema e idempotência**
- Impacto: ninguém injeta cadastro falso nem duplica contato reenviando a mesma chamada.
- Esforço: M.
- Tipo: código + migration.
- Arquivos: `supabase/functions/lux-webhook/index.ts`; `supabase/functions/incoming-webhook/index.ts`.
- Descrição técnica: no Lux, assinatura HMAC do corpo com carimbo de tempo, esquema Zod e chave de idempotência pelo identificador do registro; no genérico, recusar gravação quando não houver mapa de campos.
- Critério de aceite: reenvio da mesma chamada não cria segundo contato; corpo fora do esquema devolve 400; chamada sem assinatura devolve 401.

**[🟡 P2] [SEGURANÇA] SEG-7 — Limite real por usuário nas chamadas de IA e na saúde pública**
- Impacto: um usuário ou um robô não consome sozinho o orçamento de IA nem enche a tabela de saúde.
- Esforço: M.
- Tipo: código.
- Arquivos: `supabase/functions/_shared/fetch-utils.ts`; `supabase/functions/_shared/aiGatewayBudget.ts`; `supabase/functions/system-health/index.ts`.
- Descrição técnica: cada função passa o id do usuário autenticado ao gateway de IA de forma explícita; chamada sem usuário conta num balde próprio com teto baixo; a saúde pública devolve o último resultado guardado e só grava quando chamada pelo agendador.
- Critério de aceite: `ai_gateway_metrics` com usuário preenchido em mais de 95% das chamadas de origem humana; estourar o limite diário em teste devolve 429.

**[🟡 P2] [SEGURANÇA] SEG-8 — Arquivos, incorporação e filtros**
- Impacto: fecha os pontos menores que sobram.
- Esforço: M.
- Tipo: config + código + migration.
- Arquivos: `vercel.json`; `src/hooks/useWhatsAppImport.ts`; `src/hooks/useChavesPix.ts`; migration nova para os buckets.
- Descrição técnica: limite de tamanho e lista de tipos em todos os buckets; link assinado com validade de horas; a validação de conteúdo em todos os envios; `frame-ancestors` das páginas de incorporação com lista de origens e remoção do `X-Frame-Options` inválido; escapar o valor do usuário nos 16 filtros `.or()`.
- Critério de aceite: todos os buckets com limite e lista de tipos; nenhuma URL assinada acima de 24 horas; teste de filtro com vírgula e parênteses no texto de busca.

---

## 17. Testes — nota 6,0 (peso ×2)

**Justificativa.** O volume e a qualidade média são bons: centenas de arquivos de teste unitário,
testes Deno para as funções, 81 fixtures de RLS com troca de papel e uma amostra em que 11 de 12
testes verificam comportamento real. Não chega a 7 porque o que mais importa não é testado de ponta
a ponta (criar contato, mover negócio e concluir tarefa nunca rodam), os cálculos de comissão, lead
score e RFM não têm teste, a maioria das funções não tem nenhum, e os testes de banco e o E2E rodam
contra a produção.

**Evidências.**
- Inventário (contagem estática): 410 arquivos de teste unitário com 3.752 casos; 83 arquivos Deno com 672 casos; 81 fixtures SQL de RLS; 16 arquivos Playwright; 4 roteiros de carga.
- Execução real (Actions, envio de 24/12): testes unitários com cobertura passaram em 11min42s; E2E passou em 6min26s; a matriz de RLS falhou.
- Jornadas de escrita nunca rodam: o E2E pula tudo que grava quando a variável de escrita não está definida (`e2e/support/auth.ts:13-17`), e ela não é definida em nenhum workflow; as 3 jornadas principais dependem dela (`e2e/smoke.spec.ts:26`, `e2e/smoke.spec.ts:32-63`). Um documento de certificação as marca como cobertas (`docs/qa/CERTIFICATION_10_10.md:26`).
- Regras sem teste de cálculo (contagem estática): comissão, algoritmo do lead score, função de RFM, forecast.
- Funções sem teste: 71 das 122 não são citadas por nenhum teste Deno (contagem estática).
- Testes fora do CI: 12 arquivos Deno com 130 casos, invisíveis ao guarda de inventário (`scripts/ci/check-test-inventory.mjs:110`); os testes de RBAC em SQL; 24 arquivos de teste em Python (contagem estática).
- Piso de cobertura global e baixo: 57% de instruções, 48% de ramos, 48% de funções e 61% de linhas (`vitest.config.ts:33-38`); sem piso por pasta; cobertura das funções não é medida. Cobertura atual: NÃO VERIFICADO (a suíte não foi rodada nesta auditoria).
- Testes que não testam o produto: 19 arquivos com 439 casos apenas leem arquivo-fonte e procuram texto; um testa a biblioteca de sanitização, não o sistema (`tests/security/xss-sanitization.test.ts:5-14`); um "stress" é um laço com espera (`tests/stress/batch-processing.test.ts:4-19`).
- Banco de teste é a produção: fixtures criam usuários e empresas dentro de uma transação no banco real (`tests/rls/carteira_visibilidade_vendedor.sql:26-52`, `tests/rls/run.sh:115-143`).
- Sem limite de testes pulados: um teste que passa a pular não reprova ninguém.
- A favor: testes de RLS com troca de papel e de carteira; teste do filtro do "Pergunte ao CRM"; guarda que impede arquivo de teste órfão.

**Gaps para 10/10.** Jornadas críticas de escrita rodando em toda PR, em ambiente de teste · teste
de cálculo para cada regra de dinheiro e de priorização · toda função com ao menos contrato e
autorização testados · piso de cobertura por pasta · todos os testes do disco no CI · limite de
pulados · carga periódica.

**Caminho.** 6,0 → 7 (TST-3, TST-4) → 8,5 (TST-1, TST-2) → 10 (TST-5 e um trimestre sem regressão escapando).

**Ações corretivas.**

**[🟠 P1] [TESTES] TST-1 — Jornadas de escrita em ambiente descartável**
- Impacto: criar contato, mover negócio e concluir tarefa passam a ser provados a cada PR.
- Esforço: G (depende de INF-2).
- Tipo: config + código.
- Arquivos: `.github/workflows/ci.yml`; `e2e/support/auth.ts`; `e2e/smoke.spec.ts`; arquivo novo de dados de teste.
- Descrição técnica: subir a pilha local do Supabase no job, carregar dados de teste por SQL, apontar o front para ela e ligar a variável de escrita.
- Critério de aceite: relatório do Playwright com 0 pulado por falta da variável de escrita; nenhuma linha nova de teste em tabelas de produção por 14 dias.

**[🟠 P1] [TESTES] TST-2 — Teste de cálculo das regras de dinheiro e de priorização**
- Impacto: mudar um peso ou uma fórmula sem querer passa a quebrar um teste.
- Esforço: G.
- Tipo: código.
- Arquivos: funções `lead-scorer`, `rfm-analyzer`, `forecast-analyzer` e `comissoes-gestao`; fixtures novas na pasta `tests/rls`.
- Descrição técnica: extrair o cálculo de cada função para módulo puro com tabela de casos (zero, negativo, vazio, limite); fixture SQL para a função de comissão com 5 casos.
- Critério de aceite: cada regra com pelo menos 8 casos; trocar um peso à mão derruba ao menos 1 teste.

**[🟡 P2] [TESTES] TST-3 — Piso de cobertura por pasta e limite de pulados**
- Impacto: a cobertura para de cair nas pastas que guardam regra.
- Esforço: P.
- Tipo: config.
- Arquivos: `vitest.config.ts`; `playwright.config.ts`; `tests/rls/run.sh`.
- Descrição técnica: medir a cobertura atual; fixar piso próprio para as pastas de domínio e de biblioteca; publicar o resumo como artefato; reprovar quando o número de testes pulados subir acima do baseline.
- Critério de aceite: PR que remove teste de regra reprova; teste que passa a pular reprova.

**[🟠 P1] [TESTES] TST-4 — Todos os testes do disco rodando**
- Impacto: 130 casos Deno, os testes de RBAC e os de Python deixam de ser decoração.
- Esforço: P.
- Tipo: config.
- Arquivos: `scripts/ci/check-test-inventory.mjs`; `.github/workflows/ci.yml`.
- Descrição técnica: o guarda passa a enxergar os dois sufixos de teste Deno; incluir os 12 arquivos nos passos de `deno test`; rodar os testes de RBAC no job de banco descartável; passo para os testes em Python.
- Critério de aceite: 672 de 672 casos Deno executados; guarda sem lista de exceção para o segundo sufixo.

**[🟡 P2] [TESTES] TST-5 — Cobertura mínima de função e limpeza da contagem**
- Impacto: nenhuma função pública sem teste de autenticação; a contagem de testes volta a significar algo.
- Esforço: G.
- Tipo: código.
- Arquivos: funções sem teste; os 19 arquivos que leem código-fonte.
- Descrição técnica: guarda que exige pelo menos 1 teste por função, com lista de exceção que só encolhe, começando pelas 46 funções sem JWT na borda; trocar os testes que leem fonte por regra de lint ou removê-los.
- Critério de aceite: lista de exceção menor que 71 e caindo; 0 função pública sem teste de autenticação.

---

## 18. Tipagem — nota 6,5 (peso ×2)

**Justificativa.** A base é forte: TypeScript estrito ligado, zero `any` real, zero supressão de
tipo, tipos do banco gerados e `deno check` nas 122 funções. Tiram pontos os atalhos que contornam
o sistema de tipos (214 conversões duplas e cerca de 409 afirmações de não nulo), a falta de
verificação de que os tipos gerados batem com o banco, e a falta de validação em tempo de execução
nas bordas: o tipo diz uma coisa e o dado que chega pode ser outra.

**Evidências.**
- `strict: true` e `strictNullChecks: true` (`tsconfig.app.json:17`, `tsconfig.app.json:19`); `noUnusedLocals` e `noUnusedParameters` desligados (`tsconfig.app.json:20`, `tsconfig.app.json:21`); sem `noUncheckedIndexedAccess`.
- 0 `any` real e 0 `@ts-ignore` em `src` (contagem estática); `no-explicit-any` como erro (`eslint.config.js:62`).
- 214 `as unknown as` em 121 arquivos; 39 `as never`; cerca de 409 afirmações de não nulo (contagem estática).
- Tipos do banco gerados, com 70.259 linhas; nenhum passo do CI regenera e compara. Prova de divergência: o papel `inteligencia_comercial` não está no enum gerado (`src/integrations/supabase/types.ts:69681-69688`).
- Validação em tempo de execução: 33 de 293 hooks de dado validam a resposta com Zod (contagem estática); nas funções, 45 usam Zod, 40 usam validador próprio e 37 não validam a entrada.
- Banco: 434 colunas `jsonb` sem esquema (ao vivo).
- A favor: typecheck verde no CI de 24/12 em 1min54s; variável de `catch` tratada como desconhecida; `deno check` nas 122 funções.

**Gaps para 10/10.** Tipos gerados conferidos no pipeline · acesso por índice verificado · conversão
dupla só com justificativa · dado externo validado antes de virar tipo · esquema para os campos
`jsonb` de negócio.

**Caminho.** 6,5 → 7,5 (TIP-1) → 8,5 (TIP-2, TIP-3) → 10 (TIP-4 e baseline de conversões zerado).

**Ações corretivas.**

**[🟠 P1] [TIPAGEM] TIP-1 — Conferir os tipos gerados no CI**
- Impacto: o front para de compilar contra um banco que já mudou.
- Esforço: P.
- Tipo: config.
- Arquivos: `.github/workflows/ci.yml`; `src/integrations/supabase/types.ts`.
- Descrição técnica: no job de banco descartável (que já reconstrói o banco pelas migrations), rodar `supabase gen types` e comparar com o arquivo versionado; reprovar em diferença.
- Critério de aceite: PR com migration que muda coluna e não regenera os tipos reprova; o enum de papéis passa a incluir `inteligencia_comercial`.

**[🟡 P2] [TIPAGEM] TIP-2 — Apertar o compilador em degraus**
- Impacto: acesso a posição de lista que pode não existir passa a ser erro de compilação.
- Esforço: G.
- Tipo: config + código.
- Arquivos: `tsconfig.app.json`; pastas `src/domain` e `src/lib` primeiro.
- Descrição técnica: `noUncheckedIndexedAccess` primeiro num projeto de tipos só para as duas pastas, depois no resto; ligar `noUnusedLocals`.
- Critério de aceite: typecheck verde com a opção ligada nas duas pastas; plano com data para as demais.

**[🟡 P2] [TIPAGEM] TIP-3 — Trocar conversão dupla por validação na borda**
- Impacto: resposta inesperada do banco ou de uma função vira erro tratado, não tela quebrada.
- Esforço: G.
- Tipo: código.
- Arquivos: os 121 arquivos com `as unknown as`; hooks de dado.
- Descrição técnica: esquema Zod na resposta das funções SQL e das Edge Functions consumidas; baseline de 214 que só cai, cobrado por script no CI.
- Critério de aceite: baseline abaixo de 100 em dois ciclos; nenhuma conversão dupla nova.

**[🟢 P3] [TIPAGEM] TIP-4 — Esquema para os `jsonb` de negócio**
- Impacto: configurações e preferências gravadas em `jsonb` deixam de aceitar qualquer formato.
- Esforço: M.
- Tipo: migration + código.
- Arquivos: migration nova; tipos compartilhados.
- Descrição técnica: para as colunas `jsonb` que guardam regra ou preferência, CHECK com as chaves obrigatórias e um esquema Zod de mesmo formato no código.
- Critério de aceite: gravar um `jsonb` fora do formato nas colunas escolhidas falha no banco.

---

## 19. Validação — nota 5,0 (peso ×2)

**Justificativa.** Há validação em todas as camadas, mas incompleta em cada uma. O banco tem 567
CHECKs e nenhuma coluna de data sem fuso; as funções limitam o tamanho do corpo em 86 de 122 casos
e validam o esquema em 85; o front sanitiza HTML e valida arquivo pelo conteúdo. O que falta é o
que um cadastro central mais precisa: CNPJ e CPF não têm validação de dígito em nenhuma camada, o
e-mail da empresa não é validado como e-mail, só 6 formulários usam esquema, e 37 funções aceitam
qualquer entrada.

**Evidências.**
- CNPJ validado só por tamanho máximo (`src/components/forms/company/CompanyFormSchema.ts:60`); e-mail da empresa sem validação de formato (`src/components/forms/company/CompanyFormSchema.ts:53`); CPF só por tamanho (`src/components/forms/contact-form/contactFormSchema.ts:14`). O campo com máscara só filtra dígitos (`src/components/ui/masked-input.tsx:113`). Não existe validador de dígito verificador no repositório (contagem estática).
- Esquemas rigorosos já escritos e não usados pelos formulários (`src/domain/validationSchemas.ts:38-147`).
- 6 formulários usam validação por esquema integrada ao formulário (contagem estática).
- Efeito no dado (ao vivo): 433 CNPJs repetidos entre empresas ativas; o banco não tem CHECK de formato para CNPJ.
- Funções (leitura das 122): 45 validam com Zod, 40 com validador próprio, 37 sem validação; limite de corpo em 86; uma função limita o corpo a 64 KB e aceita imagem de até 5 MB, o que a torna inutilizável para o caso real.
- Banco (ao vivo): 567 CHECKs; `deals.status` com valores em dois idiomas no mesmo CHECK.
- Saída da IA: 12 funções leem com `JSON.parse` direto o que o modelo devolve (contagem estática); a PR #1038, aberta, trata 11 delas.
- Filtros com texto do usuário interpolado em 16 lugares (contagem estática).
- A favor: sanitização de HTML (`src/lib/sanitize.ts:1`); validação de arquivo pelo conteúdo (`src/lib/fileValidation.ts:1`); política de senha (`src/domain/validationSchemas.ts:19-27`).

**Gaps para 10/10.** Documento validado por dígito no front, na função e no banco · todo formulário
com esquema · toda função com esquema de entrada · vocabulário único nos CHECKs · saída de IA
sempre validada.

**Caminho.** 5,0 → 6,5 (VAL-1) → 8 (VAL-2, VAL-3) → 10 (VAL-4 e um ciclo sem entrada inválida chegando ao banco).

**Ações corretivas.**

**[🔴 P0] [VALIDAÇÃO] VAL-1 — CNPJ e CPF com dígito verificador, nas três camadas**
- Impacto: o cadastro central para de aceitar documento impossível; reduz a origem das duplicidades.
- Esforço: M.
- Tipo: código + migration (CHECK em produção: precisa do ok do dono).
- Arquivos: `src/components/forms/company/CompanyFormSchema.ts`; `src/components/forms/contact-form/contactFormSchema.ts`; `src/domain/validationSchemas.ts`; migration nova.
- Descrição técnica: função pura de validação de CNPJ e de CPF com teste; os dois esquemas de formulário passam a usá-la e a validar e-mail com `.email()`; no banco, função imutável de validação e CHECK criado como `NOT VALID`, validado depois de corrigir os registros existentes.
- Critério de aceite: CNPJ com dígito errado é recusado na tela e no banco; relatório dos registros atuais que não passam, para correção.

**[🟠 P1] [VALIDAÇÃO] VAL-2 — Esquema de entrada nas 37 funções sem validação**
- Impacto: entrada malformada devolve 400 em vez de erro interno ou gravação parcial.
- Esforço: G.
- Tipo: código.
- Arquivos: as 37 funções; `supabase/functions/_shared/auth.ts` (limite de corpo).
- Descrição técnica: esquema Zod por função, começando pelas que gravam dado e pelas públicas; limite de corpo nas 36 que não têm; corrigir o limite da função de busca por imagem.
- Critério de aceite: 122 de 122 funções com esquema e limite de corpo; teste de entrada inválida por função alterada.

**[🟠 P1] [VALIDAÇÃO] VAL-3 — Formulários usando os esquemas do domínio**
- Impacto: a mesma regra vale em todas as telas que editam empresa e contato.
- Esforço: M.
- Tipo: código.
- Arquivos: formulários de empresa e de contato; `src/domain/validationSchemas.ts`.
- Descrição técnica: os esquemas de formulário passam a estender os do domínio, em vez de redefinir campo a campo; validação por esquema nos formulários que gravam cadastro.
- Critério de aceite: uma única definição de cada campo de cadastro; teste do formulário recusando e-mail e documento inválidos.

**[🟡 P2] [VALIDAÇÃO] VAL-4 — Saída de IA e filtros sempre validados**
- Impacto: resposta inesperada do modelo não derruba a função; busca com caractere especial não muda o filtro.
- Esforço: P (PR #1038 aberta cobre a primeira parte).
- Tipo: código.
- Arquivos: as 12 funções de IA; os 16 pontos com `.or()`.
- Descrição técnica: concluir a PR #1038; utilitário único que escapa o valor antes de montar o filtro.
- Critério de aceite: nenhuma leitura direta de JSON do modelo; teste de busca com vírgula, parênteses e aspas.

---

## 20. Operações (processos) — nota 4,0 (peso ×1)

**Justificativa.** Para um dono que não programa e vários agentes trabalhando ao mesmo tempo, o
`AGENTS.md` é um bom contrato: uma tarefa por branch e por PR, branch com carimbo de data, lista do
que precisa do dono, higiene e inventário semanais, backlog quantificado. O processo falha onde
depende de alguém conferir: o autor aprova a si mesmo e isso vai para a produção, incidentes ficam
sem registro, os documentos pressupõem papéis que não existem, e a revisão de segurança periódica
nunca foi datada.

**Evidências.**
- Fluxo de trabalho claro: branch própria com carimbo, uma tarefa por PR (`AGENTS.md:65`); lista do que fica com o dono (`AGENTS.md:69`).
- Autoaprovação até a produção: o agente autor mergeia a própria PR (`AGENTS.md:68`), o merge publica (`AGENTS.md:23`), a proteção da `main` exige 0 aprovações (ao vivo), e não há `CODEOWNERS` nem modelo de PR (contagem estática). Outro documento exige 1 aprovação (`CONTRIBUTING.md:49`).
- Atividade (ao vivo): 25 PRs abertas e 74 branches; os 5 últimos envios à `main` com CI concluído estão vermelhos.
- Incidentes: 1 análise registrada (`docs/incidents/2026-10-12-ask-crm-leitura-de-papeis.md:3-4`), que mostra 54 dias entre detectar e corrigir, contra a meta de 4 horas do manual (`docs/RUNBOOK.md:313-320`). Sem análise: o esgotamento de conexões de 09 e 10/12 (`scripts/ci/banco-descartavel.sh:4-6`) e a produção pausada pela Vercel em 14/12 (NOVO-07).
- Papéis que não existem no time aparecem como responsáveis (exemplo em `docs/HOTFIX_PROCEDURE.md:12`).
- Revisão de segurança trimestral com as datas em branco (`docs/RUNBOOK.md:479-490`).
- Backlog visível: 1.086 itens reverificados em 14/12, com resumo e planilha que não batem entre si (`docs/auditoria/atualizacao-2026-12-14/README.md:3`).
- Dependências: Dependabot semanal, com versões principais ignoradas sem rotina de revisão (leitura do `dependabot.yml`).
- A favor: os documentos de processo são curtos e escritos para quem executa; há rotina semanal automática de higiene de branches e de inventário.

**Gaps para 10/10.** Segundo par de olhos antes da produção · caminhos sensíveis com dono declarado ·
um documento de processo · todo incidente registrado em 5 dias · rotinas periódicas disparadas por
máquina · papéis reais.

**Caminho.** 4,0 → 6 (PROC-1, PROC-2) → 8 (PROC-3, PROC-4) → 10 (PROC-5 e dois trimestres de rotina cumprida com evidência).

**Ações corretivas.**

**[🟠 P1] [OPERAÇÕES] PROC-1 — Revisão proporcional ao risco**
- Impacto: mudança em banco, em workflow, em autenticação e em segredos não chega à produção lida só por quem escreveu.
- Esforço: M.
- Tipo: config + procedimento (regra de merge: decisão do dono).
- Arquivos: `CODEOWNERS` novo; modelo de PR novo; regra de proteção da `main`; `AGENTS.md`.
- Descrição técnica: `CODEOWNERS` apontando o dono para migrations, workflows, configuração do Supabase e o módulo compartilhado de autenticação, com aprovação obrigatória nesses caminhos; para o resto, check obrigatório de revisão automática feita por um agente diferente do autor; modelo de PR com "o que muda para o usuário", evidência, risco e como desfazer.
- Critério de aceite: PR que toca migrations não mergeia sem o dono; 100% das PRs com parecer de um revisor que não é o autor.

**[🟠 P1] [OPERAÇÕES] PROC-2 — Registrar os incidentes que faltam e travar o prazo**
- Impacto: a causa do gasto que pausou a produção em 14/12 é entendida antes de se repetir.
- Esforço: P.
- Tipo: procedimento.
- Arquivos: pasta `docs/incidents`.
- Descrição técnica: escrever as análises de 09 e 10/12 (conexões) e de 14/12 (Vercel pausada), com causa, ação preventiva e responsável; ação preventiva vencida aparece na issue semanal de higiene.
- Critério de aceite: 3 análises publicadas; nenhuma ação preventiva vencida sem aviso.

**[🟡 P2] [OPERAÇÕES] PROC-3 — Um documento de processo, com papéis reais**
- Impacto: fim da contradição sobre aprovação de PR e sobre quem decide o quê.
- Esforço: P.
- Tipo: procedimento.
- Arquivos: `CONTRIBUTING.md`; `AGENTS.md`; `docs/RUNBOOK.md`; `docs/HOTFIX_PROCEDURE.md`; `docs/DISASTER_RECOVERY.md`.
- Descrição técnica: `CONTRIBUTING.md` vira resumo que aponta para `AGENTS.md`; tirar "workflow" do escopo de merge sem aprovação; trocar os papéis inexistentes por "dono" e "agente que recebeu o alerta", dizendo o que o agente pode fazer sozinho (reverter, desligar chave) e o que espera o dono.
- Critério de aceite: nenhuma regra contraditória entre os dois arquivos; nenhum papel inexistente nos documentos de operação.

**[🟡 P2] [OPERAÇÕES] PROC-4 — Rotinas disparadas por máquina**
- Impacto: revisão de segurança e de dependências acontecem sem depender de lembrança.
- Esforço: P.
- Tipo: config.
- Arquivos: workflow novo agendado.
- Descrição técnica: workflow trimestral que abre a issue de revisão de segurança já preenchida com o que dá para medir (alertas abertos, policies abertas, segredos sem uso); issue mensal com as versões principais pendentes.
- Critério de aceite: 1 issue por trimestre fechada com evidência.

**[🟡 P2] [OPERAÇÕES] PROC-5 — Backlog único e limpeza de PRs e branches**
- Impacto: o dono enxerga num lugar só o que falta, e as 25 PRs abertas deixam de envelhecer.
- Esforço: M.
- Tipo: procedimento.
- Arquivos: `docs/auditoria/atualizacao-2026-12-14/README.md` e a planilha ao lado.
- Descrição técnica: a planilha é a fonte e o resumo é gerado dela; os itens críticos viram issues com data; limite de PRs abertas por agente e fechamento das duplicadas (há pares tratando o mesmo assunto, como #986 e #1037, #1017 e #1034).
- Critério de aceite: resumo igual à planilha por checagem automática; nenhuma PR aberta há mais de 7 dias sem decisão.
