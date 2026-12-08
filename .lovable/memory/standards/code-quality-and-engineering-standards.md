# Padroes de qualidade e engenharia

Regra viva do projeto. Se o codigo diverge, o codigo esta errado.

## TypeScript

- 	sconfig.app.json roda com strict, 
oImplicitAny e strictNullChecks ligados.
  ny explicito so com justificativa em comentario.
- 
pm run typecheck precisa sair com codigo 0 antes de abrir PR.

## Edge Functions (Deno)

- Toda function usa Deno.serve, scopedCorsHeaders e guardBody para limitar payload.
- Autenticacao via withAuth / withAuthOrServiceRole / equireCronSecretOrAuth de
  _shared/auth.ts — nunca validar JWT a mao.
- Erro nao pode vazar detalhe interno: use jsonError com mensagem generica e registre
  	racedLogger.
- RPC SECURITY DEFINER recebe a identidade do usuario (set_config request.jwt.claims)
  e barra tabelas de papeis (user_roles).

## Frontend

- TanStack Query para dados; sem useEffect para fetch.
- Tokens HSL semanticos do tema; cores diretas so em excecao documentada.
- Maximo de 400 linhas por arquivo (baseline em .eslintrc).
- Contexto React sempre com alue memoizado.

## Banco

- RLS obrigatoria em toda tabela public, com policy e GRANT na mesma migration.
- DDL chega em producao somente por merge de migration revisada.

## Processo

- CI verde (typecheck, lint, build, testes vitest e deno test) antes do merge.
- Post-mortem em docs/incidents/ para incidente de producao.