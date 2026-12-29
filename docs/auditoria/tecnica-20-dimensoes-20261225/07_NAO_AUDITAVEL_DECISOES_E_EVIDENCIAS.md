# Não auditável, decisões do dono e evidências

## 1. O que ficou NÃO AUDITÁVEL, e o que falta para auditar

| # | Item | Onde tentei | Por que não deu | O que falta |
|---|---|---|---|---|
| 1 | Configuração do Supabase Auth: cadastro aberto ou fechado no serviço, proteção de senha vazada, tempo de sessão, limite de tentativas, segundo fator exigido | conector de gestão do Supabase (`get_project`, `get_advisors`) | resposta "sem permissão" para o projeto `pgxfvjmuubtbowutlide`; o conector de banco só executa SQL | token de gestão com leitura do projeto, ou as telas do painel |
| 2 | Backups e recuperação a um ponto no tempo: plano, retenção, último backup | mesmo conector | mesma recusa | mesmo acesso. Pelo banco só deu para ver `archive_mode` ligado |
| 3 | Avisos de segurança e de performance do próprio Supabase (advisors) | mesmo conector | mesma recusa | mesmo acesso |
| 4 | Funções publicadas contra o repositório: lista, versão e `verify_jwt` em vigor | conector de gestão | mesma recusa | mesmo acesso, ou o inventário semanal rodando com o token |
| 5 | Para qual banco os previews da Vercel apontam | lista de variáveis do projeto na Vercel | o conector cortou o nome de 21 das 63 variáveis; valores não foram lidos por regra | lista de nomes completa |
| 6 | Papel do banco usado pelo CI e seus privilégios | secrets do GitHub (só nomes) | o valor de `PGUSER` não é legível | o nome do papel, informado pelo dono |
| 7 | Se o gateway do Supabase sobrescreve o cabeçalho `x-forwarded-for` | leitura do código | exigiria teste ativo em produção | teste controlado numa função de diagnóstico |
| 8 | Cobertura atual de testes, número de testes em execução, tamanho real do bundle, nota do Lighthouse | repositório local | instalar as dependências do projeto depende de autorização; usei os resultados do Actions | autorização para instalar e rodar, ou os artefatos do CI |
| 9 | Exploração prática das falhas de autorização (perfil, "Pergunte ao CRM") | não tentei | escolha: não se testa ataque em produção sem pedido | ambiente de teste com dois usuários |
| 10 | Conteúdo de `visita.pdf` na raiz | não abri | pode conter dado de cliente | o dono conferir antes de remover |
| 11 | Se o token pessoal citado em `docs/TECH_DEBT.md` foi revogado | API do GitHub | a API não expõe tokens pessoais | conferência pelo dono na conta |
| 12 | Retenção dos logs das funções no provedor e alertas de orçamento na Vercel e no provedor de IA | conectores | não há leitura dessas telas | painéis de cobrança |
| 13 | Manual do ecossistema sobre o Singu (repositório `Promo_Ecossistema`) | não consultado | a auditoria partiu do código e do banco ao vivo | comparar o manual com este inventário numa próxima rodada |

Nenhuma dimensão inteira ficou sem nota. Os itens acima limitam partes de Autenticação (1), Data
Integrity e Operacionalidade (2), Infraestrutura (4, 5, 6, 12), Segurança (7, 9), Testes e
Performance (8).

## 2. Decisões que são só do dono

| Decisão | Ações | Motivo |
|---|---|---|
| Conter o "Pergunte ao CRM" agora (desligar ou restringir a administradores) até a correção | SEG-1 | afeta o uso do recurso pelos vendedores |
| Aplicar migrations em produção | AZ-1, AZ-6, AUT-1, BD-1, BD-2, BD-3, DI-1, DI-2, DI-4, DI-8, LN-2, VAL-1, SEG-1 | DDL em banco de produção |
| Mexer em CI, workflows e segredos | CI-1 a CI-7, INF-1, INF-3, SEG-2, OPE-1 | regra do repositório: fica com o dono |
| Trocar a chave de serviço e a senha do banco | INF-1, CI-1 | segredos; exige atualizar funções e CI no mesmo momento |
| Gastar: recuperação a um ponto no tempo, armazenamento externo de backup, projeto de homologação, licença de segurança do GitHub, Sentry | DI-5, INF-2, SEG-2, OBS-1 | custo recorrente |
| Mesclar os 433 CNPJs repetidos entre empresas ativas e definir qual cadastro prevalece | DI-1 | altera dado de cliente |
| Prazo de guarda da trilha de auditoria e destino do schema `_dormant` | BD-2, ARQ-4 | apaga ou move dado |
| Segundo fator obrigatório só para administrador ou para todos | AUT-1 | muda a rotina dos 18 usuários |
| Quem aprova o quê antes de ir para a produção | PROC-1, CI-3 | muda a regra de merge sem aprovação |
| Quais módulos sem uso podem ser desligados | MAN-1 | escopo do produto |
| Fórmula oficial de lead score, churn e RFM | LN-1, LN-4 | regra de negócio |

## 3. Onde a produção desmentiu a leitura do código

Quatro suspeitas levantadas na leitura das migrations não se confirmaram no banco e ficaram fora das
notas:

| Suspeita | O que o banco mostrou |
|---|---|
| As funções `singu_query`, `singu_insert`, `singu_update` e `singu_delete` ignorariam a RLS | em produção elas são `SECURITY INVOKER`: a RLS vale |
| Haveria policy sem login em assinaturas de documento | não existe policy para `anon` nessa tabela |
| `commissions` não teria chave estrangeira | tem 3 |
| Faltaria HSTS (não está no `vercel.json`) | a Vercel envia o cabeçalho; conferido na resposta de produção |

E duas confirmaram com sobra: o perfil editável (26 de 26 colunas com `UPDATE` para o usuário) e os
testes dentro da produção (os blocos das fixtures aparecem no `pg_stat_statements`).

E uma mudou de forma na conferência: o `JOIN` com apelido de tabela, apontado na leitura como forma de
burlar o filtro do "Pergunte ao CRM", é recusado; com o nome completo da tabela, passa.

## 4. Consultas usadas como evidência

Todas são de leitura. Rodadas em 25/12/2026 no banco de produção.

```sql
-- RLS por tabela
SELECT count(*) FILTER (WHERE relrowsecurity) AS com_rls,
       count(*) FILTER (WHERE relforcerowsecurity) AS forcada,
       count(*) AS total
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
 WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p');

-- Policies abertas
SELECT count(*) FILTER (WHERE qual = 'true') AS using_true,
       count(*) FILTER (WHERE with_check = 'true') AS check_true,
       count(*) AS total
  FROM pg_policies WHERE schemaname = 'public';

-- Funções privilegiadas sem search_path
SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE n.nspname = 'public' AND p.prosecdef
   AND NOT EXISTS (SELECT 1 FROM unnest(coalesce(p.proconfig, '{}')) c WHERE c LIKE 'search_path=%');

-- Perfil: o que o usuário logado pode alterar
SELECT count(*) FROM information_schema.column_privileges
 WHERE table_schema = 'public' AND table_name = 'profiles'
   AND grantee = 'authenticated' AND privilege_type = 'UPDATE';
SELECT policyname, cmd, qual, with_check FROM pg_policies
 WHERE schemaname = 'public' AND tablename = 'profiles';

-- CNPJ repetido
SELECT count(*) AS grupos, sum(n) AS linhas FROM (
  SELECT regexp_replace(cnpj, '\D', '', 'g') AS d, count(*) AS n
    FROM public.companies WHERE cnpj IS NOT NULL AND btrim(cnpj) <> ''
     AND deleted_at IS NULL -- sem esta linha: 505 grupos, 1.014 linhas
   GROUP BY 1 HAVING count(*) > 1) t;

-- Gatilhos que impedem apagar interações
SELECT c.relname, t.tgname, t.tgenabled FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
 WHERE t.tgname IN ('bloqueia_exclusao', 'bloqueia_truncate') ORDER BY 1, 2;

-- Gatilhos por tabela quente
SELECT c.relname, count(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
 WHERE NOT t.tgisinternal AND c.relname IN ('contacts', 'companies', 'interactions')
 GROUP BY 1;

-- Índices sem uso
SELECT count(*) FILTER (WHERE idx_scan = 0) AS sem_uso, count(*) AS total
  FROM pg_stat_user_indexes WHERE schemaname = 'public';

-- Consultas mais caras
SELECT calls, round(mean_exec_time) AS media_ms, left(query, 120)
  FROM extensions.pg_stat_statements ORDER BY total_exec_time DESC LIMIT 20;

-- Jobs agendados com falha em 7 dias
SELECT j.jobname, count(*) FILTER (WHERE d.status = 'failed') AS falhas, count(*) AS execucoes
  FROM cron.job_run_details d JOIN cron.job j USING (jobid)
 WHERE d.start_time > now() - interval '7 days'
 GROUP BY 1 HAVING count(*) FILTER (WHERE d.status = 'failed') > 0 ORDER BY 2 DESC;

-- Ledger de migrations
SELECT count(*), min(version), max(version) FROM supabase_migrations.schema_migrations;

-- Segundo fator
SELECT count(DISTINCT user_id) FROM auth.mfa_factors WHERE status = 'verified';

-- Chamadas de IA sem usuário
SELECT count(*) AS total, count(*) FILTER (WHERE user_id IS NULL) AS sem_usuario
  FROM public.ai_gateway_metrics WHERE created_at > now() - interval '30 days';

-- Amostras de saúde por dia
SELECT date_trunc('day', created_at)::date, count(*)
  FROM public.system_health_snapshots WHERE created_at > now() - interval '8 days' GROUP BY 1 ORDER BY 1;
```

## 5. Outras fontes

- **GitHub (API):** dados do repositório, proteção da `main`, rulesets, nomes de secrets, environments, alertas do Dependabot, estado de secret scanning e de code scanning, execuções e jobs do Actions, tags, releases, PRs abertas com arquivos.
- **Vercel (API):** projeto, deployments, nomes das variáveis de ambiente, firewall e a resposta HTTP da página de produção.
- **Sentry (API):** monitores de disponibilidade e busca por projeto nas duas organizações da conta.
- **Código:** leitura no commit `95ff461`, com buscas de texto para as contagens marcadas como estáticas. As citações `arquivo:linha` deste relatório são conferidas pelo verificador do repositório (`scripts/docs/verificar-citacoes.mjs:1`).
