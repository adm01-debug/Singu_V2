# Guia de Contribuição — SINGU CRM

> **Em caso de conflito, o [AGENTS.md](AGENTS.md) vence.**

Obrigado por contribuir! Este documento define o processo de desenvolvimento, revisão e entrega do SINGU CRM.

## 📦 Migrations de Banco de Dados

Seguimos o padrão Supabase/Postgres. Toda migration deve ser idempotente e incluir scripts de rollback comentados.

```sql
-- UP MIGRATION
-- Descrição: O que a migration faz
CREATE TABLE IF NOT EXISTS ...

-- DOWN MIGRATION (Rollback)
-- DROP TABLE IF EXISTS ...
```

**Regras:**
1. Use `IF NOT EXISTS` e `DROP IF EXISTS`.
2. Mutações críticas devem ser encapsuladas em funções `SECURITY DEFINER`.
3. Sempre habilitar RLS para novas tabelas.

---

## 🌳 Git Flow — Trunk-Based Development

Utilizamos **trunk-based development** com branch principal `main` sempre deployável.

### Branches

- `main` — branch de produção. Sempre verde (CI passa 100%).
- `claude/<tipo>-<slug>-<AAMMDD-HHMM>` — toda branch de trabalho, criada a partir da `main` atualizada,
  com `<tipo>` = `fix`, `feat`, `chore` ou `infra` (ex: `claude/fix-rls-mcp-tool-calls-261226-1430`).
  Sem o carimbo de data e hora o nome não é aceito.

### Regras

1. **Branches curtas** — máximo 3 dias de vida. PRs grandes são quebrados.
2. **PR obrigatório** — nenhum commit direto em `main`.
3. **Rebase em caso de conflito** — `--force-with-lease` só na própria branch; nunca force-push em `main`.
4. **Squash merge** — 1 PR = 1 commit em `main`.

## 🛡️ Proteção de Branch (Branch Protection Rules)

Regras da branch `main` (proteção do GitHub medida em 25/12/2026, ver
`docs/auditoria/tecnica-20-dimensoes-20261225/01_INVENTARIO.md`, mais o processo do `AGENTS.md`):

1. **Requisição de Pull Request:** É proibido fazer push direto para `main`.
2. **Aprovação:** o GitHub não exige aprovação. PR própria pronta (CI verde, sem conflito, escopo comum:
   front, edge function, config) é mergeada pelo autor. Ficam **abertas, aguardando o dono**: DDL/migration
   em produção; CI/workflows, segredos, Dockerfile, stack/Swarm, Traefik; deleção de dado, arquitetura ou custo;
   conflito com PR alheia.
3. **Status Checks:** o check obrigatório no GitHub é o `build-and-test`. Antes do merge, a CI inteira deve
   estar verde, incluindo `Varredura de segredos no código` e `Matriz e cobertura RLS no banco descartavel`.
4. **Squash merge:** apague a branch depois.

---

## 📝 Convenção de Commits

Seguimos [Conventional Commits](https://www.conventionalcommits.org/pt-br/):

```
<tipo>(<escopo>): <descrição curta>

[corpo opcional]

[rodapé opcional]
```

### Tipos aceitos

| Tipo        | Uso                                              |
|-------------|--------------------------------------------------|
| `feat`      | Nova funcionalidade                              |
| `fix`       | Correção de bug                                  |
| `perf`      | Melhoria de performance                          |
| `refactor`  | Refatoração sem mudança funcional                |
| `docs`      | Apenas documentação                              |
| `test`      | Adição ou correção de testes                     |
| `chore`     | Manutenção (deps, build, CI)                     |
| `security`  | Correção de vulnerabilidade                      |

### Exemplos

```
feat(abm): adiciona scoring de engajamento por conta
fix(rls): corrige WITH CHECK false em mcp_tool_calls
security(auth): restringe INSERT em login_attempts a service_role
```

---

## 🔍 Code Review

### SLA

 - **SLA de Code Review**: Em até **24 horas úteis**.
- **PRs grandes (>500 linhas):** quebrar em PRs menores.

### Quem revisa

- Aprovação só é necessária nos casos que ficam abertos para o dono (item 2 de "Proteção de Branch").
- Quando houver revisão, use o checklist abaixo.

### Checklist do revisor

- [ ] Código compila (`tsc --noEmit` limpo)
- [ ] Testes passam (`vitest run`)
- [ ] ESLint sem novos warnings
- [ ] RLS preservado (se tocou tabelas)
- [ ] Sem `console.log` em código de produção
- [ ] Sem secrets hardcoded
- [ ] Documentação atualizada (README/ADR/CHANGELOG)

---

## ✅ Checklist do PR (autor)

Antes de abrir o PR, certifique-se de que:

- [ ] Rebase feito sobre `main` atualizada
- [ ] `npm run build` local passa
- [ ] `npx tsc --noEmit` sem erros
- [ ] `npx vitest run` todos os testes verdes
- [ ] Arquivo novo/modificado ≤ 400 linhas (padrão de manutenibilidade)
- [ ] Nenhum uso de `any` (use `unknown` + type guards)
- [ ] TanStack Query para fetching (sem `useEffect` para dados)
- [ ] Textos de UI em **português**
- [ ] Reusou primitivas (`EmptyState`, `useActionToast`, `ExternalDataCard`)
- [ ] RLS policies testadas se tocou banco
- [ ] ADR criada se decisão arquitetural não-óbvia
- [ ] CHANGELOG atualizado (se user-facing)

---

## 🚨 Hotfix

Para correções urgentes em produção:

1. Branch `claude/fix-<slug>-<AAMMDD-HHMM>` a partir de `main`.
2. PR com label `hotfix`; vale a mesma regra de aprovação acima (SLA de 1h quando depender do dono).
3. Após merge: cherry-pick para branches de longa duração se existirem.
4. Post-mortem obrigatório em `docs/incidents/` se foi incidente de produção.

---

## 🧪 Padrões Técnicos

Consulte:

- `docs/ARCHITECTURE.md` — decisões arquiteturais
- `docs/SECURITY.md` — política de segurança
- `docs/adr/` — Architecture Decision Records
- `mem://standards/code-quality-and-engineering-standards` — padrões de qualidade

**Resumo obrigatório:**

1. Português em toda UI/documentação.
2. Max 400 linhas por arquivo.
3. Sem `any` — use `unknown` + Zod validation.
4. TanStack Query exclusivo para server state.
5. Sem `useEffect` para fetch (usar `useQuery`).
6. Semantic tokens (HSL) — nunca cores hardcoded em componentes.
7. RLS em 100% das tabelas com dados de usuário.

---

## 🔐 Segurança

- Nunca commite secrets — use Supabase Secrets.
- Reporte vulnerabilidades conforme `docs/SECURITY.md` (responsible disclosure).
- Não compartilhe credenciais em screenshots de PRs.

---

## 📬 Canais

- **Issues técnicas:** GitHub Issues com label apropriada.
- **Discussões de arquitetura:** abrir ADR draft em `docs/adr/`.
- **Incidentes de produção:** seguir `docs/RUNBOOK.md`.
