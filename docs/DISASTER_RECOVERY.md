# SINGU CRM — Disaster Recovery Plan

> Procedimentos de recuperação para cenários de falha catastrófica.

## 🎯 Objetivos

| Métrica | Meta |
|---------|------|
| **RTO** (Recovery Time Objective) | **4 horas** |
| **RPO** (Recovery Point Objective) | **1 hora** |
| **MTTR** (Mean Time To Recovery) | **< 2 horas** |

## 🔥 Cenários cobertos

### 1. Banco de dados corrompido / drop acidental

**Detecção:** queries falhando com erro de schema; dados ausentes inesperadamente.

**Recuperação:**
1. Acessar o painel do Supabase (projeto canônico `pgxfvjmuubtbowutlide`) → Database → Backups
2. Identificar o último backup íntegro: PITR (Point In Time Recovery) se estiver habilitado no projeto; caso contrário, o backup diário automático. O PITR estava desabilitado em 11/10/2026 (ver `docs/dr-drills/README.md`) — confirmar o estado atual antes de contar com ele
3. Restaurar para o timestamp anterior à corrupção
4. Validar com health check: `https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/system-health`
5. Comunicar stakeholders sobre janela de dados perdidos

**Tempo estimado:** 30–90min

### 2. Edge Function quebrada após deploy

**Detecção:** alertas de 5xx em `edge_function_logs`; usuários reportando erros.

**Recuperação:**
1. Identificar a função afetada via logs (Supabase → Edge Functions → Logs, ou `supabase functions logs`)
2. `git revert` do commit que quebrou (ou checkout do commit anterior em uma branch `hotfix/`)
3. Publicar de novo: Actions → **Deploy edge functions** (`.github/workflows/deploy-edge-functions.yml`), `funcoes` = nome da função e `dry_run=false`. O deploy de Edge Functions é sempre manual e esse workflow confere `verify_jwt` contra `supabase/config.toml` e o build de `voice-ai-health`
4. Validar com `curl https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/system-health` e com o `x-trace-id` da chamada

**Tempo estimado:** 5–15min

### 3. Vazamento de secret / credencial comprometida

**Detecção:** alerta de segurança, atividade suspeita em logs.

**Recuperação:**
1. Rotacionar secret comprometido imediatamente:
   - Supabase → Edge Functions → Secrets → atualizar
   - Provedor externo (DeepSeek, Evolution, ElevenLabs, etc.) → regenerar
2. Forçar logout global: `auth.admin.signOut(null, 'global')` se necessário
3. Auditar `audit_log` para identificar uso indevido
4. Comunicar usuários afetados (LGPD se PII exposta)

**Tempo estimado:** 1–4h

### 4. Frontend completamente inacessível

**Detecção:** monitoramento externo (UptimeRobot) reportando down.

**Recuperação:**
1. Verificar status da Vercel (https://www.vercel-status.com/) e do Supabase (https://status.supabase.com)
2. Reverter o frontend: Vercel → Deployments → no último deployment íntegro, **Promote to Production**
3. Se DNS/domínio, validar o domínio em Vercel → Settings → Domains
4. Página de manutenção temporária via Cloudflare se necessário

**Tempo estimado:** 5–30min

### 5. Banco externo (Supabase legado) inacessível

**Detecção:** circuit breaker abrindo em `external-data`; cards `ExternalDataCard` em estado de erro.

**Recuperação:**
1. Verificar status do projeto externo
2. Aguardar reabertura natural do circuit breaker (60s default)
3. Se prolongado: ativar feature flag `external_data_fallback` (modo cache-only)
4. Notificar usuários via banner global

**Tempo estimado:** automático (1–5min) ou 30min com fallback manual

## 🗂️ Backups

| Tipo | Frequência | Retenção | Local |
|------|-----------|----------|-------|
| **Full DB snapshot** | Diário | Conforme o plano do projeto (conferir em Database → Backups) | Supabase (`pgxfvjmuubtbowutlide`) |
| **PITR** | Contínuo (WAL) | Só se habilitado | Supabase — em 11/10/2026 estava desabilitado (`docs/dr-drills/README.md`) |
| **Dump lógico verificado** | Mensal (1ª terça, 10h-12h BRT) | Último artefato do workflow | Workflow `restore-drill.yml` (`docs/dr-drills/README.md`) |
| **Storage objects** | Conforme o plano do projeto | Conforme o plano | Supabase Storage |
| **Code (Git)** | A cada commit | Indefinido | GitHub (`adm01-debug/Singu_V2`) + Vercel |

## 📞 Cadeia de escalation

| Ordem | Quem | Quando |
|-------|------|--------|
| 1 | Engenheiro de plantão | Imediato (P0/P1) |
| 2 | Tech Lead | Após 15min sem resolução |
| 3 | CTO | Após 1h ou se PII exposta |
| 4 | Suporte Vercel / Supabase | Se infraestrutura externa (status em vercel-status.com e status.supabase.com) |

## 📟 On-call e canais de acionamento

Quem atende e por onde o incidente é acionado (referenciado pelo RUNBOOK):

| Nível | Quem atende | Canal de acionamento | Quando |
|---|---|---|---|
| 1 | Responsável técnico de plantão (designado no handoff do `RUNBOOK.md` § On-Call Handoff Checklist) | Mensagem direta no chat do projeto + registro do incidente em `docs/incidents/` (arquivo `AAAA-MM-DD-titulo-curto.md`) | Imediato (P0/P1) |
| 2 | Tech Lead | Mesmo canal, com o registro do incidente já aberto | Após 15 min sem resolução |
| 3 | CTO / dono | Mensagem direta (WhatsApp) | Após 1 h ou se PII exposta |
| 4 | Suporte externo | Vercel (https://www.vercel-status.com/) e Supabase (https://status.supabase.com), pelo painel de cada serviço | Se a causa for infraestrutura de terceiro |

- **Canal oficial de registro:** pasta `docs/incidents/` (este é o histórico auditável; chats e mensagens não substituem o registro).
- **Canal de comunicação com usuários:** status page `https://singu-v2.vercel.app/status` e templates do `RUNBOOK.md` § Playbook de Comunicação.
- **Nomes e telefones:** preenchidos no handoff (`RUNBOOK.md` § On-Call Handoff Checklist); o plantão só passa adiante com confirmação explícita de quem entra.

## 🧪 Drills (testes de DR)

**Frequência:** trimestral.

**Cenários a simular:**
- Restore de backup em ambiente staging
- Rotação de secret crítico
- Failover de Edge Function

**Documentar resultado em** `docs/dr-drills/YYYY-MM-DD.md`.

## 📋 Checklist pós-incidente

- [ ] Sistema validado e estável (health check verde por 30min)
- [ ] Stakeholders comunicados sobre resolução
- [ ] Post-mortem registrado em `docs/incidents/` (arquivo `AAAA-MM-DD-titulo-curto.md`) em até 48h (modelo em `docs/incidents/README.md`; template detalhado em `docs/postmortem-template.md`)
- [ ] Ações preventivas registradas como issues
- [ ] Runbook atualizado com aprendizados
