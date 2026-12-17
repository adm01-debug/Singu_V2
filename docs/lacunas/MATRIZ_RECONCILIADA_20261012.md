# Matriz de execução reconciliada — Singu V2

## Escopo e evidência

Reconciliação de `docs/auditoria/` e `docs/lacunas/`, baseada no commit `a2b73c7dee837f19aa756e6afe385eba837b5d54`. As cinco revisões abaixo preservam os IDs históricos, evidências e critérios de aceite. São diagnósticos de código; nenhuma delas, isoladamente, comprova publicação, isolamento no banco remoto ou entrega de mensagens.

`RESOLVIDO NO CÓDIGO` não significa validado em produção. Para encerrar um item operacional são necessárias evidências de CI, merge, deploy, ledger quando houver DDL, e execução autenticada. Ausência de DDL local não demonstra ausência do objeto remoto. As alegações históricas permanecem nos documentos de origem; esta matriz registra a reavaliação e a próxima ação.

## Atualização após as revisões — 12/10/2026

| Item | Evidência posterior | Estado de entrega | Próxima ação |
|---|---|---|---|
| Rodízio e emails duplicados | [PR 108](https://github.com/adm01-debug/Singu_V2/pull/108) mergeado em `1c213a112ae29646fc2ce571d3dc55272ab7a712`; deploy de produção READY para esse commit; migration `20261012120000` aplicada; provas pós-aplicação com dois proprietários reais, índice único, admin preexistente e rollback passaram; [CI principal aprovado](https://github.com/adm01-debug/Singu_V2/actions/runs/38271442385) | MERGEADO, PUBLICADO E VALIDADO NO BANCO; Supabase Preview ainda falha | Validar fluxo autenticado na interface e reconstrução histórica; ingestão ERP não comprovada |
| Auditoria identificada e agregada, E-C01 | [PR 109](https://github.com/adm01-debug/Singu_V2/pull/109) mergeado em `a8f50e53027b37512d46c6f3daa2575798ec9f9e`; deploy de produção READY; migration `20261012123000` aplicada; fixture pós-aplicação confirmou eventos atuais/legados, propriedade e rollback | MERGEADO, PUBLICADO E VALIDADO NO BANCO; leitura/exclusão na interface pendentes | Retestar leitura/exclusão autenticadas; não reabrir o achado de `contact_id` |
| Ledger canônico | Versões `20261012120000` e `20261012123000` registradas em ordem, com SQL completo igual aos arquivos da `main`; 661 versões remotas, das quais 595 sem arquivo local correspondente | NOVAS MIGRATIONS APLICADAS; REPLAY HISTÓRICO AINDA DIVERGENTE | Recuperar e testar o SQL histórico preservado no ledger em ambiente isolado; não fazer `repair` para mascarar a divergência |
| Integrações externas | Usuário optou por seguir sem chaves de IA, WhatsApp/Evolution, Bitrix, ElevenLabs, Firecrawl e Twilio | DECISÃO DE PRODUTO/INTEGRAÇÃO ADIADA | Corrigir contratos e estados honestos; manter entrega/IA reais fora das funcionalidades operacionais declaradas |
| Revisões automáticas adicionais | Codex atingiu limite; Greptile/ECC não executaram a análise dos heads novos por limites de plano | NÃO VERIFICADO NO RUNTIME | Conservar revisão local e gates obrigatórios; não interpretar comentário de limite como aprovação ou achado técnico |

## Ordem de execução

1. Reconciliar o histórico de migrations para recuperar o Preview e provar a reconstrução; manter as provas permanentes dos PRs 108/109 e do CI principal aprovado.
2. SEC-6: bloquear URLs privadas/reservadas corretamente, IPv6 mapeado e logs de conexão de outro proprietário; registrar o risco residual de DNS/egress.
3. A9: permitir enrollment/challenge de MFA na tela de segurança em AAL1; manter conteúdo administrativo protegido por AAL2.
4. A6: efetivar proteção da main e checks que realmente são emitidos; conferir o gate de deploy.
5. Contratos ativos: alinhar RPCs, transações de mesclagem e escopo das views com evidência do catálogo canônico.
6. X-02, filas e mensagens: distinguir admin/owner/cron, completar claims e contadores, impedir sent sem prova de entrega.
7. UX: retirar métricas inventadas, proteger trabalho não salvo e conectar handlers/rotas confirmados; validar acessibilidade e jornadas autenticadas.
8. Reconstrução/operação: ledger, replay, tipos, Deno no CI, backups e restore com evidência recente. Rotação de credenciais históricas exige confirmação do usuário.

## Uso das matrizes

Os grupos podem citar um mesmo ID: segurança, contrato e UX avaliam riscos diferentes do mesmo fluxo. As abreviações de arquivos são definidas por cada grupo e apontam para o snapshot acima. `NÃO VERIFICADO NO RUNTIME` exige a prova do ambiente correspondente antes do encerramento. O campo de próxima ação/aceite descreve o risco residual. Itens adiados dependem de decisão de produto ou do acesso externo indicado; os demais podem seguir autonomamente.


---

## Matrizes por área

- [Segurança e documentos raiz](MATRIZ_RECONCILIADA_20261012_SEGURANCA.md)
- [UX, navegação e acessibilidade](MATRIZ_RECONCILIADA_20261012_UX.md)
- [Contratos frontend/backend](MATRIZ_RECONCILIADA_20261012_CONTRATOS.md)
- [Edge Functions](MATRIZ_RECONCILIADA_20261012_EDGE.md)
- [Banco, migrations, CI e operação](MATRIZ_RECONCILIADA_20261012_BANCO_CI.md)

---

## Verificação dos 8 itens da ordem de execução — 17/12/2026

Reavaliação contra `main` @ `0dc604546` (código) e produção
`pgxfvjmuubtbowutlide`. Cada item foi conferido no código-fonte e, quando
aplicável, no banco — não apenas na documentação.

| # | Item | Estado em 17/12/2026 | Evidência |
| --- | --- | --- | --- |
| 1 | Reconciliar histórico de migrations | **PARCIAL** — 47 versões remotas sem arquivo local ainda pendentes | ver `docs/auditoria/` e o ledger de produção |
| 2 | SEC-6 — bloquear URLs privadas/reservadas, IPv6 mapeado | **RESOLVIDO no código** | `supabase/functions/_shared/safe-http.ts` usa `ipaddr.process()` (normaliza `::ffff:127.0.0.1` para IPv4 antes de classificar) e exige `range() === "unicast"`; recusa protocolo não-http(s), credenciais na URL e porta 0; resolve A **e** AAAA e bloqueia se qualquer endereço não for público. Testes em `safe-http_test.ts` (189 linhas). Usado por `connection-tester`, `lead-score-threshold-runner` e `lux-trigger`. Risco residual de DNS rebinding/egress permanece documentado. |
| 3 | A9 — enrollment/challenge de MFA em AAL1 | **RESOLVIDO no código** | `src/hooks/use2FA.ts` + `src/components/security/TwoFactorSetup.tsx`, com testes em `TwoFactorSetup.test.tsx` (enroll, challenge, verify, unenroll e caminho do fator reserva) |
| 4 | A6 — proteção da `main` e gate de deploy | **RESOLVIDO na configuração** | API de proteção confirma `enforce_admins: true`, `allow_force_pushes: false`, `allow_deletions: false` e check obrigatório `build-and-test` |
| 5 | Contratos ativos (RPCs, views) | **VERIFICADO por gate automatizado** | `tests/rls/canonical_contracts.sql` roda no job "Matriz RLS"; a #889 estende a cobertura |
| 6 | X-02 — filas e mensagens (sent sem prova de entrega) | **PARCIAL** | `supabase/functions/_shared/notification-delivery.ts` centraliza a entrega; a distinção `sent` × `entregue` segue como risco residual |
| 7 | UX — métricas inventadas, handlers e rotas | **RESOLVIDO no que era verificável** | `Observability.tsx` tem rota (`AppRoutes.tsx:269`); os `Math.random()` restantes são legítimos (sorteio de conteúdo Carnegie, ID de arquivo de voz, partículas visuais), não métricas inventadas |
| 8 | Reconstrução/operação (ledger, replay, Deno no CI) | **PARCIAL** | Deno e o gate RLS entram no CI pela #889; o replay do histórico do ledger segue pendente |

`NÃO VERIFICADO NO RUNTIME` continua sendo o status de itens que exigem execução
autenticada (fluxos de interface e entrega real de mensagens).
