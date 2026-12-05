# Query do Ask CRM lia papeis de qualquer usuario

- **Data de deteccao:** 2026-10-12 (auditoria)
- **Data de correcao:** 2026-12-05
- **Severidade:** SEV1 (seguranca / escalada de privilegio)
- **Status:** resolvido

## Impacto

A funcao sk-crm gera SQL a partir de linguagem natural e executa via RPC
execute_readonly_query. O RPC e SECURITY DEFINER e rodava como service_role,
sem receber a identidade do usuario. Qualquer usuario autenticado podia formular
uma pergunta que, se a IA gerasse select * from user_roles, lia todos os papeis
do sistema — inclusive quem e admin. Nao ha evidencia de exploracao real
(a auditoria foi estatica), mas a exposicao existia para toda a base.

## Linha do tempo

- 2026-10-12 — lacuna AUDC-01 registrada na matriz de seguranca.
- 2026-12-05 — causa confirmada em supabase/functions/ask-crm/index.ts e no RPC.
- 2026-12-05 — correcao na migration 20261205160000_ask_crm_readonly_por_usuario.sql.

## Causa raiz

execute_readonly_query validava apenas o formato (somente SELECT), nao a
identidade. O filtro user_id = '<uid>' existia so como instrucao de prompt e
verificacao superficial no TypeScript — ambos contornaveis pela propria IA.

## Correcao

- RPC passa a aceitar _user_id/_user_email, aplica
  set_config('request.jwt.claims', ...) e ole = authenticated antes de executar,
  de modo que a RLS e uth.uid() valham como na requisicao original.
- user_roles, has_role e has_permission recusados explicitamente.
- withAuthCaller (_shared/auth.ts) repassa id e e-mail do JWT sem alterar a
  assinatura usada pelas outras functions.

## Acoes preventivas

| Acao | Responsavel | Prazo | Status |
| --- | --- | --- | --- |
| Teto de consumo do AI Gateway (MEM-M05) | Engenharia | 2026-12-05 | feito |
| Revisar outros RPCs SECURITY DEFINER que nao recebem identidade | Engenharia | 2027-01-15 | aberto |