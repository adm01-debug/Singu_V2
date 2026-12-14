# Decisões que dependem do dono

base `main` 7e3ca88d · banco de produção `pgxfvjmuubtbowutlide` (só leitura) · 2026-12-05.

Sem estas decisões, os itens abaixo ficam parados. Cada linha diz o que decidir, o custo ou o risco de não decidir e a recomendação técnica.

| # | decisão | itens que destrava | o que acontece hoje | recomendação |
|---|---|---|---|---|
| 1 | Regra de carteira: quem enxerga quais empresas (dono, equipe, território, rodízio ou todos) | A4-002, VEND-166, VEND-040 | 53.404 empresas sem dono e 3.574 com dono inexistente. Os 16 vendedores veem ~0,01% da carteira; só os 2 admins veem tudo. | Definir a regra e atribuir dono em lote (rodízio ou território). Sem regra, qualquer correção técnica é chute. |
| 2 | O que fazer quando uma empresa vira "qualificada" | A4-001 | Um trigger compara o status com "qualificado", valor que não existe. Toda troca de status (ativo, inativo, suspenso) falha. | Remover o trigger agora (destrava a tela) e, se quiser criar negócio automático na qualificação, criar o status e a regra depois. |
| 3 | PR #508 (83 commits, ~60 correções) em conflito | A5-001, BANC-028, IA_I-023 | A correção crítica do ask-crm (que hoje deixa um usuário ler dado de outro) está presa nessa PR, que também traz de volta a dual-write-proxy. | Não mergear inteira: extrair a migration do ask-crm numa PR própria e reavaliar o resto em fatias. |
| 4 | Ativar PITR (backup ponto-a-ponto) no Supabase | INFR-099, INFR-098 | Sem restauração para um minuto específico; o pior caso perde até um dia de dados. | Ativar. É custo mensal do plano Supabase; o risco de não ter é perda de dados de clientes. |
| 5 | Provedor de e-mail transacional (Resend) e domínio verificado | MARK-021, MARK-032 | Campanhas e e-mails do sistema não saem de verdade; o disparo de campanha é simulado. | Contratar e verificar o domínio. Sem isso o módulo de marketing não funciona. |
| 6 | Provedores e chaves das integrações (IA, WhatsApp, ElevenLabs, Firecrawl, Twilio) | EDGE-159, EDGE-104 | Funções de IA e voz falham ou ficam sem uso por falta de chave ou decisão. | Decidir provedor por integração; as que não forem usadas, remover. |
| 7 | Revogar tokens vazados (PAT Supabase sbp_ e PAT GitHub) | SEGU-008, SEGU-009 | Tokens com acesso amplo estão no histórico do repositório. | Revogar já, nos painéis do Supabase e do GitHub. Só o dono tem acesso. |
| 8 | Fechar verify_jwt das 23 edges externas que expõem chaves de terceiros | SEGU-047 | APIs pagas de terceiros podem ser consumidas sem login. | Fechar ou remover as funções que não são do Singu. |
| 9 | Critérios de MQL do funil | VEND-034 | O topo do funil de RevOps fica zerado. | Definir os critérios (ex.: porte, segmento, interação) para o sistema classificar. |
| 10 | Despublicar a dual-write-proxy em produção | A5-012, EDGE-025, SEGU-081 | Função aposentada continua no ar. | Despublicar. É remoção em produção, por isso precisa do aval. |
| 11 | Escrita em catálogos (produtos, comissões, grupos econômicos, badges) só para admin | A5-013 | Qualquer um dos 18 usuários pode alterar ou apagar os 7.974 produtos e as regras de comissão. | Restringir escrita a admin. Muda permissão em produção. |
| 12 | Confirmar o desligamento do Bitrix24 | os 13 itens Bitrix do doc 04 | Webhook do Bitrix continua no ar e lê contato de qualquer usuário (SEGU-053). | Confirmar a data e remover funções, telas e colunas do Bitrix. |
