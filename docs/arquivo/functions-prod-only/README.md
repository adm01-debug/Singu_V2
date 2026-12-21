# Arquivo: edge functions so em producao (Singu_V2)

Fonte: projeto `pgxfvjmuubtbowutlide`. Baixado em 2026-12-08 com `supabase functions download`.

**Por que existe.** Estas 41 funcoes estao deployadas no Supabase de producao e **nao** tem
codigo no repositorio (`supabase/functions/`). O codigo existia so na nuvem: recriar o projeto
apagaria tudo. Aqui ele fica preservado no git.

**Atualizacao 2026-12-21:** `bitrix-extract-companies` e `bitrix24-proxy` foram apagadas de
producao na substituicao do Bitrix24 (restam 39 ativas). O codigo delas continua arquivado aqui.

**Nao e codigo executavel.** Nada deste diretorio e deployado nem buildado. Para reativar uma
funcao, mova a pasta para `supabase/functions/<slug>` e ajuste os imports de `_shared`
(alguns arquivos apontam para `../_shared/` do caminho antigo).

**21 estao sem `verify_jwt`** (coluna JWT = nao): qualquer pessoa com a chave publicavel
invoca a funcao. Testado em 2026-12-08: `lalamove-unified`, `xbz-unified` e `rodonaves-unified`
respondem `500 ... WEBHOOK_SECRET not configured` para chamada anonima - hoje nao vazam dado,
mas nao tem autenticacao propria. Nao ligue `verify_jwt` nas que recebem webhook sem antes
validar o segredo do fornecedor.

| Slug | JWT | Atualizado em | Arquivos |
|---|---|---|---|
| `agent-card-generator` | sim | 2026-04-11 | `index.ts` |
| `ai-compliance` | sim | 2026-04-11 | `index.ts` |
| `autotrain-config-generator` | sim | 2026-04-11 | `index.ts` |
| `bigquery-cnpj-proxy` | nao | 2026-04-11 | `index.ts` |
| `bigquery-proxy` | nao | 2026-04-11 | `index.ts` |
| ~~`bitrix-extract-companies`~~ | nao | 2026-04-11 | `index.ts` (removida de producao em 2026-12-21) |
| ~~`bitrix24-proxy`~~ | nao | 2026-04-11 | `_shared/auth.ts`, `index.ts` (removida de producao em 2026-12-21) |
| `bling-proxy` | nao | 2026-04-11 | `index.ts` |
| `cloudflare-proxy` | nao | 2026-04-11 | `index.ts` |
| `comtele-proxy` | nao | 2026-04-11 | `index.ts` |
| `context-optimizer` | sim | 2026-04-11 | `index.ts` |
| `cost-calculator` | sim | 2026-04-11 | `index.ts` |
| `doc-layout-analyzer` | sim | 2026-04-11 | `index.ts` |
| `eval-engine-v2` | sim | 2026-04-11 | `index.ts` |
| `evolution-proxy` | nao | 2026-04-11 | `_shared/auth.ts`, `index.ts` |
| `fornecedores-proxy` | nao | 2026-04-11 | `index.ts` |
| `guardrails-ml` | sim | 2026-04-11 | `index.ts` |
| `health-monitor` | sim | 2026-04-11 | `index.ts` |
| `hf-space-tool` | sim | 2026-04-11 | `index.ts` |
| `hf-toolbox` | sim | 2026-04-11 | `index.ts` |
| `lalamove-uapi-proxy` | nao | 2026-04-11 | `index.ts` |
| `lalamove-unified` | nao | 2026-04-11 | `index.ts` |
| `lalamove-v3-proxy` | nao | 2026-04-11 | `index.ts` |
| `leadcontact-proxy` | nao | 2026-04-11 | `index.ts` |
| `lusha-proxy` | nao | 2026-04-11 | `index.ts` |
| `mapbox-proxy` | nao | 2026-04-11 | `index.ts` |
| `mcp-query` | nao | 2026-09-09 | `index.ts` |
| `media-pipeline` | sim | 2026-04-11 | `index.ts` |
| `nlp-pipeline` | sim | 2026-04-11 | `index.ts` |
| `phantombuster-proxy` | nao | 2026-04-11 | `index.ts` |
| `product-description-gen` | sim | 2026-04-11 | `index.ts` |
| `rag-embed-v2` | sim | 2026-04-11 | `index.ts` |
| `rag-rerank-v2` | sim | 2026-04-11 | `index.ts` |
| `rodonaves-unified` | nao | 2026-04-11 | `index.ts` |
| `sentence-similarity` | sim | 2026-04-11 | `index.ts` |
| `smart-model-router` | sim | 2026-04-11 | `index.ts` |
| `smolagent-runtime-v2` | sim | 2026-04-11 | `index.ts` |
| `spot-unified` | nao | 2026-04-11 | `index.ts` |
| `synthetic-data-gen` | sim | 2026-04-11 | `index.ts` |
| `xbz-api-proxy` | nao | 2026-04-11 | `index.ts` |
| `xbz-unified` | nao | 2026-04-11 | `index.ts` |

Indice legivel por maquina: `_index.json`.
