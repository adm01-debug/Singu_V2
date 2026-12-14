# O que falta no sistema (14/12/2026)

**943 itens abertos. 411 dependem de decisão, credencial, custo ou aprovação sua.**
Lista completa, item a item: [itens.csv](itens.csv) (1.086 linhas, abre no Excel/Google Planilhas).

|                                                                                     | itens   |
| ----------------------------------------------------------------------------------- | ------- |
| Itens reverificados (auditoria de 05/12 + Bitrix24 + 12 achados novos desta sessão) | 1.086   |
| Resolvidos desde 05/12                                                              | 143     |
| **Em aberto**                                                                       | **943** |
| ↳ abertos (nada feito)                                                              | 674     |
| ↳ parciais (começado, falta parte)                                                  | 208     |
| ↳ não verificáveis daqui (precisam do banco de produção ou de painel externo)       | 61      |
| Dependem de você                                                                    | 411     |
| Já têm PR aberta tratando                                                           | 40      |

Base da reverificação: `main` em `e6ffc17` (14/12, 162 commits depois da auditoria de 05/12), com o resultado da PR #788 (mergeada em `39558d8`) aplicado aos 13 itens que ela tocava.

## Por tipo

| tipo                                      |   itens | dependem de você | críticos |   altos |
| ----------------------------------------- | ------: | ---------------: | -------: | ------: |
| Implementado com falha                    |     224 |               50 |        3 |      32 |
| Planejado e nunca iniciado                |     192 |               63 |        1 |      12 |
| Existe, mas falta ligar de ponta a ponta  |     183 |               70 |        3 |      26 |
| Parado ou bloqueado                       |     128 |              124 |        8 |      30 |
| Iniciado e abandonado                     |     108 |               23 |        0 |       2 |
| Não verificável daqui                     |      52 |               26 |        1 |       8 |
| Regra de negócio indefinida (decisão sua) |      45 |               45 |        0 |       8 |
| Bitrix24 (descomissionar)                 |      11 |               10 |        0 |       2 |
| Regressão                                 |       0 |                0 |        0 |       0 |
| **Total**                                 | **943** |          **411** |   **16** | **120** |

O que cada tipo quer dizer:

- **Implementado com falha**: a função existe e é usada, mas faz errado ou incompleto (ex.: regra que não protege, cálculo com dado errado).
- **Planejado e nunca iniciado**: está nos planos/docs, não há código.
- **Existe, mas falta ligar de ponta a ponta**: o código existe, mas falta tela, rota, chamada, agendamento ou dado para funcionar de verdade.
- **Parado ou bloqueado**: pronto ou quase, esperando credencial, decisão, custo ou ação em painel externo.
- **Iniciado e abandonado**: começou e ficou pela metade, sem dono.
- **Não verificável daqui**: só dá para confirmar no banco de produção, na Vercel/GitHub com permissão de admin ou em serviço externo.
- **Regressão**: nenhuma encontrada; nada que funcionava em 05/12 deixou de funcionar.

## Por gravidade

| gravidade | em aberto | dependem de você |
| --------- | --------: | ---------------: |
| Crítico   |        16 |               14 |
| Alto      |       120 |               82 |
| Médio     |       429 |              195 |
| Baixo     |       377 |              120 |
| Info      |         1 |                0 |

## Por área (as maiores)

| área                             | itens | dependem de você | críticos | altos |
| -------------------------------- | ----: | ---------------: | -------: | ----: |
| Infra, CI, testes e deploy       |   161 |               99 |        5 |    19 |
| Telas e UX                       |   135 |                9 |        0 |     1 |
| Segurança, LGPD e acesso         |   105 |               62 |        4 |    25 |
| Dados e banco                    |   104 |               79 |        1 |     4 |
| Documentação                     |    85 |                4 |        0 |     2 |
| Edge functions e integrações     |    84 |               32 |        1 |    15 |
| IA e inteligência comportamental |    75 |               25 |        0 |    15 |
| Vendas, pipeline e RevOps        |    72 |               36 |        1 |    12 |
| Marketing e automação            |    41 |               26 |        3 |    13 |
| Contatos e empresas              |    27 |                6 |        1 |     2 |
| Tarefas, agenda e alertas        |    26 |                9 |        0 |     4 |
| Interações e WhatsApp            |    17 |               14 |        0 |     6 |
| Bitrix24                         |    11 |               10 |        0 |     2 |

Detalhe de cada item, por área: [01_ITENS_ABERTOS_POR_AREA.md](01_ITENS_ABERTOS_POR_AREA.md).

## O que mais pesa no negócio

1. **Produção pode cair de novo por limite de gasto na Vercel** (NOVO-07). Em 14/12 a Vercel pausou o site às 00:05 UTC por limite de gasto do time; foi reativado às 01:03. A causa do gasto não foi investigada e o limite continua lá.
2. **53.404 empresas ativas sem dono** (A4-002). O vendedor não as enxerga na carteira. A regra de visibilidade já está certa; falta distribuir as empresas e limpar ~3,6 mil que apontam para usuário apagado.
3. **A "pergunta ao CRM" com IA ainda consulta o banco com acesso total** (BANC-028, IA_I-023). Um filtro de texto fecha o buraco óbvio, mas a consulta deveria rodar com o login de quem pergunta. Há PR aberta (#663).
4. **Sem backup externo e sem PITR** (INFR-098, INFR-099). Se o banco do Supabase for corrompido ou apagado, não há cópia fora dele nem volta a um minuto específico. Depende de você aprovar o custo e criar o bucket.
5. **Token antigo do Supabase vazado** (SEGU-008). Esteve em 11 scripts e no histórico do Git; precisa ser revogado no painel e os 3 alertas do GitHub fechados.
6. **E-mail não sai** (MARK-021, MARK-032). Sem chave do Resend com domínio verificado, campanha de e-mail é só simulação: nada é enviado, nada é rastreado.
7. **Rodízio de carteira cego** (VEND-040). Nenhuma compra do ERP entra no sistema, então o rodízio não sabe quem comprou de verdade.
8. **Dados de CRM com duas origens** (VEND-166). Contatos, empresas e negócios podem vir do banco local ou do externo; falta decidir a fonte única.
9. **Pesos do lead score não fazem efeito** (NOVO-01). A tela de configuração salva os pesos, mas o cálculo do score não os usa.
10. **Proteção da `main` não confirmada** (INFR-041). Sem regra exigindo PR e CI verde, um push direto vai para produção.

## Os 16 críticos em aberto

| ID       | área                | status          | depende de você | o que é                                          | o que falta hoje                                                                       |
| -------- | ------------------- | --------------- | --------------- | ------------------------------------------------ | -------------------------------------------------------------------------------------- |
| NOVO-07  | Infra               | parcial         | sim (custo)     | Produção pausada pela Vercel por limite de gasto | Investigar o gasto e ajustar limite/plano para não pausar de novo                      |
| A4-002   | Contatos e empresas | parcial         | sim             | 53.404 empresas sem dono                         | Distribuir as empresas, limpar ~3,6 mil com dono apagado                               |
| BANC-028 | Segurança           | parcial         | sim             | RPC `execute_readonly_query` com acesso total    | Rodar com o login do usuário (PR #663)                                                 |
| IA_I-023 | Segurança           | parcial         | sim             | ask-crm (texto → SQL) com acesso total           | Idem BANC-028                                                                          |
| SEGU-008 | Segurança           | não verificável | sim             | Token `sbp_` vazado                              | Revogar no painel do Supabase e fechar 3 alertas                                       |
| SEGU-034 | Segurança           | parcial         | sim             | RLS em 100% das tabelas                          | Dar regra às tabelas com proteção ligada e nenhuma regra (partições de métricas de IA) |
| INFR-033 | Infra               | aberto          | não             | Teste de isolamento entre clientes no mcp-server | Criar a suíte que prova que um token não lê dado de outro                              |
| INFR-041 | Infra               | não verificável | sim             | Proteção da `main`                               | Conferir e, se faltar, exigir PR + CI verde                                            |
| INFR-098 | Infra               | aberto          | sim (custo)     | Backup externo cifrado e imutável                | Criar bucket e credenciais; rotina diária                                              |
| INFR-099 | Infra               | aberto          | sim (custo)     | PITR                                             | Decidir ativar; reescrever o passo de restauração                                      |
| MARK-001 | Marketing           | parcial         | não             | Motor de regras de `/automacoes`                 | Modo de teste por padrão e trava contra repetição                                      |
| MARK-021 | Integrações         | não verificável | sim             | Resend (e-mail transacional)                     | Cadastrar chave com domínio verificado; provar 1 envio                                 |
| MARK-032 | Marketing           | aberto          | sim             | Campanha de e-mail simulada                      | Robô de envio, rastreio de abertura/clique, agendamento                                |
| MARK-044 | Marketing           | parcial         | sim             | Formulário público → nutrição                    | Inscrever o contato no fluxo escolhido no formulário                                   |
| VEND-040 | Vendas              | aberto          | sim             | Rodízio sem compras do ERP                       | Rotina que traz pedidos do ERP                                                         |
| VEND-166 | Dados               | aberto          | sim             | CRM com duas origens                             | Decidir a fonte única e migrar                                                         |

MARK-043 (crítico em 05/12) foi resolvido.

## O que depende de você

411 itens. Lista completa, por gravidade: [03_DEPENDEM_DO_DONO.md](03_DEPENDEM_DO_DONO.md). As decisões que mais destravam:

| decisão                                                           | destrava                                              |
| ----------------------------------------------------------------- | ----------------------------------------------------- |
| Aprovar custo de backup externo + PITR                            | INFR-098, INFR-099                                    |
| Revisar limite de gasto / plano da Vercel                         | NOVO-07                                               |
| Revogar o token `sbp_` antigo                                     | SEGU-008                                              |
| Cadastrar a chave do Resend                                       | MARK-021, MARK-032 e os e-mails de nutrição           |
| Dar leitura do banco de produção aos agentes (usuário só-leitura) | NOVO-08 e os 61 itens "não verificáveis daqui"        |
| Liberar 1 contato de teste em produção para o usuário de CI       | NOVO-06 (testes de tela logada deixam de ser pulados) |
| Escolher a fonte única do CRM                                     | VEND-166                                              |
| Definir a origem dos pedidos do ERP                               | VEND-040                                              |
| Distribuir as empresas sem dono                                   | A4-002                                                |
| Escolher a regra de probabilidade do score de fechamento          | NOVO-02                                               |

As 12 decisões de 05/12 continuam em [../conclusao-sistema-20261205/05_DECISOES_DO_DONO.md](../conclusao-sistema-20261205/05_DECISOES_DO_DONO.md).

## Achados novos desta sessão (12)

| ID      | grav.   | status         | o que é                                                                                             |
| ------- | ------- | -------------- | --------------------------------------------------------------------------------------------------- |
| NOVO-01 | alto    | aberto         | Pesos do lead score configurados em `/lead-scoring/config` não têm efeito no cálculo                |
| NOVO-02 | médio   | aberto (você)  | Score de fechamento com três regras de probabilidade diferentes (75/55/35, 70/45/20, 80/60/40)      |
| NOVO-03 | médio   | aberto         | Card de Interações não mostra tempo de resposta, insights, selo de emoção e empresa                 |
| NOVO-04 | baixo   | aberto         | ~30 textos educativos de neuromarketing prontos e não exibidos                                      |
| NOVO-05 | baixo   | aberto (você)  | Autoridade de orçamento do contato perdeu a graduação Integral/Parcial/Sem                          |
| NOVO-06 | alto    | aberto (você)  | Usuário de teste da CI sem contatos: testes de tela logada são pulados                              |
| NOVO-07 | crítico | parcial (você) | Produção pausada pela Vercel por limite de gasto                                                    |
| NOVO-08 | alto    | aberto (você)  | Agentes sem leitura do banco de produção                                                            |
| NOVO-09 | baixo   | aberto         | Baseline do gate de órfãos desatualizado (94 módulos ganharam uso e seguem listados)                |
| NOVO-10 | médio   | resolvido      | Painel de Princípios de Carnegie ligado no contato (PR #784)                                        |
| NOVO-11 | baixo   | resolvido      | 22 módulos órfãos já substituídos removidos (PR #788)                                               |
| NOVO-12 | baixo   | aberto         | Sobras sem uso após a limpeza: `getLoadingMessage`, `getSuccessMessage`, classe `.skeleton-shimmer` |

## Resolvidos desde 05/12

143 itens, com a evidência de cada um: [02_RESOLVIDOS_DESDE_0512.md](02_RESOLVIDOS_DESDE_0512.md). Destaques: A2-001 (PR #714), A4-001 (`a75d96bdf`), A5-001, MARK-043, e os 5 órfãos fechados pela PR #788.

## Como foi feito

1. Base: os 1.062 itens de [../conclusao-sistema-20261205/01_PLANO_DE_CONCLUSAO.md](../conclusao-sistema-20261205/01_PLANO_DE_CONCLUSAO.md) + os 12 de Bitrix24 de [../conclusao-sistema-20261205/04_CORRECOES_E_RECLASSIFICACOES.md](../conclusao-sistema-20261205/04_CORRECOES_E_RECLASSIFICACOES.md) = 1.074.
2. Reverificação no código da `main` de 14/12, em 16 lotes paralelos: cada item foi conferido contra o arquivo, a migration, a edge function ou o teste que o resolve ou não, com evidência (arquivo:linha, commit ou PR) na coluna `evidencia` da planilha.
3. Cruzamento com as 36 PRs abertas em 14/12 (coluna `em_pr_aberta`).
4. 12 achados novos, vindos do trabalho desta sessão (ligação de módulos órfãos e limpeza), conferidos contra os 1.074 para não duplicar.
5. Classificação: tipo, área, gravidade (mantida de 05/12) e se depende de você, com o motivo.

## Limites (o que esta auditoria não garante)

- **Sem acesso ao banco de produção.** As leituras do Supabase foram negadas nesta sessão (MCP sem permissão e rede bloqueada). Por isso 61 itens ficaram "não verificáveis daqui": migration escrita não prova migration aplicada; edge function no repositório não prova edge publicada.
- **Painéis externos não conferidos**: proteção da `main` no GitHub, segredos cadastrados, chaves de Resend/ERP, alertas de secret scanning.
- **Gravidade herdada de 05/12**, só ajustada nos itens novos.
- **26 citações de arquivo** dos textos originais apontam para caminhos ou linhas que não existem mais; nos `.md` aparecem marcadas como "(caminho não existe hoje)" ou "(linha … não confere hoje)". Na planilha ficam como foram encontradas.
