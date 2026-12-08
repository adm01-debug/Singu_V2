# POPs — Procedimentos Operacionais Padrão (Singu V2)

Documento referenciado por `PR3_CLOSED_REFERENCE.md`. Foi criado em 2026-12-05 a partir do
código real (rotas em `src/app/AppRoutes.tsx`) porque a versão original da PR #3 nunca entrou
no `main`. Cada POP aponta para a rota que o executa — se a rota mudar, o POP está errado.

## Como ler este documento

- **Quem executa**: papel mínimo exigido pela rota (checado por `RequirePermission`).
- **Rota**: caminho real no app.
- **Tabelas**: tabelas gravadas pelo fluxo.
- Se o fluxo depende de automação (robô, cron, trigger), está na coluna "Motor".

## 1. Cadastro e qualificação de empresa

| Item | Valor |
| --- | --- |
| Quem executa | Comercial / SDR |
| Rota | `/empresas`, `/empresas/:id`, `/grupos-economicos` |
| Tabelas | `companies`, `company_groups`, `contacts` |
| Motor | `fn_valida_dominio_signup` (domínio permitido), deduplicação por documento/e-mail |

Passos: cadastrar empresa → vincular contatos → validar qualidade cadastral em
`/admin/qualidade-cadastral` → se houver repetição, tratar em `/deduplicacao`.

## 2. Cadastro e enriquecimento de contato

| Item | Valor |
| --- | --- |
| Quem executa | Comercial / SDR |
| Rota | `/contatos`, `/contatos/:id`, `/cadastro`, `/enrichment` |
| Tabelas | `contacts`, `contact_enrichment_queue` |
| Motor | edge `enrich-contacts` (botão "Enriquecer contatos pendentes" em `/enrichment`) |

Capturas vindas de formulário público (`/f/:slug`), landing page (`/lp/:slug`) e lead magnet
(`/lm/:slug`) criam ou atualizam contato automaticamente pela migration
`20261205200000_captura_gera_contato.sql` — telefone é normalizado e usado como chave de dedupe.

## 3. Atendimento e registro de interação

| Item | Valor |
| --- | --- |
| Quem executa | Comercial / CS |
| Rota | `/interacoes`, `/inbox`, `/whatsapp`, `/calendario`, `/tarefas` |
| Tabelas | `interactions`, `whatsapp_messages`, `tasks` |
| Motor | webhooks `evolution-webhook` e `bitrix24-webhook`; `sequence-processor` para envios |

## 4. Pipeline de vendas (deal)

| Item | Valor |
| --- | --- |
| Quem executa | Vendedor |
| Rota | `/funil-vendas`, `/pipeline`, `/deal-rooms/:id` |
| Tabelas | `deals`, `deal_stages`, `deal_rooms` |
| Motor | `automation-runner` (cron `20261205181000_cron_automation_runner.sql`) |

## 5. Nurturing e sequências

| Item | Valor |
| --- | --- |
| Quem executa | Marketing |
| Rota | `/nurturing`, `/sequencias`, `/automacoes` |
| Tabelas | `nurturing_workflows`, `nurturing_steps`, `nurturing_enrollments`, `sequences` |
| Motor | trigger `trg_contacts_nurturing_triggers` + `enroll_contact_in_workflow_for()` (`20261205210000`); `sequence-processor` |

Inscrição automática: ao mudar tag, estágio de relacionamento ou score do contato, o trigger
avalia `trigger_config` do workflow e inscreve. Inscrição manual pela tela ignora `trigger_config`.

## 6. Marketing — captura, formulários e campanhas

| Item | Valor |
| --- | --- |
| Quem executa | Marketing |
| Rota | `/marketing`, `/marketing/forms/:id`, `/landing-pages`, `/campanhas`, `/sms-marketing` |
| Tabelas | `landing_pages`, `landing_page_submissions`, `form_submissions`, `campaigns`, `touchpoints` |
| Motor | RPC `submit_public_form`; RPC `calculate_attribution` / edge `attribution-calculator` |

Atribuição: `/marketing` → aba Attribution → "Calcular pela API" usa o edge
`attribution-calculator`; "Consultar direto" usa a RPC `calculate_attribution` no banco.

## 7. Pós-venda e customer success

| Item | Valor |
| --- | --- |
| Quem executa | CS |
| Rota | `/customer-success`, `/customer-success/account/:id`, `/nps`, `/suporte` |
| Tabelas | `nps_surveys`, `nps_responses`, `support_tickets`, `success_plans` |

## 8. Governança, segurança e auditoria

| Item | Valor |
| --- | --- |
| Quem executa | Admin |
| Rota | `/admin/roles`, `/admin/permissions`, `/admin/audit-trail`, `/seguranca`, `/admin/seguranca` |
| Tabelas | `user_roles`, `permissions`, `audit_logs`, `security_settings` |

Regra: nenhuma exclusão de dado de cliente sem registro em `audit_logs`.

## 9. Operação técnica (runbook resumido)

| Situação | Onde olhar |
| --- | --- |
| Erro em automação | `/admin/automacoes`, `/admin/error-logs` |
| Fila de mensagens travada | `/admin/observabilidade` (DLQ), `dead_letter_queue` |
| Drift de schema | `/admin/schema-drift` |
| Orçamento de IA | `/admin/ia`, tabela de budget (`20261205150000_ai_gateway_budget.sql`) |
| Saúde geral | `/admin/readiness`, edge `health`, `system-health` |

Detalhe operacional completo: `docs/RUNBOOK.md`, `docs/HOTFIX_PROCEDURE.md`,
`docs/DISASTER_RECOVERY.md`.
