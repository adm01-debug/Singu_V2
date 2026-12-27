# Substituição do Bitrix24 — inventário e estado

> Medido em **27/12/2026** no HEAD `66ec78935` e no banco de produção
> (`pgxfvjmuubtbowutlide`). Toda linha desta tabela foi **contada**, não estimada.
> Plano oficial: etapa **E182** · decisão **D52** em `docs/plano-execucao-2026-12-25/PLANO_200_ETAPAS.md`.

## Resumo

O Bitrix24 **já saiu do caminho de execução**. Nenhuma tela, edge function, webhook ou
rotina do sistema chama a API do Bitrix hoje. O que sobrou é **dado histórico importado**
e **nomes de coluna herdados** — nada disso é funcionalidade viva.

O risco real não era o Bitrix, era a **dependência de identidade**: o vínculo entre o
login e a ficha do vendedor ficava na coluna `profiles.bitrix_user_id`, e **4 vendedoras
ativas** estavam com ela vazia — sem acesso à carteira. Corrigido na **PR #1123**.

| Camada | Dependência viva? | Estado |
|---|---|---|
| Edge functions chamando a API do Bitrix | **não** | removidas de produção em 21/12/2026 (D52, PR #914) |
| Telas / componentes | **não** | aba Bitrix24 e `testBitrix` saíram em 21/12/2026 |
| Tipo de conexão `bitrix24` | **não** | fora do CHECK desde `20261222050000`; `connection_configs` vazia |
| Tabelas com nome `bitrix` | **não** | **zero** em produção |
| Identidade do vendedor (`profiles.bitrix_user_id`) | **era** | corrigido na PR #1123 (lê a ficha em `users` pelo e-mail) |
| Colunas `bitrix_*` com dado histórico | não (é dado) | mantidas — nenhuma regra depende delas |
| Scripts `scripts/bitrix/` | **sim** (só leitura manual) | 24 scripts; não são chamados pelo sistema |

## Onde ainda tem a palavra "bitrix"

### Código (`src/` e `supabase/functions/`)

**28 arquivos citam "bitrix"**, e a esmagadora maioria é **comentário** — o nome aparece
explicando que algo *não* vem mais do Bitrix. Dependência de coluna real, só três:

| Arquivo | O que faz | Situação |
|---|---|---|
| `src/integrations/supabase/types.ts` | declara `bitrix_user_id`, `bitrix_data` e outras colunas geradas do banco | **fica** — é o espelho do schema; sai quando a coluna sair |
| `src/hooks/useAppUserId.ts:61-62` | lê `profiles.bitrix_user_id` como fallback do id do vendedor | **fica** — o front já tolera `null`; a fonte agora é a função `fn_usuario_app_id()` |
| `docs/arquivo/functions-prod-only/bitrix24-proxy/index.ts` | edge arquivada (não deployada) | **fica** como arquivo histórico |

Nenhum `fetch`, `axios` ou URL `bitrix24`/`b24` foi encontrado em código executável.

### Banco de produção

**Zero tabelas** com `bitrix` no nome. As colunas herdadas, com contagem real:

| Tabela | Coluna | Preenchidas / total | Chave única? |
|---|---|---|---|
| `companies` | `bitrix_company_id` | **49.613 / 59.842** | ✅ `companies_bitrix_company_id_key` |
| `companies` | `bitrix_created_at` | 49.614 / 59.842 | — |
| `companies` | `bitrix_updated_at` | 49.613 / 59.842 | — |
| `companies` | `bitrix_requisite_id` | 47.274 / 59.842 | índice |
| `companies` | `importacao_bitrix` | 47.763 / 59.842 | — |
| `contacts` | `bitrix_contact_id` | **7.129 / 25.255** | ✅ único **parcial** desde a E182 (PR #1125) |
| `contacts` | `bitrix_created_at` | 7.124 / 25.255 | — |
| `leads` | `bitrix_lead_id` | **20.202 / 20.202 (100%)** | ✅ `leads_bitrix_lead_id_key` |
| `interactions` | `bitrix_activity_id` | 59.173 / 69.824 | ✅ `uq_interactions_bitrix_activity_id` |
| `grupos_economicos` | `bitrix_enum_id` | 1.323 / 1.334 | — |
| `profiles` | `bitrix_user_id` | 9 / 23 → **13** após o backfill | índice |
| `users` | `bitrix_data` | **0 / 36** | — |
| `sync_log` | `bitrix_id` | **0 / 1.545** | — |
| `connector_log` | `bitrix_response` | **0 / 0** | — |

Views que ainda expõem essas colunas: `vw_carriers`, `vw_customers`, `vw_empresa_historico_completo`.

### Documentação

~20 arquivos em `docs/` citam Bitrix. O mais importante é
`docs/plano-execucao-2026-12-25/PLANO_200_ETAPAS.md`, que já trata o item como
**🧹 (saindo)** e registra as decisões D52, EDGE-128, INFR-032, EDGE-026 e SEGU-166.

## A armadilha que existia: `bitrix_user_id` não guarda id do Bitrix

Nome enganoso. A coluna **não** aponta para o Bitrix — aponta para **`public.users.id`**,
por chave estrangeira real:

```
profiles_bitrix_user_id_fkey: FOREIGN KEY (bitrix_user_id) REFERENCES public.users(id)
```

Os 9 valores (10, 11, 12, 13, 14, 15, 16, 17, 70) são ids locais de ficha de vendedor.
Ou seja, o vínculo login ↔ ficha **sempre esteve dentro do nosso banco**; só estava
vazio em 4 logins ativos, o que:

- fazia `carteira_proteger()` devolver `SEM_VINCULO_VENDEDOR`;
- fazia `carteira_minha_listar()` devolver `NULL` (carteira vazia na tela);
- afetava 8 funções `SECURITY DEFINER` e 2 policies.

A substituição do Bitrix nesse ponto é a **PR #1123**: `fn_usuario_app_id()` passa a
resolver o vendedor em **duas fontes**, na ordem — (1) a coluna legada, (2) a ficha em
`users` casada por `lower(email)` com `is_active`. A tela não mudou.

## O que **não** pode ser removido agora

1. **`bitrix_lead_id` (100% preenchido e único)** — é a identidade dos 20.202 leads. Só sai com migração de chave e mapa de origem novo. Nenhum código o lê para decidir regra.
2. **`bitrix_company_id` e `bitrix_contact_id`** — chaves únicas de 49.613 empresas e 7.128 contatos. São a **prova de origem** do dado importado. Apagar destrói a possibilidade de reimportar ou conciliar.
3. **`importacao_bitrix`, `bitrix_created_at`, `bitrix_requisite_id`** — metadado de origem; não têm regra.
4. **`scripts/bitrix/`** — 24 importadores com testes. Não rodam sozinhos, mas são a única forma de trazer dado novo se a empresa voltar a usar o Bitrix como origem externa.

**Regra do dono:** nenhuma coluna é apagada até o substituto estar implementado, testado, e os dados migrados e conferidos.

## O que já pode ser considerado encerrado

| Item | Prova |
|---|---|
| FNC-007 — aba Bitrix24, `testBitrix`, `case "bitrix24"` | 0 ocorrências em código executável |
| FNC-007 — `bitrix24` no CHECK de `connection_type` | `pg_get_constraintdef` sem `bitrix24`; `connection_configs` com 0 linhas |
| A5-004 — índice de `contacts.bitrix_contact_id` | índice único parcial criado na PR #1125 |
| Edge functions de Bitrix | 0 deployadas |
| Identidade do vendedor sem o Bitrix | PR #1123 |

## Ordem de trabalho que falta

1. **PR #1123** — identidade pela ficha; destrava 4 vendedoras. Aguarda rótulo do coordenador.
2. **Backfill dos 5 vendedores** (`supabase/migrations/20261227143000`, PR #1119) — hoje eles não entram no rodízio nem aparecem na carteira.
3. **Rodízio**: hoje só 11, 12, 13, 14, 15 e 17 recebem lead. Os ids 16, 81, 82, 85, 87 e 88 estão com `participa_rodizio_closer = false` e `ordem_rodizio = NULL`. **Decisão de negócio**, não técnica.
4. **Ficha órfã (id 82)** — casca vazia (zero referência em 32 tabelas), duplica o Henrique Silva na tela. Deleção em produção aguarda ok.

## Como reconferir

```sql
-- colunas herdadas e quanto cada uma tem
select 'companies' t, count(*) filter (where bitrix_company_id is not null) n from public.companies
union all select 'leads', count(*) filter (where bitrix_lead_id is not null) from public.leads
union all select 'contacts', count(*) filter (where bitrix_contact_id is not null) from public.contacts;

-- nada de conexão do tipo bitrix
select count(*) from public.connection_configs where connection_type = 'bitrix24';

-- o CHECK não aceita mais bitrix24
select pg_get_constraintdef(oid) from pg_constraint
where conname = 'connection_configs_connection_type_check';

-- quem tem identidade de vendedor
select count(*) filter (where bitrix_user_id is not null) || ' de ' || count(*)
from public.profiles;
```
