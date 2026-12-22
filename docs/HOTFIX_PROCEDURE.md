# 🚨 Procedimento de Hotfix

Este documento descreve o fluxo para correções críticas em produção.

## Quando usar
- Falha total do sistema (SLA P0).
- Vulnerabilidade de segurança explorada.
- Perda de integridade de dados.

## Fluxo
1. **Branch**: Criar branch `hotfix/<slug>` a partir da `main`.
2. **Review**: Aprovação acelerada por pelo menos 1 Arquiteto ou Tech Lead (SLA 1h).
3. **QA**: Validar na preview do PR na Vercel (`https://singu-v2-git-<branch>-promo-brindes-2027.vercel.app`). Edge Function só entra no ar pelo workflow manual **Deploy edge functions** (`.github/workflows/deploy-edge-functions.yml`, `dry_run=false`).
4. **Merge**: Squash merge para `main`. O merge dispara o deploy de produção na Vercel (`https://singu-v2.vercel.app`); Edge Functions e migrations são publicadas à parte (workflow manual / SQL no Supabase canônico `pgxfvjmuubtbowutlide`).
5. **Post-mortem**: Obrigatório em até 48h após o incidente, em `docs/incidents/` (arquivo `AAAA-MM-DD-titulo-curto.md`) (modelo em `docs/incidents/README.md`).
