# Correções ao RELATORIO de hoje e reclassificações

base `main` 7e3ca88d · banco de produção `pgxfvjmuubtbowutlide` (só leitura) · 2026-12-05.

## Itens do RELATORIO cuja evidência está errada ou desatualizada

Conferidos de novo hoje no código de `main` e no banco de produção. O item continua no plano; o que muda é a causa ou o que falta fazer.

| item | o RELATORIO diz | o que se verificou | efeito no plano |
|---|---|---|---|
| EDGE-017 · EDGE-126 | As ~720 respostas 401/dia de send-push-notification vêm de check-notifications (anon key, cron 2448). | Os 401 caem todos no minuto :17, horário do cron 2449 (check-health-alerts), com user-agent do próprio runtime de edge. Não há chamada no minuto :07 (check-notifications). check-notifications ainda usa a anon key (supabase/functions/check-notifications/index.ts:170-179), mas hoje gera 0 notificações. A causa exata do 401 vindo de check-health-alerts não está provada; a hipótese principal é send-push-notification fora do config.toml (verify_jwt ligado por padrão). | Corrigir as duas chamadas. A de check-health-alerts é a que roda. push_subscriptions tem 0 linhas: mesmo corrigido, não há destinatário até alguém assinar o push (A3-001). |
| VEND-149 | get_yoy_comparison não existe neste projeto. | Existe, com 2 assinaturas: get_yoy_comparison() e get_yoy_comparison(p_year). Chamada sem argumentos seria ambígua, mas o único chamador sempre manda o ano. | O widget de comparativo depende do contrato real; resta o estado de erro e vazio. Overload vira dívida de schema baixa (A4-005). |
| SEGU-015 · SEGU-016 | Criptografia de connection_configs pronta. | As 3 funções chamam pgp_sym_encrypt/pgp_sym_decrypt com search_path = public, pg_temp; o pgcrypto está só no schema extensions. Salvar conexão com config ou segredo não vazio dá erro 42883 (A4-003). | Volta a ser pendência alta: qualificar extensions.pgp_sym_* nas 3 funções e testar um insert real. |
| SEGU-081 · EDGE-025 | dual-write-proxy aposentada (#488). | Continua ACTIVE v24 em produção (deploy de 02/12, antes do merge da #488). O código publicado exige segredo e falha fechado. MIGRATION_MASTER_RUNBOOK.md:166 e docs/estado/05_ADMIN_SEGURANCA_OBSERVABILIDADE.md dizem que foi despublicada (A5-012). | Despublicar a função e corrigir os dois docs. A PR #508 traz o diretório de volta (A5-001). |
| INFR-041 | main sem branch protection. | A main tem proteção parcial: exige checks, mas admins passam por cima e o RLS guard não é obrigatório (A5-030). | Pendência continua, menor: incluir admins e o RLS guard nos checks obrigatórios. |
| IA_I-062 · EDGE-125 | Correção do conversation-analyzer feita. | Feita no código, mas não implantada: conversation-analyzer, system-health e abm-account-scorer em produção são de 01/12 e a main tem 5 commits posteriores nelas. O select antigo do conversation-analyzer ainda funciona porque a coluna existe (A5-011). | Implantar as 3 funções e garantir que o deploy pegue toda função cujo index.ts mudou. |
| VEND-076 | DecisionMakingSubTab grava decision_criteria no JSON de comportamento. | DecisionMakingSubTab fica numa subárvore de 6 sub-abas que nenhuma tela monta (A1-012). O card DecisionCriteriaElite fica sempre vazio e não há nenhuma escrita alcançável. | Decidir entre montar as sub-abas ou apagá-las; o card precisa de uma fonte real. |
| EDGE-155 | withAuthOrServiceRole resolve a chamada de sync-social-interests para generate-offer-suggestions. | A chamada interna é recusada pela guarda ou pelo rate-limit por IP. A sincronização social de 2.320 contatos não gerou nenhuma sugestão de oferta (A3-003). | Autenticar a chamada interna de forma aceita e isentar chamador interno do rate-limit. |
| A4-002 (varredura de hoje) | ~71% da carteira invisível para vendedores; 75.527 empresas. | São 57.475 empresas; 53.404 não excluídas estão sem dono e 3.574 apontam para usuário inexistente. Só 1 empresa pertence a um vendedor: para os 16 vendedores, ~99,99% da carteira é invisível. | Mantém crítico. Depende da regra de carteira (decisão do dono). |

## Bitrix24: descomissionar, não concluir

O Bitrix24 está sendo desligado. Estes 12 itens não entram no plano de conclusão. A ação para cada um é remover o código, a função ou o dado ligado ao Bitrix quando o desligamento for confirmado. O item SEGU-053 (webhook do Bitrix lendo contato de qualquer usuário) é risco de segurança enquanto a função estiver no ar: desligá-la resolve.

| ID | grav. | situação | item |
|---|---|---|---|
| EDGE-049 | medio | Implementado errado | Entrada Bitrix24 -> CRM: caminho viável e escopo por dono (bitrix24-webhook x incoming-webhook) |
| EDGE-020 | alto | Iniciado e parado no meio | Bitrix24 de saída: sincronizar leads, deals e atividades |
| EDGE-084 | medio | Paralisado (bloqueado) | Conector Evolution <-> Bitrix24 (evolution-bitrix-connector) |
| EDGE-185 | alto | Planejado, nunca iniciado | Idempotência de webhook em evolution-bitrix-connector |
| INFR-068 | medio | Planejado, nunca iniciado | EDGE_FUNCTIONS_API: crons e headers de webhook errados (x-bitrix-secret vs x-bitrix24-secret) |
| INFR-201 | medio | Planejado, nunca iniciado | Corrigir header do Bitrix no HARDENING_PHASE3 (:75) |
| SEGU-053 | medio | Planejado, nunca iniciado | bitrix24-webhook busca contato de qualquer usuário (ilike) — escopar por dono |
| EDGE-160 | baixo | Não verificável | Configurar o webhook outbound do Bitrix24 para enviar x-bitrix-secret |
| A2-015 | baixo | implementado com falha | View `v_bitrix_coverage` não existe e não está na allowlist |
| A5-004 | medio | iniciado e abandonado. A branch `fix-dedupe-contatos-bitrix` não foi mergeada. | `contacts.bitrix_contact_id` tem duplicata e não tem índice |
| FNC-007 | baixo | Iniciado e parado no meio | Aba Bitrix24 e testBitrix no módulo Conexões |
| FNC-038 | baixo | Abandonado (código morto) | Template de webhook Bitrix24 (ONCRMLEADADD) e snippet 'Bitrix24 outbound' na UI de Conexões |

Itens mistos, em que o Bitrix aparece ao lado de integrações que continuam (Evolution/WhatsApp, Resend, Twilio, ERP), ficaram no plano: a parte do Bitrix sai do escopo e o resto continua.
