# Plano de 200 etapas — Singu V2

> Plano de execução do que foi planejado e não foi executado (ou ficou pela metade). Este documento só planeja: nenhuma etapa foi executada para escrevê-lo.

## 1. Cabeçalho

| Campo | Valor |
|---|---|
| Sistema | Singu V2 |
| Repositório | `adm01-debug/Singu_V2`, base `main` (merge na `main` = deploy automático na Vercel = produção) |
| Banco | Supabase `pgxfvjmuubtbowutlide` |
| Data do plano | 25/12/2026 |
| HEAD auditado | `e6ffc17` (14/12/2026); a planilha da auditoria foi atualizada até 23/12 (`09f5c416`) |
| HEAD deste plano | `a0d432e` (25/12/2026): 183 commits e 640 arquivos depois do HEAD auditado |
| Itens em aberto | **899** de 1086 (16 crítico · 95 alto · 416 médio · 371 baixo · 1 info); 187 resolvidos ficam fora (seção 8) |
| Etapas | **200**: 5 de preparação, 177 de execução em 8 ondas, 8 de verificação de onda, 10 de fechamento |
| Risco e decisões | 107 etapas R3 (só com aprovação humana) · 61 decisões do dono · 90 etapas paradas até alguma decisão |
| Executores | agentes de IA, sem o contexto de quem planejou |

**Por que 200 etapas para 899 itens:** o escopo é maior que 200 PRs, então cada etapa agrupa itens do mesmo módulo e do mesmo tipo de trabalho (média de 4,3 itens por etapa de execução). Quando os itens de uma etapa tocam arquivos sem relação, a etapa autoriza PRs irmãs (`Exxx-a`, `Exxx-b`), uma por grupo de itens; todos os IDs ficam no rastreio.

### Auditorias usadas

Os pontos de partida informados estão superados por auditorias posteriores do próprio repositório. A fonte de escopo deste plano é a **planilha viva de 14/12** (`docs/auditoria/atualizacao-2026-12-14/itens.csv` no HEAD `a0d432e`), que absorve as anteriores.

| Auditoria | Arquivo | Tamanho | Como foi lida | Situação |
|---|---|---|---|---|
| 11–12/10 (PR 107) | `PLANEJADO_NAO_EXECUTADO.md` | 69 KB | inteira | superada: o cabeçalho diz "Substituído em 28/11/2026". Das 272 linhas de item das seções 4 a 8, 259 estão citadas na auditoria de 05/12 (154 seguem abertas na planilha, 76 "implementado OK", 27 resolvidas, 2 obsoletas); as 13 sem citação direta foram localizadas por assunto na planilha |
| 28/11 | `docs/auditoria/planejado-x-implementado-20261128/00_CONSOLIDADO.md` | 25 KB | inteira; os 7 anexos por script (426 linhas pendentes) | superada: 425 das 426 pendências estão citadas na auditoria de 05/12 (283 seguem abertas na planilha, 66 resolvidas, 76 "implementado OK"); 1 obsoleta |
| 05/12 | `docs/auditoria/docs-x-realidade-20261205/RELATORIO.md` | 1031 KB | cabeçalho e método; itens por script | 1.761 itens únicos, 946 pendentes; base da planilha |
| 05/12 | `docs/auditoria/conclusao-sistema-20261205/00_LEIA_PRIMEIRO.md` | 2 KB | inteira, com os anexos de correções e de decisões do dono | declara-se rascunho incompleto; as decisões do dono foram reaproveitadas na seção 3 |
| 14/12 | `docs/auditoria/atualizacao-2026-12-14/README.md` | 16 KB | inteira | vigente: método e contagens de 14/12 |
| 14/12 → 23/12 | `docs/auditoria/atualizacao-2026-12-14/itens.csv` | 736 KB | 1086 linhas por script; os 899 itens abertos lidos um a um (título e "o que falta"; evidência longa lida resumida) | **fonte deste plano**: 899 abertos no HEAD `a0d432e` |

Fora do escopo, por não serem "planejado × não executado": a auditoria de design em andamento em outra sessão e as auditorias de órfãos, de branches e de infraestrutura de dezembro (já refletidas na planilha).

### O que mudou depois da auditoria

- **309 itens 🔄 revalidar:** um arquivo citado mudou depois da última conferência do item, um commit posterior cita o item, ou a PR que a auditoria citava já entrou na `main` (ou sumiu). O primeiro item do checklist dessas etapas é reconfirmar a evidência.
- **33 itens ↩️ reabertos na planilha por engano de merge:** estavam `resolvido` (pico de 211 em 22/12) e voltaram a "aberto" quando merges de versões antigas do arquivo o sobrescreveram (#987, #991, #992). A E002 reconfere cada um antes de qualquer execução; não contam como trabalho novo.
- **60 itens ⚠️ não verificáveis** pela auditoria (faltava leitura do banco e dos painéis): E003 a E005 liberam a leitura e registram as respostas.
- **396 itens dependem do dono** segundo a planilha: aprovação de mudança em produção (etapas R3) ou decisão de negócio (seção 3).

### Como ler

- Classificação dos itens (nomes da auditoria): 🟨 implementado com falha · 🟦 existe, falta ligar · ❌ planejado e nunca iniciado · ⬛ iniciado e largado · ⛔ parado ou bloqueado · ⚠️ não verificável · ❓ regra de negócio indefinida · 🧹 Bitrix24 (saindo).
- ⬛ na auditoria é trabalho começado e não terminado, com a lacuna descrita em "o que falta"; não é "removido de propósito". Só entra em etapa sem decisão quando a própria planilha não marca dependência do dono. O que foi removido de propósito (Bitrix24, exclusão de interações, escopo de Produtos/Propostas, espelhamento para o banco antigo) só volta com decisão do dono.
- Risco: R0 documentação ou código morto · R1 tela ou lógica reversível · R2 integração, função de servidor, rotina agendada · R3 exige aprovação humana (migration em produção, exclusão de dado, permissões, segredos, CI, custo, arquitetura).
- Contexto de cada etapa: uma linha por item, `ID (gravidade classificação) título. Falta: …`. É um resumo; o texto completo e a evidência estão na linha do ID na planilha (regra 21).
- Caminho escrito com `·` no lugar de `/` = arquivo citado pela auditoria que **não existe** no HEAD `a0d432e` (⚠️ confirmar na execução).
- Consultas SQL e comandos dos checklists foram escritos a partir da evidência da auditoria e **não foram rodados** por quem planejou (sem leitura do banco de produção); nome de tabela, coluna ou arquivo marcado ⚠️ deve ser confirmado na execução.

## 2. Resumo para o dono

1. **Antes de tudo (E001–E005):** conferir o que mudou, consertar a planilha da auditoria (33 itens resolvidos voltaram a "aberto" por engano) e liberar leitura do banco para os agentes.
2. **Onda 1, segurança:** fecha o que deixa um usuário ver dado de outro, funções no ar sem login e credenciais antigas expostas.
3. **Onda 2, dado falso:** telas que mostram zero, vazio ou exemplo como se fosse real passam a mostrar o dado ou o erro.
4. **Onda 3, o que deveria rodar:** e-mail, WhatsApp, cadências, automações e pedidos do ERP entrando no sistema.
5. **Ondas 4 e 5, ganhos rápidos e base:** o que já está pronto e só falta ligar; depois publicação por caminho único e aprovado, banco de teste e backup.
6. **Ondas 6 e 7, módulos pela metade e o que nunca começou:** CS, RFM, territórios, funil, marketing, relatórios e interface.
7. **Onda 8 e fechamento:** limpeza do que está morto (remoção em produção só com sua aprovação), documentos corrigidos e uma mini-auditoria final.
8. **O que depende de você:** 61 decisões (seção 3) e a aprovação das 107 etapas R3. As que mais destravam: leitura do banco pelos agentes, caminho de publicação, chave do e-mail, fonte dos pedidos (ERP) e reconexão do WhatsApp.
9. **Sem resposta sua, nada destrutivo acontece:** cada decisão tem um caminho "sem resposta" que só faz o que é seguro e reversível.

## 3. Decisões pendentes

Em linguagem de negócio, na ordem em que seguram etapas. "Etapas bloqueadas" lista primeiro as que dependem direto da decisão e depois as que dependem de uma etapa bloqueada.

**D01 — Leitura do banco de produção para os agentes executores**

- Pergunta: Libera acesso de leitura (somente leitura) ao banco de produção para os agentes que vão executar o plano?
- Itens afetados: NOVO-08, INFR-003
- Opções: A) Sim, usuário só de leitura · B) Não: você roda as consultas que as etapas pedem
- Recomendação: A. Cerca de 60 itens estão como "não verificável" por falta dessa leitura, e quase toda etapa pede uma consulta de conferência.
- Etapas bloqueadas: E003 · por dependência: E004, E083
- Se não houver resposta: as conferências em produção ficam marcadas "⚠ confirmar na execução" e dependem de você.

**D02 — Travar a main: só entra por PR com CI verde, sem exceção para admin**

- Pergunta: Pode ligar a proteção completa da `main` (PR obrigatória, checks obrigatórios incluindo o guard de RLS e a varredura de segurança, sem bypass de admin) e a regra da Vercel que só publica com checks verdes?
- Itens afetados: INFR-041, INFR-235, SEGU-011, INFR-042, INFR-165
- Opções: A) Ligar tudo · B) Ligar sem tornar a varredura de segurança obrigatória · C) Manter como está
- Recomendação: A. Hoje um push direto ou merge sem CI vai para produção; a trava custa zero e é reversível em um clique.
- Etapas bloqueadas: E012
- Se não houver resposta: nada muda; as demais etapas seguem, mas todo merge continua sem trava.

**D03 — Limite de gasto da Vercel que pausou a produção**

- Pergunta: Depois de a etapa mostrar o que estourou o orçamento, você prefere subir o limite/plano ou reduzir o consumo?
- Itens afetados: NOVO-07
- Opções: A) Subir o limite de gasto (custo mensal maior) · B) Reduzir o consumo no item que estourou · C) As duas coisas
- Recomendação: decidir só com o número da etapa em mãos; até lá, B não tem custo. A auditoria não traz o valor.
- Etapas bloqueadas: E013
- Se não houver resposta: o limite fica como está e o site pode pausar de novo.

**D04 — Revogar as credenciais antigas expostas no histórico**

- Pergunta: Você revoga (ou confirma que já revogou) o token antigo do Supabase, o do GitHub, a chave do projeto antigo e a da Evolution?
- Itens afetados: SEGU-008, SEGU-009, SEGU-005, SEGU-115, SEGU-161
- Opções: A) Revogar todas agora · B) Confirmar as já revogadas e revogar o resto
- Recomendação: A. Só você consegue fazer nos painéis; o agente fecha os alertas e registra as datas.
- Etapas bloqueadas: E014
- Se não houver resposta: os alertas de segredo exposto continuam abertos — risco real.

**D05 — "Perguntar ao CRM" com o acesso de quem pergunta**

- Pergunta: Pode mudar a consulta por linguagem natural para rodar com o login do usuário e uma lista fechada de tabelas (é mudança de função no banco)?
- Itens afetados: BANC-028, IA_I-023, FNC-002, SEGU-186
- Opções: A) Sim · B) Desligar o recurso até corrigir · C) Manter
- Recomendação: A. É o item de maior risco de vazamento entre vendedores; B é o plano B imediato se a correção atrasar.
- Etapas bloqueadas: E015
- Se não houver resposta: recomendação de desligar o botão (reversível) até a decisão.

**D06 — Empresas ativas sem dono**

- Pergunta: Aprova aplicar as migrations de carteira e a regra de quem recebe as empresas sem responsável?
- Itens afetados: A4-002, A4-016
- Opções: A) Sem dono vai para a fila do rodízio, em ondas · B) Sem dono fica com o gestor · C) Só mostrar a tela "sem dono", sem distribuir
- Recomendação: C primeiro (mede e mostra), depois A em ondas pequenas. É o item crítico de negócio: dezenas de milhares de empresas que nenhum vendedor enxerga.
- Etapas bloqueadas: E016
- Se não houver resposta: nada é distribuído.

**D07 — Página /status: o que conta como "degradado" e quem vigia de fora**

- Pergunta: Quando um componente está degradado, /status responde "ok com aviso" (200) ou "fora" (503)? E você cria a conta do monitor externo?
- Itens afetados: FNC-040, INFR-253, INFR-164, INFR-154
- Opções: A) 200 com aviso + monitor externo · B) 503 + monitor externo · C) Só corrigir a página, sem monitor
- Recomendação: A. 503 para "degradado" faz o monitor alarmar à toa; o monitor externo é o único aviso quando o site inteiro cai.
- Etapas bloqueadas: E017
- Se não houver resposta: a etapa corrige o falso "fora do ar" e deixa o monitor externo bloqueado.

**D08 — Destino das funções que só existem em produção**

- Pergunta: Para cada função publicada fora do repositório (41, sendo 21 sem login): manter (trazer para o repositório com login) ou desligar?
- Itens afetados: EDGE-087, EDGE-044, EDGE-046, SEGU-046, SEGU-047, EDGE-086, SEGU-045, EDGE-171
- Opções: A) Decidir uma a uma pela tabela da etapa · B) Desligar todas as sem login e sem chamada em 30 dias · C) Manter todas e só versionar
- Recomendação: B para as sem login e sem uso; A para o resto. Função pública sem dono é porta aberta para API paga.
- Etapas bloqueadas: E018, E019
- Se não houver resposta: nada é desligado; as etapas ficam com a tabela pronta aguardando.

**D09 — Google, SSO e passkey na tela de login**

- Pergunta: Quer login com Google, SSO da empresa e passkey? O que não quiser sai da tela.
- Itens afetados: SEGU-061, SEGU-060, SEGU-059
- Opções: A) Só Google · B) Google + passkey · C) Nenhum (só e-mail e senha + segundo fator) · D) Todos
- Recomendação: C agora, porque os botões dependem de configuração que não existe; A quando o acesso do Google estiver configurado.
- Etapas bloqueadas: E020
- Se não houver resposta: os três botões ficam escondidos (reversível).

**D10 — Funções genéricas de leitura e escrita no banco usadas por fora**

- Pergunta: Alguma integração externa ainda usa `singu_query/insert/update/delete`? Se não, posso revogar ou apagar?
- Itens afetados: A4-008, SEGU-147
- Opções: A) Ninguém usa: apagar · B) Usa: restringir a um papel · C) Não sei: revogar de visitante e observar os logs por 7 dias
- Recomendação: C se houver dúvida. A revogação para visitante sem login é segura e já está escrita.
- Etapas bloqueadas: E021
- Se não houver resposta: aplica-se só a revogação para visitante (com aprovação da migration).

**D11 — Página /design-system pública ou restrita**

- Pergunta: A galeria /design-system pode ficar aberta ou só para quem está logado?
- Itens afetados: VEND-148, SEGU-080
- Opções: A) Restrita a logado · B) Pública
- Recomendação: A. Não há motivo para expor a estrutura interna.
- Etapas bloqueadas: E022
- Se não houver resposta: A (restrita a logado).

**D12 — Transições válidas entre estágios do negócio**

- Pergunta: Quais mudanças de estágio são permitidas (pode pular? pode voltar?) e quais valores de estágio valem?
- Itens afetados: VEND-128, BANC-128, A4-017
- Opções: A) Aprovar a matriz proposta na etapa a partir dos valores reais · B) Só validar valores, sem travar pulo
- Recomendação: B primeiro (corrige o forecast somando estágio inexistente), A depois de ver a matriz.
- Etapas bloqueadas: E043
- Se não houver resposta: B (só validar valores, sem travar pulo).

**D13 — Nota de "maestria em PNL"**

- Pergunta: Define como calcular a nota de maestria em PNL ou tiramos o card?
- Itens afetados: IA_I-093, IA_I-094, IA_I-042, IA_I-017, NOVO-04, IA_I-075
- Opções: A) Tirar o card · B) Definir metodologia
- Recomendação: A. Hoje o card só diz "dados indisponíveis".
- Etapas bloqueadas: E044
- Se não houver resposta: A (tirar o card).

**D14 — Quais áreas têm chave de liga e desliga**

- Pergunta: Quais áreas beta devem ter chave para você desligar sem deploy (Deal Rooms, Conversation Intelligence, Forecasting...)? Precisa separar por ambiente?
- Itens afetados: BANC-156, FRON-263, INFR-075, SEGU-027, FRON-264
- Opções: A) As três citadas, sem ambiente · B) Lista sua · C) Nenhuma (remover a tela de flags)
- Recomendação: A. Resolve a tela Deal Rooms aparecendo como desativada e dá um freio de emergência barato.
- Etapas bloqueadas: E045
- Se não houver resposta: só a correção da linha `deal_rooms` é feita.

**D15 — Uma faixa de probabilidade para o score de fechamento**

- Pergunta: Qual faixa vale: 75/55/35, 70/45/20 ou 80/60/40?
- Itens afetados: NOVO-02, VEND-170
- Opções: A) 80/60/40 (a da função do banco, com rótulos quente/morno/frio) · B) 75/55/35 · C) 70/45/20
- Recomendação: A — é a única que já tem rótulo e roda no banco; as outras duas são cópias no front.
- Etapas bloqueadas: E046
- Se não houver resposta: as três continuam e a mesma negociação aparece com probabilidades diferentes.

**D16 — Provedor de e-mail**

- Pergunta: Você cadastra a chave do Resend com domínio verificado? Os avisos inteligentes (hoje só WhatsApp) também vão por e-mail?
- Itens afetados: MARK-021, EDGE-031, MARK-032, BANC-138
- Opções: A) Cadastrar a chave, avisos seguem só por WhatsApp · B) Cadastrar e ligar avisos por e-mail · C) Não usar e-mail (retirar campanhas)
- Recomendação: A. Sem a chave, campanha, nutrição por e-mail, resumo semanal e relatório agendado não enviam nada — é o que mais destrava.
- Etapas bloqueadas: E052, E054 · por dependência: E053, E122, E126
- Se não houver resposta: tudo que depende de e-mail fica bloqueado.

**D17 — Fonte dos pedidos e clientes**

- Pergunta: De onde vêm os pedidos (qual ERP, com que acesso ou contrato)?
- Itens afetados: VEND-040, IA_I-056, VEND-054, VEND-102, EDGE-128
- Opções: A) Integração direta com o ERP (você fornece acesso) · B) Importação periódica por arquivo · C) Lançamento manual continua
- Recomendação: A; B se o ERP não der acesso. Sem pedidos, o rodízio de carteira não sabe quem comprou (item crítico) e RFM, histórico de compras e sugestões ficam vazios. Bitrix24 não é opção (está saindo).
- Etapas bloqueadas: E055 · por dependência: E111
- Se não houver resposta: C (lançamento manual continua); os itens que dependem de compras ficam bloqueados.

**D18 — Espelhamento para o banco antigo**

- Pergunta: O espelhamento para o banco antigo ainda serve para alguma coisa?
- Itens afetados: EDGE-025, INFR-248, A5-012, SEGU-081, SEGU-028
- Opções: A) Não: aposentar (apagar função e secrets) · B) Sim: manter e republicar pela versão do repositório
- Recomendação: A. A função voltou ao repositório por engano de merge e só fica desligada por falta de chave.
- Etapas bloqueadas: E056
- Se não houver resposta: fica como está (protegida por segredo, sem espelhar).

**D19 — Quais integrações pagas ficam**

- Pergunta: Para cada integração (IA, WhatsApp/Evolution, voz/ElevenLabs, raspagem/Firecrawl e EnrichLayer, e as prometidas sem código: Stripe, Slack, PagerDuty, GitHub): mantém?
- Itens afetados: EDGE-104, EDGE-006, EDGE-159, EDGE-022, EDGE-103, IA_I-032, BANC-134, IA_I-001, EDGE-143
- Opções: A) Manter IA e WhatsApp, decidir o resto pela tabela da etapa · B) Manter todas as que já têm código · C) Lista sua
- Recomendação: A. A etapa entrega a tabela integração × chave cadastrada × já respondeu; as prometidas sem código saem dos documentos.
- Etapas bloqueadas: E057, E060, E101 · por dependência: E058, E059
- Se não houver resposta: nenhuma chave nova é cadastrada; botões que dependem de chave ausente recebem aviso.

**D20 — Lux Intelligence (n8n)**

- Pergunta: Quer manter a análise Lux (precisa de fluxo no n8n e dois segredos)?
- Itens afetados: IA_I-098, EDGE-120
- Opções: A) Manter e configurar · B) Retirar da tela
- Recomendação: B, a menos que haja uso planejado: nunca rodou em produção.
- Etapas bloqueadas: E061
- Se não houver resposta: fica como está (botão que não faz nada).

**D21 — Notificação push no celular**

- Pergunta: Quer push? Quem assina no aparelho de teste?
- Itens afetados: EDGE-017, EDGE-018, EDGE-115, A3-001
- Opções: A) Sim, com aparelho de teste seu · B) Não (retirar)
- Recomendação: A se o time usa o app no celular; hoje nenhum aparelho está inscrito.
- Etapas bloqueadas: E062
- Se não houver resposta: push fica sem destinatário.

**D22 — Reconectar o WhatsApp da empresa**

- Pergunta: Qual número/instância volta a ser conectado e quem escaneia o QR?
- Itens afetados: EDGE-024, EDGE-161, MARK-076, EDGE-136, BANC-025
- Opções: A) Reconectar o número atual · B) Trocar de número · C) Manter desconectado
- Recomendação: A. Sem o número, avisos por WhatsApp, nutrição e envio pelo CRM não funcionam.
- Etapas bloqueadas: E063 · por dependência: E112
- Se não houver resposta: tudo que depende do WhatsApp fica bloqueado.

**D23 — Regras do motor de automações**

- Pergunta: Qual o limiar do health score? Alerta vai ao sino ou só à lista? O que fazer com as regras copiadas para cada usuário? Regra nova nasce ativa? Qual a frequência oficial de nutrição e MQL?
- Itens afetados: MARK-003, MARK-004, MARK-005, MARK-008, EDGE-013, FNC-032
- Opções: A) Responder as cinco na PR · B) Aceitar os padrões propostos na etapa
- Recomendação: B com regra nova nascendo inativa — o motor já roda e uma regra ativa por engano dispara para clientes.
- Etapas bloqueadas: E064
- Se não houver resposta: regra nova passa a nascer inativa (com aprovação da migration); o resto fica como está.

**D24 — Caminho único e aprovado para publicar funções e migrations**

- Pergunta: Pode publicar as funções que já estão corrigidas na main e criar a esteira que publica funções e aplica migrations só com a sua aprovação (environment protegido)?
- Itens afetados: A5-011, INFR-020, INFR-019, EDGE-154, EDGE-148, INFR-150, BANC-011, INFR-021
- Opções: A) Sim, com aprovação sua a cada publicação · B) Sim, com aprovação só para migrations · C) Continuar manual
- Recomendação: A. Hoje há correção mergeada que não está no ar e migrations fora do registro; a aprovação mantém você no controle.
- Etapas bloqueadas: E065, E097, E103 · por dependência: E104, E105, E150
- Se não houver resposta: funções e migrations continuam manuais; as etapas que dependem de publicar ficam paradas na PR.

**D25 — Backup fora do Supabase e quanto dado você aceita perder**

- Pergunta: Quer backup diário cifrado fora do Supabase (precisa de bucket e credenciais seus)? Liga o PITR do Supabase (custo)? Qual a meta única de recuperação?
- Itens afetados: INFR-099, INFR-106, INFR-282, INFR-105, INFR-104, INFR-108, INFR-107, INFR-098, INFR-101, SEGU-190, INFR-102, INFR-103
- Opções: A) Backup externo diário + PITR · B) Só backup externo diário · C) Ficar com o backup padrão do Supabase e corrigir os documentos
- Recomendação: B como mínimo. Hoje o plano de desastre afirma coisas que não existem; B dá cópia fora do fornecedor por custo baixo. PITR só se a perda de até 24 h for inaceitável.
- Etapas bloqueadas: E094, E096, E102
- Se não houver resposta: os documentos são corrigidos para dizer o que existe; nenhum backup novo é criado.

**D26 — Um caminho só para contatos, empresas e negócios**

- Pergunta: Contatos, empresas e negócios passam a ser lidos direto do banco principal, ou tudo pelo proxy `external-data`?
- Itens afetados: VEND-166, BANC-010
- Opções: A) Direto do banco principal (proxy vira reserva) · B) Tudo pelo proxy · C) Manter misto
- Recomendação: A. O "banco externo" hoje é o próprio banco principal; dois caminhos geram dado divergente entre telas. É mudança de arquitetura: migração por módulo.
- Etapas bloqueadas: E095
- Se não houver resposta: C (manter misto), com a lista de divergências documentada.

**D27 — Alertas de infraestrutura: contratar ferramenta ou retirar a promessa**

- Pergunta: Quer uma ferramenta de monitoramento com alerta (custo e conta sua) ou prefere tirar dos documentos a promessa de Prometheus, Slack e PagerDuty?
- Itens afetados: INFR-077, INFR-076, INFR-283, INFR-284, IA_I-103, BANC-161, INFR-252, INFR-112, INFR-092
- Opções: A) Contratar e ligar · B) Retirar a promessa e ficar com os alertas internos do sistema · C) Só logs centralizados
- Recomendação: B agora. Os alertas internos (sino/e-mail) entram na onda 5 sem custo; contratar ferramenta só depois de medir a falta.
- Etapas bloqueadas: E098, E161
- Se não houver resposta: B (retirar a promessa e ficar com os alertas internos do sistema) é aplicado nos documentos; nada é contratado.

**D28 — Teto de gasto com IA e o que pode usar IA a cada conversa**

- Pergunta: Qual o teto diário/mensal de gasto com IA? Pode gastar IA a cada conversa para preencher objeções, valores, critérios e perfis? Sentimento por IA ou por regra?
- Itens afetados: IA_I-108, IA_I-026, EDGE-106, IA_I-019, IA_I-110, FNC-014, IA_I-048, IA_I-050, IA_I-052, IA_I-053, IA_I-046, VEND-076
- Opções: A) Definir teto e aprovar só sentimento por regra + produtores sob demanda · B) Teto + todos os produtores automáticos · C) Sem IA automática
- Recomendação: A. O corte automático vem primeiro; produtor por IA a cada conversa só com o teto ligado.
- Etapas bloqueadas: E099, E128, E162
- Se não houver resposta: nenhum produtor por IA é ligado; sentimento fica por regra.

**D29 — Banco de teste separado (custo)**

- Pergunta: Aprova o custo de um banco de teste (branch do Supabase ou projeto de teste) para os testes automáticos pararem de bater em produção?
- Itens afetados: INFR-048, A3-005, A4-013, INFR-049, NOVO-06, INFR-296, INFR-298, INFR-300, INFR-051
- Opções: A) Branch do Supabase sob demanda · B) Projeto de teste fixo · C) Não criar
- Recomendação: A. É o mais barato e tira os testes de escrita do banco de produção. Sem isso, 2 etapas de teste ficam bloqueadas.
- Etapas bloqueadas: E100, E163
- Se não houver resposta: os testes que gravam continuam desligados no CI.

**D30 — Regras e percentuais de comissão**

- Pergunta: Qual a regra de comissão quando um negócio é ganho?
- Itens afetados: BANC-094, BANC-165, VEND-008, A5-003
- Opções: A) Você informa regras e percentuais · B) Comissão fica fora do Singu
- Recomendação: sem recomendação técnica — é regra de negócio. Se B, a tela e a tabela saem.
- Etapas bloqueadas: E106
- Se não houver resposta: nenhuma comissão é calculada.

**D31 — Prazos de guarda por tabela (LGPD)**

- Pergunta: Quais prazos valem para logs e auditoria? (Interações, mensagens e ligações nunca são apagadas — regra sua.)
- Itens afetados: BANC-027
- Opções: A) Aprovar a tabela de prazos proposta na etapa · B) Ajustar prazos · C) Não apagar nada por enquanto
- Recomendação: A depois de rodar "Simular". Nenhuma exclusão roda antes da simulação e do seu aceite.
- Etapas bloqueadas: E127
- Se não houver resposta: nada é apagado.

**D32 — Pedido de exclusão de conta e redefinição de senha por aprovação**

- Pergunta: Pedido de exclusão: apagar ou anonimizar? A tela "Aprovar redefinição de senha" fica (e passa a redefinir de verdade) ou sai?
- Itens afetados: SEGU-058, SEGU-070, MARK-120
- Opções: A) Anonimizar conta + manter a tela funcionando · B) Anonimizar + retirar a tela · C) Apagar de fato
- Recomendação: B. Anonimizar preserva o histórico de interações (regra: nunca apagar); a redefinição por e-mail já cobre o caso.
- Etapas bloqueadas: E129
- Se não houver resposta: o pedido continua registrado sem execução — pendência de LGPD.

**D33 — Segundo fator obrigatório para quem**

- Pergunta: O segundo fator passa a ser exigido no servidor só para admin ou também para vendedores?
- Itens afetados: SEGU-022, SEGU-023
- Opções: A) Só admin e ações sensíveis · B) Todos
- Recomendação: A. Protege o que é crítico sem atrito para o time de vendas.
- Etapas bloqueadas: E130
- Se não houver resposta: nada muda: o segundo fator segue opcional; a etapa entrega a mudança pronta em PR, sem aplicar.

**D34 — O que qualifica um lead**

- Pergunta: Quais critérios tornam um lead qualificado para marketing e para vendas?
- Itens afetados: VEND-034, VEND-035, VEND-003, FNC-039
- Opções: A) Você define os critérios (a etapa traz um modelo a partir dos campos existentes) · B) Retirar o topo do funil
- Recomendação: A. Sem critério, o funil RevOps fica com o topo zerado para sempre.
- Etapas bloqueadas: E131
- Se não houver resposta: topo do funil segue zerado, com aviso na tela.

**D35 — Lista do time e lead avulso**

- Pergunta: De onde vem a lista oficial do time de vendas? Lead novo avulso vai para quem (e é redistribuído depois de quantos dias sem contato)?
- Itens afetados: VEND-014, VEND-209, VEND-041
- Opções: A) Time = participantes do rodízio; lead avulso entra na fila do rodízio · B) Time cadastrado à mão; lead avulso vai para o gestor
- Recomendação: A. Reaproveita o rodízio que já existe.
- Etapas bloqueadas: E132
- Se não houver resposta: painel do time continua vazio.

**D36 — Campanha de SMS**

- Pergunta: Quer SMS (credencial própria do provedor e custo por mensagem)?
- Itens afetados: MARK-037, MARK-039, EDGE-016, EDGE-060, MARK-036, MARK-040, BANC-137, FRON-205, MARK-084
- Opções: A) Ativar · B) Retirar a tela
- Recomendação: B agora. Hoje todo envio falha; ativar exige credencial, fila e descadastro.
- Etapas bloqueadas: E133
- Se não houver resposta: o item de menu é escondido.

**D37 — O que é catálogo compartilhado e o que é dado do vendedor**

- Pergunta: Das tabelas abertas a todos os usuários, quais são catálogo de propósito e quais devem ser fechadas por dono?
- Itens afetados: A5-013, SEGU-111, SEGU-036, SEGU-112, SEGU-121, SEGU-178
- Opções: A) Classificar pela lista da etapa · B) Fechar tudo que tiver coluna de dono
- Recomendação: A. Fechar sem classificar quebra tela; a lista vem pronta para você marcar.
- Etapas bloqueadas: E134
- Se não houver resposta: só as duplicadas são removidas; as abertas ficam com a lista aguardando.

**D38 — E-mail repetido: bloquear ou só avisar**

- Pergunta: O mesmo e-mail pode existir em dois contatos do mesmo vendedor?
- Itens afetados: BANC-016, VEND-126
- Opções: A) Bloquear (índice único) · B) Só avisar na tela
- Recomendação: A, depois de juntar os grupos repetidos existentes.
- Etapas bloqueadas: E135
- Se não houver resposta: B (só avisar na tela).

**D39 — Exclusão lógica: em quais cadastros**

- Pergunta: Quais cadastros usam exclusão lógica (marcar como excluído) em vez de apagar?
- Itens afetados: BANC-065, FNC-008, FNC-020, VEND-026, BANC-089, BANC-034
- Opções: A) Contatos, empresas e negócios · B) Só contatos e empresas · C) Nenhum
- Recomendação: A. Combina com a regra de nunca perder histórico e permite desfazer.
- Etapas bloqueadas: E136
- Se não houver resposta: nada muda; só as referências soltas são corrigidas.

**D40 — Gravações de chamada na análise de conversas**

- Pergunta: De onde viriam as gravações de chamada e com qual consentimento?
- Itens afetados: IA_I-062, IA_I-065, IA_I-064, FRON-183
- Opções: A) Não analisar chamadas agora · B) Usar a central Hello com consentimento registrado
- Recomendação: A. Sem base legal e fonte definidas, não se ingere gravação.
- Etapas bloqueadas: E137
- Se não houver resposta: A (não analisar chamadas agora).

**D41 — Onde guardar o token de sessão**

- Pergunta: Aceita manter o token no navegador como hoje (padrão do Supabase), com o risco documentado?
- Itens afetados: SEGU-105, SEGU-107, SEGU-102
- Opções: A) Manter e documentar · B) Mudar para cookie no servidor (mudança de arquitetura)
- Recomendação: A. B é reescrita de autenticação sem ganho proporcional agora.
- Etapas bloqueadas: E138
- Se não houver resposta: A (manter e documentar).

**D42 — Produtos e Propostas dentro do Singu**

- Pergunta: Produtos e Propostas fazem parte do Singu ou saem?
- Itens afetados: VEND-058, VEND-252, EDGE-010, IA_I-071, FRON-208, EDGE-127, VEND-006, VEND-136, EDGE-173
- Opções: A) Oficializar (catálogo sincronizado, propostas editáveis, busca por imagem) · B) Remover os resíduos · C) Só leitura, como está
- Recomendação: B, salvo decisão de produto em contrário: o escopo tinha sido vetado e o que sobrou está quebrado.
- Etapas bloqueadas: E139, E140
- Se não houver resposta: C (só leitura, como está).

**D43 — Pipelines configuráveis ou estágios fixos**

- Pergunta: Os estágios do Kanban serão configuráveis pelo admin ou continuam fixos?
- Itens afetados: VEND-144, VEND-001, BANC-017
- Opções: A) Fixos (remover as tabelas sem uso) · B) Configuráveis
- Recomendação: A, a menos que haja mais de um funil previsto.
- Etapas bloqueadas: E141
- Se não houver resposta: A (fixos (remover as tabelas sem uso)) sem remover tabelas.

**D44 — Caixa de e-mail do Google Workspace e ligações da central Hello**

- Pergunta: Liga a caixa do Google Workspace ao CRM (credencial)? Libera a API da central Hello para trazer as ligações?
- Itens afetados: EDGE-002, EDGE-130
- Opções: A) Tirar o painel de e-mail e não importar ligações agora · B) Ligar e-mail · C) Ligar os dois
- Recomendação: A agora — o painel mostra um pipeline que não recebe nada.
- Etapas bloqueadas: E164
- Se não houver resposta: A (tirar o painel de e-mail e não importar ligações agora).

**D45 — Campanha COOP e diretório do Google Workspace**

- Pergunta: Concluímos a campanha COOP-005 ou desligamos as duas rotinas? Quem alimenta a lista de contas do Workspace e quer isso dentro do sistema?
- Itens afetados: EDGE-083, EDGE-132, A5-008
- Opções: A) Desligar COOP e trazer o sincronizador do Workspace · B) Desligar os dois · C) Concluir COOP
- Recomendação: B, salvo uso ativo.
- Etapas bloqueadas: E165
- Se não houver resposta: ficam como estão, sem agendamento.

**D46 — Promessas de interface que só fazem sentido se você quiser**

- Pergunta: Funcionar sem internet? Som nas notificações? Outros idiomas? "Modos de trabalho"?
- Itens afetados: FRON-071, FRON-017, FRON-103, FRON-280
- Opções: A) Não para os quatro (tirar as promessas) · B) Lista sua
- Recomendação: A. Nenhum tem código hoje; cada "sim" vira projeto próprio.
- Etapas bloqueadas: E166
- Se não houver resposta: A (não para os quatro (tirar as promessas)).

**D47 — Homologação de fornecedores no Singu ou no ERP**

- Pergunta: Homologar, reprovar e renovar fornecedor e transportadora é feito no Singu ou no ERP?
- Itens afetados: VEND-138
- Opções: A) No Singu · B) No ERP (Singu só mostra)
- Recomendação: B, por evitar dois cadastros do mesmo fornecedor. Escolha A se hoje o processo já é feito no Singu.
- Etapas bloqueadas: E167
- Se não houver resposta: B (no ERP (Singu só mostra)) (só leitura, com aviso).

**D48 — Trilha de auditoria com mais de 1 ano**

- Pergunta: Registro de auditoria antigo é arquivado antes de sair do banco, ou só apagado?
- Itens afetados: BANC-062, BANC-163
- Opções: A) Arquivar e depois apagar · B) Só apagar · C) Manter tudo
- Recomendação: A. Auditoria é a prova em caso de incidente.
- Etapas bloqueadas: E168
- Se não houver resposta: C (manter tudo).

**D49 — O que hoje fica só no navegador vai para a conta do usuário**

- Pergunta: Âncoras e estados de PNL, análises de coerência, registros do Intelligence Hub, comandos de voz e pesos de prontidão devem valer em qualquer computador (tabelas novas) ou ficam locais?
- Itens afetados: VEND-029, VEND-032, VEND-067, VEND-203, FRON-184, FRON-187, FRON-281, FRON-174, IA_I-095, IA_I-038, IA_I-070, IA_I-069, IA_I-007, IA_I-081
- Opções: A) Persistir relatórios/layout e pesos; o resto fica local · B) Persistir tudo · C) Nada
- Recomendação: A. Relatório montado que some ao trocar de computador é a dor real; o resto pode esperar.
- Etapas bloqueadas: E169, E172
- Se não houver resposta: C (nada).

**D50 — Autoridade de orçamento graduada e benchmark do setor**

- Pergunta: O time precisa de "integral/parcial/sem" na autoridade de orçamento? Vale comparar a empresa com o setor (de qual fonte)?
- Itens afetados: NOVO-05, VEND-048
- Opções: A) Graduação sim, benchmark não · B) Os dois · C) Nenhum
- Recomendação: A. A graduação é barata (o campo já é texto); benchmark não tem fonte de dados.
- Etapas bloqueadas: E170
- Se não houver resposta: C (nenhum).

**D51 — Quais buckets de arquivos continuam públicos**

- Pergunta: Quais pastas de arquivos podem ficar públicas (logos, imagens de landing page) e quais passam a exigir link assinado?
- Itens afetados: BANC-041, SEGU-150
- Opções: A) Públicos só logos e imagens de páginas públicas · B) Tudo privado com link assinado
- Recomendação: A.
- Etapas bloqueadas: E171
- Se não houver resposta: nada muda nos buckets.

**D52 — Confirmar o desligamento do Bitrix24**

- Pergunta: O Bitrix24 está definitivamente fora? Posso tirar o tipo de conexão e não criar o índice único do importador?
- Itens afetados: A5-004, FNC-007
- Opções: A) Sim, fora · B) O importador ainda roda
- Recomendação: A — as funções do Bitrix já foram removidas de produção em 21/12.
- Etapas bloqueadas: E182
- Se não houver resposta: os dois resíduos ficam.

**D53 — Gatilhos de agregação que sumiram: recriar ou declarar removidos**

- Pergunta: Os gatilhos de agregação de PNL e de histórico familiar voltam, ou ficam oficialmente removidos?
- Itens afetados: A4-010, BANC-078, BANC-077, BANC-023, BANC-096, A4-021, BANC-129
- Opções: A) Declarar removidos e limpar · B) Recriar
- Recomendação: A, salvo se alguma tela depender deles (a etapa lista).
- Etapas bloqueadas: E183
- Se não houver resposta: nenhum gatilho é criado nem apagado; a etapa só registra a lista de telas que dependem deles.

**D54 — Regras miúdas de CI que precisam de palavra sua**

- Pergunta: PR do Dependabot passa pelos mesmos gates? O commitlint continua só no título da PR? Pode desativar os workflows temporários que sobraram (inclusive o que mexe em segredos)?
- Itens afetados: INFR-078, INFR-079, INFR-080, INFR-245, INFR-289, INFR-116, INFR-209, SEGU-173
- Opções: A) Sim para as três · B) Decidir uma a uma na PR
- Recomendação: A. São sobras sem dono; desativar reduz superfície e não muda o que vai para produção.
- Etapas bloqueadas: E184
- Se não houver resposta: os workflows continuam ligados e a política fica sem registro.

**D55 — A migração do banco antigo está encerrada?**

- Pergunta: Posso tratar a migração para o Supabase atual como encerrada e arquivar scripts, roteiros manuais e o espelhamento?
- Itens afetados: INFR-062, BANC-115, INFR-215, INFR-247, INFR-276
- Opções: A) Encerrada: arquivar · B) Ainda não: manter
- Recomendação: A, se nada mais lê o projeto antigo. O material de migração hoje confunde quem opera.
- Etapas bloqueadas: E185
- Se não houver resposta: os scripts ficam onde estão.

**D56 — Primeira troca real de segredos e canal para relatar falha**

- Pergunta: Você faz a primeira troca de segredos e chaves de assinatura (só você tem acesso) e define o e-mail público para relato de falha de segurança?
- Itens afetados: SEGU-004, SEGU-003, SEGU-139, SEGU-140, SEGU-038, SEGU-039, SEGU-174, SEGU-124
- Opções: A) Sim, com data marcada · B) Só o e-mail agora
- Recomendação: A. Hoje não há data registrada de troca nenhuma.
- Etapas bloqueadas: E186
- Se não houver resposta: a tela vira "diário de rotação" e os documentos deixam de afirmar que a rotação existe.

**D57 — Objetos do banco que podem ser de outro sistema**

- Pergunta: O banco é usado por outro sistema (ex.: histórico do Zapp)? Posso remover funções, tipos e extensão sem uso do lado do Singu?
- Itens afetados: A4-014, A4-015, BANC-009, BANC-093, A4-005, VEND-226, A4-025
- Opções: A) Remover só o que é comprovadamente do Singu · B) Confirmar com o outro sistema e remover tudo sem uso
- Recomendação: A. Remoção em lotes com lista aprovada e cópia da definição.
- Etapas bloqueadas: E187
- Se não houver resposta: só sai da lista liberada do proxy o que não tem chamador; nada é apagado.

**D58 — Tabelas sem uso: apagar com cópia**

- Pergunta: Autoriza apagar as tabelas classificadas como mortas, com dump antes? E `carrier_*`/`supplier_*` ficam (alimentam /parceiros)?
- Itens afetados: BANC-008, BANC-108, VEND-254, VEND-255, VEND-256, BANC-171, SEGU-123, BANC-172, BANC-152, BANC-176, A4-029, BANC-006, BANC-111
- Opções: A) Apagar as mortas da lista, manter parceiros · B) Só renomear/arquivar por 30 dias antes · C) Não apagar
- Recomendação: B. Renomear dá 30 dias para aparecer algum uso escondido antes do drop definitivo.
- Etapas bloqueadas: E188
- Se não houver resposta: C (não apagar).

**D59 — Apagar branches já absorvidas pela main**

- Pergunta: Autoriza apagar as branches listadas como redundantes, cada uma com a prova de que já está na main?
- Itens afetados: A5-009, A5-021
- Opções: A) Sim, com a lista na PR · B) Não
- Recomendação: A. Deleção de branch remota já mergeada não perde código; a lista com prova vai antes.
- Etapas bloqueadas: E189
- Se não houver resposta: nada é apagado.

**D60 — Simulador de negociação citado nos documentos**

- Pergunta: O simulador de negociação (não existe no código) deve ser construído ou saímos com a promessa?
- Itens afetados: INFR-234, INFR-218, INFR-184, INFR-204, INFR-207, INFR-208, INFR-219, INFR-053, INFR-050, INFR-174, INFR-175, INFR-132, INFR-220, INFR-236, INFR-237, INFR-082, INFR-222, INFR-224, BANC-097, IA_I-073, FRON-276
- Opções: A) Corrigir os documentos · B) Construir
- Recomendação: A. O simulador não existe no código; corrigir o texto é rápido e construir é projeto novo.
- Etapas bloqueadas: E194 · por dependência: E198, E199, E200
- Se não houver resposta: A (corrigir os documentos).

**D61 — Dúvidas abertas das regras de negócio e alçadas**

- Pergunta: Responde as dúvidas pendentes do documento de regras (§9) e define as alçadas de desconto e aprovação comercial? Quer vídeos tutoriais?
- Itens afetados: INFR-139, FRON-074
- Opções: A) Responder na PR da etapa · B) Marcar reunião
- Recomendação: A. O documento já existe; faltam só as respostas.
- Etapas bloqueadas: E196 · por dependência: E198, E199, E200
- Se não houver resposta: as dúvidas continuam listadas como abertas.

## 4. Regras globais de execução

Valem para todo executor. Quem executa precisa ler só esta seção e a própria etapa.

1. Uma etapa por vez por agente. Marque a etapa como "em andamento — &lt;agente> — &lt;data/hora>" em `plano_200_etapas.csv` antes de começar; não pegue etapa já marcada por outro.
2. Antes de começar: liste as PRs abertas do repositório, com os arquivos de cada uma. Se existir PR aberta tocando os mesmos arquivos, \*\*pare e reporte\*\*; não trabalhe em cima dela.
3. Branch nova a partir da `main` atualizada, com nome único: `claude/<tipo>-e<NNN>-<slug>-<AAMMDD-HHMM>` (tipo = fix, feat, chore ou infra). Nunca commit na `main`. Nunca escrever em branch de outro agente ou de outra sessão.
4. Diff mínimo: só o que a etapa pede. Achou outro problema? Anote em "Achados fora de escopo" (seção 9). Não corrija.
5. Commits curtos em português com prefixo do tipo; título da PR em Conventional Commits (o CI valida). Corpo da PR: etapa (`E<NNN>`), IDs da auditoria, o que mudou e o que foi verificado de verdade.
6. Risco R3 (migration ou DDL em produção, exclusão de dado, RLS e permissões, segredo, CI e workflows, infra, custo, arquitetura): abrir a PR e \*\*não mergear nem aplicar\*\* sem aprovação humana registrada (quem/quando). R0 a R2 com CI verde e sem conflito: squash-merge e apagar a branch.
7. Nunca afirmar que testou ou validou algo que não rodou. Se não conseguiu verificar, marque o item como `não verificado — motivo`.
8. Ao concluir: marque os checkboxes, anexe as evidências, atualize o inventário e o status da etapa (`✅ concluída`, `⛔ bloqueada — motivo` ou `↩️ revertida`).
9. As restrições do dono prevalecem sobre este plano: nunca commitar na `main`; branch nova criada na própria sessão; antes de começar, listar as PRs abertas e parar se houver colisão; PR sempre; merge em repositório com deploy automático é produção; migration em produção, CI e workflows, segredos, Dockerfile ou stack, exclusão de dado e mudança de arquitetura ou de custo só com aprovação dele; segredo nunca entra em código, commit, PR ou resposta; escrita no GitHub pelo conector `GITHUB - MCP - FOREVER`. O `AGENTS.md` do repositório vence qualquer documento em `docs/`.
10. \*\*Ordem.\*\* E001 e E002 antes de qualquer outra. A onda N só começa depois da etapa de verificação da onda N−1; etapa `⛔ bloqueada` por decisão não segura a onda.
11. \*\*Produção.\*\* Merge na `main` publica na Vercel. Depois do merge, confira o deploy antes de marcar a etapa. CI vermelho na `main` por causa do seu merge: corrigir em branch nova na mesma sessão.
12. \*\*Interações nunca são apagadas.\*\* Nada de DELETE, TRUNCATE ou retenção em `interactions`, `interactions_audit`, `whatsapp_messages` e `call_logs`.
13. \*\*Testes em produção\*\* usam usuário e contato de teste. Nunca enviar e-mail, WhatsApp, SMS ou pesquisa a cliente real para provar uma etapa.
14. \*\*Inventário = planilha da auditoria\*\* (`docs/auditoria/atualizacao-2026-12-14/itens.csv`). Atualize só a linha do item da etapa, depois de trazer a `main` atual para a branch; nunca substitua o arquivo inteiro (foi assim que 33 itens voltaram a "aberto").
15. \*\*PRs irmãs.\*\* Etapa cujos itens tocam arquivos sem relação pode abrir `Exxx-a`, `Exxx-b` e assim por diante, cada uma fechando itens inteiros; a etapa só conclui quando todas fecharem. Nunca juntar duas etapas numa PR.
16. \*\*Fila de migrations.\*\* Uma migration por vez em produção, pelo caminho aprovado (a esteira da onda 5; até ela existir, aplicação pelo dono ou com a aprovação dele). Etapas de banco da mesma onda não aplicam em paralelo.
17. \*\*🔄 revalidar.\*\* O primeiro item do checklist é reconfirmar a evidência no HEAD atual. Se já estiver resolvido por terceiros, feche o item com a prova e não refaça.
18. \*\*⚠️ não verificável.\*\* Primeiro a verificação somente leitura, com o resultado registrado; se confirmado, executar; se não, fechar o item.
19. \*\*Decisão pendente.\*\* Etapa com decisão só executa o caminho "se não houver resposta" até o dono responder. Ninguém decide pelo dono.
20. \*\*Padrões do repositório\*\* (do `AGENTS.md`): migration idempotente, com rollback comentado e RLS em toda tabela nova; função de servidor com `withAuth`, `requireCronSecret` ou `requireWebhookSecret`, CORS restrito, imports `npm:` e entrada validada com Zod; tela em português, dados com TanStack Query, sem cor fixa, arquivo com até 400 linhas, sem `any` nem `console.log`.
21. \*\*Antes de executar, leia a linha de cada ID do rastreio na planilha\*\* (colunas `o_que_e`, `o_que_falta_hoje` e `evidencia`). A etapa só fecha um ID quando o que a planilha descreve como faltando estiver feito, ou provado como já feito.
22. \*\*Se travar\*\* (sem acesso, ferramenta com erro, dependência quebrada, resultado diferente do esperado): registre o erro exato na etapa, marque `⛔ bloqueada — motivo` no CSV e pare. Não contorne regra nem amplie o escopo. Outro agente só segue em etapa que não dependa desta.
23. \*\*Arquivo apagado, movido ou encurtado.\*\* O docs-ci reprova documento que cita arquivo ou linha inexistente, e este plano cita muitos. Na mesma PR, troque `/` por `·` na citação que deixou de existir.

Regras 1 a 9: as do pedido do dono. Regras 10 a 23: complementos deste plano, derivados delas e do `AGENTS.md`.

## 5. Mapa de ondas

| Onda | Objetivo | Etapas | Itens | R3 | Com decisão | Depende de | Paralelismo |
|---|---|---|---|---|---|---|---|
| Preparação | ponto de partida, planilha reconciliada, acessos e verificações | E001–E005 | 45 | 1 | 1 | nada | E001 → E002; E003 → E004; E005 em paralelo com E002–E004 |
| 1 — Segurança e exposição | ninguém de fora, nem um usuário comum, consegue ler ou acionar o que não devia, e o que o cliente vê deixa de mentir sobre o estado do sistema. | E006–E022 + E023 (verificação) | 61 | 13 | 11 | E001–E005 | 1 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| 2 — Dado errado ou perdido em silêncio | a tela para de mostrar número falso, vazio no lugar de erro, ou de perder o que foi gravado. | E024–E046 + E047 (verificação) | 85 | 8 | 4 | E023 | 0 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| 3 — Rotinas e integrações que deveriam rodar | e-mail, WhatsApp, cadências, automações e rotinas agendadas passam a acontecer (ou saem, por decisão). | E048–E065 + E066 (verificação) | 79 | 17 | 11 | E047 | 5 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| 4 — Ganhos rápidos | o que já existe e só falta ligar ou corrigir em poucas linhas fica disponível para o time. | E067–E078 + E079 (verificação) | 63 | 2 | 0 | E066 | 0 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| 5 — Dependências-raiz de plataforma | publicação de funções e migrations por caminho único e aprovado, banco de teste, CI que barra regressão, backup e observabilidade. | E080–E106 + E107 (verificação) | 108 | 24 | 11 | E079, E003, E057, E065, E074 | 3 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| 6 — Funcionalidades parciais de maior impacto | os módulos pela metade (CS, RFM, territórios, funil, marketing, WhatsApp) passam a fechar o ciclo. | E108–E141 + E142 (verificação) | 132 | 17 | 15 | E107, E032, E034, E036, E049, E052, E055, E063, E093, E099 | 1 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| 7 — Planejado e nunca iniciado | entram os recursos aprovados que nunca começaram e os de esforço grande, depois das decisões do dono. | E143–E172 + E173 (verificação) | 143 | 15 | 12 | E142, E074, E085, E097, E099, E100 | 0 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| 8 — Limpeza de resíduos | sai do repositório e do banco o que está morto; remoções em produção ficam por último e com aprovação. | E174–E189 + E190 (verificação) | 97 | 10 | 8 | E173, E084, E085 | 0 com dependência dentro da onda; 0 sem paralelo possível; as demais em paralelo (cada etapa diz com quais) |
| Fechamento | documentos que a auditoria apontou como falsos, inventário reconciliado, mini-auditoria e relatório final | E191–E200 | 86 | 0 | 2 | E190 | E191–E197 em paralelo quando não dividem arquivo; E198 → E199 → E200 |

Dentro de cada onda a fila segue a prioridade de negócio: primeiro o que não depende de decisão (do mais grave para o menos grave, do menor para o maior esforço); por último as etapas bloqueadas por decisão.

### Diagramas de dependência por onda

Seta cheia = "só depois de". Seta tracejada = decisão do dono que segura a etapa. Etapa sem seta de entrada começa assim que a onda abre.

**Onda 1 — Segurança e exposição**

```mermaid
flowchart LR
  subgraph O1["Onda 1"]
    E006["E006 Tabelas com proteção ligada e…"]
    E007["E007 Salvar conexão com senha…"]
    E008["E008 Regras de acesso que deixam…"]
    E009["E009 Funções que qualquer usuário…"]
    E010["E010 Proxy de dados: papel por…"]
    E011["E011 Formulários, pixel e webhooks…"]
    E012["E012 Proteger a main e só publicar com…"]
    E013["E013 Descobrir por que a Vercel pausou…"]
    E014["E014 Revogar as credenciais que…"]
    E015["E015 Perguntar ao CRM passa a…"]
    E016["E016 Empresas ativas sem dono: o…"]
    E017["E017 Página /status deixa de dizer que…"]
    E018["E018 Funções publicadas que não estão…"]
    E019["E019 Dar destino às 41 funções que só…"]
    E020["E020 Botões de login que não…"]
    E021["E021 Aplicar a revogação pronta das…"]
    E022["E022 Rotas abertas a quem não devia"]
  end
  E018 --> E019
  D02{{D02}}
  D02 -.-> E012
  D03{{D03}}
  D03 -.-> E013
  D04{{D04}}
  D04 -.-> E014
  D05{{D05}}
  D05 -.-> E015
  D06{{D06}}
  D06 -.-> E016
  D07{{D07}}
  D07 -.-> E017
  D08{{D08}}
  D08 -.-> E018
  D08 -.-> E019
  D09{{D09}}
  D09 -.-> E020
  D10{{D10}}
  D10 -.-> E021
  D11{{D11}}
  D11 -.-> E022
  O1 --> E023(["E023 verificação da onda 1"])
```

**Onda 2 — Dado errado ou perdido em silêncio**

```mermaid
flowchart LR
  subgraph O2["Onda 2"]
    E024["E024 Páginas públicas de captura…"]
    E025["E025 Mensagem de WhatsApp recebida não…"]
    E026["E026 Tarefas e alertas: erro visível…"]
    E027["E027 Consultas com coluna errada que…"]
    E028["E028 Snapshot de previsão: paginar…"]
    E029["E029 Painéis de saúde que mostram…"]
    E030["E030 Reprocessar automação pelo painel…"]
    E031["E031 Fichas de contato e empresa: erro…"]
    E032["E032 Funções que calculam e perdem o…"]
    E033["E033 Botões de coleta social que dizem…"]
    E034["E034 Otimização de territórios…"]
    E035["E035 Copywriting: análise simulada e…"]
    E036["E036 Perfil DISC: gravação deixa de…"]
    E037["E037 Telas de inteligência que leem…"]
    E038["E038 Erros e velocidade das telas…"]
    E039["E039 Proteções que a tela de Segurança…"]
    E040["E040 Excluir pede confirmação e usa os…"]
    E041["E041 Telas que escondem o erro ou…"]
    E042["E042 Rodízio de carteira: aprovação…"]
    E043["E043 Negócio não pula estágio e o…"]
    E044["E044 Ferramentas de PNL que analisam…"]
    E045["E045 Chaves de liga/desliga feature…"]
    E046["E046 Score de fechamento: uma regra de…"]
  end
  D12{{D12}}
  D12 -.-> E043
  D13{{D13}}
  D13 -.-> E044
  D14{{D14}}
  D14 -.-> E045
  D15{{D15}}
  D15 -.-> E046
  O2 --> E047(["E047 verificação da onda 2"])
```

**Onda 3 — Rotinas e integrações que deveriam rodar**

```mermaid
flowchart LR
  subgraph O3["Onda 3"]
    E048["E048 Agendar ou remover as rotinas de…"]
    E049["E049 Disponibilidade medida sozinha e…"]
    E050["E050 Cadências do CRM e…"]
    E051["E051 Agendamentos do banco: criar os…"]
    E052["E052 E-mail transacional: chave do…"]
    E053["E053 Nutrição e sequências: provar a…"]
    E054["E054 Campanha de e-mail envia de…"]
    E055["E055 Pedidos e clientes do ERP passam…"]
    E056["E056 dual-write-proxy: aposentar de…"]
    E057["E057 Inventário dos secrets das…"]
    E058["E058 Recálculo do perfil…"]
    E059["E059 Conversa real com cada função de…"]
    E060["E060 Detecção de eventos sociais…"]
    E061["E061 Lux Intelligence: fluxo no n8n…"]
    E062["E062 Notificação push no celular…"]
    E063["E063 Reconectar o WhatsApp da empresa…"]
    E064["E064 Motor de automações: decisões do…"]
    E065["E065 Publicar as funções cuja correção…"]
  end
  E052 --> E053
  E052 --> E054
  E057 --> E058
  E057 --> E059
  E057 --> E060
  D16{{D16}}
  D16 -.-> E052
  D16 -.-> E054
  D17{{D17}}
  D17 -.-> E055
  D18{{D18}}
  D18 -.-> E056
  D19{{D19}}
  D19 -.-> E057
  D19 -.-> E060
  D20{{D20}}
  D20 -.-> E061
  D21{{D21}}
  D21 -.-> E062
  D22{{D22}}
  D22 -.-> E063
  D23{{D23}}
  D23 -.-> E064
  D24{{D24}}
  D24 -.-> E065
  O3 --> E066(["E066 verificação da onda 3"])
```

**Onda 4 — Ganhos rápidos**

```mermaid
flowchart LR
  subgraph O4["Onda 4"]
    E067["E067 Quatro erros de tela em vendas…"]
    E068["E068 Motivos de ganho e perda e regras…"]
    E069["E069 Listas e segmentos de marketing…"]
    E070["E070 Contatos e empresas: ações que…"]
    E071["E071 Tela de conexões e servidor MCP…"]
    E072["E072 Assistente de IA lembra a…"]
    E073["E073 Próxima melhor ação e ações de…"]
    E074["E074 Testes rápidos que hoje passam…"]
    E075["E075 Central de notificações: um sino…"]
    E076["E076 Atalhos de teclado: funcionar ou…"]
    E077["E077 Um menu só: o do celular e o do…"]
    E078["E078 Painéis de vendas: erro e vazio…"]
  end
  O4 --> E079(["E079 verificação da onda 4"])
```

**Onda 5 — Dependências-raiz de plataforma**

```mermaid
flowchart LR
  subgraph O5["Onda 5"]
    E080["E080 Rotinas de CI que hoje só rodam à…"]
    E081["E081 Funções do banco iguais no…"]
    E082["E082 Varredura de segredos no…"]
    E083["E083 Teste real de cada função de…"]
    E084["E084 CI acusa quando os tipos do banco…"]
    E085["E085 Edição de contato e empresa…"]
    E086["E086 Auditoria diária do banco e…"]
    E087["E087 Desligar uma integração no painel…"]
    E088["E088 Verificador de problemas do banco…"]
    E089["E089 Teste de permissão pulado passa a…"]
    E090["E090 Testes que existem e não rodam no…"]
    E091["E091 ci.yml: limite de tempo, blocos…"]
    E092["E092 Conferência com o sistema aberto…"]
    E093["E093 Acessibilidade medida: auditoria…"]
    E094["E094 Plano de recuperação coerente…"]
    E095["E095 Uma origem só para contatos…"]
    E096["E096 Backup diário cifrado fora do…"]
    E097["E097 Esteira de publicação das funções…"]
    E098["E098 Alertas de infraestrutura: ligar…"]
    E099["E099 Teto e corte automático do gasto…"]
    E100["E100 Banco de teste separado para E2E…"]
    E101["E101 Registrar o provedor de IA que…"]
    E102["E102 Backup vigiado: prova periódica…"]
    E103["E103 Esteira controlada para aplicar…"]
    E104["E104 CI barra migration fora do padrão…"]
    E105["E105 Banco montado do zero igual ao de…"]
    E106["E106 Negócio do Pipeline passa a…"]
  end
  E003 --> E083
  E074 --> E092
  E074 --> E093
  E065 --> E097
  E057 --> E101
  E096 --> E102
  E103 --> E104
  E103 --> E105
  D19{{D19}}
  D19 -.-> E101
  D24{{D24}}
  D24 -.-> E097
  D24 -.-> E103
  D25{{D25}}
  D25 -.-> E094
  D25 -.-> E096
  D25 -.-> E102
  D26{{D26}}
  D26 -.-> E095
  D27{{D27}}
  D27 -.-> E098
  D28{{D28}}
  D28 -.-> E099
  D29{{D29}}
  D29 -.-> E100
  D30{{D30}}
  D30 -.-> E106
  O5 --> E107(["E107 verificação da onda 5"])
```

**Onda 6 — Funcionalidades parciais de maior impacto**

```mermaid
flowchart LR
  subgraph O6["Onda 6"]
    E108["E108 Análise de PNL: reprocessar as…"]
    E109["E109 Metas de serviço calculadas e…"]
    E110["E110 Consentimento LGPD gravado…"]
    E111["E111 Análise RFM roda sozinha e os…"]
    E112["E112 Enviar WhatsApp pelo CRM com…"]
    E113["E113 Resultado de marketing…"]
    E114["E114 Permissão fina conferida no…"]
    E115["E115 Tela de divergência de estrutura…"]
    E116["E116 Painéis de admin que nunca…"]
    E117["E117 Chamadas ao servidor com limite…"]
    E118["E118 Toda operação de administrador…"]
    E119["E119 Uploads e HTML conferidos pelo…"]
    E120["E120 Mapa e localização sem mandar…"]
    E121["E121 Territórios: cadastro real…"]
    E122["E122 Resumo semanal, lembretes…"]
    E123["E123 Preferências de notificação…"]
    E124["E124 Acessibilidade: teclado, leitor…"]
    E125["E125 Formulários: validação padrão…"]
    E126["E126 Customer Success: contas a partir…"]
    E127["E127 Retenção LGPD com prazos…"]
    E128["E128 Sentimento das conversas…"]
    E129["E129 Excluir conta e redefinir senha…"]
    E130["E130 Segundo fator exigido no servidor…"]
    E131["E131 Funil RevOps: critérios de…"]
    E132["E132 Painel do time e distribuição de…"]
    E133["E133 Campanha de SMS: provedor direto…"]
    E134["E134 Revisão das regras libera tudo…"]
    E135["E135 E-mail repetido em contatos e…"]
    E136["E136 Excluir conversa, contato ou…"]
    E137["E137 Inteligência de conversas: tela…"]
    E138["E138 Sessão expirada desloga de…"]
    E139["E139 Decidir o escopo de Produtos e…"]
    E140["E140 Tela /erp e propostas: mostrar…"]
    E141["E141 Pipelines configuráveis ou…"]
  end
  E049 --> E109
  E036 --> E111
  E055 --> E111
  E063 --> E112
  E034 --> E121
  E052 --> E122
  E093 --> E124
  E032 --> E126
  E052 --> E126
  E099 --> E128
  E139 --> E140
  D28{{D28}}
  D28 -.-> E128
  D31{{D31}}
  D31 -.-> E127
  D32{{D32}}
  D32 -.-> E129
  D33{{D33}}
  D33 -.-> E130
  D34{{D34}}
  D34 -.-> E131
  D35{{D35}}
  D35 -.-> E132
  D36{{D36}}
  D36 -.-> E133
  D37{{D37}}
  D37 -.-> E134
  D38{{D38}}
  D38 -.-> E135
  D39{{D39}}
  D39 -.-> E136
  D40{{D40}}
  D40 -.-> E137
  D41{{D41}}
  D41 -.-> E138
  D42{{D42}}
  D42 -.-> E139
  D42 -.-> E140
  D43{{D43}}
  D43 -.-> E141
  O6 --> E142(["E142 verificação da onda 6"])
```

**Onda 7 — Planejado e nunca iniciado**

```mermaid
flowchart LR
  subgraph O7["Onda 7"]
    E143["E143 Funções privilegiadas do banco…"]
    E144["E144 Índices: criar os que faltam…"]
    E145["E145 Medições nunca feitas: tamanho do…"]
    E146["E146 Listas longas, fichas pesadas e…"]
    E147["E147 Colunas com regra no banco…"]
    E148["E148 Regras de acesso calculam o…"]
    E149["E149 Uma aba não sobrescreve a outra…"]
    E150["E150 Um padrão só para login, cron…"]
    E151["E151 Integrações de saída: repetir com…"]
    E152["E152 Webhooks de entrada: testes, meta…"]
    E153["E153 Tabelas comportamentais vazias…"]
    E154["E154 Testes de ponta a ponta dos…"]
    E155["E155 Funções param de usar a chave…"]
    E156["E156 Uso no celular e app instalado"]
    E157["E157 Primeiro uso: tour que abre…"]
    E158["E158 Recursos de tela planejados e…"]
    E159["E159 O que o sistema grava ou calcula…"]
    E160["E160 Sistema visual: animação…"]
    E161["E161 Taxa de erros 5xx, logs num só…"]
    E162["E162 Preenchimento por IA de objeções…"]
    E163["E163 Testes de tela que gravam dados…"]
    E164["E164 Canais de entrada pendentes de…"]
    E165["E165 Rotinas alimentadas por fora do…"]
    E166["E166 Recursos de interface que…"]
    E167["E167 Homologação de fornecedores e…"]
    E168["E168 Trilha de auditoria: dividir por…"]
    E169["E169 Relatórios e painéis montados…"]
    E170["E170 Ficha do contato e da empresa…"]
    E171["E171 Extensões fora do schema público…"]
    E172["E172 O que hoje só existe no navegador…"]
  end
  E085 --> E149
  E097 --> E150
  E074 --> E154
  E099 --> E162
  E100 --> E163
  D27{{D27}}
  D27 -.-> E161
  D28{{D28}}
  D28 -.-> E162
  D29{{D29}}
  D29 -.-> E163
  D44{{D44}}
  D44 -.-> E164
  D45{{D45}}
  D45 -.-> E165
  D46{{D46}}
  D46 -.-> E166
  D47{{D47}}
  D47 -.-> E167
  D48{{D48}}
  D48 -.-> E168
  D49{{D49}}
  D49 -.-> E169
  D49 -.-> E172
  D50{{D50}}
  D50 -.-> E170
  D51{{D51}}
  D51 -.-> E171
  O7 --> E173(["E173 verificação da onda 7"])
```

**Onda 8 — Limpeza de resíduos**

```mermaid
flowchart LR
  subgraph O8["Onda 8"]
    E174["E174 Funções e arquivos de servidor…"]
    E175["E175 Regras de lint que os documentos…"]
    E176["E176 Testes que testam cópia do código…"]
    E177["E177 Testes que faltam em pontos de…"]
    E178["E178 Tipos do banco no lugar dos casts…"]
    E179["E179 Padrão de busca de dados e…"]
    E180["E180 Sobras no repositório e baseline…"]
    E181["E181 Código de tela sem uso: remover…"]
    E182["E182 Bitrix24: tirar os últimos…"]
    E183["E183 Gatilhos duplicados, desligados…"]
    E184["E184 Workflows auxiliares: regras de…"]
    E185["E185 Scripts avulsos de banco e da…"]
    E186["E186 Rotinas de segurança que só…"]
    E187["E187 Funções do banco sem uso ou que…"]
    E188["E188 Tabelas sem uso: triagem e…"]
    E189["E189 Branches e PRs redundantes"]
  end
  E084 --> E178
  E085 --> E183
  D52{{D52}}
  D52 -.-> E182
  D53{{D53}}
  D53 -.-> E183
  D54{{D54}}
  D54 -.-> E184
  D55{{D55}}
  D55 -.-> E185
  D56{{D56}}
  D56 -.-> E186
  D57{{D57}}
  D57 -.-> E187
  D58{{D58}}
  D58 -.-> E188
  D59{{D59}}
  D59 -.-> E189
  O8 --> E190(["E190 verificação da onda 8"])
```

## 6. As 200 etapas

### Preparação (E001–E005)

#### E001 — Fotografar o ponto de partida: HEAD, PRs abertas, restrições e lista de itens a revalidar

- **Rastreio:** os 309 itens marcados 🔄 na matriz de rastreabilidade (Fase A.2 do método).
- **Onda / ordem:** Preparação · primeira etapa
- **Objetivo de negócio:** ninguém começa a trabalhar em cima de evidência velha ou de PR de outra pessoa.
- **Tipo:** verificação (somente leitura) · **Risco:** R0 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - HEAD auditado `e6ffc17` (14/12) → HEAD deste plano `a0d432e` (25/12): 183 commits e 640 arquivos alterados; a planilha recebeu 31 atualizações até 23/12.
  - Em 25/12 as PRs abertas foram listadas; nenhuma tocava `docs/plano-execucao-2026-12-25/`.
- **Escopo — fazer:**
  1. Ler `AGENTS.md` e a seção "Regras globais de execução" deste plano.
  2. Registrar o HEAD atual da `main` e comparar com o HEAD deste plano (`a0d432e`): `git log a0d432e..HEAD --stat`.
  3. Para cada arquivo alterado desde então, marcar como 🔄 na coluna `status` de `plano_200_etapas.csv` as etapas cujos itens citam esse arquivo (a matriz de rastreabilidade já traz os 🔄 medidos em 25/12).
  4. Listar as PRs abertas e anotar, por etapa, as que tocam os mesmos arquivos.
  5. Confirmar que as ferramentas pedidas pelas etapas respondem: API do GitHub, leitura do banco (ver E003), API da Vercel, lista de funções do Supabase.
- **Escopo — NÃO fazer:** não reauditar o sistema inteiro; não corrigir nada; não fechar item nesta etapa.
- **Arquivos/objetos esperados:** `AGENTS.md`, `src/main.tsx`.
- **Checklist de conclusão:**
  - [ ] HEAD atual registrado na etapa (sha e data)
  - [ ] saída de `git log a0d432e..HEAD --oneline | wc -l` registrada
  - [ ] lista de PRs abertas registrada (número, título, arquivos) com as colisões por etapa anotadas no CSV
  - [ ] cada ferramenta testada com uma chamada de leitura e o resultado (ok/negado) registrado
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: itens 🔄 já resolvidos por terceiros → resolvido (E001), com a prova
  - [ ] Linha da E001 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura e anotação no rastreador).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E002 — Reconciliar a planilha da auditoria: 33 itens dados como resolvidos que voltaram a "aberto"

- **Rastreio:** A1-002, A1-005, BANC-021, EDGE-053, EDGE-164, FNC-012, FNC-016, FNC-017, FNC-022, FNC-025, FRON-010, FRON-016, FRON-038, FRON-176, IA_I-002, IA_I-107, IA_I-109, INFR-033, INFR-040, INFR-074, INFR-081, INFR-094, INFR-243, INFR-249, INFR-250, INFR-251, INFR-299, MARK-001, MARK-087, SEGU-063, SEGU-068, VEND-023, VEND-031
- **Onda / ordem:** Preparação · depois de E001
- **Objetivo de negócio:** os executores não refazem trabalho já entregue, e a planilha volta a dizer a verdade.
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - A planilha chegou a 211 itens `resolvido` em 22/12 e tem 187 no HEAD `a0d432e`: merges de versões antigas do arquivo (#987, #991, #992) devolveram 33 itens a "aberto". O commit que tinha fechado cada um está na matriz de rastreabilidade (coluna "Obs.").
- **Escopo — fazer:**
  1. Para cada um dos 33 itens, abrir o commit/PR que o tinha fechado (lista na matriz, coluna "Obs.") e reconfirmar a evidência no HEAD atual: comando, arquivo:linha ou consulta.
  2. Se continua resolvido: restaurar a linha do item em `docs/auditoria/atualizacao-2026-12-14/itens.csv` (status `resolvido`, evidência e data).
  3. Se voltou a quebrar ou nunca esteve resolvido: manter aberto e apontar a etapa deste plano que o trata (coluna "Etapa" da matriz).
  4. Fazer o mesmo para os itens abertos cuja PR citada pela auditoria já entrou na `main` (ex.: #938, #943, #952, #955).
  5. Propor, em PR separada e com aprovação do dono (CI), o teste que reprova a PR que devolve a "aberto" um item `resolvido` sem justificar.
- **Escopo — NÃO fazer:** não editar a planilha inteira de uma vez (foi um merge de versão antiga do arquivo que reabriu os 33); alterar só as linhas conferidas; não marcar resolvido sem a prova colada.
- **Arquivos/objetos esperados:** `docs/auditoria/atualizacao-2026-12-14/itens.csv`, `src/main.tsx`, `scripts/docs/verificar-citacoes.mjs`, `supabase/functions/automation-runner/index.ts`, `supabase/migrations/20261205181000_cron_automation_runner.sql`, `src/pages/automacoes/RuleRunDialog.tsx` (+34 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A1-005, EDGE-053, EDGE-164, FNC-022, FNC-025, FRON-010, FRON-176, IA_I-107, IA_I-109, INFR-033, INFR-074, INFR-081, INFR-094, INFR-243, INFR-249, INFR-250, INFR-251, INFR-299, MARK-001, SEGU-068, VEND-023); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] tabela item × commit que fechou × evidência reconferida × resultado (resolvido/aberto) anexada, com 33 linhas
  - [ ] `git diff --stat` da PR mostra só `itens.csv` (e os .md irmãos gerados por ele, se o repositório os regenera)
  - [ ] contagem de `resolvido` em `itens.csv` registrada antes (187) e depois
  - [ ] para cada item mantido aberto: etapa deste plano anotada
  - [ ] `node scripts/docs/verificar-citacoes.mjs` → exit 0
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 33 itens do rastreio → resolvido (E002), um por linha
  - [ ] Linha da E002 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E003 — Acessos dos agentes: leitura do banco de produção e validade dos tokens de publicação

- **Rastreio:** NOVO-08, INFR-003
- **Onda / ordem:** Preparação · depois de E001
- **Objetivo de negócio:** os agentes conseguem conferir em produção o que cada etapa pede, sem depender do dono para cada consulta.
- **Tipo:** configuração/painel · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D01 — Leitura do banco de produção para os agentes executores. Sem resposta: as conferências em produção ficam marcadas "⚠ confirmar na execução" e dependem de você.
- **Contexto mínimo (da auditoria):**
  - **NOVO-08** (alto ⛔) Agentes sem leitura do banco de produção nesta sessão. Falta: Sem leitura do banco, 61 itens desta auditoria ficaram 'não verificáveis'. Falta liberar a leitura para os agentes.
  - **INFR-003** (alto ⚠️) Renovar tokens Supabase da org (SINGU_SUPABASE_ACCESS_TOKEN / SUPABASE_ACCESS_TOKEN). Falta: Rodar o workflow de deploy em modo simulação para ver se o token vale. Se falhar, você renova o token.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D01 (usuário só de leitura no banco de produção para os agentes).
  2. Com o acesso concedido, provar com uma consulta inofensiva (`select count(*) from cron.job`) e registrar que escrita é negada.
  3. Rodar o workflow `deploy-edge-functions` em modo simulação (`dry_run=true`) para saber se o token do Supabase nos secrets do GitHub ainda vale; se falhar por token, registrar e pedir a renovação ao dono.
- **Escopo — NÃO fazer:** não criar credencial em nome do dono; não guardar credencial em arquivo, commit, PR ou comentário; não publicar função nesta etapa (só simulação).
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (INFR-003): resultado + decisão de fluxo
  - [ ] Decisão D01 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D01 registrada
  - [ ] consulta de leitura em produção devolve resultado e uma tentativa de escrita com o mesmo acesso é negada (mensagem registrada)
  - [ ] run do `deploy-edge-functions` em `dry_run=true` registrado (id e conclusão do passo de preflight do token)
  - [ ] se o token falhou: pedido de renovação registrado e etapas de publicação marcadas como bloqueadas no CSV
  - [ ] Configuração aplicada e lida de volta pelo painel ou pela API (resultado registrado, sem valor de segredo); se houve PR: mergeada com CI verde e deploy READY (ids)
  - [ ] Inventário atualizado: NOVO-08, INFR-003 → resolvido (E003)
  - [ ] Linha da E003 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** registro da aprovação e estado antes/depois da configuração (sem valor de segredo).
- **Rollback:** dono revoga o usuário de leitura no painel do Supabase.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E004 — Verificações só de leitura no banco de produção dos itens "não verificáveis"

- **Rastreio:** BANC-122, SEGU-169, A3-008, INFR-180, A3-006, INFR-281
- **Onda / ordem:** Preparação · depois de E003
- **Objetivo de negócio:** os itens que a auditoria não conseguiu conferir ganham resposta, e as etapas param de carregar dúvida.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma própria; parada enquanto D01 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **BANC-122** (médio ⚠️) E-C11: listagem de contatos — provar paridade DDL/canônico. Falta: Comparar no banco as colunas reais de contacts com a lista que a tela pede, para provar que a listagem não quebra. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-169** (baixo ⚠️) Grants anon manuais para policies novas. Falta: Conferir em produção as regras para visitante sem login que não têm permissão correspondente e decidir: dar a permissão ou apagar a regra.
  - **A3-008** (médio ⚠️) Crons de RevOps/marketing rodam ~420 vezes/dia sem produzir nada porque o insumo está vazio. Falta: Conferir em produção se os robôs passaram a ter o que processar e cadastrar os insumos que faltam (ou desligar os robôs).
  - **INFR-180** (médio ⚠️) Checagem dos 4 crons diários de madrugada (REV-043..046). Falta: Conferir no banco se os 4 crons da madrugada rodaram e criar um registro permanente do resultado de cada execução.
  - **A3-006** (médio ⚠️) Um Postgres desconhecido (pg_net, AWS Seoul) chamava as 14 edges agendadas com segredo errado até… Falta: Descobrir qual projeto antigo chamava as funções com segredo errado e apagar os agendamentos dele.
  - **INFR-281** (médio ⚠️) Migração dos 6 buckets de Storage. Falta: Rodar a conferência de arquivos contra o projeto antigo ou procurar fotos e logos que dão erro 404.
- **Escopo — fazer:**
  1. Rodar e registrar as consultas somente leitura dos itens desta etapa: colunas reais de `contacts` × lista que a tela pede.
  2. regras para visitante (`anon`) sem permissão correspondente.
  3. `cron.job`, `cron.job_run_details` e `net._http_response` dos crons de RevOps/marketing e dos 4 da madrugada, com a contagem dos insumos (`mql_criteria`, `forecast_periods`, `cs_accounts`, `interactions`).
  4. origem das chamadas com segredo errado às funções agendadas (só o que os logs mostram).
  5. contagem de objetos por bucket de Storage.
  6. Para os demais itens "não verificável" (lista na matriz, classificação ⚠️), rodar a consulta que a evidência de cada um pede e anotar o resultado na etapa que o trata.
- **Escopo — NÃO fazer:** não alterar dado; não criar tabela de registro de execução de cron aqui (se o dono quiser, é pedido novo, fora deste plano); não acessar o projeto antigo sem credencial fornecida pelo dono.
- **Arquivos/objetos esperados:** `src/hooks/useContacts.ts`, `scripts/migration/storage/verify-counts.ts`, `docs/MIGRATION_DDL.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-122); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] tabela item × consulta × resultado × decisão de fluxo (seguir para Exxx / fechar item) anexada, com os 6 itens da etapa
  - [ ] para os itens ⚠️ de outras etapas: resultado anotado em cada etapa (coluna `status` do CSV = "verificado")
  - [ ] nenhuma consulta de escrita no histórico da sessão (lista das consultas anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: os 6 itens do rastreio → verificado (E004), um por linha
  - [ ] Linha da E004 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E005 — Verificações em painéis externos: site antigo no ar, projeto apontado, confirmação de e-mail e caso de null-safety

- **Rastreio:** INFR-039, SEGU-183, FNC-011, INFR-044
- **Onda / ordem:** Preparação · depois de E001
- **Objetivo de negócio:** fica provado que só existe um site de produção, que tudo aponta para o projeto oficial e que conta nova não é confirmada sozinha.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-039** (alto ⚠️) Dois fronts de produção (Vercel x Lovable dialogue-diamond). Falta: Confirmar se o site antigo do Lovable ainda está no ar; se estiver, desligar ou redirecionar para a Vercel. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-183** (médio ⚠️) A4 — Lovable, uso humano e defaults de CLI. Falta: Conferir no Lovable e nas variáveis da Vercel que tudo aponta para o projeto oficial pgxfvjmuubtbowutlide. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-011** (baixo ⚠️) 'Sem auto-confirm de email' (decisão de Auth) não verificável. Falta: Conferir no painel que contas novas não são confirmadas automaticamente. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-044** (baixo ⚠️) Bugs de null-safety. Falta: Achar o caso concreto do PM-41 e testar se ainda quebra.
- **Escopo — fazer:**
  1. `curl -sI https://dialogue-diamond.lovable.app` e registrar se o site antigo ainda responde; se responder, levar ao dono o desligamento ou redirecionamento (ação no painel do Lovable).
  2. Conferir nas variáveis da Vercel (só os nomes e o identificador do projeto, nunca o valor de chave) que o front aponta para `pgxfvjmuubtbowutlide`.
  3. Conferir na configuração de Auth do Supabase que contas novas não são confirmadas automaticamente.
  4. Procurar o caso concreto do PM-41 (null-safety) nos documentos de origem; se não existir descrição, fechar o item como "sem caso reproduzível".
- **Escopo — NÃO fazer:** não desligar o site antigo nem mudar variável nesta etapa; não imprimir valor de variável de ambiente.
- **Arquivos/objetos esperados:** `supabase/config.toml`, `scripts/check-supabase-project-ref.test.mjs`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-039, SEGU-183, FNC-011); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] código HTTP do site antigo registrado
  - [ ] identificador do projeto apontado pelas variáveis da Vercel registrado = `pgxfvjmuubtbowutlide`
  - [ ] valor da opção de confirmação de e-mail registrado (ligada/desligada)
  - [ ] INFR-044: caso reproduzível descrito com arquivo:linha, ou item fechado como "sem caso reproduzível"
  - [ ] para cada item: decisão de fluxo anotada (seguir para Exxx / fechar)
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: INFR-039, SEGU-183, FNC-011, INFR-044 → verificado (E005)
  - [ ] Linha da E005 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 1 — Segurança e exposição

_Objetivo: ninguém de fora, nem um usuário comum, consegue ler ou acionar o que não devia, e o que o cliente vê deixa de mentir sobre o estado do sistema._

#### E006 — Tabelas com proteção ligada e nenhuma regra

- **Rastreio:** SEGU-034, SEGU-149, SEGU-122
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E009, E010, E011, E012, E013, E014 (+5 no CSV)
- **Objetivo de negócio:** o verificador do banco deixa de acusar tabela sem regra e os documentos param de afirmar cobertura que não foi conferida.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-034** (crítico 🟦) Cobertura RLS em 100% das tabelas public (afirmações de cobertura). Falta: As duas brechas graves foram fechadas no código. Falta dar regra de acesso às tabelas que têm proteção ligada mas nenhuma regra (partições de métricas de IA) e corrigir os números de cobertura nos documentos. Evidência: `supabase/migrations/20261206120000_zz_rt_pol_drop.sql`. 🔄 commit `d63a13ac` (2026-12-22) cita o item.
  - **SEGU-149** (alto 🟦) Backend linter sem CRITICAL/HIGH. Falta: Dois dos três apontamentos do verificador do banco foram resolvidos. Falta dar regra de acesso às partições da tabela de métricas de IA.
  - **SEGU-122** (baixo ⛔) 7 tabelas com RLS ligada e nenhuma policy (explicit_deny incompleta). Falta: Criar a regra de bloqueio explícito (ou exceção documentada) nas partições de métricas de IA e apagar a tabela _stg_pac_nums.
- **Escopo — fazer:**
  1. Reconfirmar no banco o efeito do commit d63a13ac (policy de service_role nas partições de `ai_gateway_metrics`).
  2. Para o que sobrar, criar a regra de bloqueio explícito e apagar `_stg_pac_nums` (com aprovação).
  3. Corrigir os números de cobertura de RLS nos documentos citados pelo item SEGU-034.
- **Escopo — NÃO fazer:** não abrir leitura para `authenticated` nessas tabelas.
- **Arquivos/objetos esperados:** `supabase/migrations/20261206120000_zz_rt_pol_drop.sql`, `supabase/migrations/20261206031500_rls_tabelas_drift_zz_rt_pol_trigger_templates.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-034); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select c.relname from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind in ('r','p') and c.relrowsecurity and not exists (select 1 from pg_policy p where p.polrelid=c.oid)` → 0 linhas
  - [ ] query `select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind in ('r','p') and not c.relrowsecurity` → 0
  - [ ] linter do Supabase sem CRITICAL/HIGH de RLS (saída anexada)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: SEGU-034, SEGU-149, SEGU-122 → resolvido (E006)
  - [ ] Linha da E006 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** drop das policies criadas (rollback comentado); `_stg_pac_nums` restaurada do dump tirado antes do drop.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E007 — Salvar conexão com senha funciona, e o servidor MCP confere o token real

- **Rastreio:** A4-003, FNC-005
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E009, E010, E011, E012, E013, E014 (+4 no CSV)
- **Objetivo de negócio:** o módulo Conexões aceita credencial sem erro e ninguém entra no servidor MCP mandando o valor mascarado.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A4-003** (alto 🟨) Criptografia de `connection_configs` quebrada. Falta: Salvar uma conexão com senha ou token continua dando erro de criptografia. Falta ajustar as 3 funções para achar a criptografia do banco e testar um cadastro real. Evidência: `supabase·migrations·20260420120250_19397a25-...sql:44`. 🔄 caminho citado não existe mais.
  - **FNC-005** (alto 🟨) mcp-server autentica por config->>token, mas o trigger de criptografia troca o token por "\*\*\*"… Falta: O login do servidor MCP compara o token com o valor mascarado. Falta comparar com o valor real (ou um hash) e recusar quem mandar '\*\*\*'. Evidência: `supabase/functions/mcp-server/index.ts:205`. 🔄 PR #921 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Conferir as PRs abertas sobre este assunto (a auditoria cita #921; há PRs abertas com "criptografia das conexões e token do MCP") e parar se alguma estiver em andamento.
  2. Qualificar `extensions.pgp_sym_encrypt/decrypt` nas 3 funções de `connection_configs`.
  3. Fazer `mcp-server` validar o token contra o valor decifrado ou hash e recusar o literal mascarado.
  4. Testar um cadastro real de conexão.
- **Escopo — NÃO fazer:** não deixar chave de criptografia com valor fixo no código.
- **Arquivos/objetos esperados:** `supabase/functions/mcp-server/`, `supabase/functions/mcp-server/index.ts`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20260420120250_19397a25-...sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A4-003, FNC-005); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "extensions\.pgp_sym" supabase/migrations/` → ≥1
  - [ ] em produção, insert de teste em `connection_configs` com segredo → sem erro 42883, e a linha é removida ao fim (ids registrados)
  - [ ] request ao `mcp-server` com o token mascarado literal → 401 (id do request)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: A4-003, FNC-005 → resolvido (E007)
  - [ ] Linha da E007 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** migration de rollback comentada restaura as 3 funções; republicar a versão anterior do `mcp-server`.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E008 — Regras de acesso que deixam usuário comum escalar ou forjar

- **Rastreio:** FNC-028, SEGU-153, SEGU-206, FNC-003, SEGU-050
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E009, E010, E011, E012, E013, E014 (+5 no CSV)
- **Objetivo de negócio:** só admin cadastra o webhook global do Lux, ninguém marca pacote como "de sistema", ninguém forja visualização de documento, o log de troca de segredos fica imutável e usuário sem papel não lê a matriz de permissões.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FNC-028** (alto 🟨) lux_webhook_config: qualquer usuário logado pode cadastrar o webhook global do Lux (plano dizia… Falta: Qualquer usuário logado ainda pode cadastrar o webhook global do Lux. Falta deixar só o admin e impedir dois webhooks ativos do mesmo tipo.
  - **SEGU-153** (alto 🟨) Policy INSERT de trigger_bundles contra escalada (is_system_bundle=false). Falta: Um usuário ainda pode marcar um pacote de gatilhos próprio como 'de sistema'. Falta remover as regras duplicadas. Evidência: `supabase/migrations/20260721222845_fix_blanket_isnull_policies.sql:522-529`.
  - **SEGU-206** (médio 🟨) INSERT bloqueado para authenticated em document_views, incoming_webhook_logs, access_blocked_log. Falta: Qualquer usuário logado pode registrar visualizações falsas de documento. Apagar a regra que libera ou tornar o bloqueio restritivo.
  - **FNC-003** (baixo 🟨) secret_rotation_log declarada imutável (sem UPDATE), mas a policy é FOR ALL e authenticated tem… Falta: O registro de troca de segredos devia ser imutável e pode ser alterado/apagado. Separar as regras em ler e incluir e tirar alterar/apagar.
  - **SEGU-050** (médio ⛔) Fechar cadastro público e impedir usuário sem papel de ler dados internos (RLS Fase 3). Falta: Qualquer usuário logado sem papel ainda lê a matriz de permissões. Restringir a leitura a quem tem papel e confirmar no painel que o cadastro público está fechado. 🔄 caminho citado não existe mais.
- **Escopo — fazer:**
  1. Migration única e idempotente: remover as policies "own" de `lux_webhook_config` e criar índice único parcial por tipo ativo.
  2. Remover as policies duplicadas de INSERT em `trigger_bundles`.
  3. Tornar restritivo o bloqueio de INSERT em `document_views`.
  4. Em `secret_rotation_log`, separar SELECT/INSERT e tirar UPDATE/DELETE de `authenticated`.
  5. Restringir a leitura de `permissions` e `role_permissions` a quem tem papel.
  6. Conferir no painel que o cadastro público está fechado.
- **Escopo — NÃO fazer:** não mexer em tabelas fora das cinco citadas.
- **Arquivos/objetos esperados:** `supabase/migrations/20260721222845_fix_blanket_isnull_policies.sql`, `supabase/migrations/20261207380000_grants_tabelas_paridade_producao.sql`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20260416180426_...sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-050); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] teste em `tests/rls/` para cada uma das 5 tabelas com usuário comum → negado, verde no CI
  - [ ] query `select polname, polcmd from pg_policy where polrelid in ('public.lux_webhook_config'::regclass,'public.trigger_bundles'::regclass,'public.document_views'::regclass,'public.secret_rotation_log'::regclass)` → sem policy que libere escrita a usuário comum
  - [ ] `curl -s https://pgxfvjmuubtbowutlide.supabase.co/auth/v1/settings -H "apikey: <chave pública>"` → `disable_signup: true`
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E008), um por linha
  - [ ] Linha da E008 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** bloco de rollback comentado recria as policies anteriores.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E009 — Funções que qualquer usuário logado chama e não deveria

- **Rastreio:** FNC-026, FNC-013, EDGE-165, SEGU-097, SEGU-099, EDGE-037, BANC-170 · se reabertos na E002: EDGE-164
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E010, E011, E012 (+8 no CSV)
- **Objetivo de negócio:** dados de saúde do sistema e de e-mails ficam só para admin, o painel de auditoria do admin mostra as ações de todos e a função de troca de senha usa CORS restrito.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FNC-026** (baixo 🟨) Edges error-budget e email-pipeline-health aceitam qualquer usuário logado (sem checagem de admin). Falta: Qualquer usuário logado lê dados de saúde e de e-mails de admin. Exigir papel admin dentro das duas funções.
  - **FNC-013** (baixo 🟨) audit-analytics agrega só as ações do próprio admin; nunca executado. Falta: O painel de auditoria do admin mostra só as ações do próprio admin. Para admin, somar as ações de todos.
  - **EDGE-165** (médio 🟨) Funções S2S com withAuthOrServiceRole (smart-reminders, send-push-notification, send-sms-campaign… Falta: Documento de operação e código seguem divergentes: alinhar as duas rotinas ou corrigir o RUNBOOK. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-097** (médio 🟨) Substituir CORS wildcard local por scopedCorsHeaders em todas as edges (exceções só com ADR). Falta: Trocar a liberação de CORS aberta dessa função pela restrita e fazer o verificador do CI barrar esse import. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-099** (médio 🟨) clear-must-reset-flag com CORS wildcard importado de supabase-js/cors (checker não pega). Falta: Usar o CORS restrito nessa função, cobrir o import no verificador e conferir o erro ao gravar o log.
  - **EDGE-037** (baixo 🟨) clear-must-reset-flag com import /cors inexistente. Falta: A tabela do registro de troca de senha foi criada no código. Falta confirmar que está no banco de produção e fazer a função avisar quando a gravação falhar.
  - **BANC-170** (baixo 🟦) Tabelas logs e migration_password_reset_log usadas sem definição. Falta: A tabela existe. Falta a função registrar a conclusão mesmo sem linha prévia (upsert) e checar o erro. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-164** (alto 🟨 ↩️) Crons sensíveis protegidos por CRON_SECRET. Falta: Duas das cinco rotinas foram fechadas. Smart-notify e a fila de validação ainda deixam qualquer usuário logado disparar o lote de toda a empresa. Falta exigir administrador ou o segredo do cron nelas. 🔄 commit `fc9c3bb8` (2026-12-22) cita o item.
- **Escopo — fazer:**
  1. Exigir papel admin dentro de `error-budget` e `email-pipeline-health`.
  2. Em `audit-analytics`, somar as ações de todos quando quem chama é admin.
  3. Alinhar `send-sms-campaign` e `smart-notify` ao que `docs/RUNBOOK.md` descreve (ou corrigir o RUNBOOK).
  4. Em `clear-must-reset-flag`, trocar o CORS importado por `scopedCorsHeaders`, registrar a conclusão em `migration_password_reset_log` mesmo sem linha prévia (upsert) e tratar o erro.
  5. Fazer `scripts/check-edge-cors.mjs` seguir o import.
- **Escopo — NÃO fazer:** não mudar o contrato de resposta das funções.
- **Arquivos/objetos esperados:** `supabase/functions/error-budget/`, `supabase/functions/email-pipeline-health/`, `supabase/functions/audit-analytics/`, `docs/RUNBOOK.md`, `supabase/functions/send-sms-campaign/`, `supabase/functions/smart-notify/` (+6 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-165, SEGU-097, BANC-170); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] request em produção a `error-budget` e `email-pipeline-health` com JWT de usuário comum → 403 (ids)
  - [ ] `rg -n "supabase-js@2/cors" supabase/functions/` → 0
  - [ ] `node scripts/check-edge-cors.mjs` → exit 0 e falha num caso de teste com CORS importado
  - [ ] `rg -n "\.eq\('user_id', userId\)" supabase/functions/audit-analytics/index.ts` → não aplicado quando admin
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E009), um por linha
  - [ ] Linha da E009 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e republicar as versões anteriores.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E010 — Proxy de dados: papel por operação e lista de funções enxuta

- **Rastreio:** SEGU-087, EDGE-123
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E009, E013, E014 (+4 no CSV)
- **Objetivo de negócio:** usuário comum não apaga nem exporta em massa pelo proxy, e funções que ninguém usa saem da lista liberada.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-087** (médio 🟨) SEC-2 external-data concede CRUD total na base externa a qualquer autenticado. Falta: Qualquer usuário logado ainda pode criar, alterar e apagar nas tabelas liberadas da base externa. Exigir papel por operação (apagar/exportar) e filtrar os campos aceitos no ramo de relação. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-123** (médio ❌) RPCs permitidas na allowlist do proxy sem chamador. Falta: Tirar da lista de funções liberadas as ~51 sem uso, começando pelas que gravam ou apagam dados.
- **Escopo — fazer:**
  1. Em `external-data/mutations.ts`, aplicar `enforceTenantIdentity` também no ramo de relação e filtrar os campos aceitos.
  2. Exigir papel para apagar e exportar.
  3. Tirar de `external-data/tables.ts` as RPCs sem chamador em `src/`, começando pelas que gravam ou apagam.
- **Escopo — NÃO fazer:** não remover RPC que tenha chamador; conferir com `rg` antes de cada remoção.
- **Arquivos/objetos esperados:** `supabase/functions/external-data/mutations.ts`, `supabase/functions/external-data/tables.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-087); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste Deno do proxy: usuário comum em delete/export → 403, verde no CI
  - [ ] para cada RPC removida, `rg -n "<nome>" src` → 0 (lista anexada na PR)
  - [ ] em produção, tela de contatos e de empresas abre sem erro 4xx do proxy (ids dos requests)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-087, EDGE-123 → resolvido (E010)
  - [ ] Linha da E010 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e republicar a versão anterior.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E011 — Formulários, pixel e webhooks públicos: validação, limite e prova de origem

- **Rastreio:** A4-020, SEGU-187, SEGU-166, EDGE-107, MARK-066, SEGU-100
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E009, E012, E013 (+8 no CSV)
- **Objetivo de negócio:** robô ou terceiro não entope nem forja dados pelas portas públicas do sistema.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A4-020** (baixo 🟦) Funções públicas sem limite de abuso. Falta: Dá para pular a proteção chamando a função do banco direto. Limitar o tamanho dos dados e a frequência por IP/slug no próprio banco, inclusive nos contadores de visualização.
  - **SEGU-187** (médio 🟦) CAPTCHA/honeypot no form-submit-handler. Falta: A armadilha contra robô já funciona. Falta o CAPTCHA para formulários marcados com 'exigir captcha'.
  - **SEGU-166** (médio ❌) Validação Zod em dupla camada (front e edges). Falta: Validar com esquema os dados recebidos nas funções públicas e webhooks (formulário, assinatura, Lux, Deal Room). bitrix24-webhook pode ficar de fora, já que o Bitrix sai do ecossistema.
  - **EDGE-107** (médio ⬛) Validação Zod dos payloads em todas as edges (webhooks legados, crons, workers, form-submit-handler). Falta: Webhooks antigos aceitam qualquer formato de dado antes de gravar. Falta validar a entrada, a começar pelo formulário público e pelo lux-webhook. Os conectores do Bitrix podem ser desligados em vez de reforçados. 🔄 caminho citado não existe mais.
  - **MARK-066** (médio 🟨) Intent Pixel / intent-tracker forjável: allowlist de domínio e assinatura. Falta: Falta prova de autenticidade (assinatura) antes de aceitar o e-mail informado pelo pixel.
  - **SEGU-100** (médio 🟦) Rate limiting server-side persistente em todas as edge functions expostas. Falta: O limite agora vale entre servidores. Falta cobrir as cerca de 30 funções que ainda não usam e provar o 429 em produção (confirmar que a migration está aplicada).
- **Escopo — fazer:**
  1. Validar com Zod a entrada de `form-submit-handler`, `submit-signature`, `lux-webhook` e `deal-room-buyer-view`.
  2. Limitar tamanho e frequência dentro de `submit_public_form` e dos contadores de visualização (migration).
  3. Implementar o CAPTCHA para formulário com `require_captcha`.
  4. Exigir token assinado no `intent-tracker` antes de aceitar e-mail declarado.
  5. Cobrir com `checkAsync` as funções expostas que ainda não usam o limite persistente e provar um 429 em produção.
- **Escopo — NÃO fazer:** não reforçar conectores do Bitrix (saiu do sistema); não quebrar o formulário público existente.
- **Arquivos/objetos esperados:** `supabase/functions/form-submit-handler/`, `supabase/functions/submit-signature/`, `supabase/functions/lux-webhook/`, `supabase/functions/deal-room-buyer-view/`, `supabase/functions/intent-tracker/`, `src/pages/PublicForm.tsx` (+3 nas evidências dos itens); ausentes no HEAD (⚠️ confirmar na execução): `supabase·functions·evolution-bitrix-connector·index.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-107); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] request em produção ao `form-submit-handler` com payload fora do schema → 400 (id)
  - [ ] 31ª chamada em 1 min a uma função exposta → 429 (id) ⚠ confirmar o limite configurado na execução
  - [ ] `rg -L "checkAsync" supabase/functions/*/index.ts` → só funções de cron/webhook com segredo (lista justificada na PR)
  - [ ] request ao `intent-tracker` sem assinatura com `contact_email` → recusado (id)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E011), um por linha
  - [ ] Linha da E011 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter as PRs; migration de rollback restaura `submit_public_form`.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E012 — Proteger a main e só publicar com CI verde

- **Rastreio:** INFR-041, INFR-235, SEGU-011, INFR-042, INFR-165
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E009, E011, E013 (+9 no CSV)
- **Objetivo de negócio:** código quebrado deixa de ir direto para produção por push ou merge sem CI.
- **Tipo:** configuração/painel · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D02 — Travar a main: só entra por PR com CI verde, sem exceção para admin. Sem resposta: nada muda; as demais etapas seguem, mas todo merge continua sem trava.
- **Contexto mínimo (da auditoria):**
  - **INFR-041** (crítico ⚠️) Branch protection/ruleset na main com checks obrigatórios. Falta: Conferir no GitHub; se continuar sem proteção, criar regra na main exigindo PR, CI verde e bloqueando force-push. Precisa do seu aval.
  - **INFR-235** (alto ⚠️) Certificação inclui cobertura e proteção de branch. Falta: Conferir no GitHub e, se faltar, exigir CI verde para mergear na main. O painel de certificação só se você ainda quiser.
  - **SEGU-011** (médio ⛔) SAST no CI (análise JS/TS). Falta: Conferir no GitHub se os alertas fecharam e tornar o CodeQL um check obrigatório para mergear na main.
  - **INFR-042** (alto ⚠️) Deploy Vercel condicionado ao CI verde (Deployment Checks). Falta: Ativar na Vercel a regra que impede publicar quando o CI está vermelho, depois de proteger a main. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-165** (médio ⛔) SAST (CodeQL/Semgrep) bloqueante. Falta: Tornar a varredura de segurança do código obrigatória para mergear na main.
- **Escopo — fazer:**
  1. Ler pela API do GitHub a proteção e os rulesets da `main` e registrar o estado atual (a auditoria de 05/12 achou proteção parcial: exige checks, mas admin passa por cima e o RLS guard não é obrigatório).
  2. Com a decisão aprovada, ajustar o ruleset da `main`: PR obrigatória, checks obrigatórios do CI (incluindo o guard de RLS e o CodeQL, se o code scanning estiver ativo), sem bypass de admin e sem force-push.
  3. Ativar na Vercel a regra que só promove para produção com os checks verdes (Deployment Checks).
- **Escopo — NÃO fazer:** não criar painel de certificação (INFR-235 só pede se o dono quiser); não editar arquivos de workflow nesta etapa.
- **Arquivos/objetos esperados:** `src/main.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-042); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (INFR-041, INFR-235, INFR-042): resultado + decisão de fluxo
  - [ ] Decisão D02 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `gh api repos/adm01-debug/Singu_V2/rulesets` (ou `branches/main/protection`) → regra ativa na `main` com PR obrigatória, checks obrigatórios listados e bypass de admin desligado
  - [ ] `gh api repos/adm01-debug/Singu_V2/code-scanning/alerts?state=open` → resposta registrada (SEGU-011: quantos alertas abertos restam)
  - [ ] Vercel, projeto `singu-v2`: Deployment Checks ativo (resposta da API ou captura da tela anexada)
  - [ ] Configuração aplicada e lida de volta pelo painel ou pela API (resultado registrado, sem valor de segredo); se houve PR: mergeada com CI verde e deploy READY (ids)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E012), um por linha
  - [ ] Linha da E012 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** registro da aprovação e estado antes/depois da configuração (sem valor de segredo).
- **Rollback:** desativar o ruleset criado e a regra de Deployment Checks.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E013 — Descobrir por que a Vercel pausou a produção e ajustar o limite

- **Rastreio:** NOVO-07
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E009, E010, E011 (+10 no CSV)
- **Objetivo de negócio:** o site não sai do ar de novo por limite de gasto.
- **Tipo:** verificação (somente leitura) · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D03 — Limite de gasto da Vercel que pausou a produção. Sem resposta: o limite fica como está e o site pode pausar de novo.
- **Contexto mínimo (da auditoria):**
  - **NOVO-07** (crítico ⛔) Produção pausada pela Vercel por limite de gasto do time. Falta: O site voltou, mas a causa do gasto não foi investigada e o limite pode pausar a produção de novo.
- **Escopo — fazer:**
  1. Ler pela API da Vercel o uso do time no período de 01/12 a 14/12 (funções, banda, builds, imagens) e identificar o item que estourou o orçamento.
  2. Registrar a causa e o valor.
  3. Levar ao dono a opção de ajustar o limite/plano ou reduzir o consumo (decisão D03).
  4. Aplicar a opção escolhida.
- **Escopo — NÃO fazer:** não mudar plano nem limite sem a decisão; não alterar código para "economizar" sem causa identificada.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens.
- **Checklist de conclusão:**
  - [ ] Decisão D03 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] causa do gasto registrada na etapa com o número da API da Vercel (item e valor)
  - [ ] configuração de spend management do time registrada antes e depois
  - [ ] `curl -sI https://singu-v2.vercel.app` → HTTP 200 (sem `DEPLOYMENT_PAUSED`)
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: NOVO-07 → verificado (E013)
  - [ ] Linha da E013 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** restaurar o limite anterior no painel da Vercel.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E014 — Revogar as credenciais que vazaram no histórico

- **Rastreio:** SEGU-008, SEGU-009, SEGU-005, SEGU-115, SEGU-161
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E009, E010, E011 (+10 no CSV)
- **Objetivo de negócio:** quem teve acesso ao repositório não consegue usar chaves antigas para entrar nos bancos, no GitHub ou no WhatsApp.
- **Tipo:** configuração/painel · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D04 — Revogar as credenciais antigas expostas no histórico. Sem resposta: os alertas de segredo exposto continuam abertos — risco real.
- **Contexto mínimo (da auditoria):**
  - **SEGU-008** (crítico ⛔) Revogar PAT Supabase (sbp_) vazado em 11 scripts/histórico e resolver alerta de secret scanning. Falta: O dono revogar o token antigo do Supabase no painel e fechar os 3 alertas de vazamento no GitHub. Evidência: `scripts/supabase_snapshot/test_snapshot_seguranca.py:131-133`.
  - **SEGU-009** (alto ⛔) Revogar PAT GitHub vazado (ghp_f9Hr...). Falta: O dono confirmar que o token antigo do GitHub foi revogado. Evidência: `scripts/ai-context/gerar.unit.mjs:519`.
  - **SEGU-005** (alto ⛔) JWT anon do projeto rqodmqosrotmtrjnnjul versionado na migration 20260417120721 (cron… Falta: A chave saiu do código atual, mas segue no histórico. Falta o dono trocar a chave do projeto antigo ou pausá-lo. Evidência: `supabase·migrations·20260417120721_823eaa43-...sql`. 🔄 caminho citado não existe mais.
  - **SEGU-115** (alto ⚠️) Revogar e rotacionar credenciais Evolution/Bitrix antes versionadas. Falta: O dono confirmar que a chave antiga da Evolution e o webhook antigo do Bitrix foram revogados (o Bitrix será desligado).
  - **SEGU-161** (baixo ⚠️) Apagar POC de exploit no projeto Lovable (contato d905188c...). Falta: Conferir e apagar o contato de teste de ataque no projeto Lovable, ou confirmar que o projeto foi desligado.
- **Escopo — fazer:**
  1. Dono revoga o token antigo do Supabase e o do GitHub, troca (ou pausa) a chave do projeto antigo `rqodmqosrotmtrjnnjul`, confirma a revogação da chave antiga da Evolution e apaga o contato de teste de ataque no projeto Lovable (ou confirma que o projeto foi desligado).
  2. Agente fecha os 3 alertas de secret scanning com o motivo correto e registra a data de cada revogação.
- **Escopo — NÃO fazer:** nunca escrever o valor de token em arquivo, commit, PR ou resposta; não fechar alerta como "revogado" sem a confirmação do dono.
- **Arquivos/objetos esperados:** `scripts/supabase_snapshot/test_snapshot_seguranca.py`, `scripts/ai-context/gerar.unit.mjs`, `docs/HARDENING_PHASE2_20260410.md`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20260417120721_823eaa43-...sql`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-005); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (SEGU-008, SEGU-009, SEGU-115, SEGU-161): resultado + decisão de fluxo
  - [ ] Decisão D04 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `gh api repos/adm01-debug/Singu_V2/secret-scanning/alerts?state=open --jq 'length'` → 0
  - [ ] registro na etapa com data de revogação de cada credencial (5 linhas) informada pelo dono
  - [ ] chamada à Management API do Supabase com o token antigo → 401 (feito pelo dono; resultado registrado)
  - [ ] Configuração aplicada e lida de volta pelo painel ou pela API (resultado registrado, sem valor de segredo); se houve PR: mergeada com CI verde e deploy READY (ids)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E014), um por linha
  - [ ] Linha da E014 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** registro da aprovação e estado antes/depois da configuração (sem valor de segredo).
- **Rollback:** não há (revogação é definitiva; novos tokens são emitidos pelo dono).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E015 — "Perguntar ao CRM" passa a consultar o banco com o login de quem pergunta

- **Rastreio:** BANC-028, IA_I-023, FNC-002, SEGU-186
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E009, E010, E011, E012, E013, E014 (+4 no CSV)
- **Objetivo de negócio:** um usuário não consegue mais ler dado de outro pela pergunta em linguagem natural.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D05 — "Perguntar ao CRM" com o acesso de quem pergunta. Sem resposta: recomendação de desligar o botão (reversível) até a decisão.
- **Contexto mínimo (da auditoria):**
  - **BANC-028** (crítico 🟨) Restringir/remover RPC execute_readonly_query. Falta: A brecha óbvia foi tapada por um filtro de texto, mas a pergunta ao CRM ainda roda com acesso total ao banco. Falta executar a consulta com o login do usuário (RLS) e lista fechada de tabelas. Evidência: `supabase/functions/ask-crm/sql-guard.ts`. 🔄 PR #663 não está aberta nem na `main`.
  - **IA_I-023** (crítico 🟨) ask-crm (NL->SQL): segurança de execute_readonly_query (service_role vs auth.uid, validação por… Falta: A consulta gerada pela IA ainda roda com acesso total ao banco. A proteção entre usuários depende de filtros por texto. Falta rodar a consulta com as permissões do próprio usuário, limitar as tabelas que a IA pode ler e limitar o… Evidência: `supabase/functions/ask-crm/sql-guard.ts`. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-002** (alto 🟨) execute_readonly_query: o bloqueio de schemas do sistema no banco nunca dispara (a regex minúscula… Falta: O bloqueio de tabelas do sistema passou a funcionar. Falta a correção de fundo: a consulta rodar com o login do usuário e só nas tabelas permitidas. Evidência: `supabase/migrations/20261209170000_unifica_execute_readonly_query.sql:83`. 🔄 PR #663 não está aberta nem na `main`.
  - **SEGU-186** (alto 🟨) Ask CRM: executar com JWT do usuário (INVOKER/RLS) e parser/allowlist SQL, sem service… Falta: A validação ficou mais rígida, mas ainda é por texto e roda com acesso total. Falta executar com o login do usuário e validar a consulta de forma estrutural. Evidência: `supabase/functions/ask-crm/sql-guard.ts`. 🔄 PR #663 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Conferir o estado da PR #663 citada pela auditoria (se mergeada, reconfirmar a evidência e fechar; se fechada sem merge, reaproveitar só a ideia).
  2. Trocar a execução de `execute_readonly_query` com chave mestra por execução sob o JWT do usuário (função INVOKER sob RLS).
  3. Criar lista fechada de tabelas/views que a IA pode ler e envolver a consulta em limite de linhas.
  4. Testes de recusa em `supabase/functions/ask-crm/sql-guard_test.ts` para tabela fora da lista.
- **Escopo — NÃO fazer:** não manter o caminho com chave mestra "como fallback"; não ampliar a lista de tabelas além das de CRM.
- **Arquivos/objetos esperados:** `supabase/functions/ask-crm/sql-guard_test.ts`, `supabase/functions/ask-crm/index.ts`, `supabase/functions/ask-crm/sql-guard.ts`, `supabase/migrations/20261209170000_unifica_execute_readonly_query.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-028, IA_I-023, FNC-002, SEGU-186); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D05 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "SERVICE_ROLE" supabase/functions/ask-crm/index.ts` → 0 no caminho que executa a consulta
  - [ ] query em produção `select prosecdef from pg_proc where proname = 'execute_readonly_query'` → `false` (ou função removida)
  - [ ] request em produção como usuário A pedindo dado do usuário B → resposta sem linhas de B (id do request)
  - [ ] `deno test supabase/functions/ask-crm/` → verde, incluindo o caso "tabela fora da lista"
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-028, IA_I-023, FNC-002, SEGU-186 → resolvido (E015)
  - [ ] Linha da E015 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** migration de rollback comentada restaura a função anterior; republicar a versão anterior da edge.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E016 — Empresas ativas sem dono: o vendedor passa a enxergar a própria carteira

- **Rastreio:** A4-002, A4-016
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E009, E010, E011, E012, E013, E014 (+5 no CSV)
- **Objetivo de negócio:** as dezenas de milhares de empresas ativas sem responsável entram na fila do rodízio e aparecem para quem deve atendê-las.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D06 — Empresas ativas sem dono. Sem resposta: nada é distribuído.
- **Contexto mínimo (da auditoria):**
  - **A4-002** (crítico ⛔) 53.404 empresas ativas sem dono: o vendedor não as enxerga. Falta: Em PR aberta #924 (aguarda o dono: inclui migrations): carteira_materializar_empresas(p_limite) cria a linha em customers das empresas ativas sem cadastro (10.861 medidas em 21/12), carteira_sanear_flag_cliente limpa is_customer… Evidência: `docs/contexto/regras/manual/regras.md:19-21`. 🔄 PR #924 não está aberta nem na `main`. ⏳ PR aberta #986 cita o item.
  - **A4-016** (médio ⛔) Sem FK em `user_id`: contatos e interações órfãos. Falta: Em PR aberta #924 (aguarda o dono: inclui migrations). A migration da PR #929 foi mergeada na branch da #924, nao na main: quando a #924 mergear, a correcao de orfaos entra junto. 🔄 PR #924 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Conferir o estado da PR #924 (em 25/12 ela não consta entre as abertas e não há commit dela na main; o commit `09f5c4168` da PR #987 cita A4-002/A4-016) e listar o que já está na main e o que falta.
  2. Conferir em produção quais migrations de carteira foram aplicadas e medir de novo: empresas ativas sem dono, sem cadastro em `customers`, contatos e interações órfãos.
  3. Levar ao dono a decisão D06 (aplicar as migrations e a regra de quem recebe o que está sem dono).
  4. Com a aprovação, aplicar por migration em lotes com limite (`carteira_materializar_empresas(p_limite)`) e validar a tela "Empresas sem dono".
  5. Tratar `companies.user_id` sem vínculo (A4-016) em migration separada, depois da investigação.
- **Escopo — NÃO fazer:** não trabalhar na branch da PR #924 (é de outra sessão); não distribuir carteira sem a regra aprovada; não apagar empresa, contato ou interação.
- **Arquivos/objetos esperados:** `docs/contexto/regras/manual/regras.md`, `supabase/migrations/20261206230000_gestor_comercial_ve_tudo.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A4-002, A4-016); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D06 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] medição antes/depois registrada: `select count(*)` de empresas ativas sem dono (referência da auditoria: 53.404)
  - [ ] decisão D06 registrada e versões das migrations presentes em `supabase_migrations.schema_migrations`
  - [ ] tela "Empresas sem dono" em produção mostra o resumo e o botão da aba Ondas põe clientes na fila (print)
  - [ ] teste de RLS: vendedor vê só a própria carteira; sem responsável fica com o gestor
  - [ ] `select count(*) from contacts c left join <usuários> u on ... where u.id is null` registrado antes e depois ⚠ confirmar junção
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: A4-002, A4-016 → resolvido (E016)
  - [ ] Linha da E016 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** as funções de materialização rodam em lote com limite; reverter pelo backup da etapa e pela migration inversa registrada na PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E017 — Página /status deixa de dizer que o sistema está fora quando não está

- **Rastreio:** FNC-040, INFR-253, INFR-164, INFR-154
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E011, E012, E013 (+6 no CSV)
- **Objetivo de negócio:** quem abre /status vê a situação real, e um monitor externo avisa quando o site cai.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D07 — Página /status: o que conta como "degradado" e quem vigia de fora. Sem resposta: a etapa corrige o falso "fora do ar" e deixa o monitor externo bloqueado.
- **Contexto mínimo (da auditoria):**
  - **FNC-040** (médio 🟨) /status permanentemente 'unhealthy': e-mail parado desde 21/03 e WhatsApp/Voice AI não configurados. Falta: A página /status continua dizendo que o sistema está fora. Falta decidir o que entra nela e não contar como falha o que não está configurado.
  - **INFR-253** (médio 🟨) system-health devolve 200 em degraded. Falta: Escolher a regra (degradado = 200 ou 503), alinhar código e manual e fazer o monitor diferenciar 'lento' de 'fora do ar'. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-164** (alto ⛔) Monitoramento externo de disponibilidade (UptimeRobot) com prova de entrega. Falta: Criar a conta do monitor externo, apontar para o site e para o endereço de saúde, definir o canal de alerta e provar um alerta de teste. Evidência: `supabase/functions/health/index.ts:16-30`.
  - **INFR-154** (médio 🟨) /status público (system-health exige JWT). Falta: Mesmo que FRON-004: liberar a função de saúde para visitante, republicar e testar /status sem login. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Em `system-health`, deixar de rebaixar componente não configurado para falha e aplicar a regra escolhida na decisão D07 para "degradado" (200 ou 503).
  2. Declarar `system-health` em `supabase/config.toml` de forma que a página /status funcione para visitante sem login (ou fazer a página usar o endereço público de saúde), republicar e testar sem login.
  3. Alinhar `docs/RUNBOOK.md` à regra implementada.
  4. Com a conta do monitor externo criada pelo dono, apontar o monitor para o site e para `health?public=1` e provar um alerta de teste.
- **Escopo — NÃO fazer:** não remover componentes do cálculo sem a decisão; não criar conta em serviço externo em nome do dono.
- **Arquivos/objetos esperados:** `supabase/functions/system-health/`, `supabase/config.toml`, `docs/RUNBOOK.md`, `supabase/functions/health/index.ts`, `supabase/functions/system-health/index.ts`, `src/pages/StatusPage.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-253, INFR-154); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D07 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `curl -s -o /dev/null -w "%{http_code}" https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/health?public=1` → código coerente com a regra escolhida e corpo sem componente "not_configured" contado como falha
  - [ ] `rg -n "200 OK se healthy" docs/RUNBOOK.md` → texto igual à regra implementada
  - [ ] alerta de teste do monitor externo recebido (id/horário registrados) ou item INFR-164 marcado bloqueado por STATUS
  - [ ] /status aberto em janela anônima em produção mostra a situação sem pedir login (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FNC-040, INFR-253, INFR-164, INFR-154 → resolvido (E017)
  - [ ] Linha da E017 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E018 — Funções publicadas que não estão no repositório ou não exigem login

- **Rastreio:** EDGE-087, EDGE-044, EDGE-046, SEGU-046, SEGU-047
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E008, E012, E013, E014, E016 (+3 no CSV)
- **Objetivo de negócio:** APIs pagas de terceiros deixam de ficar acessíveis sem login e toda função no ar tem dono e configuração versionada.
- **Tipo:** verificação (somente leitura) · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D08 — Destino das funções que só existem em produção. Sem resposta: nada é desligado; as etapas ficam com a tabela pronta aguardando.
- **Contexto mínimo (da auditoria):**
  - **EDGE-087** (alto 🟦) bitrix24-proxy/evolution-proxy v2.0-hardened (header secret constant-time). Falta: A checagem de segredo foi confirmada no código que roda em produção. Falta trazer as duas funções para a pasta que o deploy usa, trocar o CORS aberto e corrigir o documento. A parte do Bitrix24 perde importância com a saída do… Evidência: `docs/HARDENING_PHASE3_FINAL.md:21`. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-044** (médio ⛔) Versionar verify_jwt das edges em config.toml ([functions.&lt;nome>]). Falta: O código foi guardado, mas as ~21 funções públicas de produção continuam fora do config.toml e sem autenticação própria. Falta declará-las ou tirá-las do ar. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-046** (médio 🟦) Hardening de auth por categoria de edge (proxies S2S, IA user-facing, cron, 'Other'). Falta: As funções que só existiam na nuvem agora estão guardadas no repo, mas como arquivo morto. Falta trazê-las para a pasta de deploy, conferir o segredo de cada proxy, fechar o CORS e classificar as 7 'Other'.
  - **SEGU-046** (médio ⛔) Revisar as 41 edge functions públicas (verify_jwt=false) quanto a cron/webhook secret/token. Falta: Escrever a revisão das funções públicas, confirmar que as sem segredo só expõem dado público, e fechar as proxies externas (o dono cadastra o token e dispara o workflow). 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-047** (alto ⛔) Fechar verify_jwt das 23 edges proxies externas (expõem chaves de terceiros). Falta: As APIs pagas de terceiros podem estar acessíveis sem login. Falta o dono rodar a correção pronta ou remover as funções. Evidência: `docs/agentes/edges-externas.md:3`. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Listar pela Management API as funções publicadas, o `verify_jwt` de cada uma e comparar com `supabase/config.toml` e `docs/arquivo/functions-prod-only/`.
  2. Escrever a revisão das públicas (quais têm segredo próprio, quais expõem só dado público).
  3. Levar ao dono a decisão por função: fechar (rodar `fix-jwt-proxies-externas.yml`), trazer para `supabase/functions/` com CORS restrito ou tirar do ar.
  4. Executar o que for decidido.
- **Escopo — NÃO fazer:** não apagar função em produção sem decisão por nome; o dono registrou "manter" em 08/11 para as proxies externas.
- **Arquivos/objetos esperados:** `supabase/config.toml`, `docs/HARDENING_PHASE3_FINAL.md`, `docs/agentes/edges-externas.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-087, EDGE-044, SEGU-046, SEGU-047); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D08 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] tabela "função × verify_jwt × segredo × decisão" anexada, cobrindo 100% das publicadas
  - [ ] para cada função marcada "fechar": `curl -s -o /dev/null -w "%{http_code}"` sem credencial → 401
  - [ ] `rg -c "^\[functions\." supabase/config.toml` → igual ao número de funções mantidas no repositório
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: os 5 itens do rastreio → verificado (E018), um por linha
  - [ ] Linha da E018 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** republicar/reabrir a função pela Management API com a configuração registrada na tabela.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E019 — Dar destino às 41 funções que só existem em produção

- **Rastreio:** EDGE-086, SEGU-045, EDGE-171
- **Onda / ordem:** Onda 1 · depois de E018 · paralelizável com E006, E007, E008, E009, E010, E011 (+8 no CSV)
- **Objetivo de negócio:** nenhuma função fica no ar sem dono, sem código versionado e sem regra de login conhecida.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D08 — Destino das funções que só existem em produção. Sem resposta: nada é desligado; as etapas ficam com a tabela pronta aguardando.
- **Contexto mínimo (da auditoria):**
  - **EDGE-086** (alto ⛔) Cerca de 43 edges publicadas sem código no repo (151-152 deployadas x 108-110 versionadas). Falta: O código das 41 funções que só existiam na nuvem foi salvo como arquivo. Falta decidir, uma a uma, se viram função mantida no repositório ou se são desligadas, começando pelas 21 sem login.
  - **SEGU-045** (médio ⛔) Versionar verify_jwt das edge functions em supabase/config.toml ([functions.\*]). Falta: Decidir o destino das 41 funções que só existem em produção: trazer para o repositório com a regra de login, ou desligar as que não servem. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-171** (médio 🟦) Dependência viva de media-pipeline, rag-embed-v2 e nlp-pipeline sem código no repo. Falta: O código das 3 funções de mídia, NLP e busca foi guardado, mas não pode ser publicado pelo repo. As chamadas do banco continuam sem autenticação. Falta versioná-las e mandar o cabeçalho de acesso.
- **Escopo — fazer:**
  1. A partir do arquivo `docs/arquivo/functions-prod-only/` (41 funções, 21 sem login), montar a tabela função × quem chama × última chamada nos logs × decisão do dono (manter ou desligar).
  2. Para as mantidas, mover o código para a pasta de deploy com bloco `[functions.<nome>]` e `verify_jwt` explícito em `supabase/config.toml`, começando por `media-pipeline`, `nlp-pipeline` e `rag-embed-v2` (EDGE-171).
  3. Para as chamadas do banco a essas três (pg_net sem cabeçalho de acesso), abrir migration que envia o cabeçalho.
  4. Para as desligadas, despublicar e registrar.
- **Escopo — NÃO fazer:** não desligar função sem a linha de decisão do dono; não reescrever o código das funções ao versionar; não tocar nas funções já tratadas em E018.
- **Arquivos/objetos esperados:** `supabase/config.toml`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-045); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D08 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] tabela das 41 funções anexada à PR com decisão em todas as linhas
  - [ ] `ls docs/arquivo/functions-prod-only | wc -l` cai na mesma quantidade de funções movidas ou desligadas
  - [ ] toda função mantida tem bloco `[functions.<nome>]` com `verify_jwt` em `supabase/config.toml` (`rg -c "^\[functions\." supabase/config.toml` registrado antes e depois)
  - [ ] lista de funções publicadas (painel/CLI) = lista do repositório, diferença 0
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-086, SEGU-045, EDGE-171 → resolvido (E019)
  - [ ] Linha da E019 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** republicar a função desligada a partir do arquivo guardado; reverter a migration do cabeçalho.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E020 — Botões de login que não funcionam: Google, SSO e passkey

- **Rastreio:** SEGU-061, SEGU-060, SEGU-059
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E009, E011, E012 (+8 no CSV)
- **Objetivo de negócio:** a tela de login só oferece o que funciona.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D09 — Google, SSO e passkey na tela de login. Sem resposta: os três botões ficam escondidos (reversível).
- **Contexto mínimo (da auditoria):**
  - **SEGU-061** (médio ⛔) Login com Google: habilitar provedor no projeto canônico. Falta: Ligar o Google no projeto Supabase oficial e trocar o botão para o login do Supabase; até lá, esconder o botão. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-060** (baixo ❓) SSO (SAML/OIDC): fluxo completo ou decidir que não existirá. Falta: Dono decide se terá login único corporativo (SSO). Se sim, configurar o provedor e o botão no login; se não, remover a rota e a página. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-059** (médio ⬛) Login por Passkey/WebAuthn com verificação de challenge no servidor. Falta: Login por passkey não existe: só o cadastro da chave, sem validação no servidor. Fazer a edge que emite e confere o desafio e o login com a chave.
- **Escopo — fazer:**
  1. Até a decisão D09: esconder o botão Google (hoje chama a integração do Lovable) e a rota `/sso/callback`.
  2. Com a decisão: ligar o Google no projeto oficial e trocar o botão para o login do Supabase; configurar SSO ou remover a página; implementar passkey com desafio no servidor ou remover o cadastro de chave.
- **Escopo — NÃO fazer:** não configurar provedor sem as credenciais OAuth do dono.
- **Arquivos/objetos esperados:** `src/pages/Auth.tsx`, `src/hooks/useWebAuthn.ts`, `src/app/AppRoutes.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-061, SEGU-060); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D09 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `rg -n "lovable.auth.signInWithOAuth" src/pages/Auth.tsx` → 0
  - [ ] em produção, `/auth` não mostra botão que leva a erro (captura anexada)
  - [ ] `curl -s .../auth/v1/settings` → `external.google` coerente com o botão exibido
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-061, SEGU-060, SEGU-059 → resolvido (E020)
  - [ ] Linha da E020 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E021 — Aplicar a revogação pronta das funções de diagnóstico

- **Rastreio:** A4-008, SEGU-147
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E009, E010, E011, E012, E013, E014 (+5 no CSV)
- **Objetivo de negócio:** visitante sem login deixa de poder executar funções de diagnóstico do banco.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D10 — Funções genéricas de leitura e escrita no banco usadas por fora. Sem resposta: aplica-se só a revogação para visitante (com aprovação da migration).
- **Contexto mínimo (da auditoria):**
  - **A4-008** (médio ⛔) `anon` executa 24 funções do `plpgsql_check`. Falta: A correção está escrita, mas não foi aplicada: visitante sem login ainda pode usar as funções de diagnóstico do banco. Falta o dono autorizar a aplicação.
  - **SEGU-147** (baixo ❓) singu_query/insert/update/delete sem consumidor (SECURITY DEFINER desnecessário). Falta: Dono confirma se alguma integração externa usa singu_query/insert/update/delete; se não, apagar ou bloquear essas 4 funções.
- **Escopo — fazer:**
  1. Aplicar em produção, com aprovação, `supabase/migrations/20261209120000_revoga_execute_diagnostico_e_teste.sql`.
  2. Dono confirma se alguma integração externa usa `singu_query/insert/update/delete`; se não, revogar ou apagar as 4.
- **Escopo — NÃO fazer:** não apagar as 4 funções `singu_*` sem a confirmação.
- **Arquivos/objetos esperados:** `supabase/migrations/20261209120000_revoga_execute_diagnostico_e_teste.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D10 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select has_function_privilege('anon', p.oid, 'execute') from pg_proc p join pg_namespace n on n.oid=p.pronamespace where p.proname like 'plpgsql_check%'` → tudo `false`
  - [ ] query em `supabase_migrations.schema_migrations` → versão `20261209120000` presente
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: A4-008, SEGU-147 → resolvido (E021)
  - [ ] Linha da E021 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `GRANT EXECUTE` de volta (bloco de rollback da migration).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E022 — Rotas abertas a quem não devia

- **Rastreio:** VEND-148, SEGU-080
- **Onda / ordem:** Onda 1 · depois de E001 e E002 · paralelizável com E006, E007, E008, E009, E011, E012 (+8 no CSV)
- **Objetivo de negócio:** Eventos de cliente segue a mesma restrição das telas irmãs.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D11 — Página /design-system pública ou restrita. Sem resposta: A (restrita a logado).
- **Contexto mínimo (da auditoria):**
  - **VEND-148** (médio 🟨) Telas novas de RevOps com rota, menu e hook. Falta: Qualquer usuário logado abre a tela de Eventos de cliente. Falta aplicar a mesma restrição de papel das telas irmãs. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-080** (baixo ❓) /design-system pública: envolver em Protected/Admin. Falta: Dono decide se a página do design system fica aberta; se não, protegê-la com login/admin e ajustar o teste. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Em `src/app/AppRoutes.tsx`, trocar a guarda de `/eventos` para a mesma das telas `/parceiros` e `/carteira`.
  2. Para `/design-system`: aplicar a decisão (pública ou restrita) e ajustar `src/app/__tests__/rotas-protegidas.test.ts`.
- **Escopo — NÃO fazer:** não mexer em outras rotas.
- **Arquivos/objetos esperados:** `src/app/AppRoutes.tsx`, `src/app/__tests__/rotas-protegidas.test.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-148, SEGU-080); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D11 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `rg -n "EventosCliente" src/app/AppRoutes.tsx` → dentro de `<Admin>`
  - [ ] `npx vitest run src/app/__tests__/rotas-protegidas.test.ts` → verde
  - [ ] em produção, usuário sem papel admin em `/eventos` → acesso negado (captura)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: VEND-148, SEGU-080 → resolvido (E022)
  - [ ] Linha da E022 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E023 — Verificação da onda 1: o que foi entregue funciona em produção

- **Rastreio:** os 61 itens das etapas E006–E022 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 1 · depois de E006–E022 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que ninguém de fora, nem um usuário comum, consegue ler ou acionar o que não devia, e o que o cliente vê deixa de mentir sobre o estado do sistema.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E006–E022; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E006–E022 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir a onda 2 / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E023)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 2 — Dado errado ou perdido em silêncio

_Objetivo: a tela para de mostrar número falso, vazio no lugar de erro, ou de perder o que foi gravado._

#### E024 — Páginas públicas de captura: material rico, landing page e formulário

- **Rastreio:** MARK-044, FNC-029, FNC-030, MARK-050
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E026, E027, E028, E029, E031, E032 (+11 no CSV)
- **Objetivo de negócio:** o visitante sem login consegue abrir a página do material, baixar o arquivo por link seguro e virar contato no fluxo certo.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **MARK-044** (crítico 🟦) Formulário público (/f/:slug) cria contato e inscreve no nurturing. Falta: O formulário público já vira contato, mas não inscreve o contato no fluxo de nutrição escolhido no formulário. 🔄 PR #952 já está na `main`.
  - **FNC-029** (alto 🟨) Página pública /lm/:slug não abre para visitante anônimo (RLS de lead_magnets só para authenticated). Falta: A página pública do material rico (/lm/:slug) continua dando 'não encontrado' para visitante sem login. Falta liberar a leitura dos materiais publicados para visitantes. Evidência: `supabase·migrations·20260417011613_40e57206-...sql:97-98`. 🔄 caminho citado não existe mais.
  - **FNC-030** (médio 🟨) Slug de landing page é único por usuário, mas /lp/:slug busca sem usuário (colisão quebra a página… Falta: Se dois usuários publicarem landing pages com o mesmo endereço, a página pública quebra. Falta tornar o endereço único no sistema todo ou colocar o dono na URL.
  - **MARK-050** (alto ❌) Lead magnet: upload em storage, URL assinada e criação de contato. Falta: Isca digital não cria contato, não tem upload de arquivo e não gera link seguro de download. Evidência: `src/pages/PublicLeadMagnet.tsx:59-60`.
- **Escopo — fazer:**
  1. Reconfirmar MARK-044: a inscrição do formulário público no fluxo de nutrição entrou na main pela PR #952 — conferir em produção se a migration foi aplicada e se um envio de teste inscreve o contato.
  2. Criar a regra de leitura para visitante (`anon`) só dos materiais publicados.
  3. Resolver a colisão de endereço de landing page (único no sistema todo ou dono na URL — escolha registrada).
  4. No material rico: upload em bucket privado, link assinado de download e criação/deduplicação do contato.
- **Escopo — NÃO fazer:** não abrir leitura de rascunho a visitante; não tornar o bucket público; não mudar endereço de página já publicada sem redirecionar.
- **Arquivos/objetos esperados:** `src/pages/PublicLeadMagnet.tsx`, `supabase/migrations/20261207330000_recupera_constraints_producao.sql`, `src/pages/PublicLandingPage.tsx`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20260417011613_40e57206-...sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (MARK-044, FNC-029); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `curl -s -o /dev/null -w "%{http_code}" https://singu-v2.vercel.app/lm/<slug de teste>` sem login → 200 com o conteúdo (não "não encontrado")
  - [ ] teste de RLS novo: `anon` lê material publicado e não lê rascunho
  - [ ] teste novo: dois usuários com o mesmo slug → a página pública abre a certa (ou o banco recusa o segundo)
  - [ ] download devolve URL assinada com validade e cria/associa o contato (consulta registrada)
  - [ ] envio de teste do formulário público → linha de inscrição no fluxo (consulta registrada)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: MARK-044, FNC-029, FNC-030, MARK-050 → resolvido (E024)
  - [ ] Linha da E024 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `DROP POLICY` da regra nova; reverter a migration.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E025 — Mensagem de WhatsApp recebida não se perde nem cria contato sem telefone

- **Rastreio:** EDGE-190, A4-009 · se reabertos na E002: EDGE-053
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E026, E027, E028, E029, E031, E032 (+11 no CSV)
- **Objetivo de negócio:** se o registro de uma mensagem falhar, ela vai para a fila de reprocessamento; e contato criado pelo WhatsApp fica com o telefone.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-190** (alto 🟨) evolution-webhook sem DLQ e com erro de NOT NULL na coluna direction. Falta: Em PR aberta #946 (aguarda o dono: regra 8). A chamada recebida já é gravada como recebida. Falta ligar o webhook do WhatsApp à fila de reprocessamento, para uma mensagem que falhe não se perder. 🔄 PR #946 não está aberta nem na `main`.
  - **A4-009** (médio 🟨) Contatos de WhatsApp criados sem telefone. Falta: Contatos que chegam pelo WhatsApp continuam sem telefone salvo. Trocar 'celular' por 'celular_pessoal' (ou outro valor válido) na função do parser e reprocessar a fila.
  - **EDGE-053** (alto 🟨 ↩️) evolution-webhook: ingestão não idempotente duplica interactions em retry. Falta: O reenvio comum da Evolution já não duplica conversas. Dois reenvios ao mesmo tempo ainda podem duplicar, porque falta a trava única no banco (migration que o dono precisa aprovar). Evidência: `supabase/functions/evolution-webhook/messages.ts:103-125`. 🔄 commit `4f82ce06` (2026-12-22) cita o item.
- **Escopo — fazer:**
  1. Conferir o que a PR #946 trazia (ela não está mais aberta em 25/12) e ligar o `evolution-webhook` à fila de reprocessamento.
  2. Criar por migration a trava única em `whatsapp_messages` para reenvios simultâneos (EDGE-053 consta como resolvido e reaberto — ver reconciliação).
  3. Na função do parser do histórico, trocar o tipo de telefone inválido `celular` por um valor aceito e reprocessar a fila, com aprovação (o schema pode ser usado por outro sistema).
- **Escopo — NÃO fazer:** não apagar mensagem nem interação; não alterar o schema `zapp_history` sem confirmar quem mais o usa.
- **Arquivos/objetos esperados:** `supabase/functions/evolution-webhook/`, `supabase/functions/evolution-webhook/messages.ts`, `supabase/migrations/20260409110143_zapp_history_39_smart_fallback_and_pii.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-190); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] teste novo: falha ao gravar mensagem → item na fila de reprocessamento, e o reprocesso grava
  - [ ] teste novo: dois reenvios simultâneos → 1 mensagem
  - [ ] `select count(*) from contacts where <origem whatsapp> and <sem telefone>` registrado antes e depois do reprocesso ⚠ confirmar colunas
  - [ ] versão das migrations presente em `supabase_migrations.schema_migrations`
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: EDGE-190, A4-009 → resolvido (E025)
  - [ ] Linha da E025 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `DROP INDEX` da trava única; restaurar a função anterior do parser.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E026 — Tarefas e alertas: erro visível, "Desfazer" oficial e tipos de alerta aceitos

- **Rastreio:** VEND-214, EDGE-114, BANC-083 · se reabertos na E002: VEND-023
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E027, E028, E029, E031 (+14 no CSV)
- **Objetivo de negócio:** falha ao buscar tarefas deixa de aparecer como "nenhuma tarefa", e alerta de automação deixa de ser recusado pelo banco.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **VEND-214** (médio 🟨) Fallback de RPC para table query (useTasks, useInteractions). Falta: Quando a busca de tarefas falha, a tela mostra 'nenhuma tarefa' em vez de avisar o erro; o Desfazer de tarefa continua sem a função oficial; e a documentação ainda promete um plano B em interações que não existe. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-114** (baixo 🟨) RPC reopen_task fora da allowlist do proxy. Falta: Reabrir uma tarefa funciona só depois de uma tentativa que falha. Falta liberar a função reopen_task no proxy. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-083** (alto 🟦) CORE-004: CHECK de alerts rejeita tipos gravados pelos produtores. Falta: Em PR aberta #955 (aguarda o dono: e migration). Varredura completa dos produtores em 22/12/2026: as edges (client-notifications, cs-health-recalc, template-success-notifications, lead-score-threshold-runner) e as funcoes do… 🔄 PR #955 já está na `main`. ⏳ PR aberta #1014 cita o item.
  - **VEND-023** (médio 🟨 ↩️) Reabrir tarefa / Desfazer (reopen_task fora da allowlist). Falta: O botão Desfazer de tarefa concluída nunca usa a função oficial do banco: é sempre recusado e cai num atalho que só troca o status. Falta liberar 'reopen_task' na lista de funções permitidas e tirar o atalho. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Reconfirmar BANC-083: a correção do tipo `automation` entrou na main pela PR #955 — conferir em produção se a migration foi aplicada e se o motor grava alerta.
  2. Liberar `reopen_task` na lista do `external-data` e tirar o atalho que só troca o status (VEND-023 consta como resolvido e reaberto na planilha — ver etapa de reconciliação).
  3. Em `useTasks` e `useOverdueTasks`, propagar o erro em vez de devolver lista vazia.
  4. Corrigir o documento que promete plano B em interações.
- **Escopo — NÃO fazer:** não manter fallback silencioso; não afrouxar o CHECK de alertas além do tipo já aprovado.
- **Arquivos/objetos esperados:** `supabase/functions/external-data/`, `src/hooks/useTasks.ts`, `supabase/functions/external-data/tables.ts`, `supabase/functions/_shared/automation-runner.ts`, `tests/rls/alerts_tipos_automacao.sql`, `src/hooks/useInteractions.ts` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-214, EDGE-114, BANC-083); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `select count(*) from alerts where type = 'automation' and created_at > <deploy da #955>` ≥ 0 e um disparo de teste do motor grava sem erro (consulta registrada)
  - [ ] `rg -n "reopen_task" supabase/functions/external-data/tables.ts` → presente
  - [ ] teste novo: erro na busca de tarefas → estado de erro na tela
  - [ ] em produção: concluir e desfazer uma tarefa de teste usa a função oficial (log sem tentativa recusada)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: VEND-214, EDGE-114, BANC-083 → resolvido (E026)
  - [ ] Linha da E026 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E027 — Consultas com coluna errada que escondem o erro

- **Rastreio:** BANC-121, VEND-025, BANC-141, BANC-098
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E028, E029, E030 (+15 no CSV)
- **Objetivo de negócio:** cruzamento de interações, cadências do contato e lacunas de eventos mostram dado real ou erro visível, e a auditoria de leitura para de gravar uma linha por página.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-121** (médio 🟨) E-C02/E-C03: heatmap de atividade inbound (tipo/occurred_at incompatíveis). Falta: O mapa de atividade recebida já lê a coluna certa. O cruzamento de interações ainda esconde erro e usa uma coluna que pode não existir.
  - **VEND-025** (médio 🟨) Heatmap inbound, cross-reference, duplicatas de empresa e cadências do contato com colunas erradas… Falta: Duas das quatro consultas foram corrigidas. O cruzamento de interações e a lista de cadências do contato ainda usam colunas erradas e podem ficar vazios ou quebrar.
  - **BANC-141** (baixo 🟨) get_contact_life_event_gaps devolve 2 linhas literais. Falta: A ficha mostra sempre as mesmas 2 'lacunas'. Falta uma regra real ou um aviso na tela de que é uma checagem básica.
  - **BANC-098** (baixo 🟨) Auditoria de leitura grava em activities a cada página consultada. Falta: Cada página de lista consultada ainda grava uma linha de auditoria. Falta auditar só a abertura de um registro individual ou deduplicar por sessão. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Em `src/hooks/useCrossReference.ts`, usar a coluna de data que existe e tratar o `error`.
  2. Corrigir as colunas de `useCadenceEnrollments`.
  3. Trocar as 2 linhas fixas de `get_contact_life_event_gaps` por regra real ou avisar na tela que é checagem básica.
  4. Em `src/lib/externalData.ts`, auditar só a abertura de registro individual (ou deduplicar por sessão).
- **Escopo — NÃO fazer:** não alterar outras consultas dos mesmos hooks.
- **Arquivos/objetos esperados:** `src/hooks/useCrossReference.ts`, `src/hooks/useCadenceEnrollments.ts`, `src/lib/externalData.ts`, `src/hooks/useInboundActivityHeatmap.ts`, `src/hooks/useContactBehavior.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-098); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "occurred_at" src/hooks/useCrossReference.ts` → 0
  - [ ] em produção, ficha de contato com interações: cruzamento e cadências carregam sem erro 4xx (ids dos requests)
  - [ ] query `select count(*) from activities where created_at > now() - interval '1 hour' and type ilike '%access%'` após navegar 5 páginas de lista → não cresce por página ⚠ confirmar o tipo gravado
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: BANC-121, VEND-025, BANC-141, BANC-098 → resolvido (E027)
  - [ ] Linha da E027 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E028 — Snapshot de previsão: paginar, checar erro e barrar número inválido

- **Rastreio:** EDGE-065, VEND-124
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E029, E030 (+16 no CSV)
- **Objetivo de negócio:** o histórico de previsão de vendas não sai cortado nem com valor inválido sem ninguém saber.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-065** (médio 🟨) lead-score-cron e forecast-snapshot-cron: teto silencioso, paginação e NaN. Falta: O snapshot de forecast pode sair truncado ou com valores inválidos sem avisar. Falta paginar, checar os erros e tratar valor vazio.
  - **VEND-124** (médio 🟨) EF-12b: forecast-snapshot-cron gera NaN e um throw aborta os períodos restantes. Falta: Um erro ou valor inválido pode gerar snapshot com NaN ou passar em silêncio. Falta checar os erros e validar os números.
- **Escopo — fazer:**
  1. Em `forecast-snapshot-cron`, paginar a leitura de `deal_forecasts`, checar `error` em toda consulta e no upsert, e usar `Number.isFinite` nas somas.
  2. Fazer um período com erro não abortar os demais e registrar a falha.
  3. Aplicar a mesma paginação em `lead-score-cron`.
- **Escopo — NÃO fazer:** não mudar a fórmula da previsão.
- **Arquivos/objetos esperados:** `supabase/functions/forecast-snapshot-cron/`, `supabase/functions/lead-score-cron/`, `supabase/functions/forecast-snapshot-cron/index.ts`.
- **Checklist de conclusão:**
  - [ ] teste novo com mais de 1.000 linhas simuladas → soma inclui todas
  - [ ] teste novo com valor vazio/texto → snapshot sem `NaN`
  - [ ] teste novo: erro na consulta de um período → os outros períodos são gravados e o erro é registrado
  - [ ] `rg -n "Number\(f\.forecasted_amount\)" supabase/functions/forecast-snapshot-cron/index.ts` → 0 linhas sem guarda
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-065, VEND-124 → resolvido (E028)
  - [ ] Linha da E028 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E029 — Painéis de saúde que mostram "zero" quando a medição falhou

- **Rastreio:** INFR-090, FNC-027, MARK-090
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E030 (+16 no CSV)
- **Objetivo de negócio:** "zero alertas" e "nenhum vendedor parado" só aparecem quando é verdade.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-090** (médio 🟨) system-health converte falha de consulta em zero alertas. Falta: Quando a consulta de alertas falhar, mostrar 'sem medição' em vez de 'zero alertas'.
  - **FNC-027** (baixo 🟨) Alerta vermelho 'vendedor com 0 e-mails nas últimas 24h' nunca dispara. Falta: O alerta de vendedor sem e-mails nunca aparece: partir da lista de vendedores e marcar zero para quem não enviou.
  - **MARK-090** (baixo ⚠️) get_email_pipeline_stats sem definição (email-pipeline-health cai no fallback). Falta: Falta conferir, no banco externo, se essa consulta de estatísticas de e-mail existe. Se não existir, o painel usa uma contagem simplificada. A saída é criar a consulta ou assumir a contagem simples.
- **Escopo — fazer:**
  1. Em `system-health`, tratar `error` da consulta de alertas e devolver "sem medição".
  2. Em `email-pipeline-health`, partir da lista de vendedores e marcar zero para quem não enviou nas 24h, para o alerta da tela de diagnóstico poder disparar.
  3. Conferir no banco externo se `get_email_pipeline_stats` existe; se não existir, assumir a contagem simples e dizer isso na tela.
- **Escopo — NÃO fazer:** não criar função no banco externo nesta etapa (se faltar, registrar e seguir com a contagem simples).
- **Arquivos/objetos esperados:** `supabase/functions/system-health/`, `supabase/functions/email-pipeline-health/`, `supabase/functions/system-health/index.ts`, `supabase/functions/email-pipeline-health/index.ts`, `src/pages/AdminEmailDiagnostics.tsx`.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (MARK-090): resultado + decisão de fluxo
  - [ ] teste novo: consulta de alertas com erro → resposta "sem medição", não 0
  - [ ] teste novo: vendedor sem envio aparece com `count = 0` em `by_seller`
  - [ ] resultado da conferência de `get_email_pipeline_stats` registrado (existe/não existe, somente leitura)
  - [ ] tela de diagnóstico de e-mail em produção mostra a origem da contagem (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: INFR-090, FNC-027, MARK-090 → resolvido (E029)
  - [ ] Linha da E029 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E030 — Reprocessar automação pelo painel volta a funcionar

- **Rastreio:** SEGU-196, SEGU-197
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E027, E028, E029, E031, E032, E033 (+10 no CSV)
- **Objetivo de negócio:** o botão "reprocessar" grava na fila e marca o log.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-196** (médio 🟨) RLS: crm_automation_logs sem policy de UPDATE (front faz UPDATE). Falta: O botão de reprocessar automação não consegue marcar o log. Criar a regra de UPDATE para o dono ou uma função de reprocessamento.
  - **SEGU-197** (médio 🟨) RLS: crm_automation_reprocess_queue sem policy de INSERT. Falta: O reprocessamento não entra na fila. Criar a regra de INSERT condicionada ao dono do log, ou uma função que faça as duas gravações juntas.
- **Escopo — fazer:**
  1. Criar uma função de reprocessamento que faz as duas gravações (ou as policies de UPDATE em `crm_automation_logs` e de INSERT em `crm_automation_reprocess_queue` condicionadas ao dono do log).
  2. Ajustar `src/components/crm/CRMAutomationAuditLog.tsx` se a opção for a função.
- **Escopo — NÃO fazer:** não abrir UPDATE amplo no log.
- **Arquivos/objetos esperados:** `src/components/crm/CRMAutomationAuditLog.tsx`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] teste em `tests/rls/`: dono do log reprocessa → ok; outro usuário → negado
  - [ ] em produção, clicar em reprocessar num log de teste → 1 linha na fila e log marcado (ids)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: SEGU-196, SEGU-197 → resolvido (E030)
  - [ ] Linha da E030 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** bloco de rollback remove a função/policies.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E031 — Fichas de contato e empresa: erro deixa de aparecer como "sem dados"

- **Rastreio:** FRON-160, VEND-154, FNC-018, FNC-019, IA_I-112, FRON-199 · se reabertos na E002: FNC-016, FNC-017
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+15 no CSV)
- **Objetivo de negócio:** quando a consulta falha, a ficha diz "erro, tentar de novo"; e nomes e valores fixos errados somem.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-160** (médio 🟨) Dados relacionais da empresa sem estado de erro. Falta: O erro já chega à tela, mas a ficha da empresa ainda mostra 'vazio' quando falha. Falta mostrar a mensagem de erro com botão de tentar de novo. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-154** (médio 🟨) Empresa: dados relacionais e views (7 tabelas company_\*) distinguindo erro de vazio. Falta: Falta a ficha da empresa mostrar 'erro, tentar de novo' em vez de 'sem dados' quando a consulta falha.
  - **FNC-018** (baixo 🟨) Contatos órfãos aparecem todos como 'Contato' (RPC devolve 'nome', widget lê full_name/first_name). Falta: Todos os contatos sem empresa aparecem como 'Contato'. Falta usar o campo nome que o banco devolve. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-019** (baixo 🟨) Convenções dos hooks de inteligência divergem do declarado (staleTime e janela de aniversários). Falta: Alinhar o documento com os hooks e mostrar erro de verdade em vez de lista vazia.
  - **IA_I-112** (médio 🟨) Auditoria de consistência de relacionamento com N+1 e sem paginação. Falta: A auditoria de relacionamento só olha 100 contatos, faz uma consulta por contato e não guarda resultado. Falta processar em lote, paginar e salvar o histórico.
  - **FRON-199** (baixo 🟨) Card 'Custo do Enriquecimento' com valor fixo. Falta: O card de custo do enriquecimento mostra sempre R\$ 0. Falta medir o custo real ou remover o card.
  - **FNC-016** (médio 🟨 ↩️) useContactIntelligence espera campos que a RPC não devolve; widget fica vazio e quebraria com DISC. Falta: O widget de inteligência do contato fica vazio e pode quebrar quando houver DISC. Falta alinhar o que a função do banco devolve com o que a tela espera.
  - **FNC-017** (médio 🟨 ↩️) useBestContactTime lê day_of_week/hour_of_day/success_rate, mas a RPC devolve… Falta: A recomendação de melhor horário para contato nunca aparece. Falta ler os campos que o banco devolve (best_day, best_hour, positive_rate).
- **Escopo — fazer:**
  1. Em `EmpresaDetalhe` e nos cartões de dados relacionais e views da empresa, mostrar estado de erro com botão de tentar de novo.
  2. No widget de contatos sem empresa, usar o campo `nome` devolvido pelo banco.
  3. Nos hooks de duplicados e aniversários, propagar o erro em vez de devolver lista vazia e alinhar o documento ao `staleTime` real.
  4. Na auditoria de relacionamento, processar em lote com paginação e guardar o resultado.
  5. No card "Custo do Enriquecimento", medir o custo real ou remover o card.
- **Escopo — NÃO fazer:** não esconder o erro com lista vazia; não criar tabela nova para o histórico da auditoria sem aprovação (usar exportação se não houver).
- **Arquivos/objetos esperados:** `src/pages/EmpresaDetalhe.tsx`, `src/hooks/useCompanyRelatedData.ts`, `src/hooks/useCompanyViews.ts`, `src/components/analytics/OrphanContactsWidget.tsx`, `src/hooks/useDuplicateContacts.ts`, `src/hooks/useBirthdayContacts.ts` (+7 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-160, FNC-018); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] testes novos: erro em `useCompanyRelatedData`/`useCompanyViews` → mensagem e botão na tela
  - [ ] `rg -n "full_name|first_name" src/components/analytics/OrphanContactsWidget.tsx` → 0 linhas
  - [ ] `rg -n "return \[\]" src/hooks/useDuplicateContacts.ts src/hooks/useBirthdayContacts.ts` → 0 retornos em `catch`
  - [ ] `rg -n "\.limit\(100\)" src/pages/CRMRelationshipAuditPage.tsx` → 0 linhas
  - [ ] `rg -n "R\$ 0" src/pages/Enrichment.tsx` → 0 valores fixos
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E031), um por linha
  - [ ] Linha da E031 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E032 — Funções que calculam e perdem o resultado por campo obrigatório faltando

- **Rastreio:** A2-012, EDGE-034, EDGE-035, EDGE-074 · se reabertos na E002: MARK-087
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+14 no CSV)
- **Objetivo de negócio:** nota de conta ABM, saúde de CS, aviso de dispositivo novo e cache de busca passam a ser salvos em vez de falhar calados.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A2-012** (médio 🟨) Gravações best-effort de edges falham por NOT NULL omitido. Falta: Aviso de dispositivo novo, cache da busca semântica e log de bloqueio de acesso continuam sem gravar. Falta preencher os campos obrigatórios.
  - **EDGE-034** (médio 🟨) abm-account-scorer: persistência falha em silêncio (upsert parcial). Falta: A nota das contas ABM não é salva. Falta trocar por update por id e criar o fluxo que cadastra as contas ABM. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-035** (médio 🟨) cs-health-recalc: upsert omite campos obrigatórios e não tem cron. Falta: O recálculo de saúde de CS falha ao gravar. Falta trocar por update por id e popular as contas de CS. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-074** (baixo 🟦) enrich-contacts órfã (ligar a botão/cron ou remover). Falta: A função ganhou botão na tela de Enriquecimento. Falta trocar o upsert por update por id, para não criar ou sobrescrever contato por engano.
  - **MARK-087** (médio 🟨 ↩️) Status 'fechado' no abm-account-scorer sem enum. Falta: Negócio ganho/perdido infla o score de ABM como se estivesse aberto: ajuste de 1 linha.
- **Escopo — fazer:**
  1. Em `detect-new-device`, `semantic-search` e no log de bloqueio de acesso, preencher as colunas obrigatórias que hoje ficam de fora.
  2. Em `abm-account-scorer`, `cs-health-recalc` e `enrich-contacts`, trocar o upsert parcial por update por id e checar o erro devolvido (no enriquecimento, para não criar nem sobrescrever contato por engano).
  3. Registrar na PR que o cadastro inicial de contas ABM e de contas de CS (quem cria as linhas) não existe e fica para a etapa do módulo correspondente.
- **Escopo — NÃO fazer:** não criar fluxo de cadastro de contas ABM/CS nesta etapa; não afrouxar NOT NULL no banco.
- **Arquivos/objetos esperados:** `supabase/functions/detect-new-device/`, `supabase/functions/semantic-search/`, `supabase/functions/abm-account-scorer/`, `supabase/functions/cs-health-recalc/`, `supabase/functions/enrich-contacts/`, `supabase/functions/abm-account-scorer/index.ts` (+5 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-034, EDGE-035); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] para cada uma das 5 gravações: teste novo (ou execução real com usuário de teste) em que a linha aparece na tabela — consulta `select count(*)` antes e depois registrada
  - [ ] `rg -n "upsert" supabase/functions/abm-account-scorer/index.ts supabase/functions/cs-health-recalc/index.ts supabase/functions/enrich-contacts/index.ts` → 0 linhas
  - [ ] nenhuma das 5 chamadas ignora `error` (arquivo:linha citado na PR)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A2-012, EDGE-034, EDGE-035, EDGE-074 → resolvido (E032)
  - [ ] Linha da E032 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E033 — Botões de coleta social que dizem "coletado" e não gravam nada

- **Rastreio:** A3-003, EDGE-079
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+16 no CSV)
- **Objetivo de negócio:** o vendedor deixa de ver "dados coletados do site" quando nada foi salvo, e as sugestões de oferta por interesse voltam a ser geradas.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A3-003** (médio 🟨) sync-social-interests não consegue chamar generate-offer-suggestions (401 + 429). Falta: As sugestões de oferta a partir de interesses sociais continuam falhando. Falta autenticar a chamada interna e não aplicar o limite por IP a ela. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-079** (médio 🟨) firecrawl-scrape listada como órfã. Falta: O botão diz que coletou dados do site, mas nada é salvo nem mostrado. Falta gravar o resultado no contato/empresa ou exibi-lo. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Em `sync-social-interests`, enviar o cabeçalho interno aceito na chamada a `generate-offer-suggestions` e, nesta, autenticar antes de aplicar o limite por IP.
  2. Em `firecrawl-scrape`, gravar o resultado no contato/empresa ou devolver o conteúdo para a tela exibir, e ajustar a mensagem de `useEdgeFunctionActions` para refletir o que realmente aconteceu.
- **Escopo — NÃO fazer:** não mudar o limite por IP para chamadas de fora; não alterar o texto dos prompts.
- **Arquivos/objetos esperados:** `supabase/functions/sync-social-interests/`, `supabase/functions/generate-offer-suggestions/`, `supabase/functions/firecrawl-scrape/`, `src/hooks/useEdgeFunctionActions.ts`, `supabase/functions/firecrawl-scrape/index.ts`, `supabase/functions/sync-social-interests/index.ts` (+1 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A3-003, EDGE-079); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste automatizado novo: chamada interna de `sync-social-interests` a `generate-offer-suggestions` devolve 200 (não 401/429)
  - [ ] `rg -n "insert|update|upsert" supabase/functions/firecrawl-scrape/index.ts` → ≥ 1 linha, ou a resposta é exibida na tela (arquivo:linha citado na PR)
  - [ ] em produção, clique no botão de coleta num contato de teste → dado aparece gravado/exibido (print ou consulta registrada)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A3-003, EDGE-079 → resolvido (E033)
  - [ ] Linha da E033 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E034 — Otimização de territórios: chamada certa, erro visível e recomendação gravada

- **Rastreio:** A2-010, EDGE-134
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+16 no CSV)
- **Objetivo de negócio:** a tela de territórios deixa de mostrar "vazio" quando houve erro e passa a guardar a recomendação.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A2-010** (médio 🟨) territory-optimization chama `get_territory_performance` sem o parâmetro obrigatório. Falta: A otimização de territórios falha nesse trecho. Falta chamar a função por território. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-134** (médio 🟨) territory-optimization usa service role EXTERNAL e erro vira EMPTY. Falta: O erro vira tela vazia e a recomendação não é salva. Falta usar o acesso do próprio usuário, mostrar o erro e gravar a recomendação. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Em `territory-optimization`, chamar `get_territory_performance` por território (parâmetro obrigatório `p_territory_id`).
  2. Trocar o acesso de serviço pelo acesso do próprio usuário onde a regra permite.
  3. Gravar a recomendação gerada.
  4. Em `useTerritoryOptimization`, mostrar o erro em vez de devolver o estado vazio.
- **Escopo — NÃO fazer:** não alterar a função SQL `get_territory_performance`; não mudar o cálculo da recomendação.
- **Arquivos/objetos esperados:** `supabase/functions/territory-optimization/`, `src/hooks/useTerritoryOptimization.ts`, `supabase/functions/territory-optimization/index.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A2-010, EDGE-134); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "get_territory_performance" supabase/functions/territory-optimization/index.ts` → chamada com `p_territory_id`
  - [ ] `rg -n "EXTERNAL_SUPABASE_SERVICE_ROLE_KEY" supabase/functions/territory-optimization/index.ts` → 0 linhas, ou justificativa citada na PR
  - [ ] teste de hook novo: erro da função → estado de erro (não `EMPTY`)
  - [ ] em produção, rodar a otimização com usuário de teste → recomendação gravada (id registrado)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A2-010, EDGE-134 → resolvido (E034)
  - [ ] Linha da E034 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E035 — Copywriting: análise simulada e histórico com números inventados

- **Rastreio:** IA_I-067, IA_I-097, FRON-336, FRON-331
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+16 no CSV)
- **Objetivo de negócio:** a tela de copywriting para de mostrar números fixos de 2024 como se fossem do usuário e passa a usar o nome e o perfil reais do contato.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **IA_I-067** (baixo 🟨) Copywriting Enterprise com IA (CopyAnalyzer mock, abas IA não ligadas, histórico estático). Falta: A aba de histórico agora mostra números inventados (de 2024) como se fossem reais, e a análise de texto continua simulada. É preciso ligar a IA de verdade ou marcar tudo como exemplo ou heurística, e tirar ou alimentar o…
  - **IA_I-097** (médio 🟦) Gerador de scripts de vendas com IA por perfil. Falta: O gerador de scripts não usa o perfil completo do contato e mostra o nome 'Contato' em vez do nome real. Falta enviar o perfil para a IA e usar o nome verdadeiro.
  - **FRON-336** (baixo 🟨) Componente órfão PerformanceHistory.tsx. Falta: A aba Histórico de Performance do Copywriting agora aparece, mas com números inventados. Falta ler dados reais ou tirar a aba.
  - **FRON-331** (baixo 🟨) Status 'Ativo'/'Inativo' sem enum no banco. Falta: Ligar a aba a dados reais de desempenho dos textos ou tirar a aba. Hoje ela mostra números falsos.
- **Escopo — fazer:**
  1. Em `CopyAnalyzer`, ligar a análise à função de IA existente ou rotular como "heurística/exemplo".
  2. Em `PerformanceHistory`, alimentar com dado real ou retirar a aba.
  3. No gerador de scripts, enviar o perfil completo do contato e usar o nome verdadeiro em vez de "Contato".
- **Escopo — NÃO fazer:** não criar tabela nova de histórico nesta etapa; não manter número de exemplo sem rótulo.
- **Arquivos/objetos esperados:** `src/components/crm/copywriting/CopyAnalyzer.tsx`, `src/components/crm/copywriting/CopyAnalyzer.tsx` (PerformanceHistory foi removido), `src/pages/crm/CopywritingEnterprise.tsx`, `src/components/contact-detail/behavioral-tab/DiscSubTab.tsx`.
- **Checklist de conclusão:**
  - [ ] `rg -n "Mock analysis engine" src/components/crm/copywriting/CopyAnalyzer.tsx` → 0 linhas, ou rótulo visível de exemplo (print)
  - [ ] `rg -n "2024" src/components/crm/copywriting` → 0 dados fixos exibidos
  - [ ] `rg -n "firstName: 'Contato'" src/components/contact-detail` → 0 linhas
  - [ ] em produção, script gerado para um contato de teste traz o nome real (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: IA_I-067, IA_I-097, FRON-336, FRON-331 → resolvido (E035)
  - [ ] Linha da E035 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E036 — Perfil DISC: gravação deixa de ser recusada pelo banco

- **Rastreio:** IA_I-085, IA_I-130, IA_I-088, IA_I-087
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+16 no CSV)
- **Objetivo de negócio:** histórico, confiança e evolução do perfil DISC passam a existir — hoje toda gravação é recusada por um rótulo de origem inválido.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **IA_I-085** (médio 🟨) DISC: histórico disc_analysis_history. Falta: O histórico DISC já tem disparo automático, mas toda gravação é recusada pelo banco. Falta corrigir o rótulo de origem.
  - **IA_I-130** (médio 🟨) Framework DISC (perfil, radar, compatibilidade vendedor-cliente). Falta: O perfil DISC importado aparece, mas o histórico, a confiança e a evolução continuam vazios porque a gravação é recusada. Falta corrigir o rótulo de origem.
  - **IA_I-088** (médio 🟨) DISC: disc_communication_logs. Falta: O registro de comunicação adaptada ao DISC continua sem gravar. Falta chamá-lo no envio de mensagem e corrigir a falha do DISC antes dele.
  - **IA_I-087** (baixo 🟦) disc_profile_config não lida (estratégias DISC hardcoded em discAdvancedData.ts). Falta: A configuração DISC do banco já aparece num painel. Falta os outros componentes DISC lerem a mesma configuração, em vez do texto fixo no código. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Alinhar o rótulo de origem gravado por `disc-analyzer` e por `useDISCAnalysis` aos valores aceitos pela regra `chk_disc_source` (ou ampliar a regra por migration, com aprovação).
  2. Chamar `logCommunication` no envio de mensagem adaptada.
  3. Fazer os demais componentes DISC lerem `disc_profile_config` pelo hook que já existe, em vez do texto fixo.
- **Escopo — NÃO fazer:** não apagar histórico existente; não mudar o algoritmo de classificação.
- **Arquivos/objetos esperados:** `supabase/functions/disc-analyzer/`, `src/hooks/useDISCAnalysis.ts`, `src/hooks/useDISCCommunicationLogs.ts`, `src/hooks/useDiscProfileConfig.ts`, `src/components/analytics/DiscDashboardWidget.tsx`, `src/data/discAdvancedData.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (IA_I-087); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] consulta da definição de `chk_disc_source` registrada e o valor gravado pelo código está na lista
  - [ ] teste novo: análise DISC grava em `disc_analysis_history` e em `disc_communication_logs`
  - [ ] `rg -n "logCommunication\(" src/` → ≥ 1 chamador
  - [ ] `select count(*) from disc_analysis_history where created_at > <data do deploy>` > 0 depois de uma análise real
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: IA_I-085, IA_I-130, IA_I-088, IA_I-087 → resolvido (E036)
  - [ ] Linha da E036 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR; se houve migration da regra, restaurar a definição anterior.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E037 — Telas de inteligência que leem coluna ou estágio que não existe

- **Rastreio:** A2-008, IA_I-140, IA_I-145, BANC-091
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E028, E029, E030 (+15 no CSV)
- **Objetivo de negócio:** Visão 360, inteligência proativa e inteligência de objeções deixam de mostrar vazio ou rótulo errado por lerem campo inexistente.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A2-008** (médio 🟨) Visão 360 e Cross-Reference (Inteligência) usam colunas inexistentes. Falta: Na aba Inteligência, a busca de empresa/negócio e a visão 360 continuam lendo colunas que não existem. Trocar para nome_crm, titulo, valor, pipeline_stage e created_at/data_interacao.
  - **IA_I-140** (médio 🟨) Stages 'converted'/'engaged'/'new' sem enum (useProactiveIntelligence). Falta: A inteligência proativa mostra todos como 'Em desenvolvimento' e dispara alerta até para clientes. Falta usar os estágios reais.
  - **IA_I-145** (médio 🟨) Coluna inexistente updated_at em crm_objection_intelligence. Falta: Nada é gravado na inteligência de objeções e o card do dashboard fica vazio. Falta parar de gravar o campo inexistente e filtrar por contato. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-091** (médio ⬛) ai_recommendation_audit_logs_v2 com DDL e escritor. Falta: A tela de auditoria das recomendações de IA lê a tabela antiga. Falta apontar para a nova ou remover a antiga.
- **Escopo — fazer:**
  1. Em `useEntity360` e `useCrossReference`, trocar para as colunas reais (`nome_crm`, `titulo`, `valor`, `pipeline_stage`, data da interação).
  2. Em `useProactiveIntelligence`, usar os estágios reais pelo helper `isConvertedStage`.
  3. Em `objection-handler`, parar de gravar a coluna inexistente e, no painel, filtrar por contato.
  4. Apontar a tela de auditoria das recomendações de IA para a tabela v2 (ou remover a v1, com aprovação).
- **Escopo — NÃO fazer:** não criar coluna para "fazer caber"; não remover tabela sem aprovação registrada.
- **Arquivos/objetos esperados:** `src/hooks/useEntity360.ts`, `src/hooks/useCrossReference.ts`, `src/hooks/useProactiveIntelligence.ts`, `supabase/functions/objection-handler/`, `src/components/intelligence/Entity360Tab.tsx`, `src/domain/relationshipStages.ts` (+3 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (IA_I-145); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "'id, name, industry'|'id, title, stage, value'|occurred_at" src/hooks/useEntity360.ts src/hooks/useCrossReference.ts` → 0 linhas
  - [ ] `rg -n "'converted'|'engaged'" src/hooks/useProactiveIntelligence.ts` → 0 linhas
  - [ ] teste novo: `objection-handler` grava linha em `crm_objection_intelligence` no banco de teste
  - [ ] em produção: busca de empresa na aba Inteligência devolve resultado (print) e um cliente convertido não recebe alerta de "em desenvolvimento"
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A2-008, IA_I-140, IA_I-145, BANC-091 → resolvido (E037)
  - [ ] Linha da E037 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E038 — Erros e velocidade das telas medidos sem se perder nem poluir

- **Rastreio:** FRON-037, INFR-228, FRON-035, A4-006
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E027, E028, E029, E030 (+14 no CSV)
- **Objetivo de negócio:** o log de erros mostra erro de verdade, a velocidade é medida com todas as amostras e falha de envio não some.
- **Tipo:** código-front · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-037** (médio 🟨) Monitoramento de Web Vitals em produção (RUM). Falta: A medição de velocidade só registra os casos ruins e polui o log de erros. Falta um destino próprio com todas as amostras e um painel de p75.
  - **INFR-228** (médio 🟨) RUM de Web Vitals no pipeline de erros (/admin/error-logs). Falta: Guardar as medições de velocidade num lugar próprio (média por tela) e pôr filtro por origem no log de erros, para os avisos de velocidade não poluírem os erros reais.
  - **FRON-035** (baixo ❌) errorReporting não verifica response.ok e descarta as falhas de envio. Falta: Quando o envio do relatório de erro falhar, o sistema precisa perceber, tentar de novo algumas vezes ou ao menos avisar. Hoje os erros se perdem em silêncio. 🔄 arquivo citado mudou após a auditoria.
  - **A4-006** (baixo 🟨) 1.949 erros "Error querying external data" em 14 dias. Falta: O ambiente de desenvolvimento ainda suja o log de erros de produção. Bloquear a gravação quando rodar em localhost, e investigar o falso 'Admin role required' do external-data para um usuário admin.
- **Escopo — fazer:**
  1. Criar destino próprio para as amostras de Web Vitals (migration com RLS) e gravar todas, não só as ruins.
  2. Pôr filtro por origem em `/admin/error-logs`.
  3. Em `src/lib/errorReporting.ts`, checar `response.ok` e tentar de novo ou avisar.
  4. Em `src/lib/errorLogSink.ts`, não gravar em produção quando rodar em localhost/dev.
  5. Investigar o falso "Admin role required" da `external-data` e registrar a causa.
- **Escopo — NÃO fazer:** não contratar APM (é a etapa E161).
- **Arquivos/objetos esperados:** `src/lib/errorReporting.ts`, `src/lib/errorLogSink.ts`, `supabase/functions/external-data/`, `src/hooks/useWebVitals.ts`, `src/pages/admin/ErrorLogs.tsx`, `src/hooks/useErrorLogs.ts` (+1 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-035); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "captureError" src/hooks/useWebVitals.ts` → 0
  - [ ] `rg -n "response.ok" src/lib/errorReporting.ts` → ≥1
  - [ ] query em produção `select count(*) from error_logs where source = 'web-vitals' and created_at > <data do deploy>` → 0 ⚠ confirmar colunas
  - [ ] painel de p75 visível em produção (evidência)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FRON-037, INFR-228, FRON-035, A4-006 → resolvido (E038)
  - [ ] Linha da E038 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR; a tabela nova sai pela migration de rollback.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E039 — Proteções que a tela de Segurança diz ter e o servidor não aplica

- **Rastreio:** SEGU-066, SEGU-064, SEGU-179, SEGU-177 · se reabertos na E002: SEGU-063
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+15 no CSV)
- **Objetivo de negócio:** o painel "camadas ativas" só conta o que protege de verdade.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-066** (médio 🟨) Bloqueio de força bruta no login no servidor (login_attempts). Falta: A trava contra tentativa de senha em massa só existe no navegador. Fazer a trava no servidor ou registrar em ADR que vale o limite nativo do Supabase; decidir o que fazer com city_whitelist. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-064** (baixo 🟦) Detecção de novo dispositivo (detect-new-device + useDeviceDetection) integrada ao login com UI. Falta: Avisar de verdade o usuário quando entrar de um aparelho novo, respeitando a preferência 'notificar novo dispositivo'.
  - **SEGU-179** (médio 🟨) ipapi.co não inventariado (LGPD). Falta: Registrar o ipapi.co como operador de dados ou levar a consulta para uma edge. Hoje, com a CSP nova, a tela de restrição por IP não consegue descobrir o IP. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-177** (baixo 🟨) /seguranca '5/5 camadas' conta configurado, não efetivo. Falta: Contar só proteções realmente em funcionamento ou trocar o texto para 'configuradas'.
  - **SEGU-063** (médio 🟨 ↩️) Restrição por IP/geo-blocking (validate-access) com enforcement no servidor. Falta: O bloqueio por IP/país só acontece no navegador e deixa passar quando falha. Aplicar no servidor, bloquear em falha quando a regra estiver ligada e criar a tela do log de bloqueios.
- **Escopo — fazer:**
  1. Trava de tentativas de senha no servidor (ou ADR registrando que vale o limite nativo do Supabase) e destino de `city_whitelist`.
  2. `detect-new-device` avisa o usuário respeitando a preferência.
  3. Levar a consulta de IP para uma edge (hoje `ipapi.co` é chamado do navegador e a CSP bloqueia) e registrar o operador no inventário LGPD.
  4. `SecurityDashboard` conta só proteção efetiva ou troca o rótulo para "configuradas".
- **Escopo — NÃO fazer:** não reabrir a CSP para domínio externo.
- **Arquivos/objetos esperados:** `supabase/functions/detect-new-device/`, `src/components/security/SecurityDashboard.tsx`, `src/pages/Auth.tsx`, `src/hooks/useCityWhitelist.ts`, `src/hooks/useIPValidation.ts`, `src/components/security/IPRestrictionManager.tsx` (+4 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-066, SEGU-179); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "ipapi.co" src` → 0
  - [ ] em produção, `/seguranca` → rótulo coerente com as proteções efetivas (captura)
  - [ ] login de aparelho novo em produção → notificação recebida pelo usuário de teste (id)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-066, SEGU-064, SEGU-179, SEGU-177 → resolvido (E039)
  - [ ] Linha da E039 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e republicar.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E040 — Excluir pede confirmação e usa os diálogos do sistema

- **Rastreio:** A1-007, A1-013
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+15 no CSV)
- **Objetivo de negócio:** ninguém apaga passkey, IP liberado, campanha ou relatório com um clique por engano.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A1-007** (médio 🟨) Exclusão definitiva com um clique, sem confirmação, em ~25 lugares. Falta: Excluir ainda apaga com um clique, sem confirmar, em cerca de 25 lugares (inclusive passkey, IP e país). Falta um 'tem certeza?' ou desfazer.
  - **A1-013** (baixo 🟨) `confirm()`, `alert()` e `prompt()` nativos do navegador em 18 pontos. Falta: Várias telas ainda usam as janelinhas nativas do navegador. Falta trocar pelos diálogos do sistema.
- **Escopo — fazer:**
  1. Listar os cerca de 25 pontos de exclusão sem confirmação citados pela auditoria e aplicar o diálogo de confirmação do sistema (ou "desfazer") em todos.
  2. Trocar os `confirm()`, `alert()` e `prompt()` nativos pelos diálogos do sistema nos 18 pontos.
- **Escopo — NÃO fazer:** não ligar exclusão de interação (interações nunca são apagadas); não mudar o que cada exclusão apaga.
- **Arquivos/objetos esperados:** `src/pages/PlaybookDetail.tsx`, `src/pages/Documentos.tsx`, `src/pages/admin/ErrorLogs.tsx`, `src/components/vendas/SalesTasksPanel.tsx`, `src/components/filters/AdvancedFilters.tsx`, `src/components/contact-detail/data-tab/RelativeDialog.tsx`.
- **Checklist de conclusão:**
  - [ ] `rg -n "window\.(confirm|alert|prompt)\(|[^.\w](confirm|alert|prompt)\(" src/ --glob "*.tsx" --glob "!**/*.test.*"` → 0 linhas
  - [ ] tabela dos pontos de exclusão × diálogo aplicado (arquivo:linha) anexada, sem linha em branco
  - [ ] testes novos em 3 telas de segurança (passkey, IP, país): cancelar não apaga
  - [ ] em produção: excluir um item de teste pede confirmação (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A1-007, A1-013 → resolvido (E040)
  - [ ] Linha da E040 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E041 — Telas que escondem o erro ou mostram dado e promessa falsos

- **Rastreio:** A1-004, A1-006, FRON-167, IA_I-115, IA_I-043, FRON-273, FRON-072, FRON-333, FRON-267, FRON-327, FRON-277 · se reabertos na E002: A1-005, FRON-010
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+15 no CSV)
- **Objetivo de negócio:** o usuário deixa de ver "carregando" eterno, "nenhuma regra", gráfico vazio ou texto que promete o que o sistema não faz.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A1-004** (médio 🟨) RevOps fica em skeleton para sempre quando a RPC falha. Falta: Se a consulta falhar, a tela RevOps fica carregando para sempre. Falta mostrar a mensagem de erro e um botão 'Tentar novamente'. 🔄 commit `21d6fb55` (2026-12-22) cita o item.
  - **A1-006** (médio 🟨) Hooks convertem erro em lista vazia (telas de segurança dizem "nenhuma regra" quando falham). Falta: Telas de segurança ainda mostram 'nenhuma regra' quando a leitura falha. Falta mostrar o erro em vez de lista vazia.
  - **FRON-167** (médio 🟨) Tópicos e pendências da última interação com dado fictício. Falta: Na tela está certo; no PDF exportado ainda saem tópicos inventados. Falta usar os dados reais também no PDF.
  - **IA_I-115** (médio 🟨) 'Tópicos e Pendências' da última interação fixos. Falta: Na tela, os tópicos já são reais. No PDF exportado, os tópicos continuam inventados. Falta usar os dados reais também no PDF.
  - **IA_I-043** (médio 🟨) Analytics aba Neuro ('Balanço Neural Médio', radar, timeline, heatmap) sem dados reais. Falta: Os gráficos 'Balanço Neural Médio' e a linha do tempo da aba Neuro aparecem sempre vazios. Falta alimentá-los com o agregado da carteira ou tirá-los da tela.
  - **FRON-273** (baixo 🟨) Texto falso no Error Budget. Falta: Texto da tela de Error Budget promete atualização a cada 5 min, mas é de hora em hora: corrigir o texto.
  - **FRON-072** (médio 🟨) Promessas falsas no 'O que há de novo' (modo offline e tooltips em todas as métricas). Falta: O aviso de 'Novidades' ainda promete ajuda em todas as métricas, o que não existe. Falta reescrever ou remover esse item. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-333** (baixo 🟦) Código usa a coluna views_count, que não existe em knowledge_base_articles. Falta: Contar a visualização quando o artigo é aberto, para o número deixar de ser sempre zero.
  - **FRON-267** (baixo 🟨) /admin/field-mapping estático (pode divergir do real). Falta: A tela de mapeamento de campos é uma lista fixa que pode não bater com o banco. Falta gerar do schema real e cobrir contatos, negócios e interações.
  - **FRON-327** (médio ❌) Ocultar Voice AI quando o health está down. Falta: O botão de voz aparece mesmo quando o serviço de voz está fora do ar. Falta escondê-lo ou desabilitá-lo nesse caso. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-277** (baixo 🟨) Quick Action 'Limpar Cache' do admin. Falta: O botão 'Limpar Cache' já limpa de verdade; falta desregistrar o service worker para garantir versão nova.
  - **A1-005** (médio 🟨 ↩️) Widgets do Dashboard somem em silêncio quando dá erro. Falta: Quando um card do painel dá erro, ele some sem aviso. Falta mostrar um cartão de erro com 'Tentar de novo'. 🔄 commit `8d730638` (2026-12-22) cita o item.
  - **FRON-010** (médio 🟨 ↩️) Busca global (Ctrl+K): complemento vw_search_contacts falha em silêncio. Falta: O complemento de contatos da busca global (Ctrl+K) continua falhando em silêncio. Falta tirar o filtro inválido. 🔄 commit `8fe7d0d6` (2026-12-22) cita o item.
- **Escopo — fazer:**
  1. Em RevOps e nos hooks das telas de segurança (IPs permitidos, bloqueio por país, passkeys, contas do Workspace), mostrar erro com "Tentar novamente" em vez de esqueleto eterno ou lista vazia (A1-005, os cartões do painel, consta como resolvido e reaberto na planilha — ver reconciliação).
  2. No PDF exportado dos próximos passos, usar os tópicos reais da interação em vez do texto fixo.
  3. Na aba Neuro do Analytics, alimentar o radar e a linha do tempo com o agregado da carteira ou tirá-los.
  4. Corrigir os textos: "atualizado a cada 5 min" do Error Budget e "tooltips em todas as métricas" das Novidades.
  5. Contar a visualização de artigo da base de conhecimento.
  6. Gerar a tela de mapeamento de campos a partir do schema real (ou avisar que é lista fixa).
  7. Esconder o botão de voz quando o serviço de voz está fora.
  8. Fazer o "Limpar Cache" do admin também desregistrar o service worker.
- **Escopo — NÃO fazer:** não criar número de exemplo; não remover a checagem de permissão das telas de segurança.
- **Arquivos/objetos esperados:** `src/components/dashboard/StrategicNextStepsCard.tsx`, `src/pages/Analytics.tsx`, `src/pages/admin/ErrorBudget.tsx`, `src/components/features/WhatsNewModal.tsx`, `src/components/layout/AppLayout.tsx`, `src/components/admin/AdminQuickActions.tsx` (+8 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A1-004, FRON-072, FRON-327); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] testes novos: erro na consulta → mensagem e botão em RevOps e nas 4 telas de segurança
  - [ ] `rg -n "Contexto de negócio|Próximos passos alinhados" src/components/dashboard/StrategicNextStepsCard.tsx` → 0 textos fixos no PDF
  - [ ] `rg -n "interactions=\{\[\]\}" src/pages/Analytics.tsx` → 0 linhas
  - [ ] `rg -n "a cada 5 min" src/pages/admin/ErrorBudget.tsx` e `rg -n "Tooltips em todas as métricas" src/components/features/WhatsNewModal.tsx` → 0 linhas
  - [ ] teste novo: abrir artigo incrementa a contagem
  - [ ] `rg -n "setVoiceMode\(true\)" src/components/layout/AppLayout.tsx` → condicionado à saúde do serviço
  - [ ] `rg -n "unregister" src/components/admin/AdminQuickActions.tsx` → ≥ 1 linha
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 11 itens do rastreio → resolvido (E041), um por linha
  - [ ] Linha da E041 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E042 — Rodízio de carteira: aprovação segura no servidor e chaves de liga e desliga pela tela

- **Rastreio:** VEND-231, VEND-230
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E026, E027, E028, E029, E031, E032 (+11 no CSV)
- **Objetivo de negócio:** a aprovação da distribuição de carteira deixa de ser um update feito pelo navegador, sem papel, sem trava e sem registro.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **VEND-231** (médio 🟨) Rodízio: aprovação de staging aplicada no client sem RPC atômica. Falta: A aprovação da distribuição é feita pelo navegador, sem registro nem trava. Falta uma função no banco que aprove com papel, auditoria e trava. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-230** (médio ❌) Rodízio: config_regras_negocio e kill switches somente leitura na UI. Falta: As chaves que ligam e desligam o rodízio só mudam direto no banco. Falta uma tela de edição, só para admin, com auditoria.
- **Escopo — fazer:**
  1. Criar a função no banco que aprova a distribuição conferindo papel, com trava e auditoria, e trocar o update direto de `useRodizioOndas` por ela.
  2. Revogar o update direto na tabela de staging para usuário comum.
  3. Criar a tela só para admin que edita `config_regras_negocio` (chaves do rodízio) por função auditada.
- **Escopo — NÃO fazer:** não mudar a regra de distribuição; não liberar a edição das chaves a não admin.
- **Arquivos/objetos esperados:** `src/hooks/useRodizioOndas.ts`, `src/hooks/useRodizioEquipe.ts`, `src/hooks/useRodizioLiberado.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-231); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "\.update\(\{ *status" src/hooks/useRodizioOndas.ts` → 0 linhas
  - [ ] teste de RLS novo: usuário comum não aprova nem altera staging; admin aprova e fica linha de auditoria
  - [ ] teste novo: duas aprovações simultâneas → só uma vence
  - [ ] em produção: alterar uma chave pela tela gera registro de auditoria (consulta registrada)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: VEND-231, VEND-230 → resolvido (E042)
  - [ ] Linha da E042 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** restaurar o grant anterior e reverter a migration.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E043 — Negócio não pula estágio e o estágio tem valor válido

- **Rastreio:** VEND-128, BANC-128, A4-017
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E026, E027, E028, E029, E031, E032 (+11 no CSV)
- **Objetivo de negócio:** o funil mostra a posição real dos negócios e o forecast deixa de somar estágio inexistente.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D12 — Transições válidas entre estágios do negócio. Sem resposta: B (só validar valores, sem travar pulo).
- **Contexto mínimo (da auditoria):**
  - **VEND-128** (alto ⛔) Trigger deals:tr_validate_deal_stage_transition ausente. Falta: Um negócio pode pular para qualquer estágio. Falta validar a regra e recriar o gatilho com aval do dono.
  - **BANC-128** (médio ⛔) G27: funções de trigger sem CREATE TRIGGER no repo. Falta: O funil de negócios aceita qualquer mudança de estágio. Falta fazer o inventário dos triggers órfãos e decidir, com aval, o que recriar ou apagar.
  - **A4-017** (médio ❌) `deals.pipeline_stage` é texto livre. Falta: O estágio do negócio aceita qualquer texto. Falta trocar por uma referência à tabela de estágios ou por uma lista fixa de valores.
- **Escopo — fazer:**
  1. Listar em produção os valores distintos de `deals.pipeline_stage` e os gatilhos de `deals` (somente leitura).
  2. Levar ao dono as transições válidas (decisão D12).
  3. Migration: recriar a validação de transição e trocar o texto livre por referência à tabela de estágios ou CHECK de valores.
  4. Inventariar as funções de gatilho sem `CREATE TRIGGER` e decidir recriar ou apagar.
- **Escopo — NÃO fazer:** não alterar negócios existentes sem o backup do estado anterior; não mudar a tela do Kanban.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D12 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select pipeline_stage, count(*) from deals group by 1` → só valores da lista válida
  - [ ] teste SQL em `supabase/tests/`: transição inválida → erro; válida → ok, verde no CI
  - [ ] query `select tgname from pg_trigger where tgrelid='public.deals'::regclass and not tgisinternal` → inclui a validação de transição
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: VEND-128, BANC-128, A4-017 → resolvido (E043)
  - [ ] Linha da E043 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** drop do gatilho e do CHECK (rollback comentado); valores originais restaurados do backup registrado.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E044 — Ferramentas de PNL que analisam um contato fictício ou mostram número ilustrativo como real

- **Rastreio:** IA_I-093, IA_I-094, IA_I-042, IA_I-017, NOVO-04, IA_I-075
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+15 no CSV)
- **Objetivo de negócio:** o vendedor não toma decisão em cima de análise de um contato de mentira nem de número de exemplo.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D13 — Nota de "maestria em PNL". Sem resposta: A (tirar o card).
- **Contexto mínimo (da auditoria):**
  - **IA_I-093** (médio 🟨) PNL: Rapport (4 componentes). Falta: O coach de rapport e o detector de incongruência continuam analisando um contato de mentira. Falta ligá-los ao contato selecionado.
  - **IA_I-094** (baixo 🟦) PNL: Estratégias de decisão (4 componentes). Falta: Passar o contato real para as ferramentas de resultado bem-formado e de níveis de abstração (chunking) e, se o histórico for necessário, salvá-lo no banco.
  - **IA_I-042** (baixo 🟦) /nlp-analytics majoritariamente estático: separar métricas medidas de ilustrativas. Falta: Marcar na tela de Análise PNL o que é número real e o que é só ilustração, e alimentar ou remover os cards sem dado.
  - **IA_I-017** (baixo ❓) Score de Maestria PNL real (NLPMasteryScore). Falta: O dono decide como calcular a nota de maestria em PNL ou manda tirar o card da tela.
  - **NOVO-04** (baixo 🟦) Cerca de 30 textos educativos de neuromarketing prontos e não exibidos. Falta: Mostrar esses textos como dica nas telas de neuromarketing (ou descartá-los por decisão). 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-075** (médio 🟦) Gatilhos/Trigger Bundles: pasta src/components/triggers e componentes (ClientTriggerPanel… Falta: O uso de gatilhos mentais só é registrado num dos pontos da tela. Falta registrar também nos outros.
- **Escopo — fazer:**
  1. Em `src/pages/Analytics.tsx`, passar o contato selecionado para o coach de rapport, o detector de incongruência, o construtor de resultado e o navegador de níveis (ou tirar esses blocos da página e deixá-los só onde há contato).
  2. Em `/nlp-analytics`, rotular o que é ilustrativo e remover ou alimentar os cards sem dado.
  3. Aplicar a decisão D13: metodologia da nota ou retirada do card.
  4. Exibir os textos educativos de neuromarketing como dica (ou registrar o descarte).
  5. Registrar o uso de gatilho nos demais pontos da tela.
- **Escopo — NÃO fazer:** não inventar metodologia de nota; não persistir nada novo no banco nesta etapa.
- **Arquivos/objetos esperados:** `src/pages/Analytics.tsx`, `src/pages/NLPAnalytics.tsx`, `docs/COMPLETE_SYSTEM_ANALYSIS.md`, `src/components/nlp/NLPMasteryScore.tsx`, `src/components/neuromarketing/NeuroTooltipSystem.tsx`, `src/data/neuromarketingData.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (NOVO-04); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D13 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `rg -n "<RapportRealtimeCoach />|<IncongruenceDetector />|<WellFormedOutcomeBuilder />|<ChunkingNavigator />" src/pages/Analytics.tsx` → 0 usos sem contato
  - [ ] `rg -n "DEMO_CONTACT" src/pages src/components/nlp` → só em testes/stories
  - [ ] `rg -n "ilustrativ" src/pages/NLPAnalytics.tsx` → ≥ 1 rótulo, ou cards removidos
  - [ ] decisão D13 aplicada (card com cálculo ou ausente)
  - [ ] `rg -n "createUsage\(" src/components/triggers` → ≥ 1 chamada
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E044), um por linha
  - [ ] Linha da E044 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E045 — Chaves de liga/desliga (feature flags) que governam de verdade

- **Rastreio:** BANC-156, FRON-263, INFR-075, SEGU-027, FRON-264
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E026, E027, E028, E029, E031, E032 (+11 no CSV)
- **Objetivo de negócio:** a tela Deal Rooms não aparece como desativada por falta de cadastro, e o dono consegue desligar uma área sem deploy.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D14 — Quais áreas têm chave de liga e desliga. Sem resposta: só a correção da linha `deal_rooms` é feita.
- **Contexto mínimo (da auditoria):**
  - **BANC-156** (médio 🟦) Tabela feature_flags em produção. Falta: A PR #687 (claude, fechada sem merge) teve o kill switch incorporado (_shared/integration-flags.ts + usos em firecrawl-scrape/enrichlayer-linkedin na main). Hoje só Deal Rooms e o dual-write usam flag. Faltam criar as flags reais… 🔄 PR #687 não está aberta nem na `main`.
  - **FRON-263** (médio 🟦) Feature flags sem seed e sem consumidor (não governam features). Falta: A PR #687 (claude, fechada sem merge) teve o kill switch incorporado (_shared/integration-flags.ts + usos em firecrawl-scrape/enrichlayer-linkedin na main). Criar as flags das áreas beta (Deal Rooms, Conversation Intelligence… 🔄 PR #687 não está aberta nem na `main`.
  - **INFR-075** (médio 🟦) Feature flags sem consumidor / kill switch via flags e RUNBOOK. Falta: A PR #687 (claude, fechada sem merge) teve o kill switch incorporado (_shared/integration-flags.ts + usos em firecrawl-scrape/enrichlayer-linkedin na main). Criar as flags no banco e fazer o servidor também respeitar o… 🔄 PR #687 não está aberta nem na `main`.
  - **SEGU-027** (médio 🟦) Feature flags: consumidores, seed e gating por papel (coluna roles[]). Falta: A PR #687 (claude, fechada sem merge) teve o kill switch incorporado (_shared/integration-flags.ts + usos em firecrawl-scrape/enrichlayer-linkedin na main). Papel por flag já funciona. Faltam as flags das outras áreas beta e o… 🔄 PR #687 não está aberta nem na `main`.
  - **FRON-264** (baixo ❌) Flags por ambiente. Falta: Hoje uma flag vale igual em produção e em preview. Falta a dimensão de ambiente, que depende das flags estarem em uso (BANC-156/FRON-263). 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Conferir em produção se existe a linha `deal_rooms` em `feature_flags` (sem ela a auditoria diverge: uma evidência diz "visível", outra "desativada").
  2. Migration de seed das flags das áreas beta escolhidas na decisão D14.
  3. Usar a flag nas telas de Conversation Intelligence e Forecasting.
  4. Fazer as edges respeitarem o desligamento.
  5. Coluna de ambiente só se a decisão pedir.
- **Escopo — NÃO fazer:** não desligar área em produção sem a decisão.
- **Arquivos/objetos esperados:** `src/pages/DealRooms.tsx`, `supabase/functions/dual-write-proxy/index.ts`, `src/hooks/useFeatureFlag.ts`, `supabase/migrations/20261204003000_seed_flag_killswitch_dual_write.sql`, `docs/RUNBOOK.md`, `src/integrations/supabase/types.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-156, FRON-263, INFR-075, SEGU-027, FRON-264); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D14 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select name, enabled from feature_flags order by name` → inclui `deal_rooms` e as flags decididas
  - [ ] `rg -l "useFeatureFlag\(" src/pages | wc -l` → ≥ 3
  - [ ] em produção, `/deal-rooms` abre para o papel permitido (evidência)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E045), um por linha
  - [ ] Linha da E045 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `delete from feature_flags where name in (...)` das linhas semeadas (rollback comentado) e reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E046 — Score de fechamento: uma regra de probabilidade só

- **Rastreio:** NOVO-02, VEND-170
- **Onda / ordem:** Onda 2 · depois de E001 e E002 · paralelizável com E024, E025, E026, E027, E028, E029 (+16 no CSV)
- **Objetivo de negócio:** a mesma negociação mostra a mesma probabilidade em todas as telas.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D15 — Uma faixa de probabilidade para o score de fechamento. Sem resposta: as três continuam e a mesma negociação aparece com probabilidades diferentes.
- **Contexto mínimo (da auditoria):**
  - **NOVO-02** (médio 🟨) Score de fechamento com três regras de probabilidade diferentes. Falta: A mesma negociação pode aparecer com probabilidade diferente conforme a tela. Falta o dono escolher uma regra e o sistema usar só ela. 🔄 caminho citado não existe mais.
  - **VEND-170** (baixo ⬛) src/domain fora do fluxo de IA (8 arquivos sem uso). Falta: Ainda sobra o closingScore.ts sem uso real. Falta removê-lo ou ligá-lo ao fluxo. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de órfãos agora aponta 12 arquivos sem uso, todos de tipos.]. 🔄 PR #788 já está na `main`.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D15 (qual das três faixas vale: 75/55/35, 70/45/20 ou 80/60/40).
  2. Centralizar a faixa escolhida num ponto e fazer o ranking, o domínio e a função do banco usarem a mesma (a função do banco por migration, com aprovação).
  3. Remover ou ligar `closingScore` do domínio, hoje só importado por teste.
- **Escopo — NÃO fazer:** não escolher a faixa pelo dono; não mudar o cálculo do score, só a faixa de probabilidade.
- **Arquivos/objetos esperados:** `src/hooks/useClosingScoreRanking.ts`; ausentes no HEAD (⚠️ confirmar na execução): `src·domain·closingScore.ts`, `src·domain·dealState.ts`, `src·lib·__tests__·closing-score-logic.test.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (NOVO-02, VEND-170); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D15 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D15 registrada
  - [ ] `rg -n "getScoreProbability" src/` → 1 definição, usada por todas as telas
  - [ ] teste novo: um mesmo score devolve a mesma probabilidade no front e na função `calculate_closing_score`
  - [ ] em produção, um negócio de teste mostra a mesma probabilidade no ranking e na ficha (prints)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: NOVO-02, VEND-170 → resolvido (E046)
  - [ ] Linha da E046 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a migration da função e a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E047 — Verificação da onda 2: o que foi entregue funciona em produção

- **Rastreio:** os 85 itens das etapas E024–E046 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 2 · depois de E024–E046 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que a tela para de mostrar número falso, vazio no lugar de erro, ou de perder o que foi gravado.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E024–E046; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E024–E046 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir a onda 3 / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E047)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 3 — Rotinas e integrações que deveriam rodar

_Objetivo: e-mail, WhatsApp, cadências, automações e rotinas agendadas passam a acontecer (ou saem, por decisão)._

#### E048 — Agendar ou remover as rotinas de servidor que ficaram sem horário

- **Rastreio:** EDGE-008, EDGE-009, IA_I-066
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E052, E053, E054, E055, E056, E057 (+5 no CSV)
- **Objetivo de negócio:** rotinas que deveriam rodar sozinhas (comportamentais, sincronizações, SMS, detector de anomalias de conexão) passam a rodar ou são retiradas.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-008** (alto 🟦) Agendar as edges que continuam sem job (comportamentais, sync, SMS, social-events… Falta: Cinco rotinas automáticas continuam sem agendamento: agendar ou decidir remover cada uma.
  - **EDGE-009** (médio 🟦) Detector de anomalias de Conexões (connection-anomaly-detector): agendar e ligar à tela. Falta: O detector de falhas nas conexões só roda quando alguém clica. Falta agendar e provar que grava as anomalias.
  - **IA_I-066** (médio ⛔) Detector de anomalias de Conexões (connection-anomaly-detector) sem cron diário. Falta: O detector de anomalias de conexões só roda quando alguém aperta o botão. Falta agendar uma execução diária.
- **Escopo — fazer:**
  1. Listar as rotinas sem agendamento citadas pela auditoria e conferir em produção (`cron.job`) quais continuam sem job.
  2. Para cada uma, propor ao dono na PR: agendar (com horário) ou remover.
  3. Abrir uma migration com os `cron.schedule` aprovados, usando o cabeçalho de cron padrão, incluindo `connection-anomaly-detector` diário.
  4. Provar que o detector grava anomalias após a primeira rodada.
- **Escopo — NÃO fazer:** não agendar `social-events-detector` (etapa E060); não criar job para rotina que o dono mandou remover.
- **Arquivos/objetos esperados:** `supabase/functions/connection-anomaly-detector/`, `supabase/migrations/20261111210500_agenda_edge_functions_cron.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] tabela rotina × decisão × horário anexada à PR
  - [ ] `select jobname from cron.job where jobname in (<nomes aprovados>)` → todas presentes
  - [ ] `select count(*) from cron.job_run_details where jobname = '<job do detector>' and status = 'succeeded'` ≥ 1
  - [ ] versão da migration presente em `supabase_migrations.schema_migrations`
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: EDGE-008, EDGE-009, IA_I-066 → resolvido (E048)
  - [ ] Linha da E048 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `select cron.unschedule('<jobname>')` para cada job criado.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E049 — Disponibilidade medida sozinha e alerta de orçamento de erro

- **Rastreio:** INFR-151, INFR-196, EDGE-167, INFR-152, INFR-118, INFR-153, BANC-102, BANC-103
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E052, E053, E054, E055, E057, E059 (+2 no CSV)
- **Objetivo de negócio:** o número de disponibilidade passa a ser confiável e alguém é avisado quando o serviço degrada.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-151** (alto 🟦) SLO 99,5% medido continuamente (cron de 5 min de system-health, sem viés de heartbeat). Falta: Agendar a checagem de saúde a cada 5 minutos e tirar do cálculo os registros que não são checagem real, para o número de disponibilidade ser confiável.
  - **INFR-196** (médio 🟦) Crons de observabilidade (14 jobs). Falta: Agendar a limpeza dos registros de saúde com mais de 60 dias.
  - **EDGE-167** (médio 🟦) Alertas error_budget_50/75/100 pela edge error-budget. Falta: Os alertas de orçamento de erro só disparam se alguém abrir a página. Falta agendar a verificação.
  - **INFR-152** (médio 🟦) Alertas de error budget 50/75/100% agendados e com canal. Falta: Rodar o cálculo do orçamento de erro sozinho e mandar o alerta para um canal que alguém leia.
  - **INFR-118** (médio 🟦) Alertas automáticos para health checks de dependências. Falta: Avisar alguém automaticamente quando um serviço do qual o sistema depende cair ou ficar lento.
  - **INFR-153** (médio ❌) Política de freeze de deploy por error budget. Falta: Travar publicações não urgentes quando o orçamento de erro passar de 80%, depois de corrigir a medição. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-102** (baixo ❌) Agendar cleanup_old_health_snapshots. Falta: A limpeza automática dos snapshots de saúde não existe, e o manual diz que existe. Falta agendar ou corrigir o RUNBOOK. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-103** (baixo ❌) Comentário falso de cron de 5 min em migration. Falta: Corrigir o comentário da tabela de saúde ou criar a rotina de 5 em 5 minutos.
- **Escopo — fazer:**
  1. Migration com `cron.schedule` chamando `system-health` a cada 5 min e `error-budget` em intervalo fixo, com o segredo do Vault.
  2. Excluir do cálculo os registros que não são checagem real (heartbeat).
  3. Enviar os alertas 50/75/100% e de dependência degradada para um canal lido (notificação no sino/e-mail).
  4. Agendar a limpeza dos registros de saúde com mais de 60 dias (`cleanup_old_health_snapshots`, que o RUNBOOK diz existir e não existe) e corrigir o comentário da tabela que afirma "populado a cada 5 min".
  5. Registrar no RUNBOOK a política de congelar publicação acima de 80% só depois da medição corrigida.
- **Escopo — NÃO fazer:** não criar gate de deploy automático nesta etapa (INFR-153 fica como política escrita até a medição valer).
- **Arquivos/objetos esperados:** `supabase/functions/system-health/`, `supabase/functions/error-budget/`, `docs/RUNBOOK.md`, `supabase/migrations/20261203120500_retencao_lgpd_restaura_e_corrige_politicas.sql`, `supabase/migrations/20260420204951_1bd46e2e-bb94-4aeb-8d7f-5fb6cab85538.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-153, BANC-102); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select jobname, schedule from cron.job where command ilike '%system-health%' or command ilike '%error-budget%'` → 2 linhas
  - [ ] query `select count(*) from system_health_snapshots where created_at > now() - interval '1 hour'` → ≥ 10 ⚠ confirmar nome da coluna de data na execução
  - [ ] alerta de teste de orçamento de erro entregue no canal definido (id)
  - [ ] `select jobname from cron.job where command ilike '%cleanup_old_health_snapshots%'` → 1 linha e `docs/RUNBOOK.md` descreve o job com o nome real
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E049), um por linha
  - [ ] Linha da E049 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` dos jobs criados (bloco de rollback da migration).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E050 — Cadências do CRM e reprocessamento de automação: criar quem executa

- **Rastreio:** VEND-195, MARK-081, MARK-079, VEND-151, BANC-123, MARK-080
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E052, E053, E054, E055, E056, E057 (+5 no CSV)
- **Objetivo de negócio:** a regra de cadência salva na tela passa a acontecer, e o botão "reprocessar" deixa de travar o item para sempre.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **VEND-195** (alto ❌) Cadências CRM sem executor (crm_cadence_rules). Falta: A tela de cadências do CRM salva regras que nada executa: falta o executor agendado. Evidência: `src/components/crm/CadenceRulesConfig.tsx`.
  - **MARK-081** (médio ❌) MKT-046: cadências CRM (crm_cadence_rules) sem consumidor. Falta: Mesmo de VEND-195: falta quem execute as cadências do CRM.
  - **MARK-079** (médio ❌) MKT-023: reprocessar automação de CRM sem worker. Falta: O botão de reprocessar automação deixa o item preso para sempre: falta o robô que reexecuta.
  - **VEND-151** (médio 🟨) Log de auditoria de automações CRM (CRMAutomationAuditLog). Falta: Mesmo de MARK-079: criar o robô que reprocessa e atualiza o status.
  - **BANC-123** (médio 🟦) Worker da fila crm_automation_reprocess_queue. Falta: Automações que falham entram numa fila que ninguém reprocessa. Falta criar o processador agendado ou aposentar a fila e a tela.
  - **MARK-080** (baixo 🟨) Status 'reprocessing' de crm_automation_logs sem enum no banco/TS. Falta: Quem pede para reprocessar uma automação vê o item parado em 'reprocessando' para sempre, porque nada conclui o reprocesso. Falta o worker que leva o item para sucesso ou erro. Também é preciso conferir se o banco aceita esse…
- **Escopo — fazer:**
  1. Criar o executor que lê `crm_cadence_rules` e dispara as ações na hora certa, com registro de execução.
  2. Criar o worker que consome `crm_automation_reprocess_queue` e os itens em `reprocessing` do log de automações, levando cada um a sucesso ou erro (conferindo se o banco aceita o status).
  3. Agendar os dois por migration.
  4. Enquanto não houver executor publicado, a tela avisa que a regra ainda não roda.
- **Escopo — NÃO fazer:** não enviar mensagem a cliente real no teste; não mudar o formato das regras já salvas.
- **Arquivos/objetos esperados:** `src/components/crm/CadenceRulesConfig.tsx`, `src/components/crm/CRMAutomationAuditLog.tsx`, `supabase/migrations/20260720000017_add_status_check_constraints.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "crm_cadence_rules" supabase/functions` → ≥ 1 leitor
  - [ ] `rg -n "reprocessing" supabase/functions` → ≥ 1 consumidor
  - [ ] `select jobname from cron.job where jobname ilike '%cadence%' or jobname ilike '%reprocess%'` → 2 linhas
  - [ ] em produção: regra de teste executa e registra; item reprocessado sai de `reprocessing` (consultas registradas)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E050), um por linha
  - [ ] Linha da E050 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` dos dois jobs; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E051 — Agendamentos do banco: criar os que faltam e remover os que chamam função inexistente

- **Rastreio:** BANC-013, EDGE-145, VEND-253, IA_I-150, IA_I-151, IA_I-152, IA_I-153, IA_I-154 · se reabertos na E002: BANC-021
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E052, E053, E054, E055, E056, E057 (+5 no CSV)
- **Objetivo de negócio:** recálculo comportamental e saúde do cliente rodam sozinhos, e o monitor para de acusar rotina que existe.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-013** (médio ⛔) Crons pg_cron+pg_net: criar os ~21 agendamentos e corrigir os existentes quebrados. Falta: Vários agendamentos entraram, mas faltam os do recálculo comportamental e os que estão parados nas PRs #677 e #679.
  - **EDGE-145** (médio 🟨) Monitoramento de staleness de cron sobre um job que o repo não cria. Falta: A rotina agora existe, mas o monitor procura um nome diferente e continua achando que ela não roda. Falta ajustar o nome e o intervalo esperado no monitor. 🔄 caminho citado não existe mais.
  - **VEND-253** (médio 🟦) Tabela customer_health_scores inexistente usada no front. Falta: O score de saúde dos clientes só é calculado ao clicar no botão. Falta agendar o cálculo automático para o mapa deixar de mostrar score vazio.
  - **IA_I-150** (baixo ⬛) Cron zapp-generate-daily-summaries desativado. Falta: Apagar o agendamento desligado de resumo diário do Zapp, que chama uma função inexistente, ou criar essa função de verdade.
  - **IA_I-151** (baixo ⬛) Cron zapp-process-pending-media desativado. Falta: Apagar o agendamento desligado de processamento de mídia do Zapp ou criar a função e a importação de mídia.
  - **IA_I-152** (baixo ⬛) Cron zapp-embed-pending-messages desativado. Falta: Apagar o agendamento desligado de vetorização de mensagens do Zapp ou criar a função.
  - **IA_I-153** (baixo ⬛) Cron zapp-curate-training-dataset desativado. Falta: Apagar o agendamento desligado de curadoria de dados de treino ou criar a função.
  - **IA_I-154** (baixo ⬛) Cron zapp-cleanup-expired-media desativado. Falta: Apagar o agendamento desligado de limpeza de mídia junto com o pipeline antigo do Zapp. Só reativar se a importação de mídia voltar.
  - **BANC-021** (alto ⬛ ↩️) Materialized views de KPIs diários (mv_daily_kpis, mv_daily_stats) sem DDL e sem refresh. Falta: As visões de KPI diário agora estão guardadas no repositório, mas continuam congeladas: falta agendar a atualização diária e tirar dos usuários comuns a permissão de disparar essa atualização. Evidência: `supabase/migrations/20261207262000_recupera_views_somente_producao.sql:25`.
- **Escopo — fazer:**
  1. Listar `cron.job` em produção e comparar com as migrations.
  2. Conferir o estado das PRs #677 e #679 citadas pela auditoria.
  3. Criar os agendamentos que faltam (recálculo comportamental, `batch_calculate_customer_health`).
  4. Ajustar o monitor de staleness para o nome real `singu-edge-process-behavioral-regen-queue` e o intervalo certo.
  5. Remover por migration os cinco jobs `zapp-*` desativados que chamam função inexistente (`zapp-generate-daily-summaries`, `zapp-process-pending-media`, `zapp-embed-pending-messages`, `zapp-curate-training-dataset`, `zapp-cleanup-expired-media`), ou registrar a decisão de criar a função.
- **Escopo — NÃO fazer:** não agendar rotina cujo insumo está vazio (ver verificação de A3-008).
- **Arquivos/objetos esperados:** `supabase/migrations/20261207262000_recupera_views_somente_producao.sql`, `src/hooks/useRecalculoEmLote.ts`, `supabase/migrations/20260408200316_zapp_history_10_pg_cron_jobs.sql`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20260713104851_60372e3b...sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-145); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select jobname, schedule, active from cron.job order by 1` anexada, contendo os jobs novos
  - [ ] query `select max(calculated_at) from customer_health_scores` → data do dia seguinte ao deploy ⚠ confirmar coluna
  - [ ] o alerta de staleness não dispara para o job comportamental nas 24 h seguintes (query em `system_alerts`)
  - [ ] `select jobname from cron.job where jobname ilike 'zapp-%' and not active` → 0 linhas
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E051), um por linha
  - [ ] Linha da E051 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` dos jobs criados.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E052 — E-mail transacional: chave do provedor cadastrada e um envio real comprovado

- **Rastreio:** MARK-021, EDGE-031
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E049, E050, E051, E055, E056 (+9 no CSV)
- **Objetivo de negócio:** o sistema passa a conseguir enviar e-mail de verdade (hoje o código existe e nada sai).
- **Tipo:** configuração/painel · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D16 — Provedor de e-mail. Sem resposta: tudo que depende de e-mail fica bloqueado.
- **Contexto mínimo (da auditoria):**
  - **MARK-021** (crítico ⛔) Configurar provedor transacional de e-mail (Resend) e provar entrega real. Falta: O dono cadastra a chave do Resend com domínio verificado; depois, um envio real com messageId comprova. Evidência: `supabase/functions/_shared/resend.ts:14-20`.
  - **EDGE-031** (alto ⛔) CR3: canal de e-mail transacional inexistente (send-transactional-email + provedor). Falta: Confirmar a chave do Resend com um envio real e ligar as campanhas a um envio que só marque 'enviado' após aceite do provedor. Evidência: `src/hooks/useEmailCampaigns.ts:87-176`.
- **Escopo — fazer:**
  1. Com a decisão D16 aprovada e a chave cadastrada pelo dono nos secrets das edges (só os nomes `RESEND_API_KEY` e `RESEND_FROM` aparecem na etapa, nunca o valor), conferir pela lista de secrets que os dois nomes existem.
  2. Fazer um envio real de teste pela função `send-transactional-email` para a caixa indicada pelo dono e registrar o `messageId` devolvido pelo provedor.
  3. Registrar no inventário que o disparador das campanhas (EDGE-031, segunda metade) fica na etapa de campanhas de e-mail do Marketing.
- **Escopo — NÃO fazer:** não cadastrar chave em nome do dono; não colar valor de chave em PR, commit ou comentário; não ligar o smart-notify a e-mail nesta etapa (é decisão separada dentro de RESEND).
- **Arquivos/objetos esperados:** `supabase/functions/send-transactional-email/`, `supabase/functions/_shared/resend.ts`, `src/hooks/useEmailCampaigns.ts`.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (MARK-021): resultado + decisão de fluxo
  - [ ] Decisão D16 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] lista de secrets das edges (painel ou CLI do Supabase) mostra os nomes `RESEND_API_KEY` e `RESEND_FROM`
  - [ ] envio de teste devolve HTTP 200 com `messageId` (id registrado na etapa, sem o corpo do e-mail)
  - [ ] o e-mail de teste chegou à caixa indicada (confirmação do dono ou do log de entrega do provedor)
  - [ ] Configuração aplicada e lida de volta pelo painel ou pela API (resultado registrado, sem valor de segredo); se houve PR: mergeada com CI verde e deploy READY (ids)
  - [ ] Inventário atualizado: MARK-021, EDGE-031 → resolvido (E052)
  - [ ] Linha da E052 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** registro da aprovação e estado antes/depois da configuração (sem valor de segredo).
- **Rollback:** remover os dois secrets no painel do Supabase.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E053 — Nutrição e sequências: provar a entrega e parar de perder ou repetir em silêncio

- **Rastreio:** MARK-023, MARK-025, EDGE-156, MARK-030, BANC-139, MARK-020, A4-004
- **Onda / ordem:** Onda 3 · depois de E052 · paralelizável com E048, E049, E050, E051, E054, E055 (+10 no CSV)
- **Objetivo de negócio:** quem entra num fluxo de nutrição recebe as mensagens, o total de inscritos bate, e abertura de e-mail vira sinal de intenção.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D16 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **MARK-023** (alto 🟦) Nurturing (/nurturing): visão geral. Falta: A PR #722 (claude, fechada sem merge) foi incorporada na main em supabase/migrations/20261214000004_nurturing_trigger_type_vocabulario_ui.sql. Nutrição avançou, mas o e-mail ainda depende do Resend, o erro de e-mail repete para… 🔄 PR #722 não está aberta nem na `main`.
  - **MARK-025** (alto ⛔) Steps de e-mail/WhatsApp do nurturing não enviam (só inserem interactions). Falta: WhatsApp já envia de verdade (se a Evolution estiver configurada); o e-mail só funciona depois que a chave do Resend for configurada. Evidência: `supabase/functions/nurturing-runner/index.ts:285-326`. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-156** (alto 🟦) Workers nurturing/sequence/DLQ: claim parcial, auth downstream, upserts, RPCs ausentes e envio… Falta: A trava contra processar a mesma automação duas vezes foi feita. Falta provar que os workers de nutrição e sequência entregam de fato as mensagens e não perdem tarefas ou interações em silêncio.
  - **MARK-030** (médio 🟨) enroll_contact_in_workflow gravava enrolled_count inexistente. Falta: O total de inscritos na tela não conta quem foi inscrito à mão: unificar numa só coluna.
  - **BANC-139** (baixo 🟦) Fila nurturing_enrollments sem produtor nem worker. Falta: O registro de inscrições só recebe as manuais; falta registrar as automáticas ou unificar com a tabela que o robô usa.
  - **MARK-020** (baixo ❌) Reservas incertas de e-mail sem expiração automática. Falta: Quando não se sabe se um e-mail da sequência saiu, ele fica travado até alguém rodar um SQL na mão. Falta uma tela ou rotina que pergunte ao provedor de e-mail e confirme ou libere a reserva sozinha. 🔄 arquivo citado mudou após a auditoria.
  - **A4-004** (médio 🟨) Intenção de e-mail das sequências nunca é gravada. Falta: Abertura/clique de e-mail de sequência não vira sinal de intenção: falta corrigir os nomes das colunas e parar de esconder o erro.
- **Escopo — fazer:**
  1. Rodar um fluxo de teste ponta a ponta (WhatsApp e e-mail) e registrar o que chega.
  2. Limitar as tentativas do passo de e-mail que hoje repete para sempre.
  3. Trocar as gravações de tarefa/interação "melhor esforço" por gravação com erro checado.
  4. Unificar por migration a coluna do total de inscritos (`total_enrolled` × `enrolled_count`).
  5. Registrar a inscrição automática em `nurturing_enrollments` ou unificar com a tabela que o robô usa.
  6. Criar a rotina que consulta o provedor e confirma ou libera as reservas incertas de e-mail.
  7. Corrigir `sequence_event_to_intent_signal` (colunas inexistentes e erro engolido).
- **Escopo — NÃO fazer:** não reenviar mensagens já entregues; não apagar inscrições; não liberar reserva de e-mail sem consultar o provedor.
- **Arquivos/objetos esperados:** `supabase/functions/nurturing-runner/index.ts`, `supabase/migrations/20261214000004_nurturing_trigger_type_vocabulario_ui.sql`, `src/pages/Nurturing.tsx`, `supabase/migrations/20260417004129_55991427-8b13-48b9-a9ac-702dec46887e.sql`, `src/hooks/useNurturingEnrollments.ts`, `supabase/functions/sequence-processor/index.ts` (+1 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (MARK-023, MARK-025, MARK-020); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] fluxo de teste: mensagem de WhatsApp e de e-mail recebidas pelo destinatário interno (ids registrados)
  - [ ] teste novo: passo de e-mail com erro permanente para após N tentativas e marca falha
  - [ ] `rg -n "bestEffortWrite" supabase/functions/nurturing-runner/index.ts` → 0 usos em tarefa/interação
  - [ ] `select total_enrolled from <tabela do fluxo>` = contagem real de inscrições no fluxo de teste
  - [ ] teste novo: abertura de e-mail de sequência grava sinal de intenção
  - [ ] `rg -n "EXCEPTION WHEN OTHERS" <migration nova da função>` → 0 linhas que engolem erro
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E053), um por linha
  - [ ] Linha da E053 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter as migrations (coluna antiga preservada até o aceite) e republicar as funções.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E054 — Campanha de e-mail envia de verdade, com rastreio e agendamento

- **Rastreio:** MARK-032, BANC-138
- **Onda / ordem:** Onda 3 · depois de E052 · paralelizável com E048, E049, E050, E051, E053, E055 (+10 no CSV)
- **Objetivo de negócio:** a campanha de e-mail deixa de ser simulação: o destinatário recebe, e a tela mostra enviado, aberto e falhou.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D16 — Provedor de e-mail. Sem resposta: tudo que depende de e-mail fica bloqueado.
- **Contexto mínimo (da auditoria):**
  - **MARK-032** (crítico ⛔) Disparo de campanha de e-mail simulado (/campanhas): envio real, tracking e agendamento. Falta: Campanha de e-mail ainda não envia nada: falta o robô de envio pelo Resend, o rastreio de abertura/clique e o disparo agendado. Evidência: `src/hooks/useEmailCampaigns.ts:87-176`.
  - **BANC-138** (alto ⛔) Fila campaign_recipients sem worker (envio simulado). Falta: A fila de e-mails de campanha não tem quem envie: falta o robô de envio, o agendamento e marcar enviado/falhou. Evidência: `src/hooks/useEmailCampaigns.ts:155-158`.
- **Escopo — fazer:**
  1. Criar o worker que consome `campaign_recipients` em lotes pelo provedor de e-mail, marcando enviado só após o aceite do provedor e falhou com o motivo.
  2. Agendar o worker e o disparo programado por migration.
  3. Gravar abertura e clique (webhook do provedor).
  4. Trocar na tela o aviso "nenhum envio foi confirmado" pelo estado real.
- **Escopo — NÃO fazer:** não enviar campanha de teste para lista real; não marcar "enviado" sem id do provedor; não reenviar a quem já recebeu.
- **Arquivos/objetos esperados:** `src/hooks/useEmailCampaigns.ts`.
- **Checklist de conclusão:**
  - [ ] Decisão D16 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "campaign_recipients" supabase/functions --glob "!send-sms-campaign/**"` → ≥ 1 consumidor
  - [ ] teste novo: aceite do provedor → `sent`; erro → `failed` com motivo; reprocessar não envia em dobro
  - [ ] `select jobname from cron.job where command ilike '%<worker de campanha>%'` → 1 linha
  - [ ] em produção: campanha de teste para 1 destinatário interno → status `sent` com id do provedor e abertura registrada (consulta)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: MARK-032, BANC-138 → resolvido (E054)
  - [ ] Linha da E054 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** `cron.unschedule` do worker; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E055 — Pedidos e clientes do ERP passam a entrar no sistema

- **Rastreio:** VEND-040, IA_I-056, VEND-054, VEND-102, EDGE-128
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E049, E050, E051, E052, E053 (+11 no CSV)
- **Objetivo de negócio:** o rodízio de carteira sabe quem comprou, e histórico de compras, RFM e sugestões de oferta deixam de depender de lançamento manual.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D17 — Fonte dos pedidos e clientes. Sem resposta: C (lançamento manual continua); os itens que dependem de compras ficam bloqueados.
- **Contexto mínimo (da auditoria):**
  - **VEND-040** (crítico 🟦) Rodízio de carteira sem fonte de compras do ERP (registrar_pedido_erp sem chamador). Falta: Nenhuma compra do ERP entra no sistema, então o rodízio não sabe quem comprou. Falta uma rotina que traga os pedidos do ERP e chame registrar_pedido_erp. Evidência: `src/integrations/supabase/types.ts:68455`. 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-056** (alto ⛔) Histórico de compras (purchase_history) sem produtor. Falta: O histórico de compras dos clientes continua vazio. Falta trazer as compras do ERP, por importação ou sincronização.
  - **VEND-054** (alto ⛔) Histórico de compras (purchase_history) sem produtor e fora da allowlist. Falta: O RFM em valor e as sugestões de oferta seguem sem histórico de compras. Falta a ingestão do ERP ou unificar com customer_purchases.
  - **VEND-102** (médio 🟦) Rodízio filtra UF por endereço prioritário; busca de emails duplicados corrigida (PR 108). Falta: Falta validar o rodízio logado pela tela, ligar a busca de e-mails duplicados, comprovar a entrada de clientes do ERP e corrigir a contagem inflada.
  - **EDGE-128** (alto ❌) Histórico de compras/RFM vindo do ERP/Bitrix (purchase_history sem produtor). Falta: O histórico de compras e o RFM não recebem pedidos automaticamente. Falta a ingestão a partir do ERP, sem investir no Bitrix. Evidência: `src/components/crm/commercial/PurchaseEntryDialog.tsx:66`.
- **Escopo — fazer:**
  1. Com o acesso/contrato do ERP definido na decisão D17, criar a rotina de ingestão que traz os pedidos e chama `registrar_pedido_erp`, gravando também `purchase_history` (ou unificando com `customer_purchases`, registrando a escolha).
  2. Agendar a rotina por migration.
  3. Pôr `purchase_history` na lista liberada do `external-data` se a tela precisar.
  4. Ligar a busca de e-mails duplicados que está só na lista liberada e corrigir a contagem inflada do rodízio.
  5. Validar o rodízio logado pela tela com um pedido real.
- **Escopo — NÃO fazer:** não criar ingestão a partir do Bitrix24; não inventar formato de pedido — o contrato vem da decisão D17; não gravar pedido de teste em cliente real.
- **Arquivos/objetos esperados:** `supabase/functions/external-data/`, `src/integrations/supabase/types.ts`, `supabase/migrations/20261206210300_carteira_20_protegidas.sql`, `src/components/crm/commercial/PurchaseEntryDialog.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-040); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D17 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D17 registrada com a fonte e o formato
  - [ ] `rg -n "registrar_pedido_erp" supabase/functions` → ≥ 1 chamador
  - [ ] `select count(*) from purchase_history where created_at > <deploy>` > 0 após a primeira carga
  - [ ] `select jobname from cron.job where command ilike '%<rotina de ingestão>%'` → 1 linha
  - [ ] tela do rodízio em produção mostra a compra de um cliente de teste (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E055), um por linha
  - [ ] Linha da E055 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** `cron.unschedule` da rotina; apagar só as linhas da carga (marcadas pela origem) com aprovação.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E056 — dual-write-proxy: aposentar de vez ou republicar pela versão do repositório

- **Rastreio:** EDGE-025, INFR-248, A5-012, SEGU-081, SEGU-028
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E050, E051, E052, E053, E054 (+7 no CSV)
- **Objetivo de negócio:** acaba a contradição entre o que está publicado, o que está no repositório e o que o manual diz sobre o espelhamento para o banco antigo.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D18 — Espelhamento para o banco antigo. Sem resposta: fica como está (protegida por segredo, sem espelhar).
- **Contexto mínimo (da auditoria):**
  - **EDGE-025** (alto ❓) dual-write-proxy: endurecer ou aposentar. Falta: Decidir: aposentar de vez (apagar em produção e no repo) ou manter (republicar a versão do repo e corrigir o RUNBOOK). Hoje repo e docs se contradizem. Evidência: `supabase/functions/dual-write-proxy/index.ts`. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-248** (alto 🟦) Bake de dual-write T+0..T+2h e retirada. Falta: Republicar a função a partir do repo (ou apagá-la, se decidir aposentar) e corrigir o RUNBOOK de migração. Evidência: `supabase/functions/dual-write-proxy/index.ts:37`. 🔄 arquivo citado mudou após a auditoria.
  - **A5-012** (médio ⚠️) dual-write-proxy continua ACTIVE em produção, embora aposentado no repo. Falta: Junto com EDGE-025: decidir se apaga em produção e no repo ou mantém e republica pelo repo.
  - **SEGU-081** (baixo ⛔) dual-write-proxy autentica e falha fechado (aposentado). Falta: Decidir se o espelhamento para o banco antigo ainda serve; se não, tirar a função do repo e de produção e apagar os secrets LEGACY_\* e DUAL_WRITE_\*. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-028** (alto ❓) Kill-switch do dual-write (feature_flags.dual_write_enabled). Falta: A função de espelhamento agora pede senha e fica desligada sem a chave de controle. Falta o dono decidir encerrar de vez e tirá-la do ar. Evidência: `supabase/functions/dual-write-proxy/index.ts:37`. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Conferir no painel do Supabase se `dual-write-proxy` está publicada e com qual versão (o repositório voltou a tê-la em 08/12, protegida por segredo).
  2. Caminho A (aposentar): remover a pasta da função, o bloco dela em `supabase/config.toml`, a linha em `scripts/migration/functions/deploy-all.sh`, despublicar em produção e listar para o dono os secrets `LEGACY_*` e `DUAL_WRITE_*` a apagar.
  3. Caminho B (manter): republicar a partir do repositório e documentar o interruptor de desligamento (SEGU-028).
  4. Nos dois caminhos, corrigir `docs/RUNBOOK.md` e o guia de migração para dizer o que vale.
- **Escopo — NÃO fazer:** não despublicar nem apagar secret sem a decisão D18 registrada; não mexer em outras funções da pasta de migração.
- **Arquivos/objetos esperados:** `supabase/functions/dual-write-proxy/`, `supabase/config.toml`, `scripts/migration/functions/deploy-all.sh`, `docs/RUNBOOK.md`, `supabase/functions/dual-write-proxy/index.ts`, `docs/MIGRATION_MASTER_RUNBOOK.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-025, INFR-248, SEGU-081, SEGU-028); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (A5-012): resultado + decisão de fluxo
  - [ ] Decisão D18 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D18 registrada na PR com o caminho escolhido
  - [ ] caminho A: `ls supabase/functions/dual-write-proxy` → não existe e `rg -n "dual-write-proxy" supabase/config.toml scripts/migration` → 0 linhas; caminho B: versão publicada = commit da PR
  - [ ] `rg -n "dual-write" docs/RUNBOOK.md` → texto coerente com o caminho escolhido
  - [ ] chamada sem segredo à URL da função devolve 401/404 (código registrado)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E056), um por linha
  - [ ] Linha da E056 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** caminho A: restaurar a pasta pelo commit anterior e republicar; caminho B: publicar de novo a versão anterior.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E057 — Inventário dos secrets das funções e escolha dos provedores de integração

- **Rastreio:** EDGE-104, EDGE-006, EDGE-159, EDGE-022
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E049, E050, E051, E052, E053 (+8 no CSV)
- **Objetivo de negócio:** saber, por nome, quais chaves existem e quais integrações o dono quer manter, para parar de ter botão que depende de chave que ninguém cadastrou.
- **Tipo:** verificação (somente leitura) · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D19 — Quais integrações pagas ficam. Sem resposta: nenhuma chave nova é cadastrada; botões que dependem de chave ausente recebem aviso.
- **Contexto mínimo (da auditoria):**
  - **EDGE-104** (alto ⚠️) Cadastrar e verificar os secrets das edges (16 secrets; BITRIX24/EVOLUTION/LUX/CRON, Twilio… Falta: Conferir no painel do Supabase (projeto pgxfvjmuubtbowutlide) se os 16 secrets exigidos estão cadastrados, só pelos nomes.
  - **EDGE-006** (baixo ⚠️) Tabela de integrações externas e seus secrets (ElevenLabs, Evolution, EnrichLayer, Firecrawl… Falta: Listar no painel os nomes dos secrets de ElevenLabs, Evolution, EnrichLayer, Firecrawl e Lux, e conferir nos logs se cada integração já respondeu com sucesso.
  - **EDGE-159** (alto ❓) Integrações externas (IA, WhatsApp, Bitrix, ElevenLabs, Firecrawl, Twilio): decisão adiada. Falta: O dono precisa decidir quais provedores e chaves usar: IA/OpenRouter, WhatsApp/Evolution, ElevenLabs, Firecrawl e Twilio. O Bitrix24 sai da lista porque vai ser desligado.
  - **EDGE-022** (médio ❌) 8 integrações prometidas sem código (Resend, Proxycurl, Gemini, Stripe, GitHub, Slack, PagerDuty… Falta: Integrações prometidas continuam sem código e os alertas não têm destino real.
- **Escopo — fazer:**
  1. Listar no painel do Supabase só os nomes dos secrets das edges e comparar com os nomes lidos no código (`rg -o "Deno.env.get\(\"[A-Z0-9_]+\"\)" supabase/functions | sort -u`).
  2. Montar a tabela integração × secrets exigidos × cadastrado (sim/não) × última resposta com sucesso nos logs.
  3. Levar ao dono a decisão D19 (IA, WhatsApp, voz, raspagem, SMS; Stripe, Slack, PagerDuty e GitHub prometidos e sem código).
  4. Para cada integração recusada, registrar "não será feita" no inventário e tirar a promessa do documento que a cita.
- **Escopo — NÃO fazer:** não copiar valor de secret para lugar nenhum; não cadastrar chave paga sem a decisão; não implementar integração nova nesta etapa.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens.
- **Checklist de conclusão:**
  - [ ] Decisão D19 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] tabela integração × secret × cadastrado anexada, com 0 linhas "não verificado"
  - [ ] decisão D19 registrada com sim/não por integração
  - [ ] para cada "não": `rg -n "<nome da integração>" docs/` revisado e promessa removida ou marcada como descartada
  - [ ] nenhum valor de secret aparece no diff (`rg -n "sk_|re_[A-Za-z0-9]{8}|Bearer [A-Za-z0-9]" <diff>` → 0)
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: EDGE-104, EDGE-006, EDGE-159, EDGE-022 → verificado (E057)
  - [ ] Linha da E057 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** reverter a PR de documentação; nada é alterado em produção nesta etapa.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E058 — Recálculo do perfil comportamental: agendar o que falta e descobrir por que a fila não enche

- **Rastreio:** IA_I-028, BANC-117, IA_I-029
- **Onda / ordem:** Onda 3 · depois de E057 · paralelizável com E052, E053, E054, E055, E059, E061 (+3 no CSV)
- **Objetivo de negócio:** o perfil comportamental dos contatos passa a ser recalculado sozinho.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D19 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **IA_I-028** (alto ⛔) Agendar as filas comportamentais (process-behavioral-regen-queue, auto-regen-behavioral-profiles… Falta: Uma das três rotinas de recálculo do perfil comportamental já roda sozinha. Faltam as outras duas e falta descobrir por que a fila de recálculo não se enche. Evidência: `supabase/migrations/20261207090000_historico_whatsapp_zapp_web.sql:205-217`.
  - **BANC-117** (médio 🟦) Cron/worker da fila behavioral_profile_regen_queue. Falta: A rotina da fila de recálculo já existe e roda. Falta confirmar que ela gera perfis de verdade (chave de IA ativa e fila sendo preenchida).
  - **IA_I-029** (baixo ⛔) Backpressure da fila de regeneração em system_config. Falta: Criar no system_config os limites de vazão da fila de recálculo do perfil comportamental e fazer o worker e o gatilho respeitarem esses limites.
- **Escopo — fazer:**
  1. Em produção, ler a contagem de `behavioral_profile_regen_queue` e o histórico do job que já roda, e achar por que a fila não se enche (gatilho ausente, desligado ou sem evento).
  2. Agendar por migration as duas rotinas que faltam (`auto-regen-behavioral-profiles`, `auto-rebatch-behavioral`).
  3. Criar em `system_config` os limites de vazão e fazer worker e gatilho respeitá-los.
  4. Confirmar que o worker gera perfil de verdade (chave de IA ativa).
- **Escopo — NÃO fazer:** não agendar sem os limites de vazão; não aumentar a frequência do job existente.
- **Arquivos/objetos esperados:** `supabase/functions/auto-regen-behavioral-profiles/`, `supabase/functions/auto-rebatch-behavioral/`, `supabase/migrations/20261207090000_historico_whatsapp_zapp_web.sql`, `docs/MIGRATION_MASTER_RUNBOOK.md`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] causa de a fila não encher registrada com a consulta que prova
  - [ ] `select jobname from cron.job where jobname ilike '%behavioral%'` → 3 jobs
  - [ ] `select key from system_config where key ilike '%regen%'` → limites presentes
  - [ ] `select count(*) from cron.job_run_details where jobname ilike '%behavioral%' and status='succeeded' and start_time > <deploy>` ≥ 1 e ao menos 1 perfil gerado (id registrado)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: IA_I-028, BANC-117, IA_I-029 → resolvido (E058)
  - [ ] Linha da E058 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` dos dois jobs novos; reverter a migration.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E059 — Conversa real com cada função de IA para saber o que responde e o que grava

- **Rastreio:** IA_I-018, IA_I-061, IA_I-058, IA_I-124, FNC-041
- **Onda / ordem:** Onda 3 · depois de E057 · paralelizável com E048, E049, E050, E051, E052, E053 (+9 no CSV)
- **Objetivo de negócio:** saber com prova se assistente, próxima melhor ação, insights e resumo da Ficha 360 funcionam em produção — hoje ninguém consegue afirmar.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma própria; parada enquanto D19 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **IA_I-018** (alto 🟦) Persistir insights de IA (generate-insights -> tabela insights / feed 'Seu dia' / página /insights). Falta: A tela já gera insights sob demanda e lê os salvos. Falta confirmar em produção que gerar insights grava linhas na tabela. Evidência: `src/pages/Insights.tsx:67`.
  - **IA_I-061** (alto ⚠️) next-best-action: mismatch de parâmetros e 500 (ação não persiste em contact_next_actions). Falta: Falta rodar a 'próxima melhor ação' em produção e confirmar que uma linha é gravada.
  - **IA_I-058** (médio ⚠️) Assistente IA /assistente (ai-assistant) responde 500. Falta: Falta uma conversa real no assistente confirmando resposta sem erro e mensagem salva. 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-124** (médio ⚠️) Ficha 360: resumo de conversas por IA (ficha360-conversation-summary). Falta: Falta confirmar a chave de IA e fazer um resumo real na Ficha 360.
  - **FNC-041** (baixo ⚠️) Touchpoint Sequence Analysis sem dados para operar (card sempre em empty state). Falta: Conferir no banco de produção e no banco externo se já existem interações recentes e negócios fechados. Sem esses dados, o card fica sempre vazio.
- **Escopo — fazer:**
  1. Com usuário de teste em produção e a chave de IA confirmada no inventário de secrets, fazer uma chamada real de cada: `/assistente` (uma pergunta), próxima melhor ação num contato de teste, "gerar insights" e resumo de conversas da Ficha 360.
  2. Depois de cada chamada, consultar a tabela que deveria receber a linha (`ai_chat_threads`, `contact_next_actions`, `insights`, `ficha360_conversation_summaries`).
  3. Conferir se há interações recentes e negócios fechados para o card de sequência de contatos ter o que mostrar.
  4. Registrar o que falhou e apontar a etapa que corrige.
- **Escopo — NÃO fazer:** não corrigir código nesta etapa; não usar contato de cliente real para gerar conteúdo; não registrar o texto das respostas da IA.
- **Arquivos/objetos esperados:** `src/pages/Insights.tsx`, `src/app/AppRoutes.tsx`, `src/hooks/useTouchpointSequences.ts`, `src/components/dashboard/TouchpointSequenceCard.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (IA_I-058); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] tabela função × HTTP × gravou (sim/não) anexada, com as 4 funções
  - [ ] para cada "gravou": `select count(*)` da tabela antes e depois registrado
  - [ ] contagem de interações dos últimos 30 dias e de negócios fechados registrada (card de sequência)
  - [ ] cada falha tem etapa de correção apontada ou linha em "Achados fora de escopo"
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: os 5 itens do rastreio → verificado (E059), um por linha
  - [ ] Linha da E059 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E060 — Detecção de eventos sociais: chave, agenda e fila

- **Rastreio:** EDGE-103, IA_I-032, BANC-134
- **Onda / ordem:** Onda 3 · depois de E057 · paralelizável com E052, E053, E054, E055, E056, E059 (+4 no CSV)
- **Objetivo de negócio:** a coleta social roda sozinha e gera perfil, ou sai do sistema — hoje roda sem produzir nada.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D19 — Quais integrações pagas ficam. Sem resposta: nenhuma chave nova é cadastrada; botões que dependem de chave ausente recebem aviso.
- **Contexto mínimo (da auditoria):**
  - **EDGE-103** (alto ⛔) Enriquecimento social em produção: chaves Firecrawl/EnrichLayer e cron do social-events-detector. Falta: A PR #687 (claude, fechada sem merge) teve o kill switch incorporado (_shared/integration-flags.ts + usos em firecrawl-scrape/enrichlayer-linkedin na main). Confirmar que as chaves do Firecrawl e EnrichLayer estão cadastradas e… 🔄 PR #687 não está aberta nem na `main`.
  - **IA_I-032** (médio ⛔) Detecção automática de eventos sociais (social-events-detector/Firecrawl) e sincronização de… Falta: A detecção automática de eventos sociais dos contatos continua sem rodar sozinha. Falta a chave do Firecrawl e o agendamento.
  - **BANC-134** (baixo ⛔) Fila social_scraping_schedule sem worker agendado. Falta: A agenda de busca de eventos em redes sociais nunca roda sozinha. Dono decide se precisa e libera a chave; depois criar o agendamento.
- **Escopo — fazer:**
  1. Com a decisão D19 (Firecrawl e EnrichLayer: manter ou não), conferir os nomes das chaves nos secrets.
  2. Se mantida: investigar por que a coleta roda sem gerar perfil social (uma execução real com log), criar por migration o agendamento do `social-events-detector` e o produtor da fila `social_scraping_schedule`.
  3. Se recusada: tirar o botão de coleta da tela e registrar a fila como sem uso.
- **Escopo — NÃO fazer:** não agendar sem a chave confirmada; não contratar plano pago; não mexer no kill switch (etapa própria).
- **Arquivos/objetos esperados:** `supabase/functions/social-events-detector/`, `supabase/migrations/20261111210500_agenda_edge_functions_cron.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-103); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (EDGE-103): resultado + decisão de fluxo
  - [ ] Decisão D19 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão registrada (manter/remover)
  - [ ] manter: `select jobname, schedule from cron.job where command ilike '%social-events-detector%'` → 1 linha; `select count(*) from social_scraping_schedule` > 0 após a primeira rodada; uma execução real gravou perfil social (id registrado)
  - [ ] remover: `rg -n "social-events-detector|firecrawl-scrape" src/` → 0 chamadas de tela
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: EDGE-103, IA_I-032, BANC-134 → resolvido (E060)
  - [ ] Linha da E060 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `select cron.unschedule('<jobname>')` e reverter a migration.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E061 — Lux Intelligence: fluxo no n8n, endereço e segredo, com uma execução real

- **Rastreio:** IA_I-098, EDGE-120
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E049, E050, E051, E052, E053 (+11 no CSV)
- **Objetivo de negócio:** a análise Lux (stakeholders automáticos) roda pela primeira vez — ou sai do sistema, se o dono não quiser manter.
- **Tipo:** configuração/painel · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D20 — Lux Intelligence (n8n). Sem resposta: fica como está (botão que não faz nada).
- **Contexto mínimo (da auditoria):**
  - **IA_I-098** (alto ⛔) Lux Intelligence (n8n, lux-trigger/lux-webhook, stakeholders automáticos). Falta: A inteligência Lux continua dependendo do dono configurar os secrets e publicar o fluxo no n8n. Depois disso, falta testar uma execução real.
  - **EDGE-120** (médio ⛔) Lux Intelligence (n8n): configurar o fluxo de ida e volta e o header x-lux-secret. Falta: A análise Lux nunca rodou. Falta criar o fluxo no n8n com retorno para o sistema, cadastrar a URL e definir o segredo.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D20 (manter ou retirar).
  2. Se manter: com o fluxo de ida e volta publicado no n8n e os dois secrets cadastrados pelo dono (só os nomes aparecem), preencher `lux_webhook_config` e disparar uma execução real de teste.
  3. Se retirar: tirar o botão e registrar as funções `lux-trigger`/`lux-webhook` para remoção.
- **Escopo — NÃO fazer:** não criar nem publicar fluxo no n8n sem a decisão; não colar segredo em PR ou comentário.
- **Arquivos/objetos esperados:** `supabase/functions/lux-trigger/`, `supabase/functions/lux-webhook/`.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (IA_I-098): resultado + decisão de fluxo
  - [ ] Decisão D20 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D20 registrada
  - [ ] manter: `select count(*) from lux_webhook_config` ≥ 1; uma execução de teste devolveu retorno ao sistema (id e horário registrados); chamada a `lux-webhook` sem o cabeçalho de segredo → 401
  - [ ] retirar: `rg -n "lux-trigger" src/` → 0 chamadas de tela
  - [ ] Configuração aplicada e lida de volta pelo painel ou pela API (resultado registrado, sem valor de segredo); se houve PR: mergeada com CI verde e deploy READY (ids)
  - [ ] Inventário atualizado: IA_I-098, EDGE-120 → resolvido (E061)
  - [ ] Linha da E061 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** registro da aprovação e estado antes/depois da configuração (sem valor de segredo).
- **Rollback:** desativar a configuração em `lux_webhook_config`; despublicar o fluxo no n8n.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E062 — Notificação push no celular: chaves, um aparelho assinado e uma entrega provada

- **Rastreio:** EDGE-017, EDGE-018, EDGE-115, A3-001
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E049, E050, E051, E052, E053 (+10 no CSV)
- **Objetivo de negócio:** um alerta de saúde ou de tarefa chega de fato ao celular de alguém.
- **Tipo:** configuração/painel · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D21 — Notificação push no celular. Sem resposta: push fica sem destinatário.
- **Contexto mínimo (da auditoria):**
  - **EDGE-017** (alto ⛔) Web Push real: VAPID e criptografia RFC 8291 em send-push-notification e handler no SW. Falta: A causa do erro 401 foi corrigida no código. Falta publicar e provar um push chegando num aparelho real. Evidência: `supabase/functions/check-notifications/index.ts:173`.
  - **EDGE-018** (médio ⚠️) Provisionar secrets VAPID e provar entrega real de push. Falta: Conferir o secret VAPID privado no Supabase, assinar o push num aparelho de teste e provar que uma notificação chega.
  - **EDGE-115** (médio ⛔) check-notifications: agendamento/chamador. Falta: A rotina e o envio estão certos no código. Falta alguém assinar o push para haver destinatário, e corrigir os documentos que ainda dizem 'sem cron'.
  - **A3-001** (médio 🟨) Push nunca é entregue: send-push-notification responde 401 a ~720 chamadas/dia, e quem chama é… Falta: O push de alerta de saúde provavelmente continua barrado. Falta a chamada interna passar na verificação e existir ao menos um aparelho inscrito. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D21 (quer push; quem assina no aparelho de teste).
  2. Conferir pelos nomes os secrets VAPID e publicar as funções com a correção da PR #707.
  3. Fazer `check-health-alerts` chamar `send-push-notification` com o cabeçalho interno aceito (hoje cai em 401) e declarar a função no `supabase/config.toml`.
  4. Assinar o push num aparelho de teste e provar uma notificação chegando.
  5. Corrigir os documentos que dizem "sem cron".
- **Escopo — NÃO fazer:** não colar chave VAPID privada em lugar nenhum; não enviar push de teste a usuário real.
- **Arquivos/objetos esperados:** `supabase/config.toml`, `supabase/functions/check-health-alerts/`, `supabase/functions/send-push-notification/`, `supabase/functions/check-notifications/index.ts`, `src/lib/pushNotifications.ts`, `supabase/functions/check-health-alerts/index.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A3-001); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (EDGE-018): resultado + decisão de fluxo
  - [ ] Decisão D21 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] lista de secrets mostra os nomes VAPID
  - [ ] `select count(*) from push_subscriptions` ≥ 1 (aparelho de teste)
  - [ ] logs de `send-push-notification` após o deploy: resposta 200 para a chamada interna (sem 401)
  - [ ] notificação recebida no aparelho de teste (print com horário)
  - [ ] `rg -n "sem cron" docs/ | rg -i "check-notifications"` → 0 linhas
  - [ ] Configuração aplicada e lida de volta pelo painel ou pela API (resultado registrado, sem valor de segredo); se houve PR: mergeada com CI verde e deploy READY (ids)
  - [ ] Inventário atualizado: EDGE-017, EDGE-018, EDGE-115, A3-001 → resolvido (E062)
  - [ ] Linha da E062 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** registro da aprovação e estado antes/depois da configuração (sem valor de segredo).
- **Rollback:** republicar a versão anterior das funções.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E063 — Reconectar o WhatsApp da empresa e dar tela de administração à instância

- **Rastreio:** EDGE-024, EDGE-161, MARK-076, EDGE-136, BANC-025
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E050, E051, E052, E053, E054 (+8 no CSV)
- **Objetivo de negócio:** o número da empresa volta a ficar conectado, e o admin consegue ver status, QR e reconectar sem depender de programador.
- **Tipo:** código-front · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D22 — Reconectar o WhatsApp da empresa. Sem resposta: tudo que depende do WhatsApp fica bloqueado.
- **Contexto mínimo (da auditoria):**
  - **EDGE-024** (alto ⛔) Cadastro e conexão de instância Evolution (WhatsApp) com dono: entrada responde 403. Falta: O WhatsApp da empresa segue desconectado. Falta escanear o QR, criar a tela de admin da instância (dono, QR, status, reconectar), confirmar a URL do webhook e corrigir o RUNBOOK. Evidência: `src/app/AppRoutes.tsx`. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-161** (baixo ⛔) Configurar o header x-evolution-secret na Evolution API. Falta: Ao reconectar o WhatsApp, configurar na Evolution o cabeçalho 'apikey' com o segredo, e corrigir o documento de hardening. 🔄 arquivo citado mudou após a auditoria.
  - **MARK-076** (alto ⛔) smart-notify sem credenciais Evolution (502 sem EVOLUTION_API_URL/KEY). Falta: Confirmar se as chaves da Evolution estão configuradas; sem elas os avisos por WhatsApp falham. Evidência: `supabase/functions/smart-notify/index.ts:20-37`. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-136** (médio ⛔) smart-notify: agendar (cron no ref canônico com x-cron-secret) e entrega via Evolution. Falta: O agendamento está escrito, mas não há prova de que foi aplicado no banco. Os avisos por WhatsApp só saem depois de reconectar o número.
  - **BANC-025** (médio ⛔) Cron smart-notify(-automation) no host antigo / ausente no banco vivo. Falta: Confirmar que as chaves da Evolution estão cadastradas para os avisos inteligentes por WhatsApp funcionarem.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D22 (qual número/instância e quem escaneia o QR).
  2. Criar a tela de admin da instância (dono, QR, status, reconectar) e corrigir `docs/RUNBOOK.md`, que aponta para uma rota inexistente.
  3. Conferir pelos nomes os secrets `EVOLUTION_API_*` no projeto e a URL do webhook.
  4. Configurar na Evolution o cabeçalho `apikey` com o segredo e corrigir o documento de hardening.
  5. Conferir em produção se o cron do `smart-notify` foi aplicado e provar um aviso por WhatsApp para número interno.
- **Escopo — NÃO fazer:** não escanear QR nem conectar número em nome do dono; não colar segredo em PR; não enviar aviso de teste a cliente.
- **Arquivos/objetos esperados:** `docs/RUNBOOK.md`, `supabase/functions/smart-notify/`, `src/app/AppRoutes.tsx`, `supabase/functions/evolution-webhook/`, `docs/HARDENING_PHASE3_FINAL.md`, `supabase/functions/smart-notify/index.ts` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-024, EDGE-161, MARK-076); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (MARK-076, BANC-025): resultado + decisão de fluxo
  - [ ] Decisão D22 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] rota da tela de instância registrada em `src/app/AppRoutes.tsx` e acessível só a admin (teste)
  - [ ] status da instância = conectada (print da tela)
  - [ ] chamada ao `evolution-webhook` sem o cabeçalho `apikey` → 401
  - [ ] `select jobname, active from cron.job where jobname = 'singu-edge-smart-notify'` → 1 linha ativa
  - [ ] aviso de teste entregue a número interno (id da mensagem registrado)
  - [ ] `rg -n "x-evolution-secret" docs/HARDENING_PHASE3_FINAL.md` → 0 linhas
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E063), um por linha
  - [ ] Linha da E063 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** desconectar a instância pela tela; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E064 — Motor de automações: decisões do dono, gatilhos que faltam e rotinas sem agenda

- **Rastreio:** MARK-003, MARK-004, MARK-005, MARK-008, EDGE-013, FNC-032 · se reabertos na E002: MARK-001
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E052, E053, E054, E055, E056, E057 (+5 no CSV)
- **Objetivo de negócio:** as regras de automação passam a disparar pelo motivo certo e na frequência que o dono definiu.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D23 — Regras do motor de automações. Sem resposta: regra nova passa a nascer inativa (com aprovação da migration); o resto fica como está.
- **Contexto mínimo (da auditoria):**
  - **MARK-003** (alto ❓) Motor de automações: decisões do dono (limiar de health_score, sino ou tela, 57 regras clonadas). Falta: O dono decidir o limiar do health score, se o alerta vai ao sino ou só à lista, e o que fazer com as regras copiadas para cada usuário.
  - **MARK-004** (médio 🟨) MKT-041: normalização de sentimento em regras e interações (PR #410). Falta: Cada usuário novo ganha regra de sentimento com valor errado ('negativo' em vez de 'negative'): corrigir o padrão e a regra existente.
  - **MARK-005** (baixo 🟦) Regras cadence_overdue, disc_high_compatibility e objection_keywords sem dado que dispare. Falta: O motor agora roda, mas ignora as três regras (cadência vencida, compatibilidade DISC alta, palavras de objeção), porque não sabe avaliar esses gatilhos. Falta ensinar o motor a avaliá-los e testar em modo simulação quando houver… 🔄 commit `a87f7abd` (2026-12-14) cita o item.
  - **MARK-008** (médio 🟦) Destino da automação agendada: agendar crons de marketing ou remover telas. Falta: Ainda faltam agendar o recálculo de intenção (PR #677 aberta) e conferir as demais telas que prometem execução automática. 🔄 PR #677 não está aberta nem na `main`.
  - **EDGE-013** (médio 🟦) crm-automation-monitor: produtor vivo sem gatilho e com bug de .catch. Falta: O monitor de automações do CRM nunca roda sozinho, e o bloco da tela inicial lê uma tabela vazia. Falta um gatilho (cron ou após cada interação).
  - **FNC-032** (baixo ❓) Crons de marketing com agenda e nome diferentes do plano (nurturing a cada 15 min, MQL de hora em… Falta: Decidir a frequência oficial (nutrição e MQL) e alinhar documento ou agendamento; investigar os 401 nos logs.
  - **MARK-001** (crítico 🟨 ↩️) Motor de regras de /automacoes não executa (automation_rules só CRUD). Falta: O motor já roda, mas sem modo de teste (dry-run) e sem trava contra repetição (ver MARK-002). Falta o modo de teste por padrão e ativar regra a regra com segurança. Em 21/12/2026 a PR #938 implementa o dry-run: simulação sem… Evidência: `supabase/functions/automation-runner/index.ts`. 🔄 PR #938 já está na `main`.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D23: limiar do health score, alerta no sino ou só na lista, destino das regras copiadas para cada usuário, regra nova nasce ativa ou inativa, e frequência oficial das rotinas de nutrição e MQL.
  2. Corrigir por migration o padrão semeado `"sentiment":"negativo"` e a comparação em `evaluate_automation_rules`, e ajustar as regras já existentes.
  3. Ensinar o motor a avaliar cadência vencida, compatibilidade DISC alta e palavras de objeção, testando em modo simulação.
  4. Agendar `intent-aggregator`, `smart-reminders` e `crm-automation-monitor` (ou remover as telas que prometem execução automática).
  5. Investigar os 401 das rotinas nos logs.
- **Escopo — NÃO fazer:** não ativar regra em massa; não apagar as regras copiadas sem a decisão; não mudar a frequência sem a decisão.
- **Arquivos/objetos esperados:** `supabase/functions/intent-aggregator/`, `supabase/functions/smart-reminders/`, `supabase/functions/crm-automation-monitor/`, `supabase/functions/automation-runner/index.ts`, `supabase/migrations/20261205181000_cron_automation_runner.sql`, `src/pages/automacoes/RuleRunDialog.tsx` (+3 nas evidências dos itens); migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (MARK-005, MARK-008); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D23 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D23 registrada item a item
  - [ ] `select count(*) from automation_rules where trigger_config->>'sentiment' = 'negativo'` → 0
  - [ ] testes novos: os 3 gatilhos avaliados em simulação devolvem "dispararia" com dado de teste
  - [ ] `select jobname from cron.job where command ilike '%intent-aggregator%' or command ilike '%smart-reminders%' or command ilike '%crm-automation-monitor%'` → jobs aprovados presentes
  - [ ] causa dos 401 registrada com o trecho do log
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E064), um por linha
  - [ ] Linha da E064 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` dos jobs novos; reverter a migration (valores antigos guardados na PR).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E065 — Publicar as funções cuja correção já está na main e não está no ar

- **Rastreio:** A5-011
- **Onda / ordem:** Onda 3 · depois de E001 e E002 · paralelizável com E048, E050, E051, E052, E053, E054 (+10 no CSV)
- **Objetivo de negócio:** correções já aprovadas passam a valer em produção.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D24 — Caminho único e aprovado para publicar funções e migrations. Sem resposta: funções e migrations continuam manuais; as etapas que dependem de publicar ficam paradas na PR.
- **Contexto mínimo (da auditoria):**
  - **A5-011** (médio ⛔) Três correções mergeadas em 12-04 não estão em produção: system-health, conversation-analyzer e… Falta: Correções mergeadas podem continuar fora do ar porque a publicação das funções é manual. Falta publicar as 3 e garantir publicação de toda função alterada.
- **Escopo — fazer:**
  1. Comparar, para cada função do repositório, a versão publicada com o HEAD (workflow `deploy-edge-functions` em `dry_run=true` ou Management API) e listar as divergentes, começando por `system-health`, `conversation-analyzer` e `abm-account-scorer`.
  2. Com aprovação, publicar as divergentes pelo workflow `deploy-edge-functions`.
- **Escopo — NÃO fazer:** não publicar função que não é do repositório; não alterar o workflow nesta etapa.
- **Arquivos/objetos esperados:** `supabase/functions/system-health/`, `supabase/functions/conversation-analyzer/`, `supabase/functions/abm-account-scorer/`.
- **Checklist de conclusão:**
  - [ ] Decisão D24 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] lista "repo × publicado" anexada antes da publicação
  - [ ] run do workflow `deploy-edge-functions` com `dry_run=false` verde (id registrado)
  - [ ] nova comparação → 0 funções do repositório divergentes
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A5-011 → resolvido (E065)
  - [ ] Linha da E065 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** republicar a versão anterior das funções pelo mesmo workflow apontando para o commit anterior.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E066 — Verificação da onda 3: o que foi entregue funciona em produção

- **Rastreio:** os 79 itens das etapas E048–E065 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 3 · depois de E048–E065 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que e-mail, WhatsApp, cadências, automações e rotinas agendadas passam a acontecer (ou saem, por decisão).
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E048–E065; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E048–E065 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir a onda 4 / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E066)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 4 — Ganhos rápidos

_Objetivo: o que já existe e só falta ligar ou corrigir em poucas linhas fica disponível para o time._

#### E067 — Quatro erros de tela em vendas com correção pequena

- **Rastreio:** A2-004, FRON-161, MARK-113, A2-014
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E068, E069, E070, E071, E072, E073 (+5 no CSV)
- **Objetivo de negócio:** "Enviar para assinatura" e o card de cadências param de dar erro, e o lead score volta a contar os negócios ativos.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A2-004** (alto 🟨) Criar pedido de assinatura falha: `document_signatures.document_id` NOT NULL não enviado. Falta: O botão 'Enviar para assinatura' continua dando erro de banco: falta enviar o id do documento ou tornar o campo opcional. Evidência: `src/hooks/useDocumentTemplates.ts:190-200`. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-161** (médio 🟨) Cadências do contato ordenam por created_at, coluna que não existe. Falta: O card de cadências do contato dá erro por ordenar por coluna que não existe: trocar para data de inscrição.
  - **MARK-113** (médio 🟨) Cadências do contato ordenadas por enrolled_at. Falta: Mesmo de FRON-161: ordenar por data de inscrição.
  - **A2-014** (baixo 🟨) Filtros por valor que o CHECK nunca aceita (resultado sempre vazio). Falta: O fator 'negócios ativos' do lead score continua sempre zero: contar na tabela de negócios. 🔄 caminho citado não existe mais.
- **Escopo — fazer:**
  1. Em `useDocumentTemplates`, enviar o `document_id` ao criar o pedido de assinatura (sem mexer no banco).
  2. Em `useCadenceEnrollments`, ordenar pela data de inscrição (`enrolled_at`) e corrigir a interface.
  3. Lead score: o widget citado pela auditoria saiu na PR #900; reconfirmar se o fator de negócios ativos (`active_deals` em `src/hooks/useLeadScore.ts`) recebe a contagem da tabela de negócios e corrigir só se ainda vier de `interactions.type='deal'`; se já estiver certo, fechar A2-014 com a prova.
- **Escopo — NÃO fazer:** não tornar `document_id` opcional no banco; não mudar pesos do lead score.
- **Arquivos/objetos esperados:** `src/hooks/useDocumentTemplates.ts`, `src/hooks/useCadenceEnrollments.ts`, `src/hooks/useLeadScore.ts`, `src/hooks/useClosingScoreAlerts.ts`; ausentes no HEAD (⚠️ confirmar na execução): `src·components·lead-score·LeadScoreWidget.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A2-004, A2-014); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: criar pedido de assinatura envia `document_id` e não devolve erro
  - [ ] `rg -n "order\('created_at'" src/hooks/useCadenceEnrollments.ts` → 0 linhas
  - [ ] `rg -n "type.*'deal'" src/hooks/useLeadScore.ts src/components/lead-scoring/` → 0 linhas
  - [ ] em produção: enviar um documento de teste para assinatura → linha criada em `document_signatures` (consulta registrada) e card de cadências abre sem erro (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A2-004, FRON-161, MARK-113, A2-014 → resolvido (E067)
  - [ ] Linha da E067 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E068 — Motivos de ganho e perda e regras de score: padrões de fábrica pela tela

- **Rastreio:** VEND-012, VEND-180
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E069, E070, E071, E072, E073 (+5 no CSV)
- **Objetivo de negócio:** quem abre Win/Loss ou a configuração de score pela primeira vez encontra os padrões em vez de tela vazia.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **VEND-012** (alto 🟨) Seed de motivos padrão de Win/Loss (seed_win_loss_defaults). Falta: A PR #734 (claude, fechada sem merge) teve o seed do corpo da funcao incorporado na main em supabase/migrations/20261214000002_recupera_seed_win_loss_defaults.sql; o grant da allowlist segue pendente. Os motivos padrão de ganho e… Evidência: `src/hooks/useWinLoss.ts:235`. 🔄 PR #734 não está aberta nem na `main`.
  - **VEND-180** (médio 🟨) Configuração de regras e thresholds de lead score. Falta: A tela de configuração de score abre vazia. Faltam o botão 'Restaurar padrões', que já tem a RPC pronta, o estado vazio e a criação de regras e faixas. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Conferir em produção se `seed_win_loss_defaults` tem permissão de execução para usuário logado e a guarda de `auth.uid()` (o corpo já está na main; a permissão ficou pendente).
  2. Abrir migration com o GRANT e a guarda.
  3. Na tela de regras de score, criar estado vazio, botão "Restaurar padrões" (chamando `seed_lead_score_defaults`) e criação de regra e faixa.
- **Escopo — NÃO fazer:** não rodar o seed em nome de usuários; não alterar o conteúdo dos motivos padrão.
- **Arquivos/objetos esperados:** `src/hooks/useWinLoss.ts`, `supabase/migrations/20261214000002_recupera_seed_win_loss_defaults.sql`, `src/components/lead-scoring/ThresholdsEditor.tsx`, `supabase/functions/lead-scorer/index.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-012, VEND-180); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `select has_function_privilege('authenticated','public.seed_win_loss_defaults()','execute')` → true ⚠ confirmar assinatura
  - [ ] teste de RLS/pgTAP novo: usuário A roda o seed e só cria linhas dele
  - [ ] `rg -n "seed_lead_score_defaults" src/` → ≥ 1 chamada
  - [ ] em produção, usuário de teste sem motivos clica em restaurar → motivos aparecem (print)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: VEND-012, VEND-180 → resolvido (E068)
  - [ ] Linha da E068 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `REVOKE EXECUTE` da função; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E069 — Listas e segmentos de marketing: nome em vez de código e público levado junto

- **Rastreio:** MARK-054, MARK-061, A1-014
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E070, E071, E072, E073 (+5 no CSV)
- **Objetivo de negócio:** a lista de MQLs mostra o nome do contato, e criar campanha a partir de um segmento já leva o público filtrado.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **MARK-054** (médio 🟦) 'Ver todos os MQLs': listagem completa. Falta: A lista de MQLs já abre inteira, mas mostra código em vez do nome do contato e não pagina.
  - **MARK-061** (médio 🟦) Segmentação comportamental: botões Automação e Criar campanha, lista e templates sem efeito. Falta: Botões já funcionam, mas criar campanha e automação não levam o público filtrado junto.
  - **A1-014** (baixo 🟨) Copiar template em "Sugestões por perfil" não registra o uso. Falta: Copiar um template sugerido não conta como uso, então o ranking de templates fica errado. Falta registrar o uso ao copiar.
- **Escopo — fazer:**
  1. Na lista de MQLs, mostrar o nome do contato e paginar.
  2. Em "Criar campanha" e "Automação" da segmentação comportamental, levar o segmento filtrado para a tela seguinte.
  3. Em "Sugestões por perfil", registrar o uso ao copiar um template.
- **Escopo — NÃO fazer:** não mudar os critérios de segmentação.
- **Arquivos/objetos esperados:** `src/components/crm/marketing/components/MQLManager.tsx`, `src/components/triggers/ProfileBasedSuggestions.tsx`, `src/components/crm/marketing/components/BehavioralSegmentation.tsx`.
- **Checklist de conclusão:**
  - [ ] `rg -n "Lead #" src/components/crm/marketing/components/MQLManager.tsx` → 0 linhas
  - [ ] teste novo: criar campanha a partir do segmento chega em /campanhas com os destinatários do filtro
  - [ ] `rg -n "onCopy=\{\(\) => \{\}\}" src/components/triggers/ProfileBasedSuggestions.tsx` → 0 linhas
  - [ ] em produção: lista de MQLs com nomes e paginação (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: MARK-054, MARK-061, A1-014 → resolvido (E069)
  - [ ] Linha da E069 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E070 — Contatos e empresas: ações que existem no código e nunca foram ligadas

- **Rastreio:** A1-011, FRON-164, FRON-030, FRON-232, VEND-142, VEND-013 · se reabertos na E002: A1-002
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E072, E073, E074 (+2 no CSV)
- **Objetivo de negócio:** o vendedor acha a deduplicação pelo menu, edita evento na Ficha 360 e usa as ações rápidas que hoje ficam escondidas.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A1-011** (baixo 🟦) Ações de menus rápidos e de massa nunca ligadas (callbacks opcionais nunca passados). Falta: Ações rápidas de e-mail em massa, favoritar, nova interação e tag seguem escondidas: ligar ou remover.
  - **FRON-164** (médio 🟦) /deduplicacao só acessível pelo Ctrl+K. Falta: A tela de deduplicação só abre pelo Ctrl+K. Falta um link nas listas de Contatos/Empresas ou no menu.
  - **FRON-030** (baixo 🟦) Edição inline de eventos na Ficha 360. Falta: Na Ficha 360 já dá para incluir e remover eventos; falta editar um evento existente.
  - **FRON-232** (baixo ❌) Dependências entre campos (Tipo de Contato sugere Cargo). Falta: Ao escolher o Tipo de Contato, sugerir um Cargo coerente, combinando com a sugestão que já vem do setor da empresa. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-142** (baixo 🟦) Grupos econômicos: vincular/desvincular empresa. Falta: Já dá para incluir empresa num grupo econômico (tela Carteira em lote); falta desvincular e definir qual tabela de grupos vale.
  - **VEND-013** (médio 🟦) CR8: chamadas com parâmetros/colunas errados (conjunto). Falta: As ferramentas do mcp-server já usam as colunas certas. Falta ligar a fusão de empresas a um botão na tela ou removê-la. 🔄 arquivo citado mudou após a auditoria.
  - **A1-002** (médio 🟨 ↩️) Página de detalhe do contato não tem botão "Editar". Falta: Na ficha do contato continua sem botão Editar para nome, e-mail, telefone, cargo e empresa. Falta abrir o formulário de edição já preenchido.
- **Escopo — fazer:**
  1. Ligar ou remover as ações rápidas e de massa nunca passadas (e-mail em massa, favoritar, nova interação, tag).
  2. Pôr o link de /deduplicacao nas listas de Contatos e Empresas ou no menu.
  3. Permitir editar um evento existente na Ficha 360.
  4. Sugerir Cargo a partir do Tipo de Contato.
  5. Criar "desvincular" do grupo econômico e registrar qual tabela de grupos vale.
  6. Ligar a fusão de empresas a um botão na tela de deduplicação ou removê-la da lista liberada.
- **Escopo — NÃO fazer:** não ligar exclusão de interação (regra do dono: interações nunca são apagadas); não fundir empresas sem confirmação na tela.
- **Arquivos/objetos esperados:** `src/pages/Contatos.tsx`, `src/pages/Empresas.tsx`, `src/components/command/commandRegistry.ts`, `supabase/functions/mcp-server/index.ts`, `src/pages/ContatoDetalhe.tsx`, `src/pages/empresas/EmpresasContent.tsx` (+5 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-232, VEND-013); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "/deduplicacao" src/components/layout src/pages/Contatos.tsx src/pages/Empresas.tsx` → ≥ 1 link
  - [ ] testes novos: editar evento na Ficha 360; desvincular empresa do grupo
  - [ ] `rg -n "merge_companies" src/` → ≥ 1 chamada de tela, ou função fora de `ALLOWED_RPCS`
  - [ ] para cada ação rápida: ligada (arquivo:linha) ou prop removida — tabela na PR
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E070), um por linha
  - [ ] Linha da E070 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E071 — Tela de conexões e servidor MCP: testes que falham sempre e validação frouxa

- **Rastreio:** FNC-006, A2-013, EDGE-021, EDGE-189, FNC-037 · se reabertos na E002: INFR-033
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E072, E073, E074 (+4 no CSV)
- **Objetivo de negócio:** "Testar conexão" e "Re-descobrir schema" voltam a funcionar, e o servidor MCP passa a recusar parâmetro inválido com erro claro.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FNC-006** (médio 🟨) Testar conexão já salva envia a config mascarada ("\*\*\*") ao connection-tester. Falta: 'Testar conexão' de uma conexão já salva testa com '\*\*\*' e falha. Falta usar o segredo guardado quando o usuário não digitar um novo. 🔄 arquivo citado mudou após a auditoria.
  - **A2-013** (baixo 🟨) connection-introspect lê `information_schema` pelo PostgREST. Falta: 'Re-descobrir schema' de uma conexão continua voltando sem tabelas. Falta ler o catálogo por RPC ou pelo endpoint OpenAPI. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-021** (baixo 🟨) Cliente MCP (consumir servidor MCP externo). Falta: Testar uma conexão do tipo MCP falha sempre. Falta pôr o campo de endereço no formulário ou mudar o teste para o servidor MCP interno. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-189** (baixo 🟨) mcp-server com rate limit (120/min/token) e Zod JSON-RPC estrito. Falta: Tornar a validação do servidor MCP estrita: lista fechada de métodos e esquema para os parâmetros de cada ferramenta. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-037** (baixo 🟨) Validação Zod 'por tool' no mcp-server não existe (só o envelope JSON-RPC). Falta: As ferramentas do mcp-server aceitam qualquer valor nos parâmetros. Falta validar cada ferramenta (id no formato certo, estágio válido) e responder erro claro. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-033** (crítico ❌ ↩️) Testes de isolamento de tenant do mcp-server. Falta: Criar a suíte que prova que o token de um cliente não lê nem grava dados de outro pelo mcp-server. 🔄 PR #944 já está na `main`.
- **Escopo — fazer:**
  1. Em `connection-tester`, usar o segredo guardado quando o campo chega mascarado.
  2. Para conexão do tipo MCP, pôr o campo de endereço no formulário ou apontar o teste para o servidor interno.
  3. Em `connection-introspect`, ler o catálogo por RPC ou pelo OpenAPI em vez de `information_schema` via PostgREST.
  4. Em `mcp-server`, fechar a lista de métodos e criar um esquema por ferramenta.
- **Escopo — NÃO fazer:** não devolver segredo decifrado para o navegador; não adicionar ferramenta nova ao MCP.
- **Arquivos/objetos esperados:** `supabase/functions/connection-tester/`, `supabase/functions/connection-introspect/`, `supabase/functions/mcp-server/`, `supabase/functions/connection-introspect/index.ts`, `supabase/functions/connection-tester/index.ts`, `supabase/functions/mcp-server/index.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FNC-006, A2-013, EDGE-021, EDGE-189, FNC-037); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: testar conexão salva com config mascarada → usa o segredo guardado
  - [ ] teste novo: `connection-introspect` devolve ≥ 1 tabela no banco de teste
  - [ ] `rg -n "information_schema" supabase/functions/connection-introspect/index.ts` → 0 linhas via `from(`
  - [ ] teste novo no `mcp-server`: método fora da lista → erro JSON-RPC; `stage` inválido → erro de validação
  - [ ] em produção, botão "Testar conexão" numa conexão salva → sucesso (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E071), um por linha
  - [ ] Linha da E071 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E072 — Assistente de IA lembra a conversa recente e abre já com o contato ou a empresa

- **Rastreio:** A2-007, FNC-009, FNC-010
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E070, E071, E073 (+5 no CSV)
- **Objetivo de negócio:** o assistente para de responder olhando só o começo da conversa e passa a ser aberto pela ficha do cliente, já com o contexto.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A2-007** (médio 🟨) Assistente de IA não recebe contexto da empresa (companies.name/city/state). Falta: O assistente já pede os campos certos da empresa. Falta tratar o erro da consulta, para não perder o contexto em silêncio se algo falhar. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-009** (médio 🟨) Assistente envia à IA as 20 PRIMEIRAS mensagens da thread, não as 20 últimas. Falta: Depois de 20 mensagens, o assistente esquece a conversa recente e responde olhando só o começo. Falta mandar as 20 últimas mensagens. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-010** (médio 🟦) Contexto de contato/empresa do Assistente nunca é vinculado pela UI. Falta: O assistente já saberia ler a empresa e o contato, mas nenhuma ficha abre o assistente já com esse contexto. Falta um botão 'Perguntar à IA' na ficha do contato e da empresa.
- **Escopo — fazer:**
  1. Em `ai-assistant`, mandar as 20 últimas mensagens da conversa (hoje vão as 20 primeiras) e tratar o erro da consulta de empresa em vez de seguir sem contexto.
  2. Criar o botão "Perguntar à IA" na ficha do contato e na da empresa, abrindo `/assistente` com o vínculo preenchido (`createThread` com o id).
- **Escopo — NÃO fazer:** não mudar o prompt de sistema nem o modelo; não enviar à IA campos além dos que a função já lê.
- **Arquivos/objetos esperados:** `supabase/functions/ai-assistant/`, `supabase/functions/ai-assistant/index.ts`, `src/pages/Assistente.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A2-007, FNC-009); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: conversa com 30 mensagens → as 20 enviadas são as últimas
  - [ ] teste novo: erro na consulta de empresa → resposta informa contexto indisponível (não segue calado)
  - [ ] `rg -n "createThread\(" src/` → ≥ 1 chamada com contato/empresa
  - [ ] em produção: abrir o assistente pela ficha de um contato de teste → a conversa nasce vinculada (consulta em `ai_chat_threads` registrada)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A2-007, FNC-009, FNC-010 → resolvido (E072)
  - [ ] Linha da E072 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E073 — Próxima melhor ação e ações de IA: sinais completos e aviso claro quando a IA cai

- **Rastreio:** FNC-031, IA_I-122, IA_I-118, IA_I-099 · se reabertos na E002: IA_I-109
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E070, E071, E072 (+5 no CSV)
- **Objetivo de negócio:** a recomendação usa os sinais prometidos, e quando a IA está fora o vendedor lê "IA indisponível, tente depois" em vez de erro técnico.
- **Tipo:** função de servidor (edge) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FNC-031** (médio 🟨) Next-Best-Action: sinais prometidos não são agregados, signals_snapshot não é gravado e 429/402 não… Falta: A próxima melhor ação ainda decide sem o score do lead, a tendência de sentimento e os dias sem contato, e não registra os sinais usados. Falta incluir esses sinais e tratar os erros de limite da IA. 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-122** (baixo 🟨) Refino de e-mail por IA (ai-email-refine). Falta: Quando a IA estiver fora do ar ou sem créditos, o refinador de e-mail precisa mostrar uma mensagem clara e deixar o texto original intacto. 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-118** (médio 🟨) Ações IA do contato (useEdgeFunctionActions): contrato de resposta/erro tipado. Falta: As ações de IA do contato mostram o nome técnico da função quando falham e não diferenciam erro de 'sem resultado'. Falta mensagem clara em português e validação da resposta.
  - **IA_I-099** (baixo 🟨) Sugestões de oferta (generate-offer-suggestions) rotuladas como IA, mas determinísticas. Falta: Trocar o rótulo para 'recomendação por regras', porque não é IA, ou de fato usar IA para ordenar as ofertas.
  - **IA_I-109** (alto 🟨 ↩️) Graceful degradation / fallbacks de IA ausentes. Falta: Quando a IA cai, a maioria das telas mostra um erro genérico em vez de 'IA indisponível, tente depois'. Falta esse aviso nos hooks e o tratamento de erro na próxima melhor ação. 🔄 PR #943 já está na `main`.
- **Escopo — fazer:**
  1. Em `next-best-action`, incluir score do lead, tendência de sentimento e dias sem contato, gravar `signals_snapshot` e tratar 429/402/503.
  2. Em `useEdgeFunctionActions`, tipar a resposta, diferenciar erro de "sem resultado" e mostrar mensagem em português sem o nome técnico da função.
  3. Em `ai-email-refine`/`useEmailRefine`, tratar 503 e manter o texto original.
  4. Trocar o rótulo de `generate-offer-suggestions` para "recomendação por regras" (não é IA).
- **Escopo — NÃO fazer:** não trocar o modelo; não transformar a sugestão de oferta em IA nesta etapa.
- **Arquivos/objetos esperados:** `supabase/functions/next-best-action/`, `src/hooks/useEdgeFunctionActions.ts`, `supabase/functions/ai-email-refine/`, `src/hooks/useEmailRefine.ts`, `supabase/functions/generate-offer-suggestions/`, `supabase/functions/next-best-action/index.ts` (+3 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FNC-031, IA_I-122); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: resposta de `next-best-action` grava `signals_snapshot` com os 3 sinais
  - [ ] teste novo: 429/402/503 → mensagem "IA indisponível" e texto original preservado no refino
  - [ ] `rg -n "Erro ao executar \$\{fnName\}" src/hooks/useEdgeFunctionActions.ts` → 0 linhas
  - [ ] `rg -n "Sugestões de oferta geradas" src/hooks/useEdgeFunctionActions.ts` → texto sem "IA"/"✨"
  - [ ] em produção, uma próxima melhor ação gerada tem `signals_snapshot` preenchido (consulta registrada)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FNC-031, IA_I-122, IA_I-118, IA_I-099 → resolvido (E073)
  - [ ] Linha da E073 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E074 — Testes rápidos que hoje passam sem testar nada

- **Rastreio:** FNC-035, INFR-212, INFR-295
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E070, E071, E072 (+5 no CSV)
- **Objetivo de negócio:** o teste rápido volta a acusar quando Kanban, Inbox ou Ask CRM quebram.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FNC-035** (médio 🟨) e2e/smoke.spec.ts: jornadas B e C usam seletores que não existem no app. Falta: Duas das três jornadas do teste rápido procuram elementos que não existem na tela. Falta marcar o Kanban e ajustar a jornada do Inbox.
  - **INFR-212** (médio 🟨) gap-modules-smoke: skip incondicional e asserções fracas. Falta: O teste do Ask CRM tem que mandar a pergunta e conferir a resposta sem se pular sozinho; a LP tem que validar o conteúdo publicado; cada tela tem que conferir um elemento próprio.
  - **INFR-295** (médio ❌) E2E dedicada: Ask CRM. Falta: Teste automático que manda uma pergunta ao Ask CRM e confere a resposta, o carregamento e o erro.
- **Escopo — fazer:**
  1. Marcar o Kanban com `data-testid="deal-card"` e `data-stage` (ou ajustar os seletores do `e2e/smoke.spec.ts` para o que existe).
  2. Ajustar a jornada do Inbox.
  3. No `e2e/gap-modules-smoke.spec.ts`, remover o `test.skip(true)` do Ask CRM e conferir resposta, carregamento e erro.
  4. Dar a cada tela um elemento próprio conferido.
- **Escopo — NÃO fazer:** não aumentar o escopo para specs novas (são outras etapas).
- **Arquivos/objetos esperados:** `e2e/smoke.spec.ts`, `e2e/gap-modules-smoke.spec.ts`.
- **Checklist de conclusão:**
  - [ ] `rg -n "test.skip\(true\)" e2e/gap-modules-smoke.spec.ts` → 0
  - [ ] `rg -n "deal-card|data-stage" src` → ≥1 (ou seletores do smoke trocados)
  - [ ] run do Playwright no CI com as jornadas B e C executadas e verdes (id do run)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FNC-035, INFR-212, INFR-295 → resolvido (E074)
  - [ ] Linha da E074 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E075 — Central de notificações: um sino só, lendo o banco, com adiar e ligar agora

- **Rastreio:** FRON-012, FRON-020, VEND-206, VEND-201 · se reabertos na E002: FRON-176
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E070, E071, E072 (+5 no CSV)
- **Objetivo de negócio:** o aviso lido num computador não volta no outro, e o vendedor adia um lembrete com um clique.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-012** (médio 🟦) Central de notificações persistida e sincronizada (tabela notifications sem leitor). Falta: As notificações salvas já aparecem na página de notificações. Falta o sino do topo ler essa tabela e controlar 'já avisado' no banco. 🔄 PR #766 não está aberta nem na `main`.
  - **FRON-020** (médio 🟦) Ações rápidas nas notificações. Falta: A notificação já abre o registro e pode ser dispensada. Falta 'Ligar agora', 'Adiar 1 dia' e juntar os sinos.
  - **VEND-206** (médio 🟦) Hooks sem consumidor de Pipeline, Tarefas e Follow-up (E-M08). Falta: Adiar lembrete/tarefa existe no código mas não tem botão. Falta ligar na tela de Tarefas ou apagar. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-201** (baixo ⬛) Follow-ups pendentes (versão RPC) com hook morto (E-R05). Falta: Continua no código uma segunda versão, sem uso, da lista de follow-ups pendentes. Falta apagá-la para não ser ligada por engano. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-176** (médio 🟦 ↩️) Adiar lembrete (snooze) sem UI. Falta: Não dá para adiar um lembrete. Falta o botão 'Adiar' (1h, 4h, 24h) em Tarefas e no Inbox. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Fazer o sino do cabeçalho ler a tabela `notifications` e controlar "já avisado" no banco (conferir o que a PR #766 trazia; ela não está mais aberta).
  2. Juntar os sinos.
  3. Criar "Adiar" (1h, 4h, 24h) em Tarefas e no Inbox usando `useSnoozeReminder`, e as ações "Ligar agora" e "Adiar 1 dia" na notificação (FRON-176 consta como resolvido e reaberto — ver reconciliação).
  4. Apagar o hook duplicado `usePendingFollowups` de `useInteractionsRpc`.
- **Escopo — NÃO fazer:** não criar segundo armazenamento de "lido"; não remover o hook vivo de follow-ups.
- **Arquivos/objetos esperados:** `src/hooks/usePendingFollowups.ts`, `src/hooks/useInteractionsRpc.ts`, `src/components/layout/Header.tsx`, `src/hooks/useNotificacoesLista.ts`, `src/hooks/useNotifications.ts`, `src/components/notifications/NotificationCenter.tsx` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-012, VEND-206, VEND-201); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "localStorage" src/components/layout/Header.tsx` → 0 usos para dedupe de notificação
  - [ ] `rg -n "useSnoozeReminder\(" src/ --glob "*.tsx"` → ≥ 1 consumidor
  - [ ] `rg -n "export function usePendingFollowups" src/hooks/useInteractionsRpc.ts` → 0 linhas
  - [ ] em produção: marcar como lida num navegador → some no outro (2 prints)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FRON-012, FRON-020, VEND-206, VEND-201 → resolvido (E075)
  - [ ] Linha da E075 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E076 — Atalhos de teclado: funcionar ou sair da lista

- **Rastreio:** FRON-023, FRON-024, FRON-026, FNC-036, FRON-109
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E071, E072, E073 (+4 no CSV)
- **Objetivo de negócio:** a janela de atalhos mostra só o que funciona na tela aberta, e nada dispara em dobro.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-023** (médio 🟦) Atalhos de teclado sem ouvinte (14/15 eventos) e cheatsheet anunciando atalhos inexistentes. Falta: Fazer funcionar ou tirar os atalhos que ainda não fazem nada e gerar a lista de atalhos a partir do que existe. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-024** (baixo 🟨) Cheatsheet de atalhos (?) global. Falta: Em Contatos, os atalhos disparam em dobro e abrem duas janelas de ajuda. Falta deixar uma janela só e tirar a duplicata. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-026** (baixo 🟦) Overlay de atalhos KeyboardShortcutsDialogEnhanced. Falta: Fazer a janela de atalhos listar os atalhos que realmente valem na tela aberta. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-036** (baixo 🟦) Atalhos contextuais prometidos (Pipeline J/K, Inbox R) não registrados no registry. Falta: Criar os atalhos de teclado prometidos (J/K para navegar no Pipeline, R no Inbox) ou tirar a promessa do documento. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-109** (baixo 🟦) Busca global sincronizada com a URL e com atalhos. Falta: A busca já vai para o link. Falta definir se o ⌘K abre a busca global ou a barra de comandos (hoje as duas se anunciam com o mesmo atalho).
- **Escopo — fazer:**
  1. Ligar ou remover os atalhos sem ouvinte (editar, excluir e selecionar tudo).
  2. Tirar a segunda chamada dos atalhos e a segunda janela de ajuda em Contatos.
  3. Fazer a janela de atalhos listar a partir do registro (`getRegisteredShortcuts`).
  4. Criar J/K no Pipeline e R no Inbox ou tirar a promessa do documento.
  5. Definir se Ctrl+K abre a busca global ou a barra de comandos e deixar um só.
- **Escopo — NÃO fazer:** não criar atalho que apaga sem confirmação.
- **Arquivos/objetos esperados:** `src/pages/Contatos.tsx`, `src/components/layout/AppLayout.tsx`, `src/hooks/useGlobalSearch.ts`, `src/components/keyboard/KeyboardShortcutsDialogEnhanced.tsx`, `src/lib/keyboardShortcutRegistry.ts`, `src/pages/Pipeline.tsx` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-023, FRON-024, FRON-026, FNC-036); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: cada atalho listado na janela tem ouvinte (lista gerada do registro)
  - [ ] `rg -n "useKeyboardShortcutsEnhanced\(\)" src/pages/Contatos.tsx` → 0 linhas
  - [ ] `rg -n "getRegisteredShortcuts" src/components/keyboard` → ≥ 1 uso
  - [ ] em produção: Ctrl+K abre um único componente (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E076), um por linha
  - [ ] Linha da E076 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E077 — Um menu só: o do celular e o do admin gerados da mesma lista do computador

- **Rastreio:** A1-008, FRON-032, FRON-033, FRON-141, FRON-189, FRON-190, FRON-191, FRON-192, FRON-193, FRON-194, FRON-195, FRON-198, FRON-204, FRON-206, FRON-207, FRON-209, FRON-210, FRON-222, FRON-303
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E071, E072, E073 (+4 no CSV)
- **Objetivo de negócio:** toda tela que existe tem entrada no menu, no computador e no celular, e o admin acha painel, conexões e telemetria sem decorar atalho.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A1-008** (médio 🟦) Menu mobile não tem ~20 itens do menu desktop (Tarefas, Marketing, Cadastro, todo o Admin). Falta: No celular ainda faltam cerca de 36 itens do menu (Tarefas, Marketing, Cadastro, Admin). Falta gerar o menu do celular da mesma lista do computador. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-032** (médio 🟦) Entrada da área Admin na navegação principal. Falta: O painel admin, Conexões e Telemetria continuam sem entrada no menu. Falta adicioná-los e unificar as listas de links admin. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-033** (baixo ⬛) Navegação admin no mobile e AdminLayout em todas as páginas admin. Falta: Um layout único para todas as telas de administração, com o menu admin também no celular.
  - **FRON-141** (baixo 🟦) Component Gallery sem link na navegação. Falta: Pôr o link da Galeria de Componentes no menu do admin.
  - **FRON-189** (médio ❌) /forecasting fora da sidebar. Falta: A tela de Forecasting só abre pelo Ctrl+K. Falta o item no menu lateral e no menu do celular. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-190** (médio ❌) /revops fora da sidebar. Falta: A tela RevOps não aparece no menu. Falta o item na seção Análise.
  - **FRON-191** (médio ❌) /win-loss fora da sidebar. Falta: A tela Win/Loss não aparece no menu. Falta o item na seção Análise.
  - **FRON-192** (médio 🟦) /customer-success fora da sidebar. Falta: A tela de Customer Success existe, mas não aparece no menu. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-193** (médio 🟦) /deal-rooms fora da sidebar. Falta: Salas de negociação só abrem por link ou Ctrl+K. Falta o item no menu lateral. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-194** (médio ❌) /playbooks fora da sidebar. Falta: A tela de Playbooks não aparece no menu. Falta o item, visível só para quem tem permissão.
  - **FRON-195** (baixo 🟦) /intent só acessível pelo Ctrl+K. Falta: Pôr a tela de Intent Data no menu (seção Operacional).
  - **FRON-198** (médio ❌) Sidebar mobile sem /clientes, /eventos, /carteira, /parceiros e /admin/qualidade-cadastral. Falta: No celular faltam 5 atalhos no menu (Clientes 360, Eventos, Carteira, Fornecedores, Qualidade cadastral). Incluir no drawer, com filtro de admin nas 3 que são só de admin. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-204** (médio 🟦) /campanhas só pelo Ctrl+K e pelo Marketing Hub. Falta: Falta o item Campanhas no menu do celular. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-206** (médio ❌) /nurturing só pelo Ctrl+K. Falta: A tela de Nutrição só abre pela busca Ctrl+K: falta item no menu. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-207** (baixo 🟦) /knowledge-base só pelo Ctrl+K. Falta: Pôr a Base de Conhecimento no menu.
  - **FRON-209** (baixo 🟦) /report-builder só pelo Ctrl+K. Falta: Dar entrada no menu ao construtor de relatórios (o doc condiciona isso ao FRON-184). 🔄 arquivo citado mudou após a auditoria.
  - **FRON-210** (baixo 🟦) /relatorios-customizaveis só pelo Ctrl+K. Falta: Pôr Relatórios Customizáveis no menu.
  - **FRON-222** (médio ❌) Rótulos em inglês na UI. Falta: O menu ainda tem itens em inglês. Falta traduzir os rótulos. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-303** (baixo ⬛) Configuração dinâmica, escopo e menu gerados a partir do schema. Falta: Montar mapeamento, lista de RPCs e menu admin a partir de configuração/permissão, ou registrar por escrito que ficam fixos.
- **Escopo — fazer:**
  1. Criar a lista única de navegação (rota, rótulo em português, seção, permissão) e fazer `AppSidebar`, `MobileSidebarDrawer` e `AdminSidebar` lerem dela.
  2. Incluir as telas que hoje só abrem pelo Ctrl+K: Forecasting, RevOps, Win/Loss, Customer Success, Salas de negociação, Playbooks (com permissão), Intent, Nutrição, Base de conhecimento, Construtor de relatórios, Relatórios customizáveis, e no admin: painel, Conexões, Telemetria, Galeria de componentes.
  3. Traduzir os rótulos em inglês.
  4. Usar o layout de admin em todas as páginas /admin/\*.
  5. Registrar por escrito se mapeamento de campos e lista de funções ficam fixos.
- **Escopo — NÃO fazer:** não incluir /erp nem SMS no menu antes das decisões D42 e D36; não mostrar item de admin a quem não é admin.
- **Arquivos/objetos esperados:** `src/components/layout/AppSidebar.tsx`, `src/components/layout/MobileSidebarDrawer.tsx`, `src/components/admin/AdminSidebar.tsx`, `src/app/AppRoutes.tsx`, `src/pages/DealRooms.tsx`, `src/components/command/commandRegistry.ts` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A1-008, FRON-032, FRON-189, FRON-192, FRON-193, FRON-198, FRON-204, FRON-206, FRON-209, FRON-222); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: o conjunto de rotas do menu do celular = o do computador (filtrado por permissão)
  - [ ] `rg -n "'/forecasting'|'/revops'|'/win-loss'|'/customer-success'|'/deal-rooms'|'/playbooks'|'/intent'|'/nurturing'|'/knowledge-base'" src/` → presentes na lista única
  - [ ] `rg -n "'Network'|'Intelligence'" src/components/layout` → 0 rótulos em inglês
  - [ ] teste novo: usuário comum não vê itens de admin
  - [ ] em produção no celular: Tarefas, Marketing, Cadastro e Admin aparecem no menu (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 19 itens do rastreio → resolvido (E077), um por linha
  - [ ] Linha da E077 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E078 — Painéis de vendas: erro e vazio visíveis e conferência com dado real

- **Rastreio:** VEND-149, VEND-137, VEND-228, FNC-015, VEND-033 · se reabertos na E002: FNC-022, FNC-025, VEND-031
- **Onda / ordem:** Onda 4 · depois de E001 e E002 · paralelizável com E067, E068, E069, E070, E071, E072 (+5 no CSV)
- **Objetivo de negócio:** quando um painel falha ou não tem dado, a tela diz isso em vez de sumir com o bloco.
- **Tipo:** código-front · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **VEND-149** (médio 🟨) Comparativo temporal YoY/MoM nos dashboards. Falta: O comparativo anual some sem aviso quando dá erro ou não há dados. Falta estado de erro/vazio, o comparativo mês a mês e levar o anual para o painel principal.
  - **VEND-137** (médio 🟦) /performance sem estado de erro e com agregação no navegador. Falta: Os KPIs principais de /performance continuam sem mensagem de erro e somam tudo no navegador, o que fica lento com base grande. Falta a agregação no banco e o estado de erro da página.
  - **VEND-228** (médio ⚠️) Analytics com comparação de período e previsões. Falta: Abrir /analytics com dados reais e conferir cada bloco de comparação e previsão.
  - **FNC-015** (médio ⚠️) Matriz canal x estágio sempre vazia (sem interactions em 180d; deals = 3). Falta: Conferir no banco de produção se já há interações nos últimos 180 dias e negócios reais; o código não é o bloqueio.
  - **VEND-033** (médio ⚠️) forecast-snapshot-cron sem agendamento (histórico/acurácia de forecast). Falta: Conferir em produção se há um período de forecast aberto com previsões. Sem isso, o histórico de acurácia continua vazio. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-022** (médio 🟨 ↩️) Relatórios customizáveis aplicam filtros no cliente depois do limite de 1000 linhas: resultados… Falta: Relatórios personalizados com mais de 1000 linhas saem com filtros e totais errados. Falta filtrar no servidor e paginar a exportação. 🔄 commit `439eb56f` (2026-12-22) cita o item.
  - **FNC-025** (médio ❌ ↩️) Valor ganho do período (actual_won_amount) nunca é calculado: atingimento de quota e gap ficam… Falta: O valor ganho do período fica sempre 0, e o atingimento de meta sai errado. Falta somar os negócios ganhos do período e gravar. 🔄 commit `baa478c0` (2026-12-22) cita o item.
  - **VEND-031** (médio 🟨 ↩️) BI Avançado: rentabilidade por cliente com deals_count/total_value fixos em 0. Falta: A rentabilidade por cliente no BI Avançado mostra sempre zero negócios e zero valor. Falta somar os negócios reais de cada cliente.
- **Escopo — fazer:**
  1. No comparativo anual, mostrar estado de erro e de vazio, criar o comparativo mês a mês e levá-lo ao painel principal.
  2. Em /performance, tratar erro e mover a agregação para o banco (função ou view nova por migration, com aprovação).
  3. Abrir /analytics, a matriz canal × estágio e o histórico de previsão em produção com dados reais e registrar bloco a bloco o que aparece.
- **Escopo — NÃO fazer:** não esconder bloco com erro; não criar dado de exemplo em produção.
- **Arquivos/objetos esperados:** `src/components/analytics/YoyComparisonWidget.tsx`, `src/hooks/usePerformanceMetrics.ts`, `supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql`, `src/pages/Performance.tsx`, `src/hooks/useChannelPerformanceMatrix.ts`, `src/hooks/useForecasting.ts` (+4 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-033); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (VEND-228, FNC-015, VEND-033): resultado + decisão de fluxo
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "return null" src/components/analytics/YoyComparisonWidget.tsx` → 0 retornos silenciosos em erro/vazio
  - [ ] teste novo: erro em `usePerformanceMetrics` → mensagem e "Tentar novamente"
  - [ ] `rg -n "from\('contacts'\)" src/hooks/usePerformanceMetrics.ts` → 0 leituras de base inteira
  - [ ] tabela bloco × aparece dado (sim/não) × causa para /analytics, matriz de canal e previsão anexada
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E078), um por linha
  - [ ] Linha da E078 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR e a migration da função de agregação.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E079 — Verificação da onda 4: o que foi entregue funciona em produção

- **Rastreio:** os 63 itens das etapas E067–E078 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 4 · depois de E067–E078 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que o que já existe e só falta ligar ou corrigir em poucas linhas fica disponível para o time.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E067–E078; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E067–E078 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir a onda 5 / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E079)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 5 — Dependências-raiz de plataforma

_Objetivo: publicação de funções e migrations por caminho único e aprovado, banco de teste, CI que barra regressão, backup e observabilidade._

#### E080 — Rotinas de CI que hoje só rodam à mão: restore mensal e teste das funções

- **Rastreio:** INFR-097, INFR-257, INFR-122
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E095 (+5 no CSV)
- **Objetivo de negócio:** a restauração é testada todo mês e as funções são testadas sem depender de alguém lembrar.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-097** (alto 🟦) Restore drill recorrente (mensal) com evidência. Falta: Rodar o teste de restauração todo mês sozinho e guardar um relatório por execução.
  - **INFR-257** (médio 🟦) Smoke tests contínuos de edge functions e bancos externos. Falta: O teste rápido das funções existe, mas só roda à mão. Falta agendar e avisar quando falhar.
  - **INFR-122** (baixo ❌) Checklist operacional contínuo (logs diários, linter semanal, acessos mensal, smoke quinzenal de… Falta: Agendar o teste quinzenal das funções e automatizar a revisão diária de erros e a mensal de acessos.
- **Escopo — fazer:**
  1. Adicionar `schedule` mensal a `restore-drill.yml` gravando um relatório por execução em `docs/dr-drills/` (ou artifact com link).
  2. Adicionar `schedule` quinzenal a `smoke-edges-pendentes.yml` com aviso em caso de falha.
  3. Registrar a rotina de revisão do log de erros e de acessos.
- **Escopo — NÃO fazer:** não mudar o conteúdo dos testes.
- **Arquivos/objetos esperados:** `scripts/ci/render-workflow-docs.mjs`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "schedule:" .github/workflows/restore-drill.yml .github/workflows/smoke-edges-pendentes.yml` → 2 arquivos
  - [ ] `node scripts/ci/render-workflow-docs.mjs --check` → exit 0
  - [ ] primeiro run agendado de cada workflow verde (ids)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: INFR-097, INFR-257, INFR-122 → resolvido (E080)
  - [ ] Linha da E080 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E081 — Funções do banco iguais no repositório e em produção, com a permissão certa

- **Rastreio:** BANC-112, BANC-127, A2-009, FNC-001, A5-002
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E080, E082, E083, E084, E087, E088 (+12 no CSV)
- **Objetivo de negócio:** o que roda em produção é o que está no Git, e os painéis de admin param de dar erro de permissão.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-112** (alto 🟦) Versionar DDL de RPCs chamadas sem CREATE FUNCTION no repo. Falta: A PR #775 (claude, fechada sem merge) foi incorporada na main em supabase/migrations/20261213201500_recupera_funcoes_csv_lembretes_resumo.sql. Quase todas as funções do banco já estão guardadas no repositório. Faltam as 5 da PR… Evidência: `supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql`. 🔄 PR #775 não está aberta nem na `main`.
  - **BANC-127** (médio 🟦) Funções SQL que leem/gravam tabelas inexistentes (briefing, digest diário, sugestões). Falta: A PR #778 (claude, fechada sem merge) foi incorporada na main em supabase/migrations/20261213204500_libera_funcoes_do_resumo_operacional.sql; o lembrete inteligente continua pendente. As telas já chamam as funções de resumo e… 🔄 PR #778 não está aberta nem na `main`.
  - **A2-009** (médio 🟨) Painel de saúde do cron comportamental (admin) sem permissão para as RPCs. Falta: O painel de saúde do cron comportamental continua dando erro de permissão. Falta liberar as duas funções só para admin.
  - **FNC-001** (médio 🟨) Drift de schema: RPCs públicas de Deal Room/Forms/Lead Magnet estão SECURITY DEFINER com… Falta: As funções públicas da sala de negócio e dos formulários estão diferentes no banco e no repositório. Falta decidir o modelo e registrar em migration. 🔄 caminho citado não existe mais.
  - **A5-002** (médio ❌) Analytics RPCs seguem SECURITY INVOKER, embora a #379 diga ter aplicado SECURITY DEFINER. Falta: Falta decidir e registrar como os painéis de análise acessam os dados (hoje dependem das regras de cada tabela).
- **Escopo — fazer:**
  1. Comparar `pg_get_functiondef` de produção com o repositório para as funções citadas (as 5 recuperadas em 20261213201500, as de Deal Room/Forms/Lead Magnet e as de resumo/briefing) e registrar as diferenças.
  2. Migration que registra o modelo decidido (DEFINER com `search_path` ou INVOKER) para as públicas de Deal Room/Forms/Lead Magnet.
  3. Dar EXECUTE com guarda de admin a `get_behavioral_regen_cron_health` e `simulate_behavioral_regen_alert`.
  4. Registrar em ADR como as RPCs de analytics acessam os dados.
- **Escopo — NÃO fazer:** não alterar corpo de função além do necessário para a paridade.
- **Arquivos/objetos esperados:** `supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql`, `supabase/migrations/20261213201500_recupera_funcoes_csv_lembretes_resumo.sql`, `src/hooks/useResumoOperacional.ts`, `supabase/migrations/20261213204500_libera_funcoes_do_resumo_operacional.sql`, `src/components/admin/BehavioralRegenCronHealth.tsx`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20260723132318_35e7a45e-...sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-112, BANC-127, FNC-001); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] diff "produção × repositório" das funções citadas anexado e vazio após a migration
  - [ ] em produção, o painel de saúde do cron comportamental abre como admin sem erro de permissão (id do request)
  - [ ] `tests/rls/` verde no CI
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E081), um por linha
  - [ ] Linha da E081 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** bloco de rollback restaura as definições anteriores.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E082 — Varredura de segredos no repositório inteiro e artefatos do CI sem dado pessoal

- **Rastreio:** SEGU-010, INFR-024, INFR-138, SEGU-189
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** token novo vazado é pego antes do merge e relatório de teste não guarda dado de cliente.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-010** (alto 🟦) Secret scanning real (gitleaks/trufflehog com padrão sbp_) no CI e no GitHub. Falta: O CI já procura tokens vazados em parte do código. Falta varrer o repositório inteiro e o histórico e ligar as opções extras de varredura no GitHub. Evidência: `scripts/migration/functions/secrets-leak-scan.sh`.
  - **INFR-024** (médio 🟦) deploy-all.sh executar secrets-leak-scan.sh antes de publicar. Falta: Rodar a varredura de segredos também imediatamente antes de publicar as funções, abortando se achar algo. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-138** (médio ❌) Testes de security headers e CORS. Falta: Teste automático que confere os cabeçalhos de segurança do site. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-189** (baixo 🟨) Artefatos de CI sem PII (mascaramento/acesso). Falta: Reduzir o tempo de guarda e mascarar os relatórios do teste de tela, ou garantir que os testes só vejam dados fictícios (hoje abrem contato real). 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Ampliar `secrets-leak-scan.sh` (ou gitleaks) para o repositório inteiro e o histórico.
  2. Rodar a varredura também antes de publicar funções.
  3. Criar teste que confere os cabeçalhos de segurança do site.
  4. Reduzir a retenção do `playwright-report` e mascarar ou usar só dado fictício nas specs que abrem contato.
  5. Dono liga as opções extras de secret scanning no GitHub.
- **Escopo — NÃO fazer:** não imprimir o segredo encontrado no log do CI.
- **Arquivos/objetos esperados:** `scripts/migration/functions/secrets-leak-scan.sh`, `scripts/migration/functions/deploy-all.sh`, `e2e/contato-carnegie.spec.ts`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-024, INFR-138, SEGU-189); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "secrets-leak-scan|gitleaks" .github/workflows/` → presente em `ci.yml` e em `deploy-edge-functions.yml`
  - [ ] `rg -n "retention-days" .github/workflows/ci.yml` → valor menor que 30 no upload do relatório
  - [ ] `curl -sI https://singu-v2.vercel.app | rg -i "x-frame-options|x-content-type-options"` → 2 cabeçalhos, e o teste automático correspondente verde no CI
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: SEGU-010, INFR-024, INFR-138, SEGU-189 → resolvido (E082)
  - [ ] Linha da E082 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E083 — Teste real de cada função de servidor e prova do que nunca rodou

- **Rastreio:** IA_I-059, A3-007, EDGE-157, A3-012, EDGE-121, VEND-052, A3-011
- **Onda / ordem:** Onda 5 · depois de E003 · paralelizável com E080, E081, E082, E084, E085, E086 (+18 no CSV)
- **Objetivo de negócio:** saber, com prova, quais funções respondem e gravam, quais falham e quais ninguém usa.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma própria; parada enquanto D01 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **IA_I-059** (alto ⚠️) EFs de IA/Firecrawl/voz sempre 500 ou não validadas (CR4: objeções, busca semântica/conversacional… Falta: Falta chamar cada função de IA de verdade e conferir que ela responde sem erro e grava o resultado.
  - **A3-007** (médio ⚠️) 88 das 114 edges não receberam nenhuma chamada em 7 dias; 51 nunca gravaram nada. Falta: Falta um teste real de cada função (chamada e conferência da tabela) e decidir quais remover.
  - **EDGE-157** (médio ⚠️) Demais EFs (INV/16, 20, 26, 28, 30, 37 e mais 11): deploy, contrato remoto e fluxos não executados. Falta: Rodar cada fluxo com dado real em produção e conferir resposta e gravação no banco.
  - **A3-012** (baixo ⚠️) Pré-voo CORS sem a chamada real em várias edges do front. Falta: Registrar no log a origem recusada pelo CORS e comparar com o domínio de produção, para saber se comissões e win/loss falham por bloqueio. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-121** (médio ⚠️) RPC get_contact_sidebar_by_phone para o Zapp Web V2. Falta: Abrir o repo Zapp Web V2 e confirmar se a edge crm-integration chama get_contact_sidebar_by_phone. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-052** (médio ⚠️) Deal Room: saúde (deal-room-health retorna 500). Falta: Chamar a saúde de um Deal Room real e conferir se responde sem erro.
  - **A3-011** (baixo ⚠️) bulk-revalidate responde 200 mas a fila de validação não cresce desde 25/11. Falta: Conferir em produção se a revalidação em massa está realmente enfileirando itens.
- **Escopo — fazer:**
  1. Montar o roteiro: para cada função publicada, uma chamada real com usuário de teste e a consulta da tabela que ela deveria gravar.
  2. Rodar o roteiro e registrar resultado (200/erro, gravou/não gravou), começando pelas de IA (objeções, busca semântica e conversacional, análise social, win/loss) e incluindo a saúde de um Deal Room real.
  3. Conferir em produção se a revalidação em massa de fato enfileira itens (`validation_queue`).
  4. Registrar no log a origem recusada pelo CORS e comparar com o domínio de produção.
  5. Abrir o repositório do Zapp Web V2 e confirmar se a função `crm-integration` chama `get_contact_sidebar_by_phone`.
  6. Para cada falha, abrir item no inventário apontando a etapa que a corrige (ou "Achado fora de escopo" se não houver).
- **Escopo — NÃO fazer:** não corrigir as funções nesta etapa; não chamar função que envia mensagem, SMS ou e-mail a cliente real; não gravar em dado de cliente.
- **Arquivos/objetos esperados:** `supabase/functions/_shared/auth.ts`, `supabase/tests/get_contact_sidebar_by_phone.sql`, `supabase/functions/deal-room-health/index.ts`, `supabase/functions/bulk-revalidate/index.ts`, `src/hooks/useBulkRevalidate.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A3-012, EDGE-121); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] planilha função × chamada × código HTTP × tabela × gravou anexada, com 0 linhas em branco
  - [ ] contagem registrada: funções sem chamada em 7 dias (antes: 88 de 114)
  - [ ] resultado da busca no repositório do Zapp Web V2 por `get_contact_sidebar_by_phone` registrado (arquivo:linha ou "não chama")
  - [ ] `rg -n "origin" supabase/functions/_shared/auth.ts` → log da origem recusada presente
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: os 7 itens do rastreio → verificado (E083), um por linha
  - [ ] Linha da E083 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E084 — CI acusa quando os tipos do banco ficam diferentes do banco

- **Rastreio:** INFR-047, A1-016
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** mudança no banco que quebra a tela é pega antes de ir ao ar.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-047** (médio ❌) Gate de drift do types.ts no CI. Falta: Passo no CI que gera os tipos do banco e reprova se o arquivo do repo estiver diferente.
  - **A1-016** (baixo ⬛) 12 RPCs e 1 tabela chamadas com cast porque faltam em `types.ts`. Falta: Remover os 3 casts desnecessários e regenerar os tipos para incluir social_insights, para que mudança no banco quebre a checagem de tipos. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Criar o passo que gera os tipos do banco e reprova se `src/integrations/supabase/types.ts` divergir.
  2. Regenerar os tipos para incluir `social_insights`.
  3. Remover os casts `as never` de `PublicForm.tsx`, `PublicLeadMagnet.tsx` e `PublicSurvey.tsx`.
- **Escopo — NÃO fazer:** não editar `types.ts` à mão.
- **Arquivos/objetos esperados:** `src/integrations/supabase/types.ts`, `src/pages/PublicForm.tsx`, `src/pages/PublicLeadMagnet.tsx`, `src/pages/PublicSurvey.tsx`, `src/hooks/useMQL.ts`, `src/hooks/useSocialInsights.ts`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A1-016); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "gen types|gen-supabase-types" .github/workflows/ci.yml` → ≥1
  - [ ] `rg -n "as never" src/pages/PublicForm.tsx src/pages/PublicLeadMagnet.tsx src/pages/PublicSurvey.tsx` → 0
  - [ ] `rg -n "social_insights" src/integrations/supabase/types.ts` → ≥1
  - [ ] `npm run typecheck` → 0 erros
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: INFR-047, A1-016 → resolvido (E084)
  - [ ] Linha da E084 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E085 — Edição de contato e empresa: avisar conflito e respeitar ajuste manual

- **Rastreio:** VEND-120, VEND-028
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E080, E082, E083, E084, E086, E087 (+15 no CSV)
- **Objetivo de negócio:** duas abas abertas não sobrescrevem uma à outra sem aviso, e o ajuste manual de métrica não some no próximo recálculo.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **VEND-120** (médio ⛔) Optimistic locking ponta a ponta em contacts/companies (conflito entre abas). Falta: Edições de tags, comportamento, DISC, cadência e PNL ainda podem sobrescrever a de outra aba sem aviso. Falta exigir a versão em todos e avisar o conflito. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-028** (médio 🟨) Override manual de métricas do contato aplicado nos cálculos. Falta: O ajuste manual de métricas do contato é apagado no próximo recálculo. Falta os cálculos respeitarem o valor manual.
- **Escopo — fazer:**
  1. Exigir a versão do registro em todas as edições de contato e empresa (tags, comportamento, DISC, cadência, PNL) e avisar o conflito na tela.
  2. Remover por migration o gatilho de versão duplicado.
  3. Fazer as funções de recálculo lerem `crm_metric_overrides` antes de gravar.
- **Escopo — NÃO fazer:** não remover o gatilho correto; não apagar ajustes manuais existentes.
- **Arquivos/objetos esperados:** `src/hooks/useContacts.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-120); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] teste novo: edição com versão antiga → erro de conflito visível em cada um dos 5 pontos
  - [ ] `select count(*) from pg_trigger where tgrelid='public.contacts'::regclass and tgname ilike '%version%'` → 1
  - [ ] teste novo: métrica com ajuste manual permanece após o recálculo
  - [ ] versão da migration presente em `supabase_migrations.schema_migrations`
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: VEND-120, VEND-028 → resolvido (E085)
  - [ ] Linha da E085 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** recriar o gatilho removido pela definição guardada na PR; reverter a migration.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E086 — Auditoria diária do banco e verificadores corrigidos

- **Rastreio:** BANC-019, INFR-160, INFR-254, BANC-178, INFR-261, INFR-262, INFR-263, INFR-058
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E083, E085, E087, E092, E094, E095 (+5 no CSV)
- **Objetivo de negócio:** falha grave no banco é avisada no dia.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-019** (médio 🟦) 63 guards de banco das rodadas 13–47/10 nunca executados. Falta: Parte das verificações do banco roda no CI, só quando alguém mexe nos scripts de recuperação. Falta a auditoria agendada contra o banco real. 🔄 caminho citado não existe mais.
  - **INFR-160** (médio 🟦) Guards de banco / full-audit.sh executados periodicamente (workflow agendado). Falta: Rodar todo dia, só leitura, a auditoria completa do banco e alertar quando achar falha grave. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-254** (médio ❌) Sinais de capacity planning com revisão mensal (pg_cron -> system_alerts). Falta: Criar a coleta mensal de sinais de crescimento do banco (tamanho, conexões), com alerta e rotina de revisão.
  - **BANC-178** (baixo 🟨) amcheck: logar skipped_count/schemas/janela (AV-F5..F7). Falta: Ajustar o verificador de corrupção de índices para contar o que pulou e cobrir os outros schemas, e instalar a extensão no banco.
  - **INFR-261** (baixo 🟨) F5: index-corruption-amcheck limitado a 100 índices (logar skipped_count). Falta: Fazer a checagem de corrupção de índices avisar quantos índices ficaram de fora do limite de 100.
  - **INFR-262** (baixo 🟨) F6: invalid-indexes-guard só olha public. Falta: Fazer a checagem de índices inválidos olhar também os outros schemas do sistema, não só o public.
  - **INFR-263** (baixo 🟨) F7: deadlock-frequency-monitor infla per_hour. Falta: Corrigir o monitor de deadlocks para não inflar a taxa por hora quando a janela de medição é curta.
  - **INFR-058** (médio 🟦) Cobertura de testes SQL por tabela (rodízio, retenção, filas). Falta: Definir quais tabelas críticas precisam de teste e testar o que a retenção apaga e o que preserva.
- **Escopo — fazer:**
  1. Workflow agendado, só leitura, rodando `full-audit.sh` contra o banco com a URL em segredo.
  2. Corrigir `index-corruption-amcheck.sql` (contar o que pulou, outros schemas), `invalid-indexes-guard.sql` (outros schemas) e `deadlock-frequency-monitor.sql` (janela curta).
  3. Coleta mensal de tamanho e conexões com alerta.
  4. Definir as tabelas críticas que precisam de teste SQL e testar o que a retenção apaga e preserva.
- **Escopo — NÃO fazer:** nenhuma escrita em produção pelo workflow.
- **Arquivos/objetos esperados:** `scripts/migration/verify/index-corruption-amcheck.sql`, `scripts/migration/verify/invalid-indexes-guard.sql`, `tests/rls/atomic_queue_claims_contract.sql`, `tests/rls/retencao_e_catalogo_grants.sql`, `scripts/migration/verify/deadlock-frequency-monitor.sql`; ausentes no HEAD (⚠️ confirmar na execução): `tests·run-all.sh`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-019, INFR-160); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "full-audit" .github/workflows/` → em workflow com `schedule:`
  - [ ] `rg -n "skipped_count" scripts/migration/verify/index-corruption-amcheck.sql` → ≥1
  - [ ] `rg -n "nspname = 'public'" scripts/migration/verify/invalid-indexes-guard.sql` → 0
  - [ ] primeiro run agendado concluído com relatório anexado (id)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E086), um por linha
  - [ ] Linha da E086 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E087 — Desligar uma integração no painel passa a desligar de verdade

- **Rastreio:** EDGE-040, EDGE-163, INFR-110 · se reabertos na E002: INFR-074
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E080, E081, E082, E083, E084, E085 (+16 no CSV)
- **Objetivo de negócio:** numa emergência, o dono desliga uma integração ou põe os dados externos em modo "só cache" pela tela, sem esperar deploy.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-040** (médio 🟦) Kill switch de conexões via connection_configs.is_active. Falta: A PR #687 (claude, fechada sem merge) teve o kill switch incorporado (_shared/integration-flags.ts + usos em firecrawl-scrape/enrichlayer-linkedin na main). Desligar uma conexão no painel ainda não impede a integração de rodar. A… 🔄 PR #687 não está aberta nem na `main`.
  - **EDGE-163** (médio ❌) Feature flag external_data_fallback (modo cache-only). Falta: Não há modo de emergência que sirva só o cache. Falta criar a flag, fazer a external-data respeitá-la e mostrar um aviso na tela.
  - **INFR-110** (médio ❌) Flag external_data_fallback (cache-only). Falta: Criar o modo 'só cache' no acesso a dados externos ou tirar esse passo do plano de DR. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-074** (alto 🟦 ↩️) Kill switch de integrações: SQL do RUNBOOK errado e is_active não checado. Falta: A PR #687 (claude, fechada sem merge) teve o kill switch incorporado (_shared/integration-flags.ts + usos em firecrawl-scrape/enrichlayer-linkedin na main). Fazer as integrações recusarem chamada quando a conexão está desligada e… Evidência: `docs/RUNBOOK.md:400-416`. 🔄 PR #687 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Reconfirmar no código atual quais funções já consultam `_shared/integration-flags.ts` (a auditoria registra `firecrawl-scrape` e `enrichlayer-linkedin`; INFR-074 foi dado como resolvido e voltou a aberto na planilha).
  2. Estender a checagem às funções de WhatsApp (`evolution-*`) e às demais integrações de saída.
  3. Criar a chave `external_data_fallback`, fazer `external-data` servir só o cache quando ligada e mostrar aviso na tela.
  4. Alinhar `docs/DISASTER_RECOVERY.md` ao que foi implementado (ou tirar o passo do plano de recuperação).
- **Escopo — NÃO fazer:** não cadastrar conexões reais em nome do dono; não mudar o comportamento com a chave desligada.
- **Arquivos/objetos esperados:** `supabase/functions/firecrawl-scrape/`, `supabase/functions/enrichlayer-linkedin/`, `supabase/functions/external-data/`, `docs/DISASTER_RECOVERY.md`, `docs/RUNBOOK.md`, `src/hooks/useConnections.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-040, INFR-110); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: com a conexão desligada, cada função de integração coberta devolve recusa controlada sem chamar o provedor
  - [ ] `rg -l "integration-flags" supabase/functions | wc -l` registrado antes e depois
  - [ ] teste novo: `external_data_fallback` ligada → `external-data` responde do cache e a tela mostra o aviso
  - [ ] `rg -n "external_data_fallback" docs/DISASTER_RECOVERY.md` → texto igual ao implementado
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-040, EDGE-163, INFR-110 → resolvido (E087)
  - [ ] Linha da E087 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** desligar a chave no painel; reverter a PR e republicar as funções.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E088 — Verificador de problemas do banco no CI

- **Rastreio:** INFR-055, SEGU-037, SEGU-148
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E094 (+5 no CSV)
- **Objetivo de negócio:** problema novo de segurança ou desempenho no banco aparece na semana, não na próxima auditoria.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-055** (médio ⬛) Linter de banco no CI (ADR-022, supabase inspect db linter + baseline). Falta: Rodar no CI o verificador de problemas do banco e reprovar quando aparecer problema novo.
  - **SEGU-037** (médio 🟦) Auditoria periódica de RLS (trimestral) e validação semanal via Supabase Linter. Falta: Agendar a checagem semanal do linter do Supabase, reprovando em ERROR, e registrar a auditoria trimestral de RLS.
  - **SEGU-148** (médio 🟨) Baseline do linter Supabase com teto 46 WARN (REVOKE EXECUTE em anon/triggers/internos). Falta: Ligar a checagem de teto de avisos do linter no CI em modo estrito e alinhar o número entre script, ADR e documento. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Criar job semanal (e em PR de migration) que roda o linter do Supabase e compara com `scripts/check-backend-linter-baseline.mjs`, reprovando em ERROR novo e em aviso acima do teto (modo estrito), com o número do teto igual no script, no ADR e no documento.
  2. Registrar a auditoria trimestral de RLS num arquivo datado.
- **Escopo — NÃO fazer:** não corrigir os achados do linter nesta etapa: listar em "Achados fora de escopo".
- **Arquivos/objetos esperados:** `scripts/check-backend-linter-baseline.mjs`, `supabase/migrations/20261207100000_rls_hardening_zz_rt_pol_trigger_templates_stg.sql`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-148); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "check-backend-linter-baseline" .github/workflows/` → ≥1 em workflow com `schedule:`
  - [ ] primeiro run verde ou vermelho com lista de achados anexada (id)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: INFR-055, SEGU-037, SEGU-148 → resolvido (E088)
  - [ ] Linha da E088 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E089 — Teste de permissão pulado passa a reprovar, e os guards de banco rodam sempre

- **Rastreio:** INFR-059, SEGU-044, INFR-063, INFR-162, INFR-238
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E085, E087, E092, E094, E095, E098 (+3 no CSV)
- **Objetivo de negócio:** uma brecha de permissão não passa mais porque o teste foi pulado.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-059** (médio 🟨) Gate da matriz RLS sem SKIP (tests/rls/run.sh). Falta: Fazer o teste de permissão pulado reprovar o CI e trazer a checagem de linha de base para o gate principal. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-044** (médio 🟨) Fixtures RLS com SKIP devem reprovar (H-28). Falta: Teste de segurança do banco que é pulado continua passando. Fazer o pulo de teste obrigatório reprovar o CI. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-063** (baixo 🟦) Guards e testes SQL/scripts fora dos gates (supabase/tests/\*.sql, verify/tests·run-all.sh). Falta: Os testes passaram a rodar, mas só de vez em quando. Falta colocá-los num gate que rode sempre.
  - **INFR-162** (baixo 🟦) Suíte de 30 cenários de guards (scripts/migration/verify/tests·run-all.sh). Falta: A suíte já roda no CI; falta ela rodar também quando alguém muda os próprios guards (scripts/migration/verify/\*\*), não só os testes. 🔄 caminho citado não existe mais.
  - **INFR-238** (médio 🟦) Teste da RPC get_contact_sidebar_by_phone / sidebar Zapp na CI. Falta: O teste existe e roda, mas só de vez em quando. Falta fazê-lo rodar sempre que o teste ou as migrations mudarem. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Em `tests/rls/run.sh`, fazer SKIP de fixture obrigatória e ausência de `PGHOST` no CI reprovarem.
  2. Trazer `check-rls-baseline` para o gate principal.
  3. Fazer os testes SQL (`supabase/tests/*.sql`, incluindo `get_contact_sidebar_by_phone.sql`) e a suíte `scripts/migration/verify/tests` rodarem em toda PR que toque migrations, os testes ou os próprios guards.
- **Escopo — NÃO fazer:** não remover fixtures para "passar".
- **Arquivos/objetos esperados:** `tests/rls/run.sh`, `scripts/rls-matrix/check-rls-baseline.mjs`, `scripts/migration/dr/replay-from-empty.sh`, `supabase/tests/get_contact_sidebar_by_phone.sql`, `scripts/migration/verify/tests/run-all.sh`; ausentes no HEAD (⚠️ confirmar na execução): `tests·run-all.sh`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-059, SEGU-044, INFR-162, INFR-238); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "::warning::" tests/rls/run.sh` → SKIP obrigatório não é mais só aviso (exit ≠ 0)
  - [ ] PR de teste com fixture ausente → job vermelho (id)
  - [ ] `rg -n "scripts/migration/verify/\*\*|supabase/migrations/\*\*" .github/workflows/restore-drill.yml` → gatilhos ampliados
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E089), um por linha
  - [ ] Linha da E089 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E090 — Testes que existem e não rodam no CI

- **Rastreio:** A5-028, INFR-029, A5-007, INFR-035
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** teste escrito passa a contar: nenhum conjunto fica de fora sem motivo registrado.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A5-028** (médio 🟦) 27 suítes Node fora do CI, incluindo o teste do baseline RLS. Falta: 27 conjuntos de teste continuam fora do CI, inclusive o que testa o verificador de segurança do banco. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-029** (médio 🟦) Rodar testes Deno das Edge Functions no CI (incluir os fora do runner). Falta: Incluir no CI o teste de travamento otimista que está de fora, fazer o inventário enxergar os testes '.test.ts' e migrar a biblioteca de asserts. 🔄 arquivo citado mudou após a auditoria.
  - **A5-007** (baixo ⬛) Unificação das suítes Deno no CI (#490) não foi feita. Falta: Um único passo que ache e rode todos os testes das funções, para teste novo não ficar de fora.
  - **INFR-035** (baixo ⬛) 6 arquivos de teste de edge vazios (stubs). Falta: Apagar os 5 arquivos vazios ou transformá-los em testes de verdade rodando no CI.
- **Escopo — fazer:**
  1. Trazer para o CI as suítes Node da `ALLOWLIST_NODE` de `scripts/ci/check-test-inventory.mjs` (começando por `scripts/rls-matrix/check-rls-baseline.test.mjs`).
  2. Unificar os passos `deno test` num só que descubra os arquivos, incluindo `external-data/optimistic-locking_test.ts` e os `.test.ts`.
  3. Apagar os 5 `index.test.ts` vazios ou transformá-los em teste real.
  4. Migrar os asserts de `deno.land/std` para `jsr:@std/assert`.
- **Escopo — NÃO fazer:** não desligar teste que falhar: registrar em "Achados fora de escopo".
- **Arquivos/objetos esperados:** `scripts/ci/check-test-inventory.mjs`, `scripts/rls-matrix/check-rls-baseline.test.mjs`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A5-028, INFR-029); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `node scripts/ci/check-test-inventory.mjs` → exit 0 com `ALLOWLIST_NODE` e `ALLOWLIST_DENO` menores que 27 e 1
  - [ ] `rg -c "deno test" .github/workflows/ci.yml` → 1 passo
  - [ ] `rg -l "deno.land/std" supabase/functions | wc -l` → 0
  - [ ] run do CI verde (id)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: A5-028, INFR-029, A5-007, INFR-035 → resolvido (E090)
  - [ ] Linha da E090 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E091 — ci.yml: limite de tempo, blocos paralelos, uma versão de Node e Lighthouse que reprova

- **Rastreio:** INFR-166, INFR-117, INFR-241, INFR-018, INFR-291
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** o CI fica mais rápido, não trava a fila e reprova regressão de desempenho.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-166** (médio ⛔) Hardening de workflows: permissions, concurrency e timeout no ci.yml. Falta: Pôr limite de tempo no job principal do CI, para um travamento não prender a fila.
  - **INFR-117** (médio 🟦) Paralelizar o CI em jobs. Falta: Dividir o CI em blocos paralelos (lint, testes, Deno, permissões, telas) para ficar mais rápido.
  - **INFR-241** (médio ❌) Runtime de CI = runtime de produção (Node 24 / .nvmrc + engines). Falta: Fixar uma única versão do Node (a mesma da Vercel) num arquivo e fazer todos os workflows lerem esse arquivo. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-018** (médio 🟦) Lighthouse CI bloqueante (sem // echo, assertions em error, relatório privado). Falta: Fazer o teste de desempenho reprovar quando passar do limite, guardar o relatório de forma privada e medir as páginas principais.
  - **INFR-291** (baixo ⛔) Bloco '# docs:' ausente em ci.yml e dependency-review.yml. Falta: Escrever nos dois workflows o bloco de documentação (quando roda, o que prova, quem avisa) e regerar a página de CI.
- **Escopo — fazer:**
  1. Conferir antes as PRs abertas que tocam `ci.yml` (há PRs de CI em andamento) e parar se houver conflito.
  2. Pôr `timeout-minutes` no job `build-and-test`.
  3. Dividir em jobs paralelos.
  4. Criar `.nvmrc` + `engines` e fazer todos os workflows lerem a mesma versão (igual à da Vercel).
  5. Passar as assertions do `lighthouserc.json` para `error`, com relatório privado.
  6. Escrever o bloco `# docs:` em `ci.yml` e `dependency-review.yml` e regerar `docs/ci/README.md`.
- **Escopo — NÃO fazer:** não mudar o que cada teste verifica.
- **Arquivos/objetos esperados:** `lighthouserc.json`, `docs/ci/README.md`, `scripts/ci/render-workflow-docs.mjs`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-241); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "timeout-minutes" .github/workflows/ci.yml` → presente em todos os jobs
  - [ ] `cat .nvmrc` → uma versão; `rg -n "node-version" .github/workflows/` → todos leem o mesmo valor
  - [ ] `rg -n '"warn"' lighthouserc.json` → 0 e `rg -n "temporary-public-storage" lighthouserc.json` → 0
  - [ ] `node scripts/ci/render-workflow-docs.mjs --check` → exit 0
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E091), um por linha
  - [ ] Linha da E091 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E092 — Conferência com o sistema aberto: fluxos de setup, navegação e itens de design

- **Rastreio:** FRON-288, FRON-289, FRON-290, FRON-237, FRON-154
- **Onda / ordem:** Onda 5 · depois de E074 · paralelizável com E080, E081, E082, E083, E084, E085 (+20 no CSV)
- **Objetivo de negócio:** fecha com prova os itens que a auditoria não conseguiu ver só lendo código.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-288** (médio ⚠️) Fluxos de Setup (FLX-09/11/13/14/15). Falta: Rodar de verdade pesquisa, assinatura e as telas de setup com link válido e com link vencido, em produção ou com um teste automatizado. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-289** (baixo ⚠️) Visual autenticado (UX-1.1, 1.2, 1.3). Falta: Abrir o sistema logado, no computador e no celular, e conferir voltar, avançar e as transições.
  - **FRON-290** (baixo ⚠️) Itens de design system (PD-1.2, 1.3, 2.1, 4.2, 4.3, 4.5 +8). Falta: Conferir visualmente em produção os 14 itens de design.
  - **FRON-237** (baixo ⚠️) Sidebar, subproblema 1. Falta: Definir o critério e revisar a Sidebar logado no sistema.
  - **FRON-154** (baixo ⚠️) NaN com lista vazia. Falta: Fazer a varredura completa de contas que dividem por lista vazia para fechar ou confirmar o problema.
- **Escopo — fazer:**
  1. Rodar pesquisa, assinatura e as telas de setup com link válido e com link vencido (teste automatizado ou produção).
  2. Logado, no computador e no celular, conferir voltar, avançar e transições.
  3. Conferir os itens de design em produção e a Sidebar, com critério escrito antes.
  4. Varrer as contas que dividem por tamanho de lista e podem dar NaN.
- **Escopo — NÃO fazer:** não corrigir nesta etapa — cada falha vira item apontando a etapa que corrige ou "Achado fora de escopo".
- **Arquivos/objetos esperados:** `src/app/AppRoutes.tsx`, `e2e/gap-modules-smoke.spec.ts`, `src/app/AppProviders.tsx`, `src/app/AppChrome.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-288); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] testes e2e novos para /survey e /signature com link válido e vencido, verdes
  - [ ] planilha item × resultado (ok/falha) × evidência para FRON-289, FRON-290 e FRON-237, sem linha em branco
  - [ ] `rg -n "/ *[a-zA-Z_.]+\.length" src/ --glob "*.ts*"` revisado e lista dos pontos sem guarda registrada (0 ou com etapa apontada)
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: os 5 itens do rastreio → verificado (E092), um por linha
  - [ ] Linha da E092 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E093 — Acessibilidade medida: auditoria das telas principais e trava no CI

- **Rastreio:** FRON-090, INFR-135, FRON-291, FRON-239
- **Onda / ordem:** Onda 5 · depois de E074 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** erro grave de acessibilidade ou tela que cai junto com um módulo passa a reprovar antes de chegar ao usuário.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-090** (médio ❌) Auditoria geral de acessibilidade (WCAG 2.1 AA: ARIA, teclado, foco, semântica). Falta: Auditoria de acessibilidade real nas telas principais e regra de acessibilidade no lint.
  - **INFR-135** (médio ❌) Gate de acessibilidade com @axe-core/playwright nas rotas principais. Falta: Varredura automática de acessibilidade nas telas principais, reprovando o CI em erro grave. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-291** (médio ❌) Auditoria visual de contraste, foco e contexto (PD-4.1, 14.3, 1.5, 2.4, 3.5, 4.4 +14). Falta: Auditar contraste, foco por teclado, movimento reduzido e celular nos 20 itens de design.
  - **FRON-239** (médio ❌) Graceful degradation por módulo. Falta: Testes que derrubam um módulo de propósito e provam que o resto da tela continua funcionando.
- **Escopo — fazer:**
  1. Rodar a varredura automática (`@axe-core/playwright`) nas rotas principais e registrar os achados.
  2. Ligar a varredura ao CI reprovando em erro grave, com lista de exceções datada.
  3. Adicionar a regra de acessibilidade ao lint.
  4. Auditar contraste, foco por teclado, movimento reduzido e celular nos itens de design.
  5. Escrever os testes que derrubam um módulo de propósito e provam que o resto da tela continua.
- **Escopo — NÃO fazer:** não corrigir os achados nesta etapa (vão para E124); não silenciar regra sem justificativa escrita.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-135); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] relatório da varredura anexado (rota × violações por gravidade)
  - [ ] `rg -n "AxeBuilder" e2e/` → ≥ 1 teste e o job aparece em `.github/workflows/`
  - [ ] `rg -n "jsx-a11y" eslint.config.js` → presente
  - [ ] testes de degradação por módulo passam no CI (nome do job e run id registrados)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: FRON-090, INFR-135, FRON-291, FRON-239 → resolvido (E093)
  - [ ] Linha da E093 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR do workflow.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E094 — Plano de recuperação coerente: PITR, meta única e documentos corrigidos

- **Rastreio:** INFR-099, INFR-106, INFR-282, INFR-105, INFR-104, INFR-108, INFR-107 · se reabertos na E002: INFR-081
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E082, E083, E084, E085, E086 (+16 no CSV)
- **Objetivo de negócio:** o plano de desastre descreve o que existe de verdade e o dono sabe quanto pode perder.
- **Tipo:** documentação · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D25 — Backup fora do Supabase e quanto dado você aceita perder. Sem resposta: os documentos são corrigidos para dizer o que existe; nenhum backup novo é criado.
- **Contexto mínimo (da auditoria):**
  - **INFR-099** (crítico ⛔) Ativar PITR e confirmar backups nativos do provedor (diário + PITR). Falta: Você decide se ativa o PITR (custo). Depois, reescrever o passo de restauração para o Supabase atual e corrigir o relatório de drill que diz que o PITR foi validado. Evidência: `docs/DISASTER_RECOVERY.md:20`. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-106** (médio ❓) Plano de DR com meta única de RTO/RPO. Falta: Definir uma única meta de quanto tempo o sistema pode ficar fora e quantos dados pode perder, compatível com o backup que existe. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-282** (médio ❌) Página de manutenção via Cloudflare. Falta: Criar a página de manutenção, definir como ativá-la (Vercel ou Cloudflare) e atualizar o plano de desastre. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-105** (médio ⛔) Replicação cross-region / failover multi-região. Falta: Você decide se paga um banco reserva em outra região.
  - **INFR-104** (baixo ⛔) Failover anual simulado com DNS flip. Falta: Ter um ambiente reserva e fazer um ensaio anual de virada, com registro.
  - **INFR-108** (baixo ⛔) Chaos drill dos 5 cenários em staging. Falta: Criar um ambiente de teste e rodar os 5 cenários de falha simulada, com registro.
  - **INFR-107** (médio ❌) Game days / drills trimestrais com evidência e métricas de maturidade. Falta: Fazer simulações de desastre periódicas e medir quanto tempo leva para perceber e resolver.
  - **INFR-081** (alto ❌ ↩️) DR drill 2026-Q2 sem evidência. Falta: Rodar o restore drill de verdade e registrar tempo e link do artifact. O doc antigo ja foi corrigido: status vira NAO COMPROVADO, relato preservado como historico e o run de referencia 50956704942 apontado (integration concluiu… Evidência: `docs/dr-drills/2026-Q2.md`. 🔄 PR #950 já está na `main`.
- **Escopo — fazer:**
  1. Registrar a decisão sobre PITR e a meta única de RTO/RPO.
  2. Reescrever em `docs/DISASTER_RECOVERY.md` o passo de restauração para o Supabase atual e remover as menções ao Lovable Cloud.
  3. Corrigir `docs/dr-drills/2026-Q2.md` onde afirma "PITR validado".
  4. Alinhar `docs/dr/backup-strategy.md` à meta escolhida.
  5. Para réplica em outra região, failover anual, chaos drill e game days: registrar a decisão (recomendação: não fazer agora) e retirar dos documentos o que não será feito.
  6. Definir como ativar uma página de manutenção e registrar no plano.
- **Escopo — NÃO fazer:** não ativar PITR nem contratar réplica sem a decisão; não inventar resultado de drill.
- **Arquivos/objetos esperados:** `docs/DISASTER_RECOVERY.md`, `docs/dr-drills/2026-Q2.md`, `docs/dr/backup-strategy.md`, `docs/dr-drills/README.md`, `docs/TECH_DEBT.md`, `scripts/migration/chaos/inject.sh`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-099, INFR-106, INFR-282); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D25 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "Lovable" docs/DISASTER_RECOVERY.md` → 0
  - [ ] `rg -n "PITR validado" docs/dr-drills/` → 0
  - [ ] `rg -n "RTO|RPO" docs/DISASTER_RECOVERY.md docs/dr/backup-strategy.md` → mesmos valores nos dois arquivos
  - [ ] estado do PITR registrado (resposta do painel/API) com a decisão
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E094), um por linha
  - [ ] Linha da E094 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR de documentos.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E095 — Uma origem só para contatos, empresas e negócios

- **Rastreio:** VEND-166, BANC-010
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E080, E082, E083, E084, E086, E088 (+12 no CSV)
- **Objetivo de negócio:** o mesmo cliente não aparece diferente conforme a tela, porque só existe um caminho de dados.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D26 — Um caminho só para contatos, empresas e negócios. Sem resposta: C (manter misto), com a lista de divergências documentada.
- **Contexto mínimo (da auditoria):**
  - **VEND-166** (crítico ⛔) Unificar a origem dos dados de CRM (split-brain local x externo). Falta: Contatos, empresas e negócios ainda podem vir de duas origens. Falta o dono decidir a fonte única e migrar tudo para ela. Evidência: `supabase/functions/external-data/index.ts:405-410`. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-010** (alto ⛔) Acabar com o split-brain banco externo x local. Falta: Continua havendo dois caminhos de dados. Falta a decisão do dono para depois corrigir o contrato. Evidência: `src/lib/externalData.ts`. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Mapear, tela a tela, quais leituras e escritas de contatos, empresas e negócios vão direto ao banco e quais passam pelo proxy `external-data` (lista em arquivo).
  2. Conferir o valor efetivo de `EXTERNAL_SUPABASE_URL` em produção (sem imprimir o segredo: só se é o projeto oficial).
  3. Levar ao dono as duas opções com custo e risco.
  4. Com a decisão, migrar as leituras e escritas para o caminho escolhido, um módulo por PR, e atualizar `docs/adr/002-external-database-proxy.md`.
- **Escopo — NÃO fazer:** não migrar nada antes da decisão; não remover o proxy enquanto houver tela usando.
- **Arquivos/objetos esperados:** `supabase/functions/external-data/`, `docs/adr/002-external-database-proxy.md`, `supabase/functions/external-data/index.ts`, `src/lib/externalData.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-166, BANC-010); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D26 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] mapa "tela × caminho de dados" anexado cobrindo contatos, empresas e negócios
  - [ ] decisão D26 registrada (quem/quando)
  - [ ] após a migração: `rg -n "queryExternalData|callExternalRpc" src | wc -l` → 0 (se a escolha for banco direto) ou `rg -n "supabase\.from\('(contacts|companies|deals)'\)" src | wc -l` → 0 (se a escolha for o proxy)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: VEND-166, BANC-010 → resolvido (E095)
  - [ ] Linha da E095 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** reverter a PR do módulo migrado (o outro caminho segue existindo até a última PR).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E096 — Backup diário cifrado fora do Supabase

- **Rastreio:** INFR-098
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** se o banco do Supabase for corrompido ou apagado, existe cópia recuperável fora dele.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D25 — Backup fora do Supabase e quanto dado você aceita perder. Sem resposta: os documentos são corrigidos para dizer o que existe; nenhum backup novo é criado.
- **Contexto mínimo (da auditoria):**
  - **INFR-098** (crítico ⛔) Backup externo cifrado e imutável (pg_dump -> S3 Object Lock, cross-region). Falta: Backup diário cifrado e imutável fora do Supabase. Depende de você criar o bucket e passar as credenciais.
- **Escopo — fazer:**
  1. Com o bucket e as credenciais fornecidos pelo dono, criar o workflow diário de `pg_dump` cifrado enviado ao bucket com Object Lock.
  2. Guardar as credenciais só em secrets do GitHub.
  3. Restaurar uma vez a cópia num Postgres descartável para provar que abre.
- **Escopo — NÃO fazer:** não criar conta, bucket ou credencial em nome do dono; não guardar dump em artifact público.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D25 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] run agendado do workflow de backup verde (id) e objeto do dia presente no bucket (listagem anexada, sem credenciais)
  - [ ] restauração de teste do dump num Postgres descartável concluída (log do run)
  - [ ] `rg -n "schedule:" .github/workflows/<workflow de backup>` ⚠ confirmar nome do arquivo na execução → presente
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: INFR-098 → resolvido (E096)
  - [ ] Linha da E096 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** desativar o workflow; os objetos já gravados ficam (imutáveis).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E097 — Esteira de publicação das funções depois do merge

- **Rastreio:** INFR-020, INFR-019, EDGE-154, EDGE-148, INFR-150
- **Onda / ordem:** Onda 5 · depois de E065 · paralelizável com E081, E083, E085, E092, E094, E098 (+4 no CSV)
- **Objetivo de negócio:** toda função alterada vai ao ar pelo mesmo caminho, com aprovação e conferência depois.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D24 — Caminho único e aprovado para publicar funções e migrations. Sem resposta: funções e migrations continuam manuais; as etapas que dependem de publicar ficam paradas na PR.
- **Contexto mínimo (da auditoria):**
  - **INFR-020** (médio ⛔) Esteira de deploy de Edge Functions pós-merge com environment protegido. Falta: Publicar as funções depois do merge com CI verde, com aprovação, e avisar quando o publicado diverge do repo.
  - **INFR-019** (alto ⛔) Pipeline de deploy versionado com prova de produção, promoção, aprovação e rollback. Falta: Um caminho único e registrado de cada commit até produção (tela, funções e banco), com aprovação, prova pós-deploy e botão de voltar versão.
  - **EDGE-154** (médio 🟦) Scripts de deploy de functions fora da CI (scripts/migration/functions). Falta: Os scripts que conferem segredos antes do deploy e checam as funções depois existem, mas só rodam à mão. Falta ligá-los ao deploy ou aposentá-los.
  - **EDGE-148** (baixo 🟦) verify-deploy com health autenticado. Falta: A conferência das funções depois do deploy só roda à mão. Falta rodar automaticamente depois de cada publicação.
  - **INFR-150** (médio ⚠️) CORE-063: confirmar edge external-data publicada = HEAD. Falta: Conferir se a função publicada é a do repo, republicar se não for, e criar um aviso automático quando divergir.
- **Escopo — fazer:**
  1. Alterar `deploy-edge-functions.yml` para rodar após merge na `main` com CI verde, em `environment` protegido com aprovação.
  2. Chamar `preflight-secrets.sh` antes e `verify-deploy.sh` depois da publicação.
  3. Fazer o run falhar quando o publicado divergir do repositório, começando por conferir se `external-data` publicada é a do repositório e republicando se não for.
  4. Registrar no RUNBOOK o caminho único de volta de versão.
- **Escopo — NÃO fazer:** não aplicar migrations por este workflow (é a etapa E103); não mexer no deploy do front pela Vercel.
- **Arquivos/objetos esperados:** `src/main.tsx`, `supabase/functions/external-data/`, `scripts/migration/functions/secrets-leak-scan.sh`, `scripts/migration/functions/verify-deploy.sh`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (INFR-150): resultado + decisão de fluxo
  - [ ] Decisão D24 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "environment:" .github/workflows/deploy-edge-functions.yml` → ≥1 ocorrência
  - [ ] `rg -n "preflight-secrets.sh|verify-deploy.sh" .github/workflows/` → ambos chamados
  - [ ] primeiro run pós-merge verde com a etapa de aprovação registrada (id do run)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E097), um por linha
  - [ ] Linha da E097 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR do workflow (volta a ser só manual).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E098 — Alertas de infraestrutura: ligar de verdade ou retirar a promessa

- **Rastreio:** INFR-077, INFR-076, INFR-283, INFR-284, IA_I-103, BANC-161
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E080, E081, E082, E083, E084, E085 (+19 no CSV)
- **Objetivo de negócio:** ou alguém recebe alerta quando algo quebra, ou os documentos param de dizer que recebe.
- **Tipo:** documentação · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D27 — Alertas de infraestrutura: contratar ferramenta ou retirar a promessa. Sem resposta: B (retirar a promessa e ficar com os alertas internos do sistema) é aplicado nos documentos; nada é contratado.
- **Contexto mínimo (da auditoria):**
  - **INFR-077** (médio ⛔) Prometheus + Alertmanager em runtime (ADR-019): stack, prometheus.yml, exporters agendados. Falta: Você decide: pagar uma ferramenta de monitoramento e ligá-la, ou retirar a promessa dos documentos.
  - **INFR-076** (alto ⛔) Alertas Slack e PagerDuty (Alertmanager com REPLACE_ME). Falta: Você fornece o canal do Slack e a chave do PagerDuty; depois sobe o alertador e prova um alerta de teste recebido. Evidência: `monitoring/alertmanager/alertmanager.yml`.
  - **INFR-283** (médio ⛔) Runbooks de alertas de infraestrutura de guards (dead-man, exporter-down, flapping, burn). Falta: Subir de fato o sistema de alertas ou admitir que esses alertas existem só no papel.
  - **INFR-284** (baixo ⛔) rpc-plan-exporter com alerta RpcPlanExporterMissing. Falta: Rodar o coletor de planos de RPC num servidor com Prometheus e carregar esse arquivo de alertas nas regras.
  - **IA_I-103** (baixo ⛔) Alerta ai-gateway-health-slow (p95 > 800ms por 10min). Falta: O alerta de lentidão do gateway de IA nunca dispara. É preciso rodá-lo num Prometheus de verdade ou criar um alerta equivalente agendado no banco.
  - **BANC-161** (baixo 🟦) Alertas RpcPlanChurn e RpcPlanChurnWithLatency. Falta: O alerta de lentidão de RPC nunca dispara por falta de medições. Falta registrar a latência das RPCs críticas.
- **Escopo — fazer:**
  1. Se a decisão for retirar: remover de RUNBOOK/ADR-019 e dos runbooks de alertas a promessa de Prometheus/Alertmanager, Slack e PagerDuty, e marcar as regras de `monitoring/` como referência não executada.
  2. Se a decisão for ligar: provisionar a ferramenta escolhida, trocar os `REPLACE_ME` de `monitoring/alertmanager/alertmanager.yml` por segredos, agendar os exporters e provar um alerta de teste recebido.
- **Escopo — NÃO fazer:** não contratar serviço sem a decisão; não gravar webhook/chave em arquivo.
- **Arquivos/objetos esperados:** `monitoring/alertmanager/alertmanager.yml`, `docs/RUNBOOK.md`, `monitoring/prometheus/rules/db-guards.yml`, `scripts/monitoring/rpc-perf-alerts.yml`.
- **Checklist de conclusão:**
  - [ ] Decisão D27 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] caminho "retirar": `rg -n "REPLACE_ME" monitoring/` → 0 e `rg -n "PagerDuty|Alertmanager" docs/RUNBOOK.md` → só em seção marcada como não implantado
  - [ ] caminho "ligar": alerta de teste recebido no canal definido (id/horário)
  - [ ] decisão D27 registrada na etapa
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E098), um por linha
  - [ ] Linha da E098 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR; desprovisionar o serviço contratado.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E099 — Teto e corte automático do gasto com IA

- **Rastreio:** IA_I-108, IA_I-026, EDGE-106, IA_I-019 · se reabertos na E002: IA_I-002, IA_I-107
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E080, E082, E083, E084, E086, E087 (+14 no CSV)
- **Objetivo de negócio:** uma rotina de IA em laço não consegue gerar conta alta sem ninguém ver.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D28 — Teto de gasto com IA e o que pode usar IA a cada conversa. Sem resposta: nenhum produtor por IA é ligado; sentimento fica por regra.
- **Contexto mínimo (da auditoria):**
  - **IA_I-108** (alto ❌) Circuit breaker de custo de IA: trigger ai_cost_budget que desliga o cron ao estourar o budget. Falta: Nada desliga as rotinas de IA quando o gasto estoura. Falta definir o teto e criar o corte automático.
  - **IA_I-026** (baixo ❌) Cache em ask-crm / ai-writing-assistant (TTL 1h quando tokens > R\$200/dia). Falta: Guardar por 1 hora as respostas repetidas do 'Pergunte ao CRM' e do assistente de escrita, ligando isso quando o gasto com IA passar de R\$200 por dia. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-106** (baixo ⛔) Isolar o worker generate-insights. Falta: Medir quanto o gerador de insights demora (p95) e o dono decidir se vale pagar por um processamento em fila separado.
  - **IA_I-019** (baixo ⛔) Isolar o worker generate-insights (TD-P3/TD-P6). Falta: Medir o tempo de resposta do gerador de insights e o dono decidir se ele passa para uma fila separada.
  - **IA_I-002** (médio 🟨 ↩️) Uma função LLM fora de fetchAI() (telemetria 28 de 29). Falta: Não dá para saber quanto cada função ou cada usuário gasta de IA, porque tudo é registrado como '_shared'. Isso também anula o teto do ask-crm (IA_I-107). Falta corrigir a identificação da função.
  - **IA_I-107** (alto 🟨 ↩️) Guardrails de IA: teto por usuário/dia e corte automático no gateway (MEM-M05). Falta: Existe um teto de uso de IA por função, mas ele não conta certo e só vale para uma função. Falta o teto por usuário por dia em todas as funções de IA, e consertar a contagem. Evidência: `supabase/migrations/20261205150000_ai_gateway_budget.sql`. 🔄 commit `6118e9cf` (2026-12-22) cita o item.
- **Escopo — fazer:**
  1. Reconfirmar no código o estado do teto existente (`ai_gateway_budget`: por função, só no `ask-crm`; IA_I-107 e IA_I-002 constam como resolvidos e reabertos na planilha — ver etapa de reconciliação).
  2. Com o valor do teto definido na decisão D28, criar o corte que pausa as rotinas de IA ao estourar o orçamento.
  3. Medir nos logs o p95 do `generate-insights` e o gasto diário de `ask-crm`/`ai-writing-assistant` e levar ao dono: fila separada (custo) e cache de 1 h, sim ou não.
  4. Atualizar `docs/TECH_DEBT.md` com a decisão.
- **Escopo — NÃO fazer:** não definir o valor do teto pelo dono; não mover o gerador de insights para fila sem a decisão; não ligar cache em resposta que depende de dado do cliente em tempo real sem dizer na tela.
- **Arquivos/objetos esperados:** `supabase/functions/ask-crm/`, `supabase/functions/generate-insights/`, `supabase/functions/ai-writing-assistant/`, `docs/TECH_DEBT.md`, `supabase/migrations/20261205150000_ai_gateway_budget.sql`, `supabase/functions/_shared/fetch-utils.ts` (+1 nas evidências dos itens); migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (IA_I-026); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D28 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D28 registrada com o valor do teto
  - [ ] teste novo: gasto simulado acima do teto → jobs de IA pausados e alerta criado
  - [ ] medições registradas com a origem: p95 do `generate-insights` e gasto diário por função
  - [ ] `rg -n "generate-insights" docs/TECH_DEBT.md` → linha atualizada com a decisão
  - [ ] migration presente em `supabase_migrations.schema_migrations`
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: IA_I-108, IA_I-026, EDGE-106, IA_I-019 → resolvido (E099)
  - [ ] Linha da E099 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** desligar o gatilho de corte; reverter a migration.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E100 — Banco de teste separado para E2E e testes de permissão

- **Rastreio:** INFR-048, A3-005, A4-013
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** os testes automáticos param de escrever e de bater no banco de produção.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D29 — Banco de teste separado (custo). Sem resposta: os testes que gravam continuam desligados no CI.
- **Contexto mínimo (da auditoria):**
  - **INFR-048** (alto ⛔) Ambiente de homologação/staging (E2E e RLS fora de produção). Falta: Criar um banco de testes descartável e apontar para ele os testes de tela e de permissão. Precisa da sua decisão de custo. Evidência: `e2e/README.md:20`.
  - **A3-005** (médio ⛔) validate-access e detect-new-device recebem milhares de chamadas/dia de datacenters, com 25% de… Falta: O bloqueio por IP/país agora recusa quando falta dado. Falta tirar os testes automáticos do banco de produção. 🔄 PR #664 não está aberta nem na `main`.
  - **A4-013** (médio ⛔) Tabelas vazias com milhares de inserções revertidas. Falta: Os testes do CI continuam escrevendo e desfazendo no banco de produção. Falta apontá-los para um banco de teste. 🔄 PR #664 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Com o custo aprovado, criar o banco de teste descartável (branch do Supabase ou projeto de teste).
  2. Apontar para ele os passos de E2E e de RLS do `ci.yml`.
  3. Atualizar `e2e/README.md`.
- **Escopo — NÃO fazer:** não apontar para produção com dados reais; não mudar os testes em si nesta etapa.
- **Arquivos/objetos esperados:** `e2e/README.md`, `src/main.tsx`, `supabase/functions/validate-access/`, `supabase/functions/validate-access/politica.ts`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A3-005, A4-013); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D29 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "secrets.VITE_SUPABASE_URL" .github/workflows/ci.yml` → passos de E2E e RLS usando o segredo do ambiente de teste ⚠ confirmar nome do segredo na execução
  - [ ] run do CI verde na `main` (id)
  - [ ] query em produção: contagem de chamadas de `validate-access` com user-agent de CI nas 24 h seguintes = 0 ⚠ confirmar fonte do log na execução
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: INFR-048, A3-005, A4-013 → resolvido (E100)
  - [ ] Linha da E100 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR (CI volta a apontar para o banco anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E101 — Registrar o provedor de IA que vale e dar o nome certo à chave

- **Rastreio:** IA_I-001, EDGE-143
- **Onda / ordem:** Onda 5 · depois de E057 · paralelizável com E080, E081, E082, E084, E085, E086 (+18 no CSV)
- **Objetivo de negócio:** documento e código passam a dizer o mesmo provedor de IA, e a chave deixa de ter nome de outro fornecedor.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D19 — Quais integrações pagas ficam. Sem resposta: nenhuma chave nova é cadastrada; botões que dependem de chave ausente recebem aviso.
- **Contexto mínimo (da auditoria):**
  - **IA_I-001** (médio ⛔) Provedor LLM: ADR-005 (Lovable Gateway) divergente do código (OpenRouter) e secret LOVABLE_API_KEY… Falta: A documentação diz um provedor de IA e o código usa outro, e a variável com nome antigo está em 24 funções. Falta registrar a decisão do provedor, renomear a variável e decidir como fica o envio de SMS. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-143** (baixo ⛔) Renomear o secret DEEPSEEK_API_KEY para OPENROUTER_API_KEY. Falta: Criar o secret com o nome certo (OPENROUTER_API_KEY), trocar no código e apagar o antigo.
- **Escopo — fazer:**
  1. Escrever o ADR que substitui `docs/adr/005-ai-gateway-integration.md` com o provedor decidido.
  2. Criar um ponto único em `_shared` que lê a chave pelo nome novo com queda para o nome antigo durante a troca.
  3. Trocar as leituras de `DEEPSEEK_API_KEY` e `LOVABLE_API_KEY` das funções de IA por esse ponto único.
  4. Depois de publicado e conferido, pedir ao dono para apagar o secret antigo.
  5. Registrar a decisão do envio de SMS, que ainda exige a chave antiga.
- **Escopo — NÃO fazer:** não apagar o secret antigo antes de as funções publicadas lerem o novo; não trocar de modelo nem de prompt.
- **Arquivos/objetos esperados:** `docs/adr/005-ai-gateway-integration.md`, `supabase/functions/_shared/`, `supabase/functions/next-best-action/`, `supabase/functions/semantic-search/index.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (IA_I-001); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D19 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "DEEPSEEK_API_KEY" supabase/functions --glob "!_shared/**"` → 0 linhas
  - [ ] `rg -c "LOVABLE_API_KEY" supabase/functions` registrado antes e depois (depois = só os usos que a decisão manteve)
  - [ ] novo ADR existe em `docs/adr/` e o 005 aponta para ele
  - [ ] chamada real a `next-best-action` com usuário de teste devolve 200 depois da publicação
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: IA_I-001, EDGE-143 → resolvido (E101)
  - [ ] Linha da E101 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** republicar as funções na versão anterior; o secret antigo só é apagado depois do aceite.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E102 — Backup vigiado: prova periódica, hora do último backup e arquivos em outra região

- **Rastreio:** INFR-101, SEGU-190, INFR-102, INFR-103
- **Onda / ordem:** Onda 5 · depois de E096 · paralelizável com E081, E083, E085, E087, E092, E095 (+5 no CSV)
- **Objetivo de negócio:** alguém é avisado se o backup parar, deixar de estar cifrado ou divergir.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D25 — Backup fora do Supabase e quanto dado você aceita perder. Sem resposta: os documentos são corrigidos para dizer o que existe; nenhum backup novo é criado.
- **Contexto mínimo (da auditoria):**
  - **INFR-101** (médio ⛔) Verificação periódica de criptografia/Object Lock dos backups S3. Falta: Depois do backup externo existir, checar toda semana se ele continua cifrado e travado.
  - **SEGU-190** (médio ❌) Checagem trimestral de KMS/Object Lock do bucket de backup. Falta: Criar a checagem trimestral de que o backup está criptografado e protegido contra apagamento.
  - **INFR-102** (médio ❌) Observabilidade de backup (last_backup em system_health_snapshots + alerta >26h). Falta: Registrar a hora do último backup, alertar se passar de 26 horas e mostrar isso no painel de disponibilidade.
  - **INFR-103** (médio ❌) Storage cross-region diário (copy-objects + verify-counts drift>1%). Falta: Copiar todo dia os arquivos para outra região e alertar se a contagem divergir mais de 1%.
- **Escopo — fazer:**
  1. Agendar `scripts/migration/dr/backup-encryption-check.sh` (semanal) e a checagem trimestral de KMS/Object Lock.
  2. Gravar a hora do último backup em `system_health_snapshots` (migration) e alertar acima de 26 h.
  3. Se a decisão D25 incluir storage em outra região, criar a cópia diária com alerta de divergência > 1%.
- **Escopo — NÃO fazer:** não implementar cópia de storage sem o custo aprovado.
- **Arquivos/objetos esperados:** `scripts/migration/dr/backup-encryption-check.sh`, `docs/dr/backup-strategy.md`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D25 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "backup-encryption-check.sh" .github/workflows/` → em workflow com `schedule:`
  - [ ] `rg -n "last_backup" supabase/migrations/ src/` → ≥1
  - [ ] run da checagem verde (id)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: INFR-101, SEGU-190, INFR-102, INFR-103 → resolvido (E102)
  - [ ] Linha da E102 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter as PRs; a coluna nova é removida pela migration de rollback comentada.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E103 — Esteira controlada para aplicar migrations em produção

- **Rastreio:** BANC-011, INFR-021
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E083, E085, E087, E092, E094, E095 (+3 no CSV)
- **Objetivo de negócio:** migration mergeada chega ao banco por um caminho único e aprovado, e o check Supabase Preview fica verde.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D24 — Caminho único e aprovado para publicar funções e migrations. Sem resposta: funções e migrations continuam manuais; as etapas que dependem de publicar ficam paradas na PR.
- **Contexto mínimo (da auditoria):**
  - **BANC-011** (médio ⛔) Supabase Preview vermelho e esteira controlada de aplicação de migrations. Falta: As migrations mergeadas não chegam sozinhas ao banco de produção. Várias correções já prontas dependem disso. Falta uma esteira de aplicação com aprovação.
  - **INFR-021** (médio ❌) Aplicar migrations via CI (supabase db push). Falta: Workflow que aplica as migrations do repo no banco, com sua aprovação para mudança de estrutura.
- **Escopo — fazer:**
  1. Medir a divergência atual entre `supabase/migrations/` e `supabase_migrations.schema_migrations` de produção e registrar a lista.
  2. Reconciliar o ledger (só registro de versões já aplicadas; DDL pendente vai para aprovação, item a item).
  3. Criar o workflow que aplica migrations (`supabase db push`) com `environment` protegido e aprovação do dono.
  4. Documentar no RUNBOOK.
- **Escopo — NÃO fazer:** não aplicar DDL pendente sem aprovação por migration; não reescrever migrations antigas; se houver PR aberta sobre o ledger (ex.: reconciliação de versões duplicadas), parar e reportar.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D24 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "db push" .github/workflows/` → ≥1 ocorrência em workflow com `environment:`
  - [ ] query `select count(*) from supabase_migrations.schema_migrations` e contagem de arquivos em `supabase/migrations/` registradas, com a lista de diferenças = 0 ou justificada
  - [ ] check "Supabase Preview" verde no commit do merge (id do check run)
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: BANC-011, INFR-021 → resolvido (E103)
  - [ ] Linha da E103 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR do workflow; linhas inseridas no ledger removidas pelo script de rollback registrado na etapa.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E104 — CI barra migration fora do padrão e ledger divergente

- **Rastreio:** INFR-022, BANC-037
- **Onda / ordem:** Onda 5 · depois de E103 · paralelizável com E081, E083, E085, E087, E092, E094 (+6 no CSV)
- **Objetivo de negócio:** migration nova sem idempotência ou sem rollback comentado não entra, e divergência repo × banco aparece no CI.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D24 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **INFR-022** (baixo 🟦) ledger-sync.mjs ligado no CI. Falta: Ligar ao CI o verificador que compara as migrations do repositório com as aplicadas no banco. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-037** (médio 🟦) Migrations idempotentes e com rollback (+ lint de migration no CI). Falta: Já há teste de recriar o banco do zero. Falta o CI barrar migration nova sem 'se não existir' e sem rollback comentado.
- **Escopo — fazer:**
  1. Ligar `scripts/migration/verify/ledger-sync.mjs` a um job do CI.
  2. Criar o lint que reprova migration nova sem `IF [NOT] EXISTS`/`CREATE OR REPLACE` e sem bloco de rollback comentado.
  3. Atualizar `scripts/automation.config.json` onde diz que o script não está ligado.
- **Escopo — NÃO fazer:** não aplicar o lint às migrations antigas (só arquivos novos da PR).
- **Arquivos/objetos esperados:** `scripts/migration/verify/ledger-sync.mjs`, `scripts/automation.config.json`, `src/main.tsx`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-022); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "ledger-sync" .github/workflows/` → ≥1
  - [ ] PR de teste com migration sem rollback comentado → job de lint vermelho (id do run)
  - [ ] run do CI na `main` após o merge verde
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: INFR-022, BANC-037 → resolvido (E104)
  - [ ] Linha da E104 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E105 — Banco montado do zero igual ao de produção

- **Rastreio:** BANC-004, BANC-014, BANC-071, BANC-081, BANC-064, BANC-114
- **Onda / ordem:** Onda 5 · depois de E103 · paralelizável com E080, E082, E083, E084, E086, E087 (+12 no CSV)
- **Objetivo de negócio:** dá para recriar o banco inteiro a partir do Git, para teste e para desastre.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D24 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **BANC-004** (médio 🟦) 28 tabelas com CREATE POLICY e ~35 índices sem CREATE TABLE. Falta: Reconstruir o banco do zero já funciona, mas ainda com 12 tabelas 'de mentira'. Falta versionar essas tabelas de verdade. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-014** (médio 🟦) Banco reproduzível a partir do Git (baseline do schema canônico + replay em banco vazio). Falta: Comparar o banco montado do zero com o de produção e versionar as views e permissões que faltam. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-071** (médio ❌) 71 migrations aplicadas parcialmente e 6 não aplicadas em produção. Falta: Falta revisar as 71 migrations aplicadas pela metade e as 6 nunca aplicadas: reaplicar o que falta ou marcar como obsoleto.
  - **BANC-081** (médio ⬛) 254 índices e 166 policies declarados e ausentes — comparação semântica. Falta: Já se sabe o que existe em produção e faltava no repositório. Falta o contrário: o que o repositório declara e produção não tem.
  - **BANC-064** (médio 🟨) BD-1: DROP TABLE deals CASCADE sem recriação na mesma migration. Falta: Já existe o teste que sobe o banco do zero, mas o arquivo antigo que apaga a tabela de negócios continua lá e não há comparação do resultado com o banco real. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-114** (baixo ❌) Numeração de migrations mista (sequencial manual x timestamps). Falta: Criar no CI a trava que impede migration nova com número menor que a última aplicada.
- **Escopo — fazer:**
  1. Comparar o schema do replay do zero com o de produção (tabelas, views, índices, policies, grants) nos dois sentidos e registrar o diff.
  2. Versionar de verdade as 12 tabelas que hoje são stub.
  3. Triar as 71 migrations aplicadas pela metade e as 6 não aplicadas: reaplicar ou marcar obsoleta, uma a uma.
  4. Neutralizar o `DROP TABLE deals CASCADE` antigo.
  5. Trava no CI contra migration com número menor que a última aplicada.
- **Escopo — NÃO fazer:** não aplicar em produção nada da triagem sem aprovação por item.
- **Arquivos/objetos esperados:** `supabase/tests/replay/stub.sql`, `scripts/migration/dr/replay-from-empty.sh`, `docs/auditoria/ledger-20261202/RECONCILIACAO.md`, `supabase/migrations/20261207350000_recupera_indices_producao.sql`, `supabase/migrations/20260317213904_b7db91ad-c01a-4755-b51f-34df9b789799.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-004, BANC-014, BANC-064); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] diff de schema "replay × produção" anexado e vazio (ou só com exceções listadas)
  - [ ] `rg -c "CREATE TABLE" supabase/tests/replay/stub.sql` → 0
  - [ ] job `replay-empty` verde em PR que toca `supabase/migrations/` (id)
  - [ ] PR de teste com migration de número antigo → CI vermelho (id)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E105), um por linha
  - [ ] Linha da E105 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** reverter as PRs; nada é aplicado em produção sem etapa própria.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E106 — Negócio do Pipeline passa a deixar rastro: histórico de estágio, regra de transição, velocidade e comissão

- **Rastreio:** BANC-094, BANC-165, VEND-008, A5-003
- **Onda / ordem:** Onda 5 · depois de E001 e E002 · paralelizável com E080, E082, E083, E084, E086, E087 (+14 no CSV)
- **Objetivo de negócio:** tendência mensal, comparativo anual e velocidade do negócio deixam de ser vazios ou sorteados, e negócio ganho gera comissão conforme a regra do dono.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D30 — Regras e percentuais de comissão. Sem resposta: nenhuma comissão é calculada.
- **Contexto mínimo (da auditoria):**
  - **BANC-094** (médio 🟦) REV-042: tabela de histórico de estágio de deal (comparativo anual). Falta: Existe histórico de estágio só para a tabela de vendas (SalesPro). Os negócios do Pipeline ainda não registram mudança de estágio, então tendência mensal e comparativo anual continuam vazios.
  - **BANC-165** (médio 🟦) Declarar máquinas de estado/transições de status. Falta: Negócios e empresas podem pular para qualquer status sem regra. Falta ligar a validação de estágio na tabela de negócios e fazer a tela de empresa usar a função de transição.
  - **VEND-008** (médio 🟦) Velocidade de deal/ciclo: remover o sorteio e calcular pelo histórico de estágio dos deals. Falta: A velocidade de negócio não usa o histórico real e não tem tendência nem série mensal. Falta gravar as mudanças de estágio e calcular a partir delas.
  - **A5-003** (médio 🟦) Comissões não têm produtor: `calculate_commission` não tem chamador e `commissions` tem 0 linhas. Falta: Nenhuma comissão é gerada quando um negócio é ganho. Falta definir as regras de comissão e ligar 'negócio ganho → calcular e gravar a comissão'.
- **Escopo — fazer:**
  1. Criar o gatilho que grava a mudança de estágio de `public.deals` (hoje só `public.sales` grava).
  2. Ligar `fn_validate_deal_stage_transition` à tabela de negócios e fazer a tela de empresa usar `transition_company_state`.
  3. Em `useDealVelocity`, calcular pelo histórico real, com tendência e série mensal.
  4. Com a decisão D30 (regras e percentuais), ligar "negócio ganho → calcular e gravar comissão".
- **Escopo — NÃO fazer:** não inventar percentual de comissão; não reescrever histórico antigo; não bloquear transição sem mensagem clara para o usuário.
- **Arquivos/objetos esperados:** `src/hooks/useDealVelocity.ts`, `supabase/migrations/20261209174600_vendas_desempenho_e_historico_do_negocio.sql`, `src/domain/relatoriosAuto.json`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D30 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `select tgname from pg_trigger where tgrelid='public.deals'::regclass and not tgisinternal` → inclui o gatilho de histórico e o de validação
  - [ ] teste novo: mudar estágio grava 1 linha de histórico; transição inválida é recusada com mensagem
  - [ ] `rg -n "trend: 'stable'|monthlyTrend: \[\]" src/hooks/useDealVelocity.ts` → 0 linhas
  - [ ] decisão D30 registrada e `select count(*) from commissions` > 0 após um negócio ganho de teste, ou A5-003 marcado bloqueado
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-094, BANC-165, VEND-008, A5-003 → resolvido (E106)
  - [ ] Linha da E106 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `DROP TRIGGER` dos gatilhos novos; reverter a migration.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E107 — Verificação da onda 5: o que foi entregue funciona em produção

- **Rastreio:** os 108 itens das etapas E080–E106 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 5 · depois de E080–E106 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que publicação de funções e migrations por caminho único e aprovado, banco de teste, CI que barra regressão, backup e observabilidade.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E080–E106; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E080–E106 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir a onda 6 / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E107)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 6 — Funcionalidades parciais de maior impacto

_Objetivo: os módulos pela metade (CS, RFM, territórios, funil, marketing, WhatsApp) passam a fechar o ciclo._

#### E108 — Análise de PNL: reprocessar as conversas antigas e provar que as tabelas enchem

- **Rastreio:** IA_I-089, IA_I-090, IA_I-092, IA_I-131, IA_I-133, IA_I-135
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E109, E110, E111, E112, E113, E114 (+27 no CSV)
- **Objetivo de negócio:** perfis VAK, metaprogramas e estados emocionais aparecem também para os clientes antigos, e as métricas de conversão por PNL deixam de ficar zeradas.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **IA_I-089** (alto 🟦) PNL: análise automática (VAK, metaprogramas, estados) via useNLPAutoAnalysis. Falta: A análise de PNL agora roda no servidor para mensagens novas e importadas. Falta reprocessar o histórico antigo e confirmar em produção que as análises são gravadas.
  - **IA_I-090** (alto 🟦) Quebra do ciclo useNLPAutoAnalysis &lt;-> VAK/Metaprogram e disparo explícito de analyzeInteraction. Falta: O import já dispara a análise de PNL. Falta a rotina automática de recálculo também disparar essa análise.
  - **IA_I-092** (médio 🟦) Métricas de conversão NLP (lê 4 tabelas reais). Falta: Já existe quem grave as análises de PNL. Falta confirmar em produção que as tabelas se enchem e que as métricas de conversão deixam de ficar zeradas.
  - **IA_I-131** (médio 🟦) Framework VAK/D. Falta: A análise VAK agora roda no servidor. Falta reprocessar as conversas antigas e confirmar que os perfis aparecem.
  - **IA_I-133** (médio 🟦) Framework Metaprogramas (detecção em texto e templates). Falta: A detecção de metaprogramas agora roda no servidor. Falta reprocessar o histórico e confirmar a gravação.
  - **IA_I-135** (médio 🟦) Estados Emocionais & Âncoras. Falta: Os estados emocionais agora são gravados para mensagens novas. Falta reprocessar o histórico e confirmar em produção.
- **Escopo — fazer:**
  1. Confirmar em produção que `nlp-analyzer` está gravando para mensagens novas (contagem nas 3 tabelas de histórico).
  2. Fazer a rotina de recálculo (`process-behavioral-regen-queue`) também disparar a análise.
  3. Escrever o reprocessamento do histórico em lotes, com limite e retomada, e rodá-lo com aprovação.
  4. Conferir que a tela de métricas de conversão passa a mostrar números.
- **Escopo — NÃO fazer:** não apagar análises existentes; não reprocessar tudo de uma vez sem lote; não chamar IA paga no reprocessamento (a análise é por palavra-chave).
- **Arquivos/objetos esperados:** `supabase/functions/nlp-analyzer/`, `supabase/functions/process-behavioral-regen-queue/`.
- **Checklist de conclusão:**
  - [ ] `select count(*) from vak_analysis_history`, `metaprogram_analysis`, `emotional_states_history` registrados antes e depois
  - [ ] teste novo: o worker de recálculo chama `nlp-analyzer`
  - [ ] reprocessamento: lotes executados e total de conversas processadas registrados
  - [ ] tela de métricas de conversão PNL em produção com valor diferente de zero (print), ou causa registrada
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E108), um por linha
  - [ ] Linha da E108 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** interromper o reprocessamento; apagar só as linhas criadas pelo lote (marcadas pela origem) com aprovação.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E109 — Metas de serviço calculadas e alertadas sozinhas

- **Rastreio:** INFR-286, EDGE-158, INFR-121
- **Onda / ordem:** Onda 6 · depois de E049 · paralelizável com E108, E112, E117, E118, E119, E120 (+14 no CSV)
- **Objetivo de negócio:** o admin vê as medições de todos e é avisado quando consultas ou webhooks saem da meta.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-286** (alto 🟦) SLOs operacionais (external-data 99.5%, p95, 409, 5xx, system-health). Falta: A PR #735 (claude, fechada sem merge) teve a policy de admin incorporada (20261215030000_telemetria_admin_le_todos.sql) e o medidor em external-data/telemetry.ts; falta calcular/alertar SLO sozinho. Calcular os SLOs e alertar… 🔄 PR #735 não está aberta nem na `main`.
  - **EDGE-158** (médio ❌) SLO de 99,5% de sucesso em webhooks. Falta: Ninguém é avisado quando os webhooks começam a falhar. Falta calcular a taxa de sucesso dos últimos 7 dias e alertar abaixo de 99,5%.
  - **INFR-121** (médio 🟦) Telemetria de queries (/admin/telemetria) sem produtor. Falta: A PR #735 (claude, fechada sem merge) teve a policy de admin incorporada (20261215030000_telemetria_admin_le_todos.sql) e o medidor em external-data/telemetry.ts; falta calcular/alertar SLO sozinho. Liberar o admin para ver as… 🔄 PR #735 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Confirmar que a `external-data` publicada grava em `query_telemetry`.
  2. Calcular em rotina agendada os SLOs (sucesso, p95, 409, 5xx) e a taxa de sucesso de webhooks em 7 dias, alertando abaixo de 99,5%.
  3. Confirmar a leitura do admin em `/admin/telemetria`.
- **Escopo — NÃO fazer:** não recriar a policy de admin já incorporada (20261215030000).
- **Arquivos/objetos esperados:** `supabase/functions/external-data/`, `supabase/functions/error-budget/index.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-286, INFR-121); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from query_telemetry where created_at > now() - interval '1 day'` → > 0 ⚠ confirmar coluna de data
  - [ ] query `select jobname from cron.job where jobname ilike '%slo%' or jobname ilike '%webhook%'` → job novo presente
  - [ ] em produção, `/admin/telemetria` como admin lista medições de mais de um usuário (evidência anexada)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: INFR-286, EDGE-158, INFR-121 → resolvido (E109)
  - [ ] Linha da E109 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` e drop das funções criadas (rollback comentado).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E110 — Consentimento LGPD gravado sozinho nos formulários e no WhatsApp

- **Rastreio:** SEGU-077, SEGU-078
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+14 no CSV)
- **Objetivo de negócio:** existe prova de consentimento e de revogação sem depender de registro manual.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-077** (alto 🟦) Log de consentimento LGPD com produtor (formulários, WhatsApp, opt-out). Falta: A PR #723 (claude, fechada sem merge) teve o registro de opt-out incorporado (_shared/consent-log.ts registrarOptOutDoWhatsApp na main); falta a origem no formulario publico. O consentimento já pode ser registrado à mão na ficha… Evidência: `src/components/crm/consent/ConsentRegisterDialog.tsx`. 🔄 PR #723 não está aberta nem na `main`.
  - **SEGU-078** (baixo ❌) Status 'granted' de consentimento sem enum no banco/TS. Falta: Travar no banco os valores aceitos do status de consentimento (autorizado/revogado) e usar o mesmo tipo no código. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Gravar consentimento em `submit_public_form` com a origem do formulário.
  2. Confirmar o registro de opt-out do WhatsApp (`_shared/consent-log.ts`) em produção.
  3. Criar o fluxo de revogação.
  4. Travar no banco os valores de status (CHECK/enum) e usar o mesmo tipo no código.
- **Escopo — NÃO fazer:** não inferir consentimento de quem não marcou a caixa.
- **Arquivos/objetos esperados:** `src/components/crm/consent/ConsentRegisterDialog.tsx`, `src/integrations/supabase/types.ts`, `src/components/crm/consent/ConsentAuditLog.tsx`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-077, SEGU-078); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] envio de teste de formulário público em produção → 1 linha em `crm_consent_audit_logs` com origem (id)
  - [ ] query `select conname from pg_constraint where conrelid = 'public.crm_consent_audit_logs'::regclass and contype = 'c'` → CHECK de status presente
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: SEGU-077, SEGU-078 → resolvido (E110)
  - [ ] Linha da E110 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** migration de rollback remove o CHECK e restaura a função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E111 — Análise RFM roda sozinha e os segmentos padrão aparecem para todos

- **Rastreio:** VEND-075, VEND-198, IA_I-057, IA_I-137
- **Onda / ordem:** Onda 6 · depois de E036, E055 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** a classificação dos clientes por recência, frequência e valor passa a existir sem alguém apertar botão.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D17 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **VEND-075** (médio ⬛) Análise RFM (rfm_analysis + edge rfm-analyzer). Falta: A análise RFM (classificação dos clientes por recência, frequência e valor) continua sem rodar sozinha: não há agendamento, os dois jeitos de salvar não foram unificados e os segmentos padrão ainda não aparecem para o usuário. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-198** (médio 🟦) Popular rfm_segment_config / rfm_metrics (DA-1). Falta: O painel de métricas RFM agora tem quem o preencha, mas só se alguém rodar a análise. Os 11 segmentos padrão continuam invisíveis para os usuários (ficaram sem dono e a regra de acesso só mostra os do próprio usuário) e nada roda…
  - **IA_I-057** (alto ⛔) Análise RFM com entrada vazia e edge rfm-analyzer órfã. Falta: A análise RFM por contato continua sem dados de entrada e sem recálculo automático. Falta alimentar as compras e agendar o recálculo.
  - **IA_I-137** (médio ⛔) Features de IA da versão 1.5.0 (DISC, RFM, insights, writing assistant, smart reminders). Falta: RFM por contato e DISC por texto, prometidos na versão 1.5.0, continuam sem gravar. Faltam as compras para o RFM e a correção do rótulo do DISC.
- **Escopo — fazer:**
  1. Unificar os dois caminhos de gravação do RFM (hook e função de servidor) num só.
  2. Agendar o recálculo por migration.
  3. Tornar visíveis os 11 segmentos padrão (liberar linhas globais na regra de acesso ou semear por usuário — escolha registrada e aprovada).
  4. RFM por contato só é ligado quando houver compras do ERP.
- **Escopo — NÃO fazer:** não calcular RFM em cima de compra manual de teste; não abrir a regra de acesso além das linhas globais.
- **Arquivos/objetos esperados:** `src/hooks/useRFMAnalysis.ts`, `src/components/analytics/DISCConversionMetricsPanel.tsx`, `supabase/migrations/20261205230000_rfm_metrics_consolidadas.sql`, `src/hooks/useRecalculos.ts`, `src/hooks/useRFMSegmentConfig.ts`, `supabase/migrations/20261207430000_seed_catalogos_referencia.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-075); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `select jobname from cron.job where command ilike '%rfm%'` → 1 linha
  - [ ] `select count(*) from rfm_segment_config` visível para um usuário comum de teste = 11
  - [ ] `rg -n "persist_rfm_analysis" src/ supabase/functions` → 1 caminho de gravação
  - [ ] `select count(*) from rfm_analysis` > 0 após a primeira rodada, ou "bloqueado por ERP" registrado
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: VEND-075, VEND-198, IA_I-057, IA_I-137 → resolvido (E111)
  - [ ] Linha da E111 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule`; reverter a migration da regra de acesso.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E112 — Enviar WhatsApp pelo CRM com registro da conversa e números do canal

- **Rastreio:** EDGE-023, EDGE-131, MARK-082
- **Onda / ordem:** Onda 6 · depois de E063 · paralelizável com E108, E109, E110, E111, E113, E114 (+25 no CSV)
- **Objetivo de negócio:** o vendedor envia a mensagem de dentro do CRM e ela fica registrada; o painel do WhatsApp mostra enviadas, lidas e tempo de resposta.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D22 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **EDGE-023** (alto ⛔) Envio de WhatsApp pelo CRM: evolution-api sem chamador. Falta: O vendedor não envia WhatsApp pelo CRM com registro automático da conversa. Falta a ação de envio pela Evolution gravando a interação e juntar os três caminhos de envio. Só anda depois de reconectar o número. Evidência: `supabase/functions/send-survey/index.ts:166`.
  - **EDGE-131** (médio 🟦) KPIs e índice de WhatsApp sem job de agregação. Falta: Os números do WhatsApp (enviadas, lidas, tempo de resposta) ficam sempre vazios. Falta a rotina que calcula esses números a partir das mensagens.
  - **MARK-082** (médio ❌) MKT-027: KPIs e índice de WhatsApp sem agregação. Falta: Painel de KPIs do WhatsApp fica vazio: falta o agregador.
- **Escopo — fazer:**
  1. Criar a ação de envio pela `evolution-api` gravando a interação, e unificar os três caminhos de envio que hoje abrem `wa.me`.
  2. Criar a rotina que calcula `whatsapp_kpis` e o índice a partir das mensagens, agendada por migration.
- **Escopo — NÃO fazer:** não enviar mensagem de teste a cliente; não remover o `wa.me` enquanto a instância não estiver conectada (manter como reserva).
- **Arquivos/objetos esperados:** `supabase/functions/evolution-api/`, `supabase/functions/send-survey/index.ts`, `src/hooks/useWhatsAppData.ts`.
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "evolution-api" src/` → ≥ 1 chamador
  - [ ] teste novo: envio grava interação com o id da mensagem
  - [ ] `select max(<data>) from whatsapp_kpis` posterior ao deploy
  - [ ] em produção: mensagem enviada a número interno aparece na linha do tempo do contato de teste (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-023, EDGE-131, MARK-082 → resolvido (E112)
  - [ ] Linha da E112 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** `cron.unschedule` do agregador; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E113 — Resultado de marketing: estatística por campanha, atribuição e métricas de ABM

- **Rastreio:** MARK-058, MARK-063, A2-006, MARK-085, VEND-140
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** o dono vê quanto cada campanha trouxe, sem digitar código de negócio à mão e sem tela que promete o que não acontece.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **MARK-058** (alto 🟦) Agregador de estatísticas de campanha/ROI (marketing_campaign_stats sem produtor). Falta: ROI já aparece com o investimento lançado por canal; falta o agregador diário das estatísticas por campanha. Evidência: `src/lib/marketingInvestimento.ts:26`.
  - **MARK-063** (alto 🟨) Atribuição multi-touch: deal digitado à mão (UUID), touchpoints de sequência/LP não gravados e… Falta: Atribuição exige digitar o código do negócio à mão e o texto da tela promete algo que não acontece: falta seletor de negócio e gravar pontos de contato de sequências e landing pages. Evidência: `src/pages/MarketingHub.tsx:568`. 🔄 PR #942 não está aberta nem na `main`.
  - **A2-006** (médio 🟨) Mesmo defeito de FK quebra os insights de marketing. Falta: Os insights de marketing continuam quebrando pelo mesmo vínculo ausente no banco. Falta trocar a consulta por duas buscas separadas (ou criar o vínculo).
  - **MARK-085** (baixo ❌) Métricas de campanhas ABM (abm-account-scorer não persiste). Falta: A tela de campanhas ABM não mostra o resultado de nenhuma campanha (contas atingidas, engajamento, negócios). Falta calcular essas métricas por campanha e exibi-las na tela.
  - **VEND-140** (baixo ❌) Campanhas ABM sem métricas. Falta: As campanhas ABM não mostram resultado. Falta coletar e exibir as métricas por campanha.
- **Escopo — fazer:**
  1. Criar o agregador diário de `marketing_campaign_stats` (função + agenda por migration).
  2. Na atribuição, trocar o campo de texto por seletor de negócio, gravar pontos de contato de sequências e landing pages e corrigir o texto da tela.
  3. Em `useMarketingInsights`, trocar a consulta que depende de vínculo inexistente por duas buscas.
  4. Calcular e exibir as métricas por campanha ABM.
- **Escopo — NÃO fazer:** não inventar atribuição retroativa; não criar vínculo no banco só para a consulta passar sem aprovação.
- **Arquivos/objetos esperados:** `src/hooks/useMarketingInsights.ts`, `src/pages/MarketingHub.tsx`, `src/lib/marketingInvestimento.ts`, `src/hooks/useABM.ts`, `src/pages/ABMCampaigns.tsx`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (MARK-063); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `select max(<data>) from marketing_campaign_stats` = dia seguinte ao deploy
  - [ ] `rg -n "UUID/string do deal" src/pages/MarketingHub.tsx` → 0 linhas
  - [ ] `rg -n "contacts!inner" src/hooks/useMarketingInsights.ts` → 0 linhas
  - [ ] teste novo: passo de sequência e visita a landing page gravam `attribution_touchpoints`
  - [ ] tela de campanhas ABM em produção mostra métricas de uma campanha de teste (print)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E113), um por linha
  - [ ] Linha da E113 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` do agregador; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E114 — Permissão fina conferida no banco, não só escondendo botão

- **Rastreio:** SEGU-067 · se reabertos na E002: SEGU-068
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** quem não tem a permissão não executa a ação mesmo chamando o servidor direto.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-067** (alto ❌) RBAC granular por permissão: proteger telas e ações com hasPermission/useRBAC. Falta: As permissões finas só escondem botões; o servidor não confere. Falta checar a permissão no banco e nas funções.
  - **SEGU-068** (médio ❌ ↩️) Editor da matriz papel × permissão (/admin/permissions e /admin/role-permissions só leitura). Falta: As telas de papel × permissão continuam só de leitura. Criar a chave liga/desliga, restrita a admin, que grava em role_permissions. 🔄 commit `74912f56` (2026-12-22) cita o item.
- **Escopo — fazer:**
  1. Criar `public.has_permission` no banco.
  2. Aplicar nas RPCs e edges das ações protegidas por `hasPermission` na tela, um módulo por PR.
  3. Testes em `tests/rls/`.
- **Escopo — NÃO fazer:** não trocar o modelo de papéis; não alterar a matriz de permissões.
- **Arquivos/objetos esperados:** `src/pages/PermissionsPage.tsx`, `src/pages/RolePermissionsPage.tsx`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from pg_proc where proname = 'has_permission'` → ≥1
  - [ ] teste em `tests/rls/`: usuário sem a permissão na ação protegida → negado, verde no CI
  - [ ] request direto em produção sem a permissão → 403 (id)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: SEGU-067 → resolvido (E114)
  - [ ] Linha da E114 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** migration de rollback remove a função e restaura as RPCs.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E115 — Tela de divergência de estrutura do banco recebe dado ou sai

- **Rastreio:** BANC-020, INFR-159, EDGE-166, BANC-007
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E119, E120, E121 (+13 no CSV)
- **Objetivo de negócio:** mudança de estrutura fora do Git aparece para o admin.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-020** (médio 🟦) Detecção de schema drift (schema_drift_alerts sem produtor). Falta: A tela de alertas de mudança no banco nunca recebe alerta. Falta criar a rotina agendada que compara o banco com o esperado e grava os alertas.
  - **INFR-159** (médio 🟦) Detecção de schema drift sem detector agendado (/admin/schema-drift vazio). Falta: Comparar periodicamente o banco real com o esperado e preencher a tela de divergências.
  - **EDGE-166** (médio 🟦) Observabilidade de schema drift externo (/admin/schema-drift). Falta: A tela de mudança de estrutura do banco externo está sempre vazia. Falta um detector que grave nela, ou apontar a tela para as anomalias de conexão do tipo schema_drift.
  - **BANC-007** (médio 🟦) Tabelas lidas pelas telas sem produtor de dados. Falta: A telemetria de consultas já é gravada. As telas de alertas de mudança de schema e de pedidos de reset de senha continuam sem nada que as alimente. Falta criar quem grave nelas ou tirar essas telas.
- **Escopo — fazer:**
  1. Criar a rotina agendada que compara o banco com o esperado e grava em `schema_drift_alerts` (ou apontar a tela para as anomalias de conexão do tipo `schema_drift`).
  2. Para `password_reset_requests`: seguir o que a etapa E129 decidir (produtor ou retirada da tela).
- **Escopo — NÃO fazer:** não criar detector que escreva em tabela de negócio.
- **Arquivos/objetos esperados:** `src/hooks/useSchemaDriftAlerts.ts`, `supabase/functions/_shared/query-telemetry.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from schema_drift_alerts` após criar uma divergência de teste num objeto descartável → ≥ 1 (e a divergência é removida)
  - [ ] em produção, `/admin/schema-drift` mostra o alerta de teste (evidência)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-020, INFR-159, EDGE-166, BANC-007 → resolvido (E115)
  - [ ] Linha da E115 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule` e drop da função criada.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E116 — Painéis de admin que nunca recebem dado: lentidão de RPC e Postgres

- **Rastreio:** BANC-159, INFR-156, INFR-114, EDGE-168
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+13 no CSV)
- **Objetivo de negócio:** os painéis de lentidão e de mudança de estrutura mostram dado real ou saem do menu.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-159** (médio 🟦) rpc-perf-degradation e Top 5 RPCs lentas. Falta: O card 'Top 5 funções lentas' e o alerta de lentidão nunca recebem dados. Falta medir e gravar as amostras. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-156** (médio 🟦) Instrumentar performance de RPCs de negócio (pipeline, contatos, relatórios) e alerta p95. Falta: Medir o tempo das consultas de funil, contatos e relatórios e alertar quando ficarem lentas. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-114** (baixo ❌) Dashboard de performance do Postgres. Falta: Acrescentar ao painel as métricas de saúde do Postgres.
  - **EDGE-168** (baixo ❌) Throttling/sharding de Realtime. Falta: Só necessário acima de 500 conexões ao vivo simultâneas. Falta pelo menos o monitor dessa contagem. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Gravar amostras com `record_rpc_perf_sample` nas RPCs de pipeline, contatos e relatórios e agendar o alerta de p95.
  2. Acrescentar conexões, cache hit e locks ao painel de Observabilidade.
  3. Registrar a contagem de conexões Realtime.
- **Escopo — NÃO fazer:** não instrumentar RPC fora da lista.
- **Arquivos/objetos esperados:** `src/integrations/supabase/types.ts`, `src/pages/admin/Observability.tsx`, `docs/RUNBOOK.md`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-159, INFR-156, EDGE-168); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from rpc_perf_samples where created_at > now() - interval '1 day'` → > 0 ⚠ confirmar coluna
  - [ ] `rg -n "record_rpc_perf_sample" supabase/ src/ --glob "!types.ts"` → ≥1
  - [ ] em produção, card "Top 5 funções lentas" com linhas (evidência)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-159, INFR-156, INFR-114, EDGE-168 → resolvido (E116)
  - [ ] Linha da E116 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** reverter a PR; funções alteradas voltam pela migration de rollback.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E117 — Chamadas ao servidor com limite de tempo, corte automático e rastro

- **Rastreio:** FRON-078, FRON-079, EDGE-073
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** tela não fica presa esperando serviço fora do ar e dá para seguir um erro da tela até o log.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-078** (médio ⬛) resilientFetch (retry, circuit breaker, timeout) nos caminhos críticos. Falta: As chamadas ao servidor podem ficar presas sem limite de tempo. Falta timeout e corte automático quando o serviço cai.
  - **FRON-079** (baixo 🟦) Circuit breaker com cobertura mínima. Falta: Colocar a proteção contra serviço fora do ar (o disjuntor) também nas chamadas de IA e das outras integrações críticas, não só no banco externo. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-073** (médio ⬛) Correlation/trace IDs front -> edge -> log. Falta: Ainda não dá para seguir um erro da tela até o log da função. Falta trocar as chamadas diretas pelo invokeWithTrace e usar o log rastreado nas funções críticas.
- **Escopo — fazer:**
  1. Dar timeout e circuit breaker a `src/lib/resilientFetch.ts`.
  2. Usar `getCircuitBreaker` também nas chamadas de IA e integrações críticas.
  3. Trocar `supabase.functions.invoke` direto por `invokeWithTrace` nos caminhos críticos e usar `tracedLogger` nas funções correspondentes.
- **Escopo — NÃO fazer:** não trocar todas as 79 chamadas de uma vez: só os caminhos críticos listados na PR.
- **Arquivos/objetos esperados:** `src/lib/resilientFetch.ts`, `src/lib/externalData.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-079); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "AbortController|timeout" src/lib/resilientFetch.ts` → ≥1
  - [ ] `rg -c "getCircuitBreaker" src` → > 2 pontos de uso
  - [ ] `rg -l "invokeWithTrace" src | wc -l` → > 3
  - [ ] testes unitários do timeout e do breaker verdes no CI
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FRON-078, FRON-079, EDGE-073 → resolvido (E117)
  - [ ] Linha da E117 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E118 — Toda operação de administrador nas funções deixa rastro

- **Rastreio:** SEGU-075 · se reabertos na E002: FNC-012
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+24 no CSV)
- **Objetivo de negócio:** dá para saber quem executou cada rotina de admin, inclusive anonimização LGPD.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-075** (médio ❌) Audit logging das operações administrativas das edge functions. Falta: Criar um registro de auditoria comum e chamar em toda edge que faz operação de administrador (ex.: sistema-admin, que até anonimiza dados LGPD sem trilha).
  - **FNC-012** (médio 🟨 ↩️) Audit Trail carrega só 400 linhas e faz busca/filtros sobre esse recorte no cliente. Falta: A trilha de auditoria só busca nas últimas 400 linhas. Falta busca e filtros no servidor com paginação.
- **Escopo — fazer:**
  1. Criar helper de auditoria em `supabase/functions/_shared/`.
  2. Chamar em `sistema-admin` e nas demais funções que executam operação de administrador.
  3. Teste Deno do helper.
- **Escopo — NÃO fazer:** não gravar dado pessoal no texto do log.
- **Arquivos/objetos esperados:** `supabase/functions/sistema-admin/`, `src/pages/AdminAuditTrail.tsx`.
- **Checklist de conclusão:**
  - [ ] `ls supabase/functions/_shared/ | rg -i audit` → ≥1
  - [ ] em produção, executar uma rotina de `sistema-admin` em modo simulação → 1 linha nova em `audit_log` com o autor (id da linha)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-075 → resolvido (E118)
  - [ ] Linha da E118 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e republicar.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E119 — Uploads e HTML conferidos pelo conteúdo real

- **Rastreio:** SEGU-162, SEGU-109, SEGU-154
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** arquivo disfarçado e HTML malicioso não entram.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-162** (médio 🟦) Validação de magic bytes em todos os uploads. Falta: Validar o tipo real do arquivo em documentos, áudio de WhatsApp, gravação de voz e comprovantes PIX, e pôr limite de tipo e tamanho nos buckets que não têm. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-109** (baixo 🟨) sanitizeHtml permite sobrescrever ALLOWED_TAGS/ALLOWED_ATTR via ...options (DOMPurify). Falta: Bloquear também as opções ADD_TAGS/USE_PROFILES vindas de quem chama a função e cobrir com teste.
  - **SEGU-154** (baixo ❌) Substituir Math.random por crypto.getRandomValues (3 pontos). Falta: Trocar o gerador de nomes/ids desses 2 pontos por crypto.randomUUID.
- **Escopo — fazer:**
  1. Aplicar `validateFileUpload` em documentos, importação de WhatsApp, gravação de voz e comprovantes.
  2. Limite de tipo e tamanho nos buckets sem limite (migration).
  3. Em `src/lib/sanitize.ts`, bloquear `ADD_TAGS`/`USE_PROFILES` vindos do chamador, com teste.
  4. Trocar `Math.random` por `crypto.randomUUID` em `VoiceInput.tsx` e `useCustomSimulationPresetsStore.ts`.
- **Escopo — NÃO fazer:** não mudar os tipos aceitos hoje sem registrar.
- **Arquivos/objetos esperados:** `src/lib/sanitize.ts`, `src/components/voice/VoiceInput.tsx`, `src/stores/useCustomSimulationPresetsStore.ts`, `src/hooks/useDocuments.ts`, `src/hooks/useWhatsAppImport.ts`, `src/lib/__tests__/sanitize.test.ts` (+1 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-162); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "Math.random" src/components/voice/VoiceInput.tsx src/stores/useCustomSimulationPresetsStore.ts` → 0
  - [ ] `rg -n "validateFileUpload" src/hooks/useDocuments.ts src/hooks/useWhatsAppImport.ts` → ≥1 em cada
  - [ ] `npx vitest run src/lib/__tests__/sanitize.test.ts` → verde com o caso novo
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-162, SEGU-109, SEGU-154 → resolvido (E119)
  - [ ] Linha da E119 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E120 — Mapa e localização sem mandar dado do cliente direto a terceiros

- **Rastreio:** EDGE-019, FRON-274
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** endereço e IP deixam de sair do navegador para serviços externos, e o mapa não fica sem ícone se um site de terceiros cair.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-019** (médio ⛔) Geocoding Nominatim, ipapi.co e Leaflet/cdnjs direto do navegador. Falta: O navegador ainda manda endereço e IP direto para serviços de terceiros. Falta um intermediário no servidor com cache e servir os ícones do mapa localmente.
  - **FRON-274** (médio ❌) Leaflet via CDN sem fallback. Falta: Os marcadores do mapa vêm de sites de terceiros; se eles caírem, o mapa fica sem ícones. Falta servir os ícones pelo próprio sistema.
- **Escopo — fazer:**
  1. Criar o intermediário no servidor para geocodificação e consulta de IP, com cache e limite de uso.
  2. Trocar as chamadas diretas de `geocoding.ts` e `useIPValidation` por ele.
  3. Servir os ícones do mapa pelo próprio sistema.
- **Escopo — NÃO fazer:** não trocar de provedor de mapa; não guardar IP além do necessário para a checagem.
- **Arquivos/objetos esperados:** `src/hooks/useIPValidation.ts`, `src/pages/mapa/geocoding.ts`, `src/pages/MapaEmpresas.tsx`, `src/pages/mapa/MapMarkerCluster.tsx`.
- **Checklist de conclusão:**
  - [ ] `rg -n "nominatim|ipapi\.co|cdnjs|raw\.githubusercontent" src/` → 0 linhas
  - [ ] teste novo: segunda geocodificação do mesmo endereço vem do cache
  - [ ] em produção: mapa de empresas abre com marcadores e a aba de rede do navegador não mostra chamada a esses domínios (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-019, FRON-274 → resolvido (E120)
  - [ ] Linha da E120 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E121 — Territórios: cadastro real, recomendação aplicada e histórico visível

- **Rastreio:** EDGE-135, VEND-044, VEND-045, VEND-055, FRON-262
- **Onda / ordem:** Onda 6 · depois de E034 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** a gestão consegue criar território, aplicar a recomendação da IA e ver o que foi recomendado antes.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-135** (médio ⚠️) RPCs get_territories/get_territory_performance inexistentes. Falta: Confirmar se as funções de território existem no banco externo ou passar a chamada para o banco principal, onde elas já existem. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-044** (médio ⚠️) Territórios: RPCs sem DDL e erro convertido em lista vazia. Falta: Cadastrar um território real e testar criar, editar e excluir em produção.
  - **VEND-045** (médio 🟦) Otimização de território por IA: aplicar recomendação e persistir. Falta: A recomendação só abre o território para edição manual. Falta aplicar a recomendação e salvar o resultado, além de destravar a edge.
  - **VEND-055** (médio 🟦) Edição de territórios e logs de recomendação sem UI. Falta: Falta a tela de histórico das recomendações da IA e conferir em produção que só a gestão edita territórios.
  - **FRON-262** (baixo 🟨) TerritoryMap decorativo. Falta: Trocar os retângulos por um mapa real do Brasil (contorno verdadeiro de cada estado).
- **Escopo — fazer:**
  1. Confirmar se `get_territories`/`get_territory_performance` existem no banco externo ou apontar a chamada para o banco principal.
  2. Cadastrar um território real de teste e validar criar, editar e excluir em produção, conferindo que só a gestão edita.
  3. Criar a ação "aplicar recomendação" que salva o resultado.
  4. Criar a tela de histórico das recomendações (`get_ai_recommendation_logs`).
  5. Trocar os retângulos do mapa pelo contorno real dos estados.
- **Escopo — NÃO fazer:** não mexer na regra de quem pode editar território; não aplicar recomendação sem clique do usuário.
- **Arquivos/objetos esperados:** `src/components/territories/TerritoryMap.tsx`, `supabase/functions/territory-optimization/index.ts`, `src/hooks/useTerritories.ts`, `src/components/territory-optimization/TerritoryRecommendationCard.tsx`, `src/hooks/useRecommendationLog.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-135); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (EDGE-135, VEND-044): resultado + decisão de fluxo
  - [ ] resultado da conferência das duas funções no banco externo registrado
  - [ ] CRUD de território de teste em produção registrado (criou, editou, excluiu) e usuário não gestor recebe recusa
  - [ ] teste novo: aplicar recomendação grava o resultado
  - [ ] `rg -n "get_ai_recommendation_logs" src/` → ≥ 1 uso
  - [ ] `rg -n "L120,355 120,385" src/components/territories/TerritoryMap.tsx` → 0 linhas
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E121), um por linha
  - [ ] Linha da E121 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E122 — Resumo semanal, lembretes inteligentes e relatórios agendados entregam a alguém

- **Rastreio:** MARK-072, MARK-073, VEND-030, VEND-039, FRON-185
- **Onda / ordem:** Onda 6 · depois de E052 · paralelizável com E108, E109, E110, E111, E112, E113 (+26 no CSV)
- **Objetivo de negócio:** o relatório agendado chega aos destinatários cadastrados, e os lembretes rodam sem alguém abrir a tela.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D16 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **MARK-072** (médio ⛔) Weekly digest não entrega (generateEmailHtml nunca chamada; last_sent sem entrega). Falta: Confirmar a chave do Resend e validar um envio real do resumo semanal.
  - **MARK-073** (médio ❌) Smart Reminders (edge smart-reminders). Falta: Lembretes inteligentes só rodam ao abrir a tela: falta agendamento.
  - **VEND-030** (médio 🟦) Relatórios customizáveis compartilháveis/agendáveis. Falta: Já dá para salvar e agendar relatórios e há rotina diária que os executa, mas o resultado não é guardado nem enviado a ninguém, os destinatários cadastrados não recebem nada, a tela antiga de relatórios personalizados ainda salva…
  - **VEND-039** (médio ⚠️) lead-score-threshold-runner: 'Criar tarefa' não cria tarefa real. Falta: O código para criar a tarefa automática quando o lead passa do limite está todo ligado. Falta conferir no banco de produção se já existe alguma regra de limiar cadastrada e se ela gerou tarefa real (em 05/12 eram 0 tarefas e 0…
  - **FRON-185** (médio 🟦) Relatórios customizáveis: compartilhar e agendar (persistência). Falta: Relatório agendado já existe e tem rotina diária. O relatório montado na tela personalizada ainda fica só no navegador de quem criou. Falta salvar no banco para compartilhar e agendar, e aplicar o cron em produção.
- **Escopo — fazer:**
  1. Com o e-mail ativo, validar um envio real do resumo semanal.
  2. Agendar `smart-reminders` por migration.
  3. Nos relatórios agendados, guardar o resultado da execução e enviar aos destinatários; migrar a tela antiga que salva só no navegador; criar o compartilhamento entre usuários.
  4. Conferir em produção se existe regra de limiar de lead score e se ela gerou tarefa real.
- **Escopo — NÃO fazer:** não enviar relatório a destinatário externo em teste; não criar regra de limiar em nome do usuário.
- **Arquivos/objetos esperados:** `supabase/functions/smart-reminders/`, `supabase/functions/weekly-digest/index.ts`, `src/hooks/useRelatoriosAgendados.ts`, `supabase/functions/relatorios-agendados/index.ts`, `supabase/migrations/20261213185500_cron_relatorios_agendados.sql`, `src/hooks/useSavedReports.ts` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (MARK-072, VEND-039): resultado + decisão de fluxo
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] resumo semanal de teste entregue (id do provedor) e `last_sent_at` gravado só depois da confirmação
  - [ ] `select jobname from cron.job where command ilike '%smart-reminders%'` → 1 linha
  - [ ] teste novo: execução de relatório agendado grava resultado e dispara envio aos destinatários
  - [ ] contagem registrada: regras de limiar e tarefas geradas por elas em produção
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E122), um por linha
  - [ ] Linha da E122 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** `cron.unschedule`; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E123 — Preferências de notificação respeitadas pelo servidor

- **Rastreio:** EDGE-139, EDGE-140, FRON-018, VEND-081, FRON-315 · se reabertos na E002: FRON-016
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+22 no CSV)
- **Objetivo de negócio:** quem pediu silêncio à noite, no fim de semana ou resumo diário deixa de receber aviso na hora.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-139** (médio ❌) Preferências de notificação aplicadas no backend. Falta: O usuário escolhe quais avisos quer receber, mas o servidor envia todos. Falta as funções de envio respeitarem a escolha.
  - **EDGE-140** (baixo ❌) Horário de silêncio/digest aplicado no envio. Falta: Nenhuma rotina que envia notificação respeita o horário de silêncio nem o modo resumo escolhidos pelo usuário.
  - **FRON-018** (baixo 🟦) Entrega agendada / silêncio de notificações. Falta: O usuário configura silêncio à noite, no fim de semana e resumo, mas o sistema ignora: as notificações saem na hora. Falta aplicar essas preferências no envio, com fila ou adiamento.
  - **VEND-081** (médio 🟦) Configurações de compatibilidade com notificação por e-mail. Falta: A opção de receber e-mail nos alertas de compatibilidade é salva mas não faz nada. Falta a rotina que envia o e-mail respeitando essa opção.
  - **FRON-315** (médio 🟦) Configurações: perfil do vendedor, alertas, relatório semanal e tour. Falta: A escolha já é salva e o resumo semanal obedece. Falta fazer os lembretes de interação e os envios por e-mail e push respeitarem a escolha, e trocar o carregamento do perfil pelo padrão TanStack Query. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-016** (médio 🟦 ↩️) Preferências granulares de notificação (canal e urgência por tipo). Falta: As preferências de notificação que o usuário escolhe na tela não são respeitadas pelos envios. Falta aplicar canal, urgência e horário de silêncio nas 3 funções de envio.
- **Escopo — fazer:**
  1. Criar em `_shared` a leitura única das preferências (canal, urgência, horário de silêncio, fim de semana, modo resumo) a partir de onde a tela grava hoje.
  2. Aplicar em `smart-notify`, `check-notifications`, `send-push-notification` e nos lembretes de interação, com fila ou adiamento para o que cair no silêncio.
  3. Trocar o carregamento do perfil em Configurações pelo padrão de busca do projeto.
  4. Criar a rotina que envia o e-mail dos alertas de compatibilidade respeitando a opção salva.
- **Escopo — NÃO fazer:** não mudar onde a tela grava as preferências sem migrar os dados; não descartar aviso adiado.
- **Arquivos/objetos esperados:** `supabase/functions/_shared/`, `supabase/functions/smart-notify/`, `supabase/functions/check-notifications/`, `supabase/functions/send-push-notification/`, `src/components/triggers/CompatibilityAlertSettings.tsx`, `src/hooks/useCompatibilityAlerts.ts` (+5 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-315); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -l "quiet_hours|notification_preferences" supabase/functions | wc -l` ≥ 3
  - [ ] testes novos: aviso dentro do silêncio é adiado e sai depois; tipo desligado não é enviado; modo resumo agrupa
  - [ ] teste novo: alerta de compatibilidade com e-mail ligado gera envio
  - [ ] em produção: usuário de teste com silêncio ativo não recebe aviso no período (consulta do log de envio)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E123), um por linha
  - [ ] Linha da E123 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E124 — Acessibilidade: teclado, leitor de tela e toque

- **Rastreio:** FRON-092, A5-017, FRON-091, FRON-096, FRON-097, FRON-098, FRON-099, FRON-057, FRON-063
- **Onda / ordem:** Onda 6 · depois de E093 · paralelizável com E108, E109, E110, E111, E112, E113 (+26 no CSV)
- **Objetivo de negócio:** quem navega por teclado ou leitor de tela consegue usar listas, menu, formulários e gráficos, e os botões de ícone ficam tocáveis no celular.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-092** (médio 🟨) Acessibilidade: 8 &lt;div onClick> e 5 &lt;img> sem alt. Falta: Parte das áreas clicáveis já funciona pelo teclado. Faltam as listas de Campanhas, Suporte, Assistente e o editor de e-mail.
  - **A5-017** (baixo 🟨) Skip-link duplicado: SkipNav e RouteAnnouncer em AppProviders, mais SkipToContent em AppLayout. Falta: Quem navega por teclado ainda vê dois links de 'pular para o conteúdo'. Falta manter só um. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-091** (baixo 🟨) WCAG/ARIA exaustivas em Sidebar e Header. Falta: Tirar da navegação por teclado os links das seções recolhidas do menu e rodar o teste de acessibilidade no menu e no cabeçalho. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-096** (baixo 🟦) Live regions aria-live em ações assíncronas. Falta: Leitor de tela ainda não anuncia o resultado de salvar, excluir e importar.
  - **FRON-097** (baixo ⬛) aria-describedby nos inputs. Falta: Campos com dica ou erro seguem sem associação para leitores de tela.
  - **FRON-098** (baixo ⬛) Focus trap em modais e ordem de tab. Falta: Prender o foco nas janelas sobrepostas próprias (ou trocar por Dialog do Radix), tirar o hook duplicado e revisar a ordem do Tab. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-099** (baixo ❌) Manter o foco de teclado ao recolher a Sidebar. Falta: Ao recolher o menu lateral pelo teclado, o foco se perde. Falta devolvê-lo ao botão e esconder os links invisíveis. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-057** (baixo ⬛) Gráficos acessíveis (tabela sr-only / aria-label). Falta: Levar a versão acessível (tabela para leitor de tela) aos cerca de 47 gráficos restantes.
  - **FRON-063** (médio 🟨) Touch targets >= 44px. Falta: No celular, os botões só de ícone continuam com 32px, abaixo do mínimo de 44px. Falta corrigir a regra global ou aplicar o tamanho mínimo nesses botões.
- **Escopo — fazer:**
  1. Dar papel e foco de teclado às áreas clicáveis de Campanhas, Suporte, Assistente e do editor de e-mail.
  2. Manter um só link "pular para o conteúdo".
  3. Tirar do Tab os links das seções recolhidas do menu e devolver o foco ao botão ao recolher.
  4. Anunciar o resultado de salvar, excluir e importar.
  5. Associar dica e erro aos campos.
  6. Prender o foco nas janelas sobrepostas próprias e remover o hook duplicado.
  7. Levar a versão acessível aos gráficos restantes.
  8. Corrigir a regra global para botões de ícone terem 44px no toque.
- **Escopo — NÃO fazer:** não mudar o visual além do necessário; não remover o wrapper acessível já existente.
- **Arquivos/objetos esperados:** `src/pages/Campanhas.tsx`, `src/pages/Suporte.tsx`, `src/pages/Assistente.tsx`, `src/components/email-builder/EmailBuilder.tsx`, `src/app/AppProviders.tsx`, `src/components/layout/AppLayout.tsx` (+7 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A5-017, FRON-091, FRON-098, FRON-099); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] varredura do E093 nas mesmas rotas: violações graves = 0 (relatório antes/depois)
  - [ ] `rg -n "<SkipNav|<SkipToContent" src/app src/components/layout` → 1 ocorrência
  - [ ] teste novo: Tab não entra em seção recolhida do menu
  - [ ] `rg -c "ResponsiveContainer" src/` × arquivos com o wrapper acessível registrado antes e depois
  - [ ] teste de CSS/DOM: botão de ícone em ponteiro grosso ≥ 44px
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 9 itens do rastreio → resolvido (E124), um por linha
  - [ ] Linha da E124 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E125 — Formulários: validação padrão, aviso de alteração não salva e resposta imediata

- **Rastreio:** FRON-056, FRON-102, FRON-064, FRON-170, FRON-318
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E111, E112, E113, E114 (+23 no CSV)
- **Objetivo de negócio:** o que foi digitado não se perde ao navegar, os campos validam do mesmo jeito e a lista responde na hora.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-056** (médio ⬛) Guarda de alterações não salvas (SPA e Dialog). Falta: O aviso só aparece ao fechar a aba do navegador. Navegar dentro do sistema ou fechar o diálogo de negócio ainda descarta o que foi digitado sem perguntar. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-102** (médio ⬛) Validação de formulários padronizada com Zod. Falta: Demais formulários continuam validando à mão: migrar para validação padronizada.
  - **FRON-064** (baixo ⬛) Formulários mobile (inputMode, enterKeyHint, autoComplete, scroll com teclado). Falta: Faltam os atributos de teclado móvel no formulário de interação e nas outras abas de empresa, e o ajuste de rolagem com teclado aberto.
  - **FRON-170** (baixo 🟦) Perfil do usuário: telefone, empresa e cargo não editáveis. Falta: Telefone, WhatsApp, empresa e cargo do usuário não podem ser editados. Pôr no formulário e no salvar (as colunas já existem). 🔄 arquivo citado mudou após a auditoria.
  - **FRON-318** (médio ⬛) Optimistic UI no CRUD. Falta: Ao editar ou excluir contato, a tela espera o servidor para atualizar. Falta aplicar a mudança na hora, com volta atrás se der erro, em contatos e na criação de contato e empresa. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Fazer a guarda de alterações não salvas valer na navegação interna e ao fechar o diálogo de negócio (hoje só ao fechar a aba).
  2. Migrar os formulários restantes para a validação padronizada com Zod.
  3. Completar os atributos de teclado móvel no formulário de interação e nas abas de empresa.
  4. Permitir editar telefone, WhatsApp, empresa e cargo no perfil do usuário.
  5. Aplicar atualização otimista com volta atrás em contatos e na criação de contato e empresa.
- **Escopo — NÃO fazer:** não mudar regra de validação de negócio; não aplicar otimismo em exclusão sem volta atrás.
- **Arquivos/objetos esperados:** `src/components/forms/InteractionForm.tsx`, `src/components/forms/ContactForm.tsx`, `src/hooks/useUnsavedChangesGuard.ts`, `src/components/pipeline/DealDialog.tsx`, `src/hooks/useContacts.ts`, `src/integrations/supabase/types.ts` (+1 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-056, FRON-170, FRON-318); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] teste novo: navegar com formulário sujo pede confirmação
  - [ ] `rg -l "zodResolver" src/ | wc -l` registrado antes (6) e depois
  - [ ] `rg -c "inputMode|enterKeyHint" src/components/forms/InteractionForm.tsx` > 0
  - [ ] teste novo: salvar perfil grava telefone e cargo
  - [ ] teste novo: erro do servidor ao excluir contato desfaz a remoção na lista
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E125), um por linha
  - [ ] Linha da E125 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E126 — Customer Success: contas a partir dos clientes reais, churn automático e pesquisa entregue

- **Rastreio:** VEND-043, VEND-143, VEND-208, FNC-023, VEND-053
- **Onda / ordem:** Onda 6 · depois de E032, E052 · paralelizável com E108, E117, E118, E119, E120, E121 (+13 no CSV)
- **Objetivo de negócio:** a saúde do cliente e o risco de churn são calculados para a carteira real, sem depender de cadastro manual.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma própria; parada enquanto D16 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **VEND-043** (médio 🟦) cs-health-recalc sem cron e upsert quebrado (saúde de CS em lote). Falta: A saúde de CS em lote não tem efeito porque não há contas de CS. Falta criar contas de CS a partir dos clientes reais.
  - **VEND-143** (médio 🟦) Customer Success sem risco de churn. Falta: A tela de CS já mostra o risco da carteira. Falta mostrar o risco por conta de CS e preencher os scores de churn automaticamente.
  - **VEND-208** (médio 🟦) Contato: cadências, churn, score e atividades sem produtor conferido (E-P15). Falta: A matrícula em cadência já tem tela. Falta rodar a detecção de risco de churn automaticamente.
  - **FNC-023** (baixo 🟨) NPS gera health_signal por dois inserts no cliente, não atômicos (sem trigger). Falta: Se o segundo passo falhar, a resposta de NPS fica sem sinal de saúde. Falta gravar os dois juntos no banco.
  - **VEND-053** (médio ⚠️) Envio de pesquisa NPS/CSAT pelo canal escolhido. Falta: Fazer um envio real de NPS/CSAT por e-mail e por WhatsApp e conferir a entrega.
- **Escopo — fazer:**
  1. Criar as contas de CS a partir dos clientes reais (regra registrada na PR).
  2. Agendar por migration a detecção de risco de churn e cruzar `churn_risk_scores` com as contas de CS na tela.
  3. Gravar resposta de NPS e sinal de saúde juntos no banco (gatilho ou função única).
  4. Fazer um envio real de pesquisa NPS/CSAT por e-mail e por WhatsApp para destinatário de teste e conferir a entrega.
- **Escopo — NÃO fazer:** não enviar pesquisa a cliente real no teste; não apagar contas de CS cadastradas à mão.
- **Arquivos/objetos esperados:** `src/hooks/useCustomerSuccess.ts`, `src/hooks/useCadenciasAutomacoes.ts`, `src/hooks/useChurnRisk.ts`, `supabase/functions/send-survey/index.ts`, `src/hooks/useCSATSurveys.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (VEND-053): resultado + decisão de fluxo
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `select count(*) from cs_accounts` registrado antes e depois
  - [ ] `select jobname from cron.job where command ilike '%detect-churn-risk%'` → 1 linha
  - [ ] teste novo: falha no segundo passo do NPS não deixa resposta sem sinal de saúde
  - [ ] envio de teste de pesquisa: 2 entregas registradas (e-mail e WhatsApp) ou bloqueio apontado (D16/D19)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E126), um por linha
  - [ ] Linha da E126 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `cron.unschedule`; remover as contas criadas pela carga (marcadas pela origem) com aprovação.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E127 — Retenção LGPD com prazos aprovados por tabela

- **Rastreio:** BANC-027
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** dado que não precisa ser guardado é apagado no prazo que o dono aprovou; interações continuam para sempre.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D31 — Prazos de guarda por tabela (LGPD). Sem resposta: nada é apagado.
- **Contexto mínimo (da auditoria):**
  - **BANC-027** (alto ❓) Retenção/exclusão automática de dados (LGPD) — job diário apply-data-retention. Falta: O mecanismo existe e já rodou. Falta o dono aprovar os prazos de apagamento das outras tabelas (auditoria, logs etc.); interações já estão protegidas para sempre. Evidência: `supabase/migrations/20261203120500_retencao_lgpd_restaura_e_corrige_politicas.sql:14`. 🔄 PR #645 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Levar ao dono a tabela de prazos (auditoria, logs e demais).
  2. Com os prazos aprovados, registrar as políticas na tabela de retenção e rodar "Simular" antes de "Aplicar".
- **Escopo — NÃO fazer:** nenhuma política sobre `interactions`, `interactions_audit`, `whatsapp_messages` ou `call_logs`.
- **Arquivos/objetos esperados:** `supabase/migrations/20261203120500_retencao_lgpd_restaura_e_corrige_politicas.sql`, `src/pages/AdminSistema.tsx`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-027); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D31 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] prazos aprovados registrados na etapa (quem/quando)
  - [ ] resultado do modo simulação anexado (linhas por tabela)
  - [ ] query `select count(*) from cron.job where jobname = 'apply-data-retention-daily'` → 1
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-027 → resolvido (E127)
  - [ ] Linha da E127 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** desativar as políticas novas na tabela de retenção (o que foi apagado não volta: backup registrado antes).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E128 — Sentimento das conversas calculado de verdade

- **Rastreio:** IA_I-110, FNC-014
- **Onda / ordem:** Onda 6 · depois de E099 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** as conversas novas deixam de entrar todas como "neutro", e o mapa de melhor horário volta a ter dado.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D28 — Teto de gasto com IA e o que pode usar IA a cada conversa. Sem resposta: nenhum produtor por IA é ligado; sentimento fica por regra.
- **Contexto mínimo (da auditoria):**
  - **IA_I-110** (alto ⛔) Sem produtor de interactions.sentiment desde 02/04/2026. Falta: O sentimento das conversas novas continua sem cálculo real. Tudo entra como 'neutro'. Falta um analisador automático de sentimento.
  - **FNC-014** (médio ⚠️) Heatmap global de melhor horário sempre vazio: interactions sem registros desde 12/04/2026 e quase… Falta: Conferir no banco se voltaram a entrar interações nos últimos 90 dias e se as recebidas são gravadas como 'them'. Sem isso o mapa de melhor horário continua vazio.
- **Escopo — fazer:**
  1. Com a decisão D28, escolher o analisador (regra por palavra-chave ou IA atrás do teto) e ligá-lo nos produtores que hoje gravam `neutral` fixo (webhook do WhatsApp e voz).
  2. Conferir em produção se voltaram a entrar interações nos últimos 90 dias e se as recebidas são gravadas como `them`.
- **Escopo — NÃO fazer:** não reclassificar o histórico sem aprovação; não chamar IA sem o teto ativo.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (FNC-014): resultado + decisão de fluxo
  - [ ] Decisão D28 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `rg -n "sentiment: 'neutral'" supabase/functions/evolution-webhook supabase/functions/voice-to-text` → 0 valores fixos
  - [ ] teste novo: mensagem claramente negativa grava sentimento negativo
  - [ ] contagem registrada: interações dos últimos 90 dias por direção
  - [ ] mapa de melhor horário em produção mostra dado, ou causa registrada
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: IA_I-110, FNC-014 → resolvido (E128)
  - [ ] Linha da E128 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E129 — Excluir conta e redefinir senha por aprovação fazem o que dizem

- **Rastreio:** SEGU-058, SEGU-070, MARK-120
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+25 no CSV)
- **Objetivo de negócio:** pedido de exclusão de conta é atendido (LGPD) e o "Aprovar" do admin redefine a senha ou a tela sai.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D32 — Pedido de exclusão de conta e redefinição de senha por aprovação. Sem resposta: o pedido continua registrado sem execução — pendência de LGPD.
- **Contexto mínimo (da auditoria):**
  - **SEGU-058** (alto 🟦) Configurações › Segurança: alterar senha, sessões ativas e excluir conta sem handler. Falta: Trocar senha e ver sessões já funcionam. 'Excluir conta' só registra o pedido: falta a rotina que de fato exclui ou anonimiza a conta. Evidência: `src/pages/configuracoes/ConfigSecurityTab.tsx:4-6`.
  - **SEGU-070** (baixo 🟦) Aprovação de reset de senha pelo admin: produtor do pedido e ação real de reset. Falta: Criar quem gera os pedidos de reset e fazer o 'Aprovar' realmente redefinir a senha (via função de servidor), ou retirar a tela. 🔄 arquivo citado mudou após a auditoria.
  - **MARK-120** (baixo 🟦) Template de e-mail password-migration-reset. Falta: O modelo de e-mail para redefinir senha dos usuários migrados existe, mas nenhum envio o usa. Falta ligá-lo ao envio de redefinição de senha ou apagá-lo.
- **Escopo — fazer:**
  1. Com a decisão D32: criar a rotina que exclui ou anonimiza a conta a partir do pedido registrado.
  2. Criar o produtor de `password_reset_requests` e fazer "Aprovar" redefinir a senha por função de servidor, usando o template `password-migration-reset` — ou retirar a tela e apagar o template.
- **Escopo — NÃO fazer:** não apagar interações (regra do dono: interações nunca são apagadas).
- **Arquivos/objetos esperados:** `supabase/functions/_shared/email-templates/password-migration-reset.tsx`, `src/pages/configuracoes/ConfigSecurityTab.tsx`, `src/components/security/DeleteAccountDialog.tsx`, `src/pages/AdminDashboard.tsx`, `src/hooks/usePasswordResetRequests.ts`, `docs/MIGRATION_PASSWORD_RESET.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-070); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D32 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] em produção com usuário de teste: pedido de exclusão → conta anonimizada/excluída conforme a decisão (id do registro em `audit_log`)
  - [ ] `rg -n "password-migration-reset" supabase/functions --glob "!_shared/email-templates/*"` → ≥1 importador, ou arquivo removido
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-058, SEGU-070, MARK-120 → resolvido (E129)
  - [ ] Linha da E129 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR; restauração da conta de teste pelo backup registrado antes.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E130 — Segundo fator exigido no servidor para ações sensíveis

- **Rastreio:** SEGU-022, SEGU-023
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** ação de admin, exportação e IA sensível não passam com sessão sem segundo fator.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D33 — Segundo fator obrigatório para quem. Sem resposta: nada muda: o segundo fator segue opcional; a etapa entrega a mudança pronta em PR, sem aplicar.
- **Contexto mínimo (da auditoria):**
  - **SEGU-022** (alto ❌) Aplicar AAL2 no nível de API (RLS/edges) para operações sensíveis. Falta: Ações sensíveis (admin, IA, exportação) ainda não exigem o segundo fator de login no servidor.
  - **SEGU-023** (médio ❓) MFA obrigatório para não-admins (AAL2 por papel, também no backend). Falta: O dono decidir se vendedores devem usar verificação em dois fatores. Se sim: exigir na tela e no banco por papel.
- **Escopo — fazer:**
  1. Exigir `aal2` nas edges e policies das operações sensíveis de admin.
  2. Se a decisão D33 incluir vendedores, exigir por papel na tela e no banco.
- **Escopo — NÃO fazer:** não exigir MFA de vendedor sem a decisão; não trancar o admin sem tela de desafio (já existe).
- **Arquivos/objetos esperados:** `src/hooks/useMFAGuard.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D33 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "aal2" supabase/functions supabase/migrations` → ≥1 em cada camada
  - [ ] request de operação sensível com sessão aal1 → 403 (id)
  - [ ] teste em `tests/rls/` para o caso aal1 verde no CI
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: SEGU-022, SEGU-023 → resolvido (E130)
  - [ ] Linha da E130 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** migration de rollback remove a exigência; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E131 — Funil RevOps: critérios de qualificação e números que hoje são sempre zero

- **Rastreio:** VEND-034, VEND-035, VEND-003, FNC-039
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** o topo do funil (MQL/SQL), visitante, cliente, valor e velocidade passam a mostrar número real.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D34 — O que qualifica um lead. Sem resposta: topo do funil segue zerado, com aviso na tela.
- **Contexto mínimo (da auditoria):**
  - **VEND-034** (alto ❓) Funil RevOps com topo MQL/SQL vazio (mql_criteria sem configuração). Falta: O topo do funil (MQL/SQL) continua zerado. Falta o dono dizer o que qualifica um lead e cadastrar esses critérios. Evidência: `src/hooks/useMQL.ts`.
  - **VEND-035** (médio ⛔) revops-snapshot-builder sem cron: snapshot diário e alertas de queda de conversão. Falta: O snapshot diário de RevOps roda sem dados de entrada. Falta definir os critérios MQL (VEND-034) ou ampliar a fonte de usuários do builder.
  - **VEND-003** (médio ⚠️) Botão 'Atualizar Snapshot' do RevOps retorna 401. Falta: Conferir em produção se revops_snapshots recebe linhas pelo cron e pelo botão.
  - **FNC-039** (médio 🟨) RevOps: estágios visitor e customer sempre 0, total_value 0 e avg_velocity_days nulo. Falta: O funil RevOps mostra visitante, cliente, valor e velocidade sempre zerados. Falta calcular esses números a partir dos dados reais.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D34 (o que qualifica um lead) e cadastrar os critérios em `mql_criteria`.
  2. Em `revops-snapshot-builder`, calcular visitante, cliente, valor total e velocidade a partir dos dados reais e ampliar a fonte de usuários.
  3. Conferir em produção se `revops_snapshots` recebe linha pelo cron e pelo botão.
- **Escopo — NÃO fazer:** não cadastrar critério de MQL sem a decisão; não manter zero fixo com aparência de medição.
- **Arquivos/objetos esperados:** `supabase/functions/revops-snapshot-builder/`, `supabase/functions/revops-snapshot-builder/index.ts`, `src/hooks/useMQL.ts`, `supabase/functions/mql-evaluator/index.ts`.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (VEND-003): resultado + decisão de fluxo
  - [ ] Decisão D34 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D34 registrada e `select count(*) from mql_criteria` > 0
  - [ ] `rg -n "visitor: 0|customer: 0|total_value: 0|avg_velocity_days: null" supabase/functions/revops-snapshot-builder/index.ts` → 0 linhas
  - [ ] `select max(created_at) from revops_snapshots` posterior ao deploy, pelo cron e pelo botão (2 consultas registradas)
  - [ ] funil em produção com topo diferente de zero, ou causa registrada
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: VEND-034, VEND-035, VEND-003, FNC-039 → resolvido (E131)
  - [ ] Linha da E131 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E132 — Painel do time e distribuição de lead avulso

- **Rastreio:** VEND-014, VEND-209, VEND-041
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** o gestor vê a performance da equipe real, e um lead novo não fica sem dono.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D35 — Lista do time e lead avulso. Sem resposta: painel do time continua vazio.
- **Contexto mínimo (da auditoria):**
  - **VEND-014** (alto 🟦) Painel de performance do time no Dashboard zerado/regrediu. Falta: Os valores do painel do time passaram a vir das colunas certas. Falta definir de onde vem a equipe, senão o painel continua vazio. Evidência: `src/hooks/useTeamDashboard.ts`. 🔄 PR #663 não está aberta nem na `main`.
  - **VEND-209** (médio ⬛) Roteamento de leads legado (G15). Falta: O painel do time ainda depende do modelo antigo de roteamento. Falta decidir o lead avulso, migrar o painel para o rodízio e, com aval, apagar as tabelas antigas.
  - **VEND-041** (médio ❓) Distribuição imediata de lead avulso (edge lead-routing removida). Falta: Um lead novo avulso não é distribuído na hora. Falta o dono decidir a regra para depois criar a distribuição e a redistribuição após N dias.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D35: de onde vem a lista do time (hoje `sales_team_members`, vazia) e como distribuir o lead avulso (regra e redistribuição após N dias).
  2. Migrar o painel do time para a fonte escolhida (o rodízio).
  3. Implementar a distribuição decidida.
  4. Registrar as tabelas antigas `lead_assignments` e `lead_routing_rules` para remoção com aprovação.
- **Escopo — NÃO fazer:** não apagar as tabelas antigas nesta etapa; não popular `sales_team_members` com dados inventados.
- **Arquivos/objetos esperados:** `src/hooks/useTeamDashboard.ts`, `src/pages/Index.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-014); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D35 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D35 registrada
  - [ ] `rg -n "sales_team_members" src/hooks/useTeamDashboard.ts` → 0 linhas (ou tabela com fonte definida e contagem > 0 registrada)
  - [ ] painel do time em produção mostra ao menos 1 vendedor com valor (print)
  - [ ] teste novo: lead avulso criado → atribuído conforme a regra
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: VEND-014, VEND-209, VEND-041 → resolvido (E132)
  - [ ] Linha da E132 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E133 — Campanha de SMS: provedor direto, envio em fila, agendamento e descadastro

- **Rastreio:** MARK-037, MARK-039, EDGE-016, EDGE-060, MARK-036, MARK-040, BANC-137, FRON-205, MARK-084
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E113, E114 (+22 no CSV)
- **Objetivo de negócio:** o dono decide se quer SMS; se quiser, a campanha envia de verdade e respeita quem pediu para sair.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D36 — Campanha de SMS. Sem resposta: o item de menu é escondido.
- **Contexto mínimo (da auditoria):**
  - **MARK-037** (alto ⛔) MKT-002: campanha SMS falha no insert e exige LOVABLE_API_KEY. Falta: SMS continua preso ao gateway antigo: falta chamar o Twilio direto com as credenciais do dono e corrigir o texto da tela. Evidência: `supabase/functions/send-sms-campaign/index.ts:13`. 🔄 arquivo citado mudou após a auditoria.
  - **MARK-039** (alto ⛔) EF-7b: send-sms-campaign síncrono, sem paginação e com loop sequencial. Falta: Envio de SMS em massa ainda é síncrono e corta em 1.000 destinatários; falta fila em lotes e retomada.
  - **EDGE-016** (médio 🟨) Twilio: secret fora do inventário, sem retry nem rate limit. Falta: Campanha de SMS não envia nada: todo destinatário sai como falha. Falta usar a API do Twilio direto com credencial própria, com novas tentativas e limite de envio. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-060** (médio ⛔) send-sms-campaign sem atomicidade nem paginação. Falta: Mesmo de MARK-039: paginar destinatários, mover o envio para fila e definir o provedor de SMS.
  - **MARK-036** (médio ⛔) SMS marketing (send-sms-campaign/Twilio): guarda x-cron-secret incompatível (401) e bloqueio do… Falta: Integrar o Twilio direto e cadastrar as credenciais do dono.
  - **MARK-040** (médio ⛔) SMS com segmento, agendamento e opt-out (SAIR/STOP). Falta: SMS sem segmento, sem agendamento e sem descadastro por SAIR/STOP.
  - **BANC-137** (médio ⛔) Fila sms_campaign_recipients sem worker agendado. Falta: Fila de SMS sem robô agendado, opt-out nem nova tentativa; depende de ativar o Twilio.
  - **FRON-205** (baixo ❓) /sms-marketing só pelo Ctrl+K. Falta: O item já está no menu, mas o SMS não envia: o dono confirmar se mantém visível ou esconde até ativar o Twilio. 🔄 arquivo citado mudou após a auditoria.
  - **MARK-084** (baixo ❓) Envio de NPS/CSAT pelo canal escolhido. Falta: A pesquisa de satisfação já sai por e-mail e WhatsApp, mas nunca foi enviada de verdade a um cliente. Falta você decidir se quer SMS e fazer um envio real de teste.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D36 (ativar com credencial própria do provedor, ou retirar a tela).
  2. Ativar: chamar o provedor direto (sem o gateway antigo), com novas tentativas e limite de envio; mover o envio para fila em lotes com retomada e paginação; ler segmento e data agendada; gravar descadastro por SAIR/STOP via webhook; agendar o worker.
  3. Pesquisa NPS/CSAT por SMS: só se a decisão for ativar, aceitar o canal em `send-survey`; se for retirar, registrar que a pesquisa fica em e-mail e WhatsApp e conferir um envio de teste nesses dois canais.
  4. Retirar: remover a tela, o item do menu e a função e registrar as tabelas.
  5. Enquanto não ativar, esconder o item "SMS Marketing" do menu ou marcar "indisponível".
- **Escopo — NÃO fazer:** não enviar SMS real a cliente em teste; não manter o texto da tela que promete o que não acontece; não guardar credencial fora dos secrets.
- **Arquivos/objetos esperados:** `supabase/functions/send-survey/`, `supabase/functions/send-sms-campaign/index.ts`, `src/app/AppRoutes.tsx`, `src/pages/SmsMarketing.tsx`, `src/components/layout/AppSidebar.tsx`, `src/hooks/useNpsSurveys.ts` (+1 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (MARK-037, EDGE-016, FRON-205); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D36 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] MARK-084: envio de teste de pesquisa registrado em `nps_surveys` (consulta anexada), sem cliente real
  - [ ] ativar: `rg -n "connector-gateway.lovable.dev|LOVABLE_API_KEY" supabase/functions/send-sms-campaign/index.ts` → 0 linhas; teste novo com 1.500 destinatários simulados → todos processados em lotes; teste novo: resposta "SAIR" grava em `sms_opt_outs` e o número não recebe a próxima; job em `cron.job`
  - [ ] retirar: rota de SMS ausente de `src/app/AppRoutes.tsx` e função fora da lista de publicadas
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 9 itens do rastreio → resolvido (E133), um por linha
  - [ ] Linha da E133 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** `cron.unschedule`; republicar a versão anterior.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E134 — Revisão das regras "libera tudo" e das duplicadas

- **Rastreio:** A5-013, SEGU-111, SEGU-036, SEGU-112, SEGU-121, SEGU-178
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** cada tabela aberta a todos está aberta de propósito e registrado.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D37 — O que é catálogo compartilhado e o que é dado do vendedor. Sem resposta: só as duplicadas são removidas; as abertas ficam com a lista aguardando.
- **Contexto mínimo (da auditoria):**
  - **A5-013** (médio ❓) Policies permissivas sem restritiva em tabelas de negócio: qualquer autenticado lê ou escreve. Falta: 16 tabelas de negócio deixaram de ficar abertas. Falta o dono decidir as restantes (usuários, automações, regras de alerta, metas).
  - **SEGU-111** (médio 🟦) Revisar 30 policies USING(true) e 22 WITH CHECK(true) permissivas. Falta: O caso grave (templates) foi fechado. Falta revisar as outras regras 'libera tudo' e registrar quais são intencionais (catálogos/config).
  - **SEGU-036** (alto ❌) Auditoria completa dos predicados RLS (~1.061 políticas). Falta: Falta revisar uma a uma as regras de acesso do banco; até agora só os casos já descobertos foram corrigidos.
  - **SEGU-112** (baixo ❌) Policy USING (true) pública em pipeline_stage_transitions. Falta: Apagar a regra de leitura duplicada em pipeline_stage_transitions e confirmar que a leitura por qualquer usuário logado é intencional. 🔄 caminho citado não existe mais.
  - **SEGU-121** (baixo ⬛) Remover 5 policies duplicadas em contacts/deals. Falta: Apagar as regras de acesso repetidas em contacts e deals (mesmo efeito, só sujam o banco).
  - **SEGU-178** (baixo 🟨) Policy com nome enganoso em system_health_snapshots. Falta: Renomear a regra para dizer que vale para admin logado, não para o servidor. 🔄 caminho citado não existe mais.
- **Escopo — fazer:**
  1. Exportar do banco todas as policies com `USING (true)`/`WITH CHECK (true)` e as de tabelas de negócio.
  2. Classificar com o dono o que é catálogo compartilhado e o que é dado do vendedor (decisão D37).
  3. Migration: fechar as que não são catálogo, apagar as duplicadas de `contacts`/`deals` e de `pipeline_stage_transitions`, renomear a de `system_health_snapshots`.
  4. Registrar a lista das intencionais.
- **Escopo — NÃO fazer:** não fechar tabela usada como catálogo sem a decisão.
- **Arquivos/objetos esperados:** `supabase/migrations/20261207160000_rls_remove_leitura_aberta_tabelas_de_negocio.sql`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20260513164309_93493cbb...sql`, `supabase·migrations·20260420204951_...sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-112, SEGU-178); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D37 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from pg_policies where schemaname='public' and (qual='true' or with_check='true')` → igual ao número da lista de intencionais anexada
  - [ ] `tests/rls/` verde no CI
  - [ ] em produção, vendedor comum navega contatos/empresas/pipeline sem erro (ids dos requests)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E134), um por linha
  - [ ] Linha da E134 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** bloco de rollback recria as policies removidas.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E135 — E-mail repetido em contatos e empresas

- **Rastreio:** BANC-016, VEND-126
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** o mesmo e-mail não é cadastrado duas vezes para o mesmo vendedor.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D38 — E-mail repetido: bloquear ou só avisar. Sem resposta: B (só avisar na tela).
- **Contexto mínimo (da auditoria):**
  - **BANC-016** (médio ❓) Índice e decisão de unicidade em contacts(email) (e companies.email). Falta: Criar o índice de e-mail em contatos e o dono decidir se e-mail pode repetir para o mesmo vendedor.
  - **VEND-126** (médio ⛔) BD-6: sem unicidade de e-mail em contatos/empresas. Falta: Ainda dá para cadastrar o mesmo e-mail duas vezes. Falta o dono decidir como juntar os 9 grupos repetidos e então bloquear a duplicação no banco.
- **Escopo — fazer:**
  1. Listar em produção os grupos de e-mail repetido (a auditoria contou 9).
  2. Com a decisão D38: juntar os grupos e criar o índice (único ou só de busca) em `lower(email)`.
- **Escopo — NÃO fazer:** não mesclar contatos sem a decisão; não apagar registro.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D38 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select lower(email), user_id, count(*) from contacts where email is not null group by 1,2 having count(*) > 1` → 0 linhas (se a decisão for único)
  - [ ] query `select indexname from pg_indexes where tablename='contacts' and indexdef ilike '%lower%email%'` → 1
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-016, VEND-126 → resolvido (E135)
  - [ ] Linha da E135 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** drop do índice; restauração dos registros mesclados pelo backup registrado.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E136 — Excluir conversa, contato ou usuário não deixa dado solto

- **Rastreio:** BANC-065, FNC-008, FNC-020, VEND-026, BANC-089, BANC-034
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E112, E117, E118, E119, E120 (+15 no CSV)
- **Objetivo de negócio:** exclusão não trava nem deixa mensagens, análises e vínculos órfãos.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D39 — Exclusão lógica: em quais cadastros. Sem resposta: nada muda; só as referências soltas são corrigidas.
- **Contexto mínimo (da auditoria):**
  - **BANC-065** (médio ❌) BD-7: ~17 FKs sem ON DELETE definido. Falta: Excluir um usuário ainda pode travar ou deixar dados soltos. Falta definir o que acontece com os dados de cada ligação.
  - **FNC-008** (médio 🟨) ai_chat_messages sem FK para ai_chat_threads: excluir conversa deixa mensagens órfãs. Falta: Apagar uma conversa do assistente deixa as mensagens dela soltas no banco. Falta criar o vínculo com exclusão em cascata.
  - **FNC-020** (médio 🟨) conversation_analyses sem FK para interactions (ON DELETE CASCADE prometido). Falta: Falta criar no banco o vínculo entre a análise de conversa e a conversa.
  - **VEND-026** (médio ❌) Vínculos entre entidades (entity_relationships) sem validação e no banco errado. Falta: Ao excluir ou mesclar empresa/contato, os vínculos entre eles ficam soltos. Falta limpá-los ou migrá-los automaticamente.
  - **BANC-089** (baixo ❌) CORE-047: entity_relationships sem limpeza ao excluir. Falta: Criar a limpeza automática dos vínculos quando um contato ou empresa é excluído.
  - **BANC-034** (baixo ❌) Padronizar soft delete (deleted_at). Falta: Definir quais cadastros devem ser 'apagados sem apagar', criar a coluna e filtrar nas regras e views. 🔄 PR #680 não está aberta nem na `main`.
- **Escopo — fazer:**
  1. Definir `ON DELETE` das FKs para `auth.users`.
  2. Criar a FK `ai_chat_messages.thread_id` e `conversation_analyses.interaction_id` com cascata (limpando órfãos antes, com contagem registrada).
  3. Limpar ou migrar `entity_relationships` ao excluir ou mesclar contato/empresa.
  4. Com a decisão D39: quais cadastros usam exclusão lógica.
- **Escopo — NÃO fazer:** nada que apague `interactions` (regra do dono).
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-034); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D39 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from ai_chat_messages m left join ai_chat_threads t on t.id = m.thread_id where t.id is null` → 0
  - [ ] query `select count(*) from pg_constraint where conname ilike '%ai_chat_messages%thread%' and contype='f'` → 1
  - [ ] teste SQL: excluir contato de teste → 0 linhas em `entity_relationships` apontando para ele
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E136), um por linha
  - [ ] Linha da E136 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** drop das FKs e gatilhos criados (rollback comentado).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E137 — Inteligência de conversas: tela do resultado, resumo de coaching e origem das gravações de chamada

- **Rastreio:** IA_I-062, IA_I-065, IA_I-064, FRON-183
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+24 no CSV)
- **Objetivo de negócio:** a análise de conversa passa a ter uma tela onde o gestor lê o resultado, e fica decidido se e como chamadas gravadas entram.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D40 — Gravações de chamada na análise de conversas. Sem resposta: A (não analisar chamadas agora).
- **Contexto mínimo (da auditoria):**
  - **IA_I-062** (médio 🟦) Conversation Intelligence: conversation-analyzer com coluna inexistente e tela de detalhe ausente. Falta: Falta uma tela com o resultado da análise de conversa e confirmar em produção que uma análise é gravada.
  - **IA_I-065** (baixo 🟨) Digest de coaching de conversas (conversation-coaching-digest): chamador, tela/botão, cron e RUNBOOK. Falta: Corrigir o RUNBOOK: o resumo de coaching roda só pela tela, não por agendamento. Ou então criar o agendamento. De qualquer forma, ele só tem conteúdo quando existirem análises de conversa. 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-064** (médio ❓) Conversation Intelligence de chamadas: definir origem e consentimento. Falta: O dono precisa decidir de onde vêm as gravações de chamadas e como fica o consentimento. Só depois dá para analisar chamadas.
  - **FRON-183** (médio 🟦) Detalhe de uma análise de Conversation Intelligence. Falta: Clicar numa conversa analisada já abre a conversa em vez de dar erro. Falta uma tela que mostre o resultado da análise: momentos-chave e coaching.
- **Escopo — fazer:**
  1. Criar a tela de detalhe da análise de conversa e confirmar em produção que uma análise é gravada em `conversation_analyses`.
  2. Corrigir `docs/RUNBOOK.md`: o resumo de coaching roda pela tela, não por agenda (ou criar a agenda, se o dono pedir).
  3. Levar ao dono a decisão D40 (de onde vêm as gravações e qual o consentimento); sem decisão, a análise de chamadas fica fora e isso é dito na tela.
- **Escopo — NÃO fazer:** não ingerir gravação de chamada sem a decisão; não agendar o resumo de coaching sem pedido.
- **Arquivos/objetos esperados:** `docs/RUNBOOK.md`, `src/app/AppRoutes.tsx`, `supabase/functions/conversation-coaching-digest/index.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (IA_I-065); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D40 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] rota da tela de detalhe registrada em `src/app/AppRoutes.tsx` e abre pela lista (print em produção)
  - [ ] `select count(*) from conversation_analyses` registrado antes e depois de uma análise real
  - [ ] `rg -n "conversation-coaching-digest" docs/RUNBOOK.md` → texto igual ao comportamento real
  - [ ] decisão D40 registrada, ou IA_I-064 marcado bloqueado
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: IA_I-062, IA_I-065, IA_I-064, FRON-183 → resolvido (E137)
  - [ ] Linha da E137 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E138 — Sessão expirada desloga de verdade e o 401 é tratado sem corrida

- **Rastreio:** SEGU-105, SEGU-107, SEGU-102
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+27 no CSV)
- **Objetivo de negócio:** usuário com sessão vencida não fica numa tela meio logada, e o risco do token no navegador fica decidido e documentado.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D41 — Onde guardar o token de sessão. Sem resposta: A (manter e documentar).
- **Contexto mínimo (da auditoria):**
  - **SEGU-105** (baixo ❌) Enforcement explícito de expiração de sessão em useAuth. Falta: Quando a sessão expirar ou não renovar, deslogar, limpar os dados do usuário e mandar para a tela de login. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-107** (baixo 🟨) Monkeypatch global de fetch para 401 em useAuth (race condition). Falta: Tirar o desvio global do fetch e tratar o 401 no cliente do Supabase com uma renovação única compartilhada e nova tentativa da requisição. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-102** (médio ❓) Tokens de sessão Supabase em localStorage (exfiltração via XSS). Falta: Decidir como guardar a sessão de login (hoje fica exposta a script malicioso) ou aceitar o risco; corrigir o SECURITY.md. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Em `src/hooks/useAuth.tsx`, deslogar e limpar os dados quando a sessão expirar ou não renovar.
  2. Trocar o desvio global de `window.fetch` por tratamento de 401 no cliente do Supabase com renovação única compartilhada.
  3. Registrar a decisão D41 (onde guardar o token) e corrigir `docs/SECURITY.md`.
- **Escopo — NÃO fazer:** não mudar o armazenamento da sessão sem a decisão.
- **Arquivos/objetos esperados:** `src/hooks/useAuth.tsx`, `docs/SECURITY.md`, `src/integrations/supabase/client.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-105, SEGU-107, SEGU-102); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D41 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `rg -n "window.fetch\s*=" src/hooks/useAuth.tsx` → 0
  - [ ] teste unitário: refresh falho → `signOut` chamado, verde no CI
  - [ ] `rg -n "localStorage" docs/SECURITY.md` → texto igual ao comportamento real
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-105, SEGU-107, SEGU-102 → resolvido (E138)
  - [ ] Linha da E138 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E139 — Decidir o escopo de Produtos e Propostas e arrumar o que sobrou

- **Rastreio:** VEND-058, VEND-252, EDGE-010, IA_I-071, FRON-208
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+24 no CSV)
- **Objetivo de negócio:** ou o catálogo de produtos funciona (sincroniza, sugere oferta, busca por imagem), ou sai do sistema — hoje está pela metade.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D42 — Produtos e Propostas dentro do Singu. Sem resposta: C (só leitura, como está).
- **Contexto mínimo (da auditoria):**
  - **VEND-058** (médio ❓) Escopo proibido Produtos/Propostas: decidir os resíduos. Falta: Dono decidir: remover o que sobrou de Produtos/Propostas ou oficializar esse módulo. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-252** (médio ❓) Colunas inexistentes usadas no código: products. Falta: A sincronização do catálogo e as sugestões de oferta continuam falhando. Falta o dono decidir se mantém o recurso, e depois ajustar as colunas. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-010** (médio 🟦) sync-product-catalog sem cron nem chamador. Falta: O catálogo de produtos só atualiza se alguém rodar à mão. Falta agendar uma sincronização diária ou retirar a função.
  - **IA_I-071** (baixo ❓) Busca visual por imagem (visual-search / VisualSearchButton) e search_products_semantic: escopo de… Falta: O dono decide: tirar o botão de busca por imagem e a função, ou liberar a busca de produtos. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-208** (baixo ❓) /erp só pelo Ctrl+K e pelo widget. Falta: A tela de ERP só abre pelo Ctrl+K ou pelo widget da empresa. Dono decide se entra no menu ou sai. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D42 (oficializar o módulo ou remover os resíduos).
  2. Oficializar: corrigir em `generate-offer-suggestions` e `sync-product-catalog` as colunas que não existem em `products`, agendar a sincronização diária por migration, manter a busca por imagem e pôr /erp no menu.
  3. Remover: tirar a rota /erp, os widgets de proposta nas fichas, a função `sync-product-catalog`, o botão de busca por imagem e a função `visual-search`.
- **Escopo — NÃO fazer:** não remover nada antes da decisão; não criar coluna em `products` para casar com o código.
- **Arquivos/objetos esperados:** `supabase/functions/generate-offer-suggestions/`, `supabase/functions/sync-product-catalog/`, `supabase/functions/visual-search/`, `src/pages/EmpresaDetalhe.tsx`, `src/app/AppRoutes.tsx`, `supabase/config.toml` (+6 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-058, VEND-252, IA_I-071, FRON-208); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D42 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D42 registrada
  - [ ] oficializar: `rg -n "category_name|sale_price|stock_quantity|is_deleted" supabase/functions/generate-offer-suggestions supabase/functions/sync-product-catalog` → 0 linhas; job da sincronização em `cron.job`; uma sincronização real gravou produtos (contagem registrada)
  - [ ] remover: `rg -n "VisualSearchButton|CompanyErpProposalsWidget|ProposalsCard" src/` → 0 linhas e funções fora da lista de publicadas
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E139), um por linha
  - [ ] Linha da E139 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR; `cron.unschedule` do job.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E140 — Tela /erp e propostas: mostrar dado real ou dizer que não há integração

- **Rastreio:** EDGE-127, VEND-006, VEND-136, EDGE-173
- **Onda / ordem:** Onda 6 · depois de E139 · paralelizável com E108, E110, E111, E112, E113, E114 (+25 no CSV)
- **Objetivo de negócio:** /erp e o painel de propostas param de abrir vazios sem explicação.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D42 — Produtos e Propostas dentro do Singu. Sem resposta: C (só leitura, como está).
- **Contexto mínimo (da auditoria):**
  - **EDGE-127** (alto 🟦) /erp e Propostas ERP: tabelas fora da allowlist e views nunca criadas. Falta: Produtos do ERP já têm fonte. Falta confirmar em produção se existem propostas para a tela mostrar.
  - **VEND-006** (médio ⛔) /erp (produtos, propostas, KPIs) nunca retorna dados. Falta: A aba Produtos de /erp passou a ter fonte. Propostas e KPIs ainda dependem de dados do ERP. Falta definir o contrato do ERP e confirmar que há propostas.
  - **VEND-136** (médio ⛔) Propostas só leitura (create/send/respond/update_status/get_metrics sem chamador). Falta: Propostas não podem ser editadas, mudar de status manualmente nem ter painel de métricas. Depende de consertar as funções e da decisão de escopo.
  - **EDGE-173** (médio ⛔) external-data: update_proposal_status e get_proposal_metrics quebradas. Falta: Continua sem dar para mudar status de proposta nem ver métricas de proposta. Falta corrigir as duas funções no banco e liberar, ou removê-las.
- **Escopo — fazer:**
  1. Conferir em produção se `proposals` tem linhas (somente leitura).
  2. Se a decisão D42 mantiver o módulo: corrigir no banco externo `update_proposal_status` e `get_proposal_metrics`, liberá-las no `external-data` e criar edição de proposta e painel de métricas.
  3. Se retirar: remover as ações de proposta e a aba, deixando o aviso "sem integração com o ERP".
- **Escopo — NÃO fazer:** não liberar função quebrada na lista do `external-data`; não criar proposta de teste em cliente real.
- **Arquivos/objetos esperados:** `supabase/functions/external-data/`, `supabase/functions/external-data/tables.ts`, `src/hooks/useProposalActions.ts`, `src/hooks/__tests__/proposal-actions-contract.test.ts`.
- **Checklist de conclusão:**
  - [ ] Decisão D42 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `select count(*) from proposals` registrado
  - [ ] manter: `rg -n "update_proposal_status|get_proposal_metrics" supabase/functions/external-data/tables.ts` → liberadas e com teste de contrato verde
  - [ ] retirar: `rg -n "useProposalActions" src/` → 0 usos de tela
  - [ ] /erp em produção mostra dado ou o aviso (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-127, VEND-006, VEND-136, EDGE-173 → resolvido (E140)
  - [ ] Linha da E140 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e republicar `external-data`.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E141 — Pipelines configuráveis ou estágios fixos: decidir e alinhar tela e banco

- **Rastreio:** VEND-144, VEND-001, BANC-017
- **Onda / ordem:** Onda 6 · depois de E001 e E002 · paralelizável com E108, E109, E110, E111, E112, E113 (+26 no CSV)
- **Objetivo de negócio:** acaba a duplicidade entre os estágios fixos no código e as tabelas de pipeline que ninguém lê.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D43 — Pipelines configuráveis ou estágios fixos. Sem resposta: A (fixos (remover as tabelas sem uso)) sem remover tabelas.
- **Contexto mínimo (da auditoria):**
  - **VEND-144** (médio ❓) Pipelines configuráveis (pipelines/pipeline_stages sem uso). Falta: Dono decidir. Se configurável: hook que lê os estágios do banco e tela de administração dos pipelines.
  - **VEND-001** (médio ❓) Módulos Core CRM (Dashboard, Contatos, Empresas, Interações, Pipeline). Falta: O Kanban continua com estágios fixos no código, ignorando as tabelas de pipeline do banco.
  - **BANC-017** (baixo ❓) Pipelines configuráveis (pipelines, pipeline_stages) e tabelas legadas sem consumidor. Falta: Tabelas de pipeline continuam sem uso. Dono decide se viram configuração do Kanban ou saem.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D43.
  2. Configurável: hook que lê `pipelines`/`pipeline_stages`, Kanban e diálogo de negócio usando esses estágios, e tela de administração.
  3. Fixo: registrar as duas tabelas para remoção com aprovação e centralizar a constante `STAGES` num lugar só.
- **Escopo — NÃO fazer:** não remover tabela nesta etapa; não mudar os estágios atuais sem a decisão.
- **Arquivos/objetos esperados:** `src/pages/Pipeline.tsx`, `src/components/pipeline/DealDialog.tsx`.
- **Checklist de conclusão:**
  - [ ] Decisão D43 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D43 registrada
  - [ ] configurável: `rg -n "from\('pipeline_stages'\)" src/` → ≥ 1 leitor e Kanban em produção reflete uma mudança de estágio feita na tela de administração (print)
  - [ ] fixo: `rg -n "const STAGES" src/` → 1 definição
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: VEND-144, VEND-001, BANC-017 → resolvido (E141)
  - [ ] Linha da E141 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E142 — Verificação da onda 6: o que foi entregue funciona em produção

- **Rastreio:** os 132 itens das etapas E108–E141 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 6 · depois de E108–E141 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que os módulos pela metade (CS, RFM, territórios, funil, marketing, WhatsApp) passam a fechar o ciclo.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E108–E141; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E108–E141 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir a onda 7 / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E142)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 7 — Planejado e nunca iniciado

_Objetivo: entram os recursos aprovados que nunca começaram e os de esforço grande, depois das decisões do dono._

#### E143 — Funções privilegiadas do banco: padrão fechado e revisão uma a uma

- **Rastreio:** SEGU-127, SEGU-144, SEGU-146, SEGU-145, SEGU-091, A4-030
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** função nova não nasce executável por todos e as antigas só furam a RLS quando precisam.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-127** (médio 🟨) Novas funções public.\* nascem sem EXECUTE para authenticated (governança + teste). Falta: Toda função nova no banco nasce executável por qualquer usuário logado. Mapear as que a tela usa e mudar o padrão para bloquear.
  - **SEGU-144** (médio 🟨) search_path seguro em DEFINERs (pg_catalog primeiro ou vazio, não só 'public'). Falta: Fixar o search_path seguro nas funções privilegiadas do banco e ligar o verificador no CI.
  - **SEGU-146** (médio ❌) Bucket B: converter SECURITY DEFINER desnecessárias em INVOKER. Falta: Converter para modo comum (respeitando RLS) as funções privilegiadas que não precisam furar a RLS, começando pelas 36 que o usuário logado chama.
  - **SEGU-145** (baixo ⬛) ~100 DEFINERs só-service_role não inspecionados individualmente. Falta: Revisar uma a uma as funções privilegiadas antigas que só o servidor executa. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-091** (alto ⬛) Auditar RPCs da base externa sem schema versionado. Falta: A PR #775 (claude, fechada sem merge) foi incorporada na main em supabase/migrations/20261213201500_recupera_funcoes_csv_lembretes_resumo.sql. As funções já estão guardadas no repositório. Falta revisar a segurança de cada uma e… Evidência: `supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql`. 🔄 PR #775 não está aberta nem na `main`.
  - **A4-030** (info ⚠️) Verificado e OK. Falta: Reconferir em produção que todas as views continuam com security_invoker (em especial vw_supplier_ranking) e os grants de anon fora de public.
- **Escopo — fazer:**
  1. `ALTER DEFAULT PRIVILEGES` revogando EXECUTE de `authenticated` em funções novas, depois de mapear as que a tela usa.
  2. Padronizar `search_path` das DEFINER e ligar `scripts/hardening/check-security-definer-search-path.sql` ao CI.
  3. Converter para INVOKER as que não precisam furar a RLS, começando pelas chamadas pelo usuário logado.
  4. Revisar as só-service_role e registrar em `docs/qa/security-definer-audit.md`.
  5. Reconferir que as views seguem com `security_invoker` (em especial `vw_supplier_ranking`).
- **Escopo — NÃO fazer:** não converter função sem teste de quem a chama.
- **Arquivos/objetos esperados:** `scripts/hardening/check-security-definer-search-path.sql`, `docs/qa/security-definer-audit.md`, `supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql`, `supabase/migrations/20261213201500_recupera_funcoes_csv_lembretes_resumo.sql`, `supabase/migrations/20261006120000_least_privilege_canonical.sql`, `supabase/migrations/20261209103000_vw_supplier_ranking_dd137.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-145, SEGU-091); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (A4-030): resultado + decisão de fluxo
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.prosecdef and (p.proconfig is null or not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%'))` → 0
  - [ ] query `select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='v' and not coalesce((select option_value='true' from pg_options_to_table(c.reloptions) where option_name='security_invoker'), false)` → 0 ou lista justificada
  - [ ] `docs/qa/security-definer-audit.md` com a rodada datada
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E143), um por linha
  - [ ] Linha da E143 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** migrations de rollback por lote restauram `prosecdef` e grants.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E144 — Índices: criar os que faltam, remover os redundantes

- **Rastreio:** BANC-030, BANC-118, BANC-147, A4-022, BANC-066, BANC-074
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** listas grandes ficam rápidas e o banco não mantém índice inútil.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-030** (médio ⛔) Criar índices em colunas muito consultadas. Falta: Rodar o advisor unindexed_foreign_keys e criar, numa migration aprovada, os índices das FKs nas tabelas grandes.
  - **BANC-118** (baixo 🟨) notifications/tasks indexadas antes de existirem. Falta: As listas de notificações e de tarefas por usuário e data continuam sem o índice combinado que as deixaria rápidas. Falta uma migration nova criando os dois índices.
  - **BANC-147** (baixo ❌) Índice composto para Pipeline Kanban (deals user_id, pipeline_stage, updated_at). Falta: Criar o índice combinado do Kanban quando o número de negócios crescer (hoje são poucos).
  - **A4-022** (baixo ⚠️) Índices não usados e duplicados. Falta: Um índice duplicado já foi removido. Falta rodar de novo o diagnóstico do banco e decidir os outros índices sem uso nas tabelas grandes. 🔄 PR #663 não está aberta nem na `main`.
  - **BANC-066** (baixo ⛔) BD-8: remover índices redundantes. Falta: Criar uma migration que remova o índice duplicado de interações e junte os 5 índices parecidos de system_alerts. Antes, conferir em produção quais índices não são usados.
  - **BANC-074** (baixo ⬛) 11 índices que deveriam ter sido removidos ainda existem. Falta: Hoje o repo se contradiz: uma migration apaga esses índices e outra os recria. Falta conferir o uso real em pg_stat_user_indexes e escolher entre manter e apagar, de forma idempotente.
- **Escopo — fazer:**
  1. Rodar o advisor do Supabase (`unindexed_foreign_keys`, `unused_index`, `duplicate_index`) e `pg_stat_user_indexes` e registrar a saída.
  2. Migration com os índices das FKs das tabelas grandes e os compostos de `notifications`/`tasks`.
  3. Remover os redundantes confirmados, resolvendo a contradição entre a migration que apaga e a que recria os 11 índices.
  4. Índice do Kanban só se o volume justificar (registrar o número).
- **Escopo — NÃO fazer:** não remover índice sem a estatística de uso anexada.
- **Arquivos/objetos esperados:** `supabase/migrations/20260720000007_composite_indexes_and_updated_at_triggers.sql`, `supabase/migrations/20261209170100_remove_duplicate_index_health_snapshots.sql`, `supabase/migrations/20261124231412_remove_duplicate_indexes_wave119_restante.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A4-022); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (A4-022): resultado + decisão de fluxo
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] saída do advisor antes e depois anexada, sem `duplicate_index`
  - [ ] query `select indexname from pg_indexes where tablename in ('notifications','tasks') and indexdef ilike '%user_id%created_at%'` → 2 linhas ⚠ confirmar colunas
  - [ ] `supabase db lint`/replay do zero verde no CI
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E144), um por linha
  - [ ] Linha da E144 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `CREATE INDEX` dos removidos (definições guardadas no bloco de rollback).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E145 — Medições nunca feitas: tamanho do app, carga e configuração fora do repositório

- **Rastreio:** FRON-081, FRON-083, INFR-109, INFR-111, INFR-273
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E146, E147, E148, E149 (+19 no CSV)
- **Objetivo de negócio:** decisões de desempenho passam a ter número medido.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-081** (baixo ⬛) Divisão de bundle: manualChunks incompletos e chunks > 600 kB. Falta: Rodar o build, quebrar os pedaços acima de 600 kB e apertar o limite.
  - **FRON-083** (baixo ⛔) Avaliar RSC parcial se o bundle passar de 400 KB. Falta: Medir o tamanho do app. Só se passar de 400 KB o dono decide se troca de arquitetura.
  - **INFR-109** (médio 🟦) Load testing k6 executado com resultados registrados. Falta: Rodar o teste de carga uma vez, registrar o resultado e, se for repetir, criar um botão no CI para rodá-lo. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-111** (médio ❌) IaC da configuração Supabase. Falta: Registrar no repo a configuração que hoje só está no painel do Supabase e avisar quando divergir.
  - **INFR-273** (médio ❌) Schemas Zod front/back podem divergir (sem sincronização automática). Falta: Criar um teste que compare as regras de validação do front com as das funções, para elas não divergirem.
- **Escopo — fazer:**
  1. Rodar o build e registrar os pedaços acima de 600 kB; dividir os que passarem e apertar o limite.
  2. Registrar o tamanho total: só se passar de 400 kB levar ao dono a decisão de arquitetura (FRON-083).
  3. Rodar uma vez os scripts k6 de `tests/load/` contra ambiente aprovado e registrar o resultado.
  4. Criar o manifesto da configuração do Supabase que só está no painel e o teste que compara os schemas Zod do front com os das edges.
- **Escopo — NÃO fazer:** não rodar carga contra produção sem aprovação.
- **Arquivos/objetos esperados:** `scripts/check-bundle-size.mjs`, `supabase/functions/_shared/validate.ts`, `docs/TECH_DEBT.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-109); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] saída de `npm run build` anexada com o maior chunk ≤ limite definido
  - [ ] `node scripts/check-bundle-size.mjs` → exit 0
  - [ ] arquivo de resultado do k6 presente ⚠ confirmar caminho na execução
  - [ ] teste de paridade Zod presente e verde no CI
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: os 5 itens do rastreio → verificado (E145), um por linha
  - [ ] Linha da E145 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E146 — Listas longas, fichas pesadas e imagens

- **Rastreio:** FRON-067, FRON-084, FRON-068, FRON-070, FRON-069
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E147, E148, E149 (+22 no CSV)
- **Objetivo de negócio:** Empresas, Interações e a ficha da empresa continuam rápidas com volume.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-067** (médio ⬛) Virtualização de listas longas (Empresas, Interações). Falta: As listas de Empresas e Interações carregam todos os itens de uma vez e ficam lentas com volume. Falta virtualizar.
  - **FRON-084** (baixo ⬛) React.memo e lazy loading nas páginas de detalhe. Falta: A ficha da empresa carrega tudo de uma vez. Falta carregar as seções pesadas sob demanda. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-068** (baixo ⬛) Imagens responsivas: srcset/LQIP (placeholder blur). Falta: Imagens já vêm no tamanho certo para cada tela. Falta o placeholder borrado enquanto a imagem carrega.
  - **FRON-070** (baixo ⬛) Imagens sem lazy loading e sem WebP/AVIF. Falta: Servir imagens em formato leve (WebP/AVIF) e pôr carregamento tardio nas que faltam.
  - **FRON-069** (baixo ⛔) &lt;picture> + AVIF na galeria (vite-imagetools). Falta: Decidir se vale adotar a biblioteca de imagens otimizadas (dependência nova) e, se sim, migrar a galeria. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Virtualizar as listas de Empresas e Interações como já é feito em Contatos.
  2. Carregar sob demanda as seções pesadas da ficha da empresa.
  3. Placeholder borrado enquanto a imagem carrega e carregamento tardio nas imagens que faltam.
  4. Registrar a medição antes/depois (tempo de render com N itens).
  5. FRON-069 (biblioteca nova de imagens): só entra se a medição mostrar ganho e o dono aprovar a dependência.
- **Escopo — NÃO fazer:** não adicionar dependência nova sem aprovação registrada na PR; não mudar a ordenação nem os filtros das listas.
- **Arquivos/objetos esperados:** `src/pages/EmpresaDetalhe.tsx`, `src/pages/BattleCardDetail.tsx`, `src/pages/contatos/ContatosContent.tsx`, `src/components/ui/optimized-image.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-084, FRON-069); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -l "react-window" src/pages | wc -l` ≥ 3
  - [ ] `rg -c "lazy\(" src/pages/EmpresaDetalhe.tsx` > 0
  - [ ] `rg -n "<img" src/pages/BattleCardDetail.tsx` → com `loading="lazy"`
  - [ ] medição registrada: tempo de render da lista de Empresas antes e depois, com o número de itens
  - [ ] FRON-069 fechado como "aprovado e feito" ou "não será feito" com o motivo
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E146), um por linha
  - [ ] Linha da E146 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E147 — Colunas com regra no banco: status, dinheiro e JSON

- **Rastreio:** BANC-166, BANC-067, BANC-068, BANC-039, BANC-167
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** valor inválido é recusado pelo banco, não descoberto depois num relatório.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-166** (médio ⛔) Enum/CHECK nas 81 colunas de status livres. Falta: Pôr CHECK ou enum nas cerca de 29 colunas de status em texto e faixa de valores em estado_ibge e http_status.
  - **BANC-067** (baixo ❌) BD-9: ~360 colunas JSONB sem CHECK estrutural. Falta: Escolher as colunas jsonb críticas e criar CHECKs de estrutura nelas.
  - **BANC-068** (baixo ❌) BD-10: 23 colunas monetárias NUMERIC sem precisão. Falta: Os valores em dinheiro continuam sem casas decimais fixas. Falta padronizar para 2 casas.
  - **BANC-039** (baixo ❌) Migrar enums extensíveis para lookup tables. Falta: Escolher as listas fixas que precisam crescer sem deploy e transformá-las em tabelas editáveis.
  - **BANC-167** (baixo ❌) COMMENT ON TABLE em 422 de 502 tabelas. Falta: Escrever COMMENT ON TABLE nas cerca de 268 tabelas que estão sem descrição.
- **Escopo — fazer:**
  1. Listar os valores distintos das colunas de status em texto e criar CHECK/enum nas ~29 citadas, mais faixa em `estado_ibge` e `http_status`.
  2. Padronizar as colunas monetárias para 2 casas.
  3. CHECK de estrutura nas colunas JSONB críticas escolhidas.
  4. Escolher as listas que viram tabela editável.
  5. `COMMENT ON TABLE` nas tabelas sem descrição.
- **Escopo — NÃO fazer:** não criar CHECK que os dados atuais violam: sanear antes, com contagem registrada.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from information_schema.columns where table_schema='public' and data_type='numeric' and numeric_scale is null and column_name ~ '(price|amount|revenue|arr|valor)'` → 0
  - [ ] para cada CHECK novo, `select count(*)` das linhas que violariam → 0 antes de criar (saída anexada)
  - [ ] query `select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and obj_description(c.oid) is null` → 0
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E147), um por linha
  - [ ] Linha da E147 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** drop dos CHECKs e `ALTER TYPE` de volta (rollback comentado).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E148 — Regras de acesso calculam o usuário uma vez por consulta

- **Rastreio:** BANC-080, SEGU-202
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** consultas em tabelas grandes ficam mais rápidas sem mudar quem vê o quê.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-080** (médio ❌) Policies com auth.uid() sem (SELECT auth.uid()) — otimização initplan. Falta: Ganho de desempenho ainda não feito: reescrever em lotes as regras de acesso para calcular o usuário uma vez por consulta.
  - **SEGU-202** (baixo ❌) Envolver auth.uid()/auth.jwt() em (select ...) em 219 policies. Falta: Uma migration que reescreva ~269 regras de acesso para chamar auth.uid() uma vez por consulta (ganho de velocidade, não de segurança).
- **Escopo — fazer:**
  1. Gerar por script a reescrita das policies com `auth.uid()`/`auth.jwt()` soltos para `(select auth.uid())`, em lotes por módulo.
  2. Rodar a matriz de RLS antes e depois de cada lote.
- **Escopo — NÃO fazer:** não mudar a lógica de nenhuma policy.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] advisor `auth_rls_initplan` → 0 ocorrências (saída anexada)
  - [ ] matriz de RLS (`scripts/rls-matrix`) idêntica antes e depois (diff vazio anexado)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-080, SEGU-202 → resolvido (E148)
  - [ ] Linha da E148 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** reaplicar as definições anteriores guardadas pelo script.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E149 — Uma aba não sobrescreve a outra nas tabelas críticas

- **Rastreio:** BANC-032
- **Onda / ordem:** Onda 7 · depois de E085 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** duas pessoas editando o mesmo registro não perdem a alteração uma da outra.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-032** (médio ⛔) Estender optimistic locking (version) a todas as tabelas mutáveis. Falta: Tirar o gatilho duplicado e levar o controle de versão (evita uma aba sobrescrever a outra) às demais tabelas críticas, com checagem no salvar da tela.
- **Escopo — fazer:**
  1. Levar a coluna `version` e o gatilho de incremento às demais tabelas mutáveis críticas.
  2. Fazer o salvar da tela mandar a versão lida e tratar o conflito (409).
- **Escopo — NÃO fazer:** não aplicar a tabelas de log ou de fila.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] teste Deno `external-data/optimistic-locking_test.ts` cobrindo as tabelas novas, verde no CI
  - [ ] em produção, duas gravações concorrentes de teste → a segunda recebe 409 (ids)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-032 → resolvido (E149)
  - [ ] Linha da E149 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** bloco de rollback remove coluna e gatilho das tabelas novas.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E150 — Um padrão só para login, cron, erro e dependências das funções de servidor

- **Rastreio:** EDGE-137, EDGE-066, EDGE-069, EDGE-070, EDGE-071, EDGE-001
- **Onda / ordem:** Onda 7 · depois de E097 · paralelizável com E143, E144, E146, E147, E148, E149 (+20 no CSV)
- **Objetivo de negócio:** todas as funções checam login e segredo do mesmo jeito e devolvem erro no mesmo formato, o que reduz brecha e retrabalho.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma própria; parada enquanto D24 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **EDGE-137** (médio ❌) 13 edges com getUser manual sem withAuth e 2 com comparação própria de segredo. Falta: Falta padronizar a checagem de login dessas funções na proteção comum (e as de segredo na verificação padrão).
  - **EDGE-066** (baixo ⬛) Padronizar o header de auth de cron (x-cron-secret x x-cron-key x nenhum). Falta: Tirar do helper de cron a senha antiga x-cron-key (nenhum agendamento do repo usa) e fazer o detector de anomalias de conexão usar o helper padrão de cron. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-069** (baixo ⬛) Padrão compartilhado de tratamento e envelope de erro nas edges. Falta: As mensagens de erro das funções ainda têm formatos diferentes. Falta passar as cerca de 46 restantes para o formato padrão.
  - **EDGE-070** (baixo ⬛) Consolidar código duplicado das edges em _shared. Falta: Limpeza técnica: usar o paginador compartilhado onde ainda há código repetido.
  - **EDGE-071** (baixo ❌) Versionamento de contrato/API das edge functions. Falta: Não há regra de versão para os contratos das funções do servidor. Falta definir e documentar. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-001** (médio ❌) Atualizar pin npm:zod@3.23.8 nas edge functions. Falta: Avaliar o alerta de segurança do zod, subir a versão num ponto central e republicar as edges.
- **Escopo — fazer:**
  1. Migrar as funções que ainda usam `auth.getUser` manual para a proteção comum (`withAuth`) e as de segredo próprio para a verificação padrão.
  2. Tirar do helper de cron o cabeçalho antigo `x-cron-key` depois de provar que nenhum job o usa.
  3. Passar as funções restantes para `jsonError` e para o paginador de `_shared`.
  4. Centralizar a versão do `zod` num ponto e avaliar o alerta de segurança antes de subir.
  5. Documentar a regra de versão de contrato em `docs/EDGE_FUNCTIONS_API.md`.
- **Escopo — NÃO fazer:** não mudar regra de negócio das funções; não subir versão major de dependência sem registrar na PR; não remover `x-cron-key` enquanto houver job usando.
- **Arquivos/objetos esperados:** `supabase/functions/_shared/`, `docs/EDGE_FUNCTIONS_API.md`, `supabase/functions/_shared/auth.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-066, EDGE-071); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -l "auth\.getUser" supabase/functions --glob "!_shared/**" | wc -l` registrado antes e depois (depois = só as justificadas na PR)
  - [ ] `select jobname from cron.job where command ilike '%x-cron-key%'` → 0 linhas antes de remover o cabeçalho
  - [ ] `rg -l "jsonError" supabase/functions | wc -l` registrado antes e depois
  - [ ] `rg -o "npm:zod@[0-9.]+" supabase/functions | sort -u` → 1 versão
  - [ ] testes de contrato das funções (`deno test`) verdes
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E150), um por linha
  - [ ] Linha da E150 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** republicar as funções na versão anterior pela esteira.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E151 — Integrações de saída: repetir com espera, cortar provedor fora do ar e não duplicar criação

- **Rastreio:** EDGE-026, EDGE-186, EDGE-072
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E146, E147, E148, E149 (+19 no CSV)
- **Objetivo de negócio:** uma falha passageira de IA, voz ou raspagem deixa de virar erro para o usuário, e um reenvio não cria registro em dobro.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-026** (médio ❌) Retry, DLQ e circuit breaker nas integrações de saída das edges. Falta: Quando IA, voz ou raspagem falham uma vez, a chamada desiste. Falta repetir com espera e cortar o provedor que está fora do ar. A fila do bitrix24-webhook deixa de importar com a saída do Bitrix. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-186** (médio ❌) Idempotência em external-data. Falta: Um retry de criação pela external-data ainda pode duplicar registro. Falta aceitar Idempotency-Key e guardar a resposta por chave.
  - **EDGE-072** (baixo ❌) Cold start das functions (warm-up cron das críticas). Falta: Medir quanto demora a primeira chamada das funções críticas e, se passar do limite, agendar um 'aquecimento'. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Criar em `_shared` o utilitário de repetição com espera crescente e o disjuntor por provedor, e usá-lo em `fetchAI` e nas chamadas de voz e raspagem.
  2. Em `external-data`, aceitar `Idempotency-Key` nas criações e guardar a resposta por chave (tabela nova por migration, com aprovação).
  3. Medir nos logs de produção o tempo da primeira chamada das funções críticas e só agendar "aquecimento" se passar do limite do manual.
- **Escopo — NÃO fazer:** não repetir chamadas que criam cobrança ou envio (mensagens, SMS); não criar job de aquecimento sem a medição.
- **Arquivos/objetos esperados:** `supabase/functions/_shared/`, `supabase/functions/external-data/`, `supabase/functions/_shared/fetch-utils.ts`, `docs/RUNBOOK.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-026, EDGE-072); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] testes novos: 2 falhas seguidas + 1 sucesso → resultado entregue; N falhas → disjuntor abre e a próxima chamada falha rápido
  - [ ] teste novo: duas criações com a mesma `Idempotency-Key` → 1 registro e a mesma resposta
  - [ ] medição de cold start registrada (p95 por função crítica, origem: logs de produção) e decisão "aquecer: sim/não" anotada
  - [ ] migration da tabela de idempotência presente em `supabase_migrations.schema_migrations`
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-026, EDGE-186, EDGE-072 → resolvido (E151)
  - [ ] Linha da E151 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR; a tabela de idempotência pode ficar vazia sem efeito.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E152 — Webhooks de entrada: testes, meta de sucesso e sugestão automática de mapeamento

- **Rastreio:** INFR-032, INFR-133, IA_I-105
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+22 no CSV)
- **Objetivo de negócio:** quando um sistema parceiro muda o formato ou começa a falhar, o Singu avisa em vez de perder dado calado.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-032** (médio ❌) Testes dos webhook handlers (evolution, lux, bitrix24, incoming). Falta: Testes do incoming-webhook (segredo, dado inválido, repetição). O do Bitrix24 não vale fazer: o Bitrix24 sai do sistema.
  - **INFR-133** (médio ❌) SLO 99,5% de sucesso de webhooks em 7 dias. Falta: Medir a taxa de sucesso dos webhooks em 7 dias e alertar abaixo de 99,5%.
  - **IA_I-105** (médio ❌) Self-healing por schema drift (incoming-webhook -> ai-suggest-mapping -> smart_notification… Falta: Quando o formato de um webhook muda, o sistema não sugere sozinho o novo mapeamento. Falta disparar a sugestão por IA e criar a tela de aceite.
- **Escopo — fazer:**
  1. Escrever os testes do `incoming-webhook` (segredo errado, dado inválido, repetição) — o do Bitrix24 não é feito, o Bitrix24 sai.
  2. Calcular a taxa de sucesso dos webhooks em 7 dias e alertar abaixo de 99,5% (job por migration, com aprovação).
  3. Quando o formato recebido não bate com o mapeamento, disparar `ai-suggest-mapping`, criar a notificação `mapping_drift` e a tela de aceite.
- **Escopo — NÃO fazer:** não escrever teste nem melhoria para `bitrix24-webhook`; não aplicar mapeamento sugerido sem aceite humano.
- **Arquivos/objetos esperados:** `supabase/functions/incoming-webhook/`, `supabase/functions/ai-suggest-mapping/`.
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] arquivo de teste do `incoming-webhook` existe com os 3 cenários e passa no CI
  - [ ] `select jobname from cron.job where jobname ilike '%webhook%slo%'` → 1 linha e um alerta de teste registrado
  - [ ] teste novo: payload com campo desconhecido → notificação `mapping_drift` criada
  - [ ] tela de aceite acessível e sem aplicar nada antes do clique (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: INFR-032, INFR-133, IA_I-105 → resolvido (E152)
  - [ ] Linha da E152 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** `cron.unschedule` do job; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E153 — Tabelas comportamentais vazias que dá para preencher sem IA paga

- **Rastreio:** IA_I-041, IA_I-049, IA_I-051, IA_I-054, IA_I-055, BANC-088
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** painéis de vieses, inteligência emocional, conversão por DISC, melhor horário e evolução neuro deixam de estar sempre vazios.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **IA_I-041** (médio 🟨) Vieses cognitivos: detecção só por keyword/regex, painel e histórico (cognitive_bias_history). Falta: O histórico de vieses cognitivos continua sempre vazio. Falta gravar a análise ao abrir o painel ou depois de cada conversa.
  - **IA_I-049** (médio 🟦) Histórico EQ (eq_analysis_history) sem escritor. Falta: O histórico de inteligência emocional continua sem quem o preencha. Falta gravar o cálculo automaticamente depois das conversas ou por rotina.
  - **IA_I-051** (médio ❌) disc_conversion_metrics sem produtor. Falta: O painel de conversão por perfil DISC não tem dados. Falta um agregador ou calcular o painel em memória.
  - **IA_I-054** (médio ❌) Análise temporal (contact_time_analysis) sem produtor. Falta: A análise de melhor horário de contato continua vazia. Falta calcular os horários a partir das conversas.
  - **IA_I-055** (médio ⬛) Evolução neuro (neuro_behavioral_history) e analytics de neuromarketing sem produtor. Falta: A evolução neurocomportamental continua sempre vazia, inclusive no contexto da próxima melhor ação. Falta quem grave essa análise.
  - **BANC-088** (médio 🟦) CORE-024: contact_time_analysis sem produtor. Falta: A análise de melhor dia/hora para falar com cada contato fica sempre vazia. Falta a rotina que agrega as interações por contato, dia e hora.
- **Escopo — fazer:**
  1. Para cada tabela (`cognitive_bias_history`, `eq_analysis_history`, `disc_conversion_metrics`, `contact_time_analysis`, `neuro_behavioral_history`), criar quem grava: no servidor, depois da conversa ou por rotina, reaproveitando o cálculo que hoje só roda por botão ou no navegador.
  2. Painel sem fonte possível vira aviso "sem dados suficientes" em vez de gráfico vazio.
- **Escopo — NÃO fazer:** não usar LLM nestes produtores; não gravar a partir do navegador; não criar tabela nova.
- **Arquivos/objetos esperados:** `src/components/analytics/CognitiveBiasesPanel.tsx`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] para cada uma das 5 tabelas: `rg -n "<tabela>" supabase/functions supabase/migrations` mostra um insert/upsert novo, e `select count(*)` > 0 após a primeira rodada
  - [ ] cada painel em produção mostra dado ou o aviso de "sem dados suficientes" (prints)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E153), um por linha
  - [ ] Linha da E153 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** desligar os jobs novos; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E154 — Testes de ponta a ponta dos fluxos sem cobertura (leitura)

- **Rastreio:** A5-027, INFR-297, INFR-301, INFR-302, INFR-303, INFR-304, FRON-294, FRON-282 · se reabertos na E002: INFR-299
- **Onda / ordem:** Onda 7 · depois de E074 · paralelizável com E143, E144, E145, E146, E147, E148 (+22 no CSV)
- **Objetivo de negócio:** propostas, pipeline, importação, intenção, territórios, nutrição, NPS, relatórios e a Ficha 360 por link passam a ter teste automático, também em tela de celular.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A5-027** (médio ❌) Fluxos de negócio sem nenhum spec E2E. Falta: Os fluxos que geram receita (propostas, pipeline, importação) continuam sem teste automático de ponta a ponta.
  - **INFR-297** (baixo ⬛) E2E dedicada: Intent Setup. Falta: Teste automático que configura sinais de intenção, salva e confere que ficaram gravados.
  - **INFR-301** (baixo ⬛) E2E dedicada: Territórios. Falta: Teste automático que cria e edita território e atribui carteira.
  - **INFR-302** (baixo ⬛) E2E dedicada: Nurturing. Falta: Teste automático que cria fluxo de nutrição, inscreve contato e confere o passo executado.
  - **INFR-303** (baixo ⬛) E2E dedicada: NPS. Falta: Teste automático que cria pesquisa NPS, responde e confere a métrica.
  - **INFR-304** (baixo ⬛) E2E dedicada: Custom Reports. Falta: Teste automático que monta relatório, salva, reabre e exporta.
  - **FRON-294** (médio 🟦) Validação manual do deep link de filtros da Ficha 360 (URL -> UI). Falta: O teste do link com filtros já existe. Falta o teste no navegador logado (abrir link, F5, voltar/avançar) e marcar o checklist.
  - **FRON-282** (médio ❌) Mobile audit (Rodada C). Falta: Não há teste automático em tela de celular: criar o projeto mobile nos fluxos principais.
  - **INFR-299** (alto ❌ ↩️) E2E dedicada: Deal Rooms públicos /dr/:token. Falta: Aguardar CI da PR #949 (build-and-test + Playwright e2e-chromium) e mergear; o spec ja cobre os 4 casos e passa localmente. Evidência: `e2e/deal-room-publico.spec.ts`. 🔄 PR #949 já está na `main`.
- **Escopo — fazer:**
  1. Criar as specs de leitura/navegação de cada fluxo citado (as que gravam dados ficam para E163).
  2. Criar a spec do link com filtros da Ficha 360 (abrir, F5, voltar/avançar) e marcar o checklist de `docs/qa/ficha360-deep-link-filtros.md`.
  3. Adicionar um projeto mobile ao `playwright.config.ts` para os fluxos principais.
- **Escopo — NÃO fazer:** não gravar dados em produção nas specs.
- **Arquivos/objetos esperados:** `docs/qa/ficha360-deep-link-filtros.md`, `playwright.config.ts`, `e2e/deal-room-publico.spec.ts`, `src/hooks/__tests__/ficha360-filters-url.test.tsx`, `e2e/gap-modules-smoke.spec.ts`.
- **Checklist de conclusão:**
  - [ ] `ls e2e/*.spec.ts` → specs novas de propostas, pipeline, importação, intent, territórios, nurturing, nps e relatórios
  - [ ] `rg -n "devices\[" playwright.config.ts` → inclui um dispositivo móvel
  - [ ] `rg -c "\[ \]" docs/qa/ficha360-deep-link-filtros.md` → 0
  - [ ] run do CI verde (id)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E154), um por linha
  - [ ] Linha da E154 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E155 — Funções param de usar a chave mestra em ação do próprio usuário

- **Rastreio:** SEGU-101
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+23 no CSV)
- **Objetivo de negócio:** uma falha numa função deixa de dar acesso ao banco inteiro.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **SEGU-101** (médio ❌) Reduzir uso de service_role nas edges (59 funções) trocando por client com JWT do usuário. Falta: A maioria das funções usa a chave mestra do banco mesmo em ações do próprio usuário. Trocar pelo login do usuário onde não é cron nem webhook.
- **Escopo — fazer:**
  1. Listar as funções que usam `SUPABASE_SERVICE_ROLE_KEY` e classificar: cron, webhook ou ação do usuário.
  2. Nas de ação do usuário, trocar por cliente com o JWT de quem chama, em lotes pequenos, um PR por grupo de funções do mesmo módulo.
- **Escopo — NÃO fazer:** não trocar em cron nem webhook; não mudar regra de RLS para "fazer passar".
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens.
- **Checklist de conclusão:**
  - [ ] lista classificada anexada (função × tipo × antes/depois)
  - [ ] `rg -l "SUPABASE_SERVICE_ROLE_KEY" supabase/functions/*/index.ts | wc -l` → menor que 97 e igual ao número de funções classificadas como cron/webhook
  - [ ] smoke das funções alteradas em produção sem 401/403 indevido (ids)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: SEGU-101 → resolvido (E155)
  - [ ] Linha da E155 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR do lote e republicar.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E156 — Uso no celular e app instalado

- **Rastreio:** FRON-213, FRON-065, FRON-066, FRON-226, FRON-227, FRON-039, FRON-076 · se reabertos na E002: FRON-038
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E147, E148, E149 (+22 no CSV)
- **Objetivo de negócio:** no celular, criar e editar abre de baixo para cima em todas as fichas, as listas respondem a gestos e o app instalado se comporta como app.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-213** (médio 🟦) Bottom sheet para criar/editar no mobile. Falta: No celular, criar/editar em Contatos e Empresas já abre de baixo para cima; falta fazer o mesmo na ficha da empresa. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-065** (baixo ⬛) Gestos swipe / pull-to-refresh / long-press. Falta: No celular, puxar para atualizar e deslizar item só funcionam em Contatos. Falta levar para Empresas e Interações e criar o toque longo.
  - **FRON-066** (baixo ⬛) Haptic feedback universal. Falta: Falta a vibração de toque no celular em chaves, sliders e confirmações de exclusão.
  - **FRON-226** (baixo ❌) Cards menos densos no mobile (progressive disclosure). Falta: No celular, os cartões de contato precisam de uma versão resumida que se abre ao tocar. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-227** (baixo ❌) Landscape no tablet. Falta: Criar o layout e a sidebar para tablet deitado.
  - **FRON-039** (baixo 🟨) Corrigir o manifest PWA. Falta: Corrigir o manifesto do app instalado: idioma pt-BR, liberar modo paisagem e criar o ícone adaptável.
  - **FRON-076** (médio 🟨) 'O que há de novo' nunca aparece e o update do PWA não avisa. Falta: A janela de novidades e o aviso de nova versão funcionam. Sobra a verificação periódica do app instalado, que não faz nada: implementar ou remover. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-038** (médio 🟨 ↩️) Ícones PWA (3 PNG são texto base64). Falta: Os ícones do app instalado no celular estão quebrados. Falta commitar os 3 PNG de verdade.
- **Escopo — fazer:**
  1. Usar o diálogo responsivo na ficha da empresa.
  2. Levar puxar-para-atualizar e deslizar item a Empresas e Interações e criar o toque longo.
  3. Vibração de toque em chaves, sliders e confirmações de exclusão.
  4. Versão resumida do cartão de contato que abre ao tocar.
  5. Layout para tablet deitado.
  6. Corrigir o manifesto: idioma pt-BR, modo paisagem liberado e ícone adaptável (os três PNG quebrados constam como resolvidos e reabertos — ver reconciliação).
  7. Implementar ou remover a verificação periódica do app instalado.
- **Escopo — NÃO fazer:** não criar ação destrutiva por gesto sem confirmação.
- **Arquivos/objetos esperados:** `src/pages/EmpresaDetalhe.tsx`, `public/sw-push.js`, `src/pages/Contatos.tsx`, `src/pages/Empresas.tsx`, `src/components/features/WhatsNewModal.tsx`, `src/components/pwa/NotificationAndMisc.tsx` (+3 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-213, FRON-226, FRON-076); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "<Dialog" src/pages/EmpresaDetalhe.tsx` → 0 usos fora do diálogo responsivo
  - [ ] `rg -l "pull-to-refresh|swipeable-list-item" src/pages | wc -l` ≥ 3
  - [ ] `rg -n "lang|orientation" vite.config.ts` → `pt-BR` e sem `portrait` fixo
  - [ ] `file public/pwa-512x512.png` → "PNG image data"
  - [ ] `rg -n "checkForNotifications" public/sw-push.js` → implementado ou removido
  - [ ] em produção no celular: instalar o app e ver o ícone correto (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E156), um por linha
  - [ ] Linha da E156 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E157 — Primeiro uso: tour que abre, onboarding curto, telas vazias que orientam e ajuda nas métricas

- **Rastreio:** FRON-217, FRON-238, FRON-054, FRON-053, FRON-225, FRON-229, FRON-073, FRON-075
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+22 no CSV)
- **Objetivo de negócio:** quem entra pela primeira vez entende o que fazer, e o dono passa a ter número de quantos concluem.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-217** (médio 🟨) Tour guiado com alvos ausentes. Falta: O botão 'Iniciar tour' não abre nada, e o tour não acha os itens do menu. Falta marcar os itens e ligar o botão ao tour principal.
  - **FRON-238** (médio ❌) Onboarding mais curto, com opção de pular. Falta: Encurtar o onboarding, permitir pular com resumo e medir conclusão e tempo.
  - **FRON-054** (baixo ⬛) Progresso medido em fluxos de várias etapas (importação/onboarding). Falta: Mostrar 'X de Y contatos' na importação do onboarding.
  - **FRON-053** (baixo ❌) ProgressToast em operações longas. Falta: Falta um aviso de progresso que fique na tela (com contagem e cancelar) para importações e uploads longos.
  - **FRON-225** (baixo ❌) Empty states com CTA contextual. Falta: As telas vazias precisam sugerir a próxima ação conforme o uso da pessoa. Também falta revisar as telas vazias que ainda não oferecem nenhum botão.
  - **FRON-229** (baixo 🟦) Ilustrações personalizadas nos empty states. Falta: Levar as ilustrações para as demais telas vazias e revisar o visual. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de órfãos agora aponta 12 arquivos sem uso, todos de tipos.]. 🔄 PR #788 já está na `main`.
  - **FRON-073** (médio 🟦) Ajuda contextual (tooltips educativos) nas métricas. Falta: O componente de ajuda está pronto, mas nenhum cartão de métrica passa o texto de ajuda. Falta escrever as explicações no Dashboard e no Analytics.
  - **FRON-075** (médio ❌) Métricas de UX (TTFMI, conclusão de tarefa, SUS, NPS do produto). Falta: Não se mede tempo até o primeiro uso, conclusão de tarefa, NPS do produto nem SUS. Falta criar a coleta desses eventos.
- **Escopo — fazer:**
  1. Marcar os alvos do tour no menu e ligar "Iniciar tour" à instância principal.
  2. Encurtar o onboarding, permitir pular com resumo e mostrar "X de Y contatos" na importação.
  3. Aviso de progresso com contagem e cancelar nas importações e uploads longos.
  4. Telas vazias com próxima ação sugerida e ilustração.
  5. Escrever o texto de ajuda dos cartões de métrica do Painel e do Analytics (`titleHelp`).
  6. Registrar conclusão e tempo do onboarding e os eventos de uso combinados.
- **Escopo — NÃO fazer:** não coletar dado pessoal nos eventos de uso; não bloquear o uso para quem pular o onboarding.
- **Arquivos/objetos esperados:** `src/components/onboarding/OnboardingWizard.tsx`, `src/components/quick-add/QuickAddButton.tsx`, `src/components/ui/stat-card.tsx`, `src/components/onboarding/steps/ImportStep.tsx`, `src/components/ui/empty-state.tsx`; ausentes no HEAD (⚠️ confirmar na execução): `src·components·feedback·EmptyStateIllustrations.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-229); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -c "data-tour" src/` > 1 e teste novo: "Iniciar tour" abre o tour principal
  - [ ] `rg -n "Pular" src/components/onboarding/OnboardingWizard.tsx` → presente
  - [ ] `rg -c "titleHelp=" src/` > 0
  - [ ] `rg -n "ProgressToast" src/` → componente e ≥ 1 uso
  - [ ] evento de conclusão do onboarding gravado em produção por usuário de teste (consulta registrada)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E157), um por linha
  - [ ] Linha da E157 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E158 — Recursos de tela planejados e nunca iniciados

- **Rastreio:** FRON-058, FRON-060, FRON-218, FRON-224, FRON-234, FRON-236, FRON-051, VEND-160
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+22 no CSV)
- **Objetivo de negócio:** o que foi prometido de navegação e análise na interface passa a existir, um recurso por vez.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-058** (médio ❌) Drill-down / cross-filter nos gráficos do dashboard. Falta: Clicar num gráfico do Dashboard/Analytics ainda não filtra os demais gráficos.
  - **FRON-060** (baixo ❌) Exportar gráfico em PNG/PDF. Falta: Não dá para baixar um gráfico como imagem ou PDF. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-218** (baixo ❌) Transições de página por contexto (lateral, aprofundamento, substituição). Falta: Criar transições diferentes para telas irmãs, abrir detalhe e troca de tela.
  - **FRON-224** (baixo ❌) Preview no hover da sidebar recolhida. Falta: Mostrar prévia (contagens e itens recentes) ao passar o mouse no menu recolhido.
  - **FRON-234** (baixo ❌) AdvancedFilters, subproblema 2. Falta: Fazer os filtros ativos de Contatos, Empresas e Interações acompanharem quando o usuário muda o filtro em outra aba do navegador.
  - **FRON-236** (baixo ❌) AdvancedFilters sincronizados entre abas. Falta: Filtros salvos numa aba do navegador não aparecem nas outras abertas. Falta sincronizar entre abas.
  - **FRON-051** (baixo ❌) Analytics de busca. Falta: Registrar o que as pessoas buscam (termo anonimizado, clique e busca sem resultado) para melhorar a busca. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-160** (médio 🟦) Calendário /calendario. Falta: O calendário mostra só follow-ups. Faltam os aniversários, as datas importantes e os eventos de vida dos contatos, e quem tem mais de 500 contatos ou empresas vê follow-ups sem nome.
- **Escopo — fazer:**
  1. Em PRs irmãs, uma por recurso: clicar num gráfico filtra os demais.
  2. baixar gráfico em imagem/PDF.
  3. transições diferentes para telas irmãs, detalhe e troca.
  4. prévia ao passar o mouse no menu recolhido.
  5. filtros ativos e filtros salvos sincronizados entre abas do navegador.
  6. registro anônimo do que se busca (termo, clique, busca vazia).
  7. calendário com aniversários, datas importantes e eventos de vida, sem o corte de 500 contatos.
- **Escopo — NÃO fazer:** não adicionar dependência nova sem registrar na PR; não gravar termo de busca com dado pessoal identificável.
- **Arquivos/objetos esperados:** `src/pages/Calendario.tsx`, `src/components/navigation/PageTransition.tsx`, `src/hooks/useSavedViews.ts`, `src/components/search/GlobalSearch.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-060, FRON-051); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] para cada um dos 8 itens: PR própria mergeada ou item fechado como "não será feito" com decisão do dono (tabela na etapa)
  - [ ] teste novo por recurso entregue
  - [ ] `rg -n "limit\(500\)" src/pages/Calendario.tsx` → 0 linhas
  - [ ] calendário em produção mostra um aniversário de contato de teste (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E158), um por linha
  - [ ] Linha da E158 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E159 — O que o sistema grava ou calcula e nenhuma tela mostra

- **Rastreio:** VEND-132, VEND-082, BANC-090, VEND-090, VEND-223, IA_I-068
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+19 no CSV)
- **Objetivo de negócio:** atividades de venda, trilha de atividades e funções de painel já prontas passam a ser úteis — ou saem.
- **Tipo:** código-front · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **VEND-132** (médio ❌) Atividades de vendas por empresa/contato (sales_activities sem vínculo). Falta: As atividades de venda não estão ligadas a contato/empresa, então a ficha mostra 'indisponível'. Falta o vínculo no banco e a tela. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-082** (médio 🟦) Log de atividades (activities) sem leitor. Falta: O sistema grava o log de atividades, mas nenhuma tela mostra. Falta um feed/trilha que leia e passar a registrar insights, tags e alertas. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-090** (médio 🟦) Escritor de activities compatível com schema. Falta: O sistema grava as atividades, mas ninguém as mostra. Falta a linha do tempo de atividades na ficha do contato/empresa. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-090** (médio ⬛) RPCs de Dashboard & KPIs. Falta: Três funções de painel seguem sem tela. Falta ligar à interface ou remover, e juntar as versões duplicadas dos resumos diário e semanal.
  - **VEND-223** (médio 🟦) Funções SQL de Dashboard Executivo. Falta: Os relatórios executivos de comparação mês a mês, crescimento e previsão já podem ser abertos numa biblioteca genérica. As três rotinas que consolidam os números do dia continuam sem agendamento e sem uso: ou se agenda, ou se… 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-068** (médio 🟨) Demand forecast sem série histórica e baseado em contagem de interações. Falta: A previsão de demanda continua baseada em contagem de conversas e não guarda histórico. Falta usar negócios e receita e salvar a série. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Ligar `sales_activities` a contato e empresa (vínculo no banco por migration, com aprovação) e trocar o "indisponível" das fichas pelo histórico.
  2. Criar o feed que lê `activities` (linha do tempo na ficha do contato e da empresa) e passar a registrar insights, tags e alertas.
  3. Para `get_executive_dashboard`, `get_mini_dashboard`, `get_seller_dashboard` e as três rotinas de consolidação diária: ligar à tela/agenda ou remover, juntando as versões duplicadas.
  4. Em `demand-forecast`, usar negócios e receita e salvar a série.
- **Escopo — NÃO fazer:** não preencher vínculo de atividade antiga por adivinhação; não remover função com chamada nos logs.
- **Arquivos/objetos esperados:** `supabase/functions/demand-forecast/`, `src/components/contact-detail/SalesActivitiesWidget.tsx`, `src/components/company-detail/CompanyCommercialTab.tsx`, `src/hooks/useActivityLogger.ts`, `src/lib/externalData.ts`, `supabase/functions/external-data/tables.ts` (+6 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-132, VEND-082, BANC-090, VEND-223, IA_I-068); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "indisponível" src/components/contact-detail/SalesActivitiesWidget.tsx src/components/company-detail/CompanyCommercialTab.tsx` → 0 linhas
  - [ ] `rg -n "from\('activities'\)" src/` → ≥ 1 leitor (select)
  - [ ] tabela função × decisão (ligar/remover) anexada e aplicada
  - [ ] teste novo: `demand-forecast` grava a série e não consulta só `interactions`
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E159), um por linha
  - [ ] Linha da E159 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a migration do vínculo e a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E160 — Sistema visual: animação, camadas, altura de linha, raios e cores pelo tema

- **Rastreio:** FRON-041, FRON-042, FRON-043, FRON-044, FRON-045, FNC-042, FRON-219, FRON-220, FRON-221, FRON-145, FRON-230, FRON-228
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+21 no CSV)
- **Objetivo de negócio:** o visual fica consistente e uma mudança de tema vale no sistema inteiro, sem cor nova fora do padrão.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-041** (baixo ⬛) Motion tokens (--duration-\*, --ease-\*). Falta: Ligar os tokens de animação ao Tailwind e migrar os componentes para usá-los.
  - **FRON-042** (baixo 🟦) Raio de borda semântico (button, card, modal, avatar). Falta: Criar os raios de botão, modal e avatar e aplicá-los nos componentes base.
  - **FRON-043** (baixo ⬛) z-index via tokens. Falta: Trocar os z-50 e z-[9999] pelas camadas com nome, começando pelos componentes base.
  - **FRON-044** (baixo ⬛) Line-height consistente via tokens. Falta: Ligar a altura de linha aos tokens e aplicar nas classes de texto.
  - **FRON-045** (baixo ⬛) Sprawl de utilitários Tailwind sem design tokens. Falta: Fechar os itens de tokens de animação, camadas e altura de linha.
  - **FNC-042** (baixo 🟨) Densidade global quase sem efeito: só 2 componentes marcados e as classes não batem com o CSS. Falta: Fazer o modo compacto mudar as telas de verdade: marcar os blocos principais ou ligar a densidade aos tokens globais.
  - **FRON-219** (baixo 🟨) Score percentual animado (MorphingNumber). Falta: O score em % do dashboard não anima. Falta passar número e '%' separados.
  - **FRON-220** (baixo ❌) Cores hardcoded (1.212 usos de paleta fixa, 189 hex). Falta: As cores fixas aumentaram. Migrar para os tokens de tema e criar a regra que impede cor nova fora do tema.
  - **FRON-221** (baixo ❌) Cores semânticas consistentes nos badges. Falta: Dar cores próprias a Decisor e Influenciador e unificar a escala de cores de papel e sentimento.
  - **FRON-145** (baixo ⬛) Glassmorphism padronizado em Header/Sidebar. Falta: Padronizar cabeçalho e menu lateral com a classe .glass e os tokens de vidro. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-230** (baixo ⬛) Uso de gradientes (--gradient-heading nos títulos). Falta: Aplicar o título com degradê nas seções importantes das demais telas.
  - **FRON-228** (baixo ❌) Hierarquia visual do Dashboard. Falta: Usar os níveis de fundo (surface-0..4) e divisores entre as seções do Dashboard para dar hierarquia visual.
- **Escopo — fazer:**
  1. Antes de começar, ler a auditoria de design em andamento em `docs/auditoria-design/` e alinhar para não tratar o mesmo item duas vezes.
  2. Ligar os tokens de duração, curva, altura de linha, camadas e raios (botão, modal, avatar) ao Tailwind e aplicar nos componentes base.
  3. Fazer o modo compacto valer de verdade (densidade ligada aos tokens).
  4. Passar número e "%" separados para o score animar.
  5. Criar a regra de lint que barra cor fixa nova e migrar as existentes por lotes.
  6. Cores próprias para Decisor e Influenciador; vidro padronizado em cabeçalho e menu; título em degradê e níveis de fundo nas seções do painel.
- **Escopo — NÃO fazer:** não mudar a identidade visual; não migrar tudo em uma PR só (lotes por pasta, PRs irmãs).
- **Arquivos/objetos esperados:** `src/components/ui/stat-card.tsx`, `src/components/views/SavedViewsBar.tsx`, `src/components/dashboard/DailyBriefingCard.tsx`, `src/components/dashboard/DashboardStatsGrid.tsx`, `src/components/ui/role-badge.tsx`, `src/components/layout/AppSidebar.tsx` (+4 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-145); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "transitionDuration|lineHeight" tailwind.config.ts` → mapeados para as variáveis
  - [ ] `rg -c "z-50|z-\[9999\]" src/` registrado antes (44) e depois
  - [ ] contagem de cores fixas registrada antes (1.271 de paleta, 192 hex) e depois, e a regra de lint reprova cor nova (teste da regra)
  - [ ] `rg -n "data-density-aware" src/ | wc -l` registrado antes (2) e depois
  - [ ] em produção: alternar modo compacto muda as listas principais (2 prints)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 12 itens do rastreio → resolvido (E160), um por linha
  - [ ] Linha da E160 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E161 — Taxa de erros 5xx, logs num só lugar e erros com linha certa

- **Rastreio:** INFR-252, INFR-112, INFR-092
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+23 no CSV)
- **Objetivo de negócio:** dá para saber quando as funções começam a falhar e onde.
- **Tipo:** configuração/painel · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D27 — Alertas de infraestrutura: contratar ferramenta ou retirar a promessa. Sem resposta: B (retirar a promessa e ficar com os alertas internos do sistema) é aplicado nos documentos; nada é contratado.
- **Contexto mínimo (da auditoria):**
  - **INFR-252** (alto ❌) Alerta de taxa de 5xx (edge_function_logs -> drain ou error_logs). Falta: Medir a taxa de erros 5xx das funções e alertar quando subir; corrigir o plano de DR que promete isso. Evidência: `docs/DISASTER_RECOVERY.md:30`. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-112** (médio ⛔) Logging centralizado. Falta: Mandar os logs do Supabase e da Vercel para um só lugar de consulta.
  - **INFR-092** (médio ❌) Source maps (hidden) de produção enviados ao APM. Falta: Escolher uma ferramenta de erros e enviar os mapas do código a cada publicação, para os erros apontarem a linha certa. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Com a ferramenta escolhida na decisão D27, enviar os logs do Supabase e da Vercel para ela, criar o alerta de taxa de 5xx e enviar os source maps ocultos a cada publicação.
  2. Se a decisão for não contratar, corrigir `docs/DISASTER_RECOVERY.md` onde promete alertas de 5xx.
- **Escopo — NÃO fazer:** não ligar `sourcemap` público.
- **Arquivos/objetos esperados:** `docs/DISASTER_RECOVERY.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-252, INFR-092); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D27 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] caminho "contratar": alerta de 5xx de teste recebido (id) e erro de teste em produção com arquivo:linha legível
  - [ ] caminho "não contratar": `rg -n "alertas de 5xx" docs/DISASTER_RECOVERY.md` → 0
  - [ ] Configuração aplicada e lida de volta pelo painel ou pela API (resultado registrado, sem valor de segredo); se houve PR: mergeada com CI verde e deploy READY (ids)
  - [ ] Inventário atualizado: INFR-252, INFR-112, INFR-092 → resolvido (E161)
  - [ ] Linha da E161 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** registro da aprovação e estado antes/depois da configuração (sem valor de segredo).
- **Rollback:** desligar o drain e reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E162 — Preenchimento por IA de objeções, valores, critérios de decisão e perfis de personalidade

- **Rastreio:** IA_I-048, IA_I-050, IA_I-052, IA_I-053, IA_I-046, VEND-076
- **Onda / ordem:** Onda 7 · depois de E099 · paralelizável com E143, E144, E145, E146, E147, E148 (+22 no CSV)
- **Objetivo de negócio:** o dono decide quanto quer gastar de IA por conversa; o que for aprovado passa a preencher as fichas, o resto sai da tela.
- **Tipo:** função de servidor (edge) · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D28 — Teto de gasto com IA e o que pode usar IA a cada conversa. Sem resposta: nenhum produtor por IA é ligado; sentimento fica por regra.
- **Contexto mínimo (da auditoria):**
  - **IA_I-048** (alto ⛔) Tabelas comportamentais/neuro sem produtor (guarda-chuva: EQ, objeções, valores, critérios… Falta: Só o histórico de estados emocionais ganhou quem o preencha. Oito tabelas comportamentais ainda não têm nenhum código que grave nelas. Falta criar esses produtores. Evidência: `supabase/functions/nlp-analyzer/index.ts:138`.
  - **IA_I-050** (médio ❌) Persistir objeções ocultas (hidden_objections) e permitir marcar como resolvida. Falta: Objeções ocultas nunca são salvas nem podem ser marcadas como resolvidas. Falta criar a gravação e a ação de resolver.
  - **IA_I-052** (médio ❌) Valores do cliente (client_values / contact_values) sem escritor. Falta: Os valores do cliente continuam sem quem os preencha. Falta escolher uma das duas tabelas e criar o preenchimento por IA.
  - **IA_I-053** (médio ❌) Critérios de decisão (decision_criteria) sem escritor. Falta: Os critérios de decisão do cliente continuam vazios. Falta um formulário manual ou o preenchimento por IA.
  - **IA_I-046** (médio ❌) Frameworks Big Five / MBTI / Eneagrama / Temperamento: inferência automática por LLM. Falta: Big Five, MBTI, Eneagrama e Temperamento continuam só com preenchimento manual. Falta a inferência automática pelas conversas.
  - **VEND-076** (médio ⬛) Critérios de decisão (decision_criteria). Falta: O card de critérios de decisão fica sempre vazio. Falta gravar na tabela ou fazer o card ler de onde o dado é salvo. 🔄 caminho citado não existe mais.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D28 com a lista das tabelas sem produtor (objeções ocultas, valores do cliente, critérios de decisão, Big Five/MBTI/Eneagrama/Temperamento) e a estimativa de chamadas por conversa.
  2. Para o aprovado: criar o produtor no servidor atrás do teto de gasto, com a ação "marcar objeção como resolvida".
  3. Escolher uma entre `client_values` e `contact_values` e registrar a outra para remoção.
  4. Fazer o card de critérios de decisão ler de onde o dado é de fato gravado (hoje lê `decision_criteria`, vazia, enquanto a aba grava no JSON de comportamento).
  5. Para o recusado: tirar o painel vazio ou trocar por preenchimento manual.
- **Escopo — NÃO fazer:** não ligar produtor por IA sem o teto de gasto ativo; não inferir saúde ou dado sensível; não estimar custo sem base (usar contagem real de conversas).
- **Arquivos/objetos esperados:** `supabase/functions/nlp-analyzer/index.ts`, `src/components/crm/commercial/DecisionCriteriaElite.tsx`; ausentes no HEAD (⚠️ confirmar na execução): `src·components·crm·behavior·DecisionMakingSubTab.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-076); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D28 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D28 registrada item a item (sim/não)
  - [ ] para cada "sim": teste novo grava na tabela e o produtor passa pelo teto de gasto (arquivo:linha)
  - [ ] `rg -n "hidden_objections" src/ supabase/functions` mostra insert e a ação de resolver
  - [ ] para cada "não": o painel não aparece vazio em produção (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E162), um por linha
  - [ ] Linha da E162 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** desligar o produtor pela chave de integração; reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E163 — Testes de tela que gravam dados (dependem do banco de teste)

- **Rastreio:** INFR-049, NOVO-06, INFR-296, INFR-298, INFR-300, INFR-051
- **Onda / ordem:** Onda 7 · depois de E100 · paralelizável com E143, E144, E145, E146, E147, E148 (+22 no CSV)
- **Objetivo de negócio:** criar contato, mover negócio, concluir tarefa, campanha ABM, landing page, enriquecimento e login em duas etapas passam a ser testados sozinhos.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D29 — Banco de teste separado (custo). Sem resposta: os testes que gravam continuam desligados no CI.
- **Contexto mínimo (da auditoria):**
  - **INFR-049** (alto ⛔) E2E das jornadas de escrita (criar contato, mover deal, concluir tarefa) sem SKIP. Falta: Depois do banco de testes, ligar os testes que criam contato, movem negócio e concluem tarefa, com limpeza dos dados. Evidência: `e2e/support/auth.ts:15-16`.
  - **NOVO-06** (alto ⛔) Usuário de teste da CI sem contatos: testes de tela logada são pulados. Falta: Os testes automáticos não exercitam as telas com dados reais. Falta o dono liberar 1 contato de teste para o usuário da CI. Evidência: `e2e/support/contacts.ts`. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-296** (médio ⛔) E2E dedicada: ABM Campaigns. Falta: Teste de criar, editar e listar campanha ABM, rodando num ambiente de teste.
  - **INFR-298** (médio ⛔) E2E dedicada: Landing Pages públicas /lp/:slug. Falta: Teste com landing page publicada: abrir, enviar o formulário e conferir o lead criado.
  - **INFR-300** (médio ⛔) E2E dedicada: Enrichment (email/phone). Falta: Teste que dispara o enriquecimento de e-mail e telefone e confere o resultado e o erro do provedor.
  - **INFR-051** (médio ❌) E2E do fluxo de autenticação completo (login/MFA/logout). Falta: Teste de tela da verificação em duas etapas (cadastro e login com código) e do login com senha errada.
- **Escopo — fazer:**
  1. Ligar `E2E_ALLOW_WRITES` no ambiente de teste e semear o usuário de CI com contatos.
  2. Criar as specs dedicadas de ABM, landing page pública (envio + lead criado), enriquecimento (com provedor simulado) e MFA (usuário de teste com TOTP em segredo do CI).
  3. Limpar os dados ao fim de cada spec.
- **Escopo — NÃO fazer:** não gravar em produção; não chamar provedor pago real no CI.
- **Arquivos/objetos esperados:** `e2e/support/auth.ts`, `e2e/support/contacts.ts`, `e2e/README.md`, `e2e/gap-modules-smoke.spec.ts`, `tests/e2e/navigation.spec.ts`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (NOVO-06); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D29 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] run do CI com as jornadas de escrita executadas e 0 puladas por `E2E_ALLOW_WRITES` (relatório do Playwright, id do run)
  - [ ] `rg -n "Usuário E2E sem contatos" e2e/` → o skip não dispara no run (0 testes pulados por esse motivo)
  - [ ] `ls e2e/` → specs novas de abm, lp, enrichment e mfa presentes
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E163), um por linha
  - [ ] Linha da E163 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR; desligar `E2E_ALLOW_WRITES`.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E164 — Canais de entrada pendentes de decisão: caixa de e-mail do Google Workspace e ligações da central Hello

- **Rastreio:** EDGE-002, EDGE-130
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+21 no CSV)
- **Objetivo de negócio:** o painel de diagnóstico de e-mail deixa de mostrar um pipeline que não recebe nada, e fica decidido se as ligações entram no CRM.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** G · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D44 — Caixa de e-mail do Google Workspace e ligações da central Hello. Sem resposta: A (tirar o painel de e-mail e não importar ligações agora).
- **Contexto mínimo (da auditoria):**
  - **EDGE-002** (alto ❓) Pipeline de e-mail Google Workspace -> Pub/Sub -> email_logs. Falta: O painel de diagnóstico de e-mail continua mostrando um pipeline que não recebe nada. Falta decidir: ligar a caixa do Google Workspace (precisa de credencial) ou tirar o painel do ar. Evidência: `src/app/AppRoutes.tsx:212`. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-130** (médio 🟦) Telefonia/VoIP e histórico unificado de chamadas. Falta: O telefone do contato já abre a central Hello. Falta trazer o histórico das ligações para dentro do CRM.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D44: ligar a caixa do Google Workspace (com credencial) ou tirar o painel; liberar a API da central Hello para importar chamadas ou não.
  2. Aplicar: criar a ingestão escolhida gravando em `email_logs`/`call_logs`, ou retirar o painel de `/admin/email-diagnostics`.
- **Escopo — NÃO fazer:** não pedir credencial fora dos secrets; não apagar `call_logs` (regra do dono: interações e ligações nunca são apagadas).
- **Arquivos/objetos esperados:** `src/app/AppRoutes.tsx`, `src/lib/helloWeb.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-002); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D44 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D44 registrada para os dois canais
  - [ ] e-mail: `select count(*) from email_logs where created_at > <deploy>` > 0, ou rota do painel ausente de `src/app/AppRoutes.tsx`
  - [ ] ligações: `rg -n "call_logs" supabase/functions` mostra um produtor e uma ligação de teste aparece na ficha, ou item fechado como "não será feito"
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-002, EDGE-130 → resolvido (E164)
  - [ ] Linha da E164 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** reverter a PR e publicar de novo a versão anterior da função.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E165 — Rotinas alimentadas por fora do repositório: campanha COOP e diretório do Google Workspace

- **Rastreio:** EDGE-083, EDGE-132, A5-008
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E146, E147, E148, E149 (+17 no CSV)
- **Objetivo de negócio:** o que grava no Singu passa a estar versionado e agendado, ou é desligado.
- **Tipo:** função de servidor (edge) · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D45 — Campanha COOP e diretório do Google Workspace. Sem resposta: ficam como estão, sem agendamento.
- **Contexto mínimo (da auditoria):**
  - **EDGE-083** (médio ❓) coop003-executor/coop004-pacs-report gravam no Singu sem estar no repo. Falta: O dono decidir se termina a campanha COOP-005 ou desliga as duas rotinas.
  - **EDGE-132** (baixo ❌) Diretório Google Workspace (/admin/workspaces) sem sincronizador no repo. Falta: A lista de contas do Google Workspace é alimentada por algo fora do repositório. Falta trazer esse sincronizador para o sistema com agendamento.
  - **A5-008** (baixo 🟦) `workspace_accounts.contact_id` está nulo em 100% das linhas. Falta: Falta o sincronizador que liga cada conta do Workspace ao contato correspondente.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D45: concluir a campanha COOP-005 ou desligar `coop003-executor` e `coop004-pacs-report`; identificar quem alimenta `workspace_accounts` hoje e se quer o sincronizador dentro do sistema.
  2. Aplicar: versionar com agendamento e credencial em secret, preenchendo `workspace_accounts.contact_id` (hoje nulo em todas as linhas), ou remover a função e avisar na tela que a lista não é atualizada.
- **Escopo — NÃO fazer:** não pedir nem guardar credencial do Google Workspace fora dos secrets; não apagar dados já gravados.
- **Arquivos/objetos esperados:** `supabase/functions/coop003-executor/`, `supabase/functions/coop004-pacs-report/`.
- **Checklist de conclusão:**
  - [ ] Decisão D45 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão registrada para os dois assuntos
  - [ ] COOP: `rg -n "coop003-executor|coop004-pacs-report" supabase/` → com job/chamador, ou 0 linhas
  - [ ] Workspace: existe produtor de `workspace_accounts` em `supabase/functions` com job em `cron.job`, ou a tela /admin/workspaces mostra o aviso (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Função publicada na versão do merge (versão registrada) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: EDGE-083, EDGE-132, A5-008 → resolvido (E165)
  - [ ] Linha da E165 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, versão publicada da função e saída dos comandos e consultas do checklist.
- **Rollback:** restaurar as funções pelo commit anterior.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E166 — Recursos de interface que dependem de o dono querer ou não

- **Rastreio:** FRON-071, FRON-017, FRON-103, FRON-280
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+23 no CSV)
- **Objetivo de negócio:** saem da tela e dos documentos as promessas que o dono não quer (offline, som, outros idiomas, "modos de trabalho"), e entra no plano o que ele quiser.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D46 — Promessas de interface que só fazem sentido se você quiser. Sem resposta: A (não para os quatro (tirar as promessas)).
- **Contexto mínimo (da auditoria):**
  - **FRON-071** (médio ❓) Offline-first com cache de leitura e fila de mutações. Falta: Você decide: assumir que o sistema não funciona sem internet (e tirar a promessa da tela) ou construir cache e fila offline.
  - **FRON-017** (baixo ❓) Sons de notificação. Falta: Dono decidir entre notificação silenciosa ou com som (e qual).
  - **FRON-103** (baixo ❓) Framework de i18n. Falta: Dono decidir se o sistema terá outros idiomas. Sem isso, nada a fazer. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-280** (baixo ❓) 'Workspace Modes' (Rodada C). Falta: O dono decide se 'Workspace Modes' será especificado e feito ou sai do plano.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D46, uma linha por item: funcionar sem internet (construir cache e fila, ou assumir que não funciona e tirar a promessa da tela), som nas notificações, outros idiomas, "Workspace Modes".
  2. Para cada "não": remover a promessa de tela e documento e fechar o item como "não será feito".
  3. Para cada "sim": abrir a especificação e registrar a etapa nova em "Achados fora de escopo" do plano (não implementar aqui).
- **Escopo — NÃO fazer:** não implementar offline, i18n ou modos nesta etapa; não decidir pelo dono.
- **Arquivos/objetos esperados:** `src/hooks/voice/playTtsAudio.ts`, `src/components/admin/VoiceAITestPanel.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-103); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D46 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D46 registrada com sim/não nos 4 itens
  - [ ] para cada "não": `rg -n "offline|Workspace Mode" src/components/features docs/` revisado e promessa removida (arquivo:linha na PR)
  - [ ] para cada "sim": especificação criada e item listado em "Achados fora de escopo"
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FRON-071, FRON-017, FRON-103, FRON-280 → resolvido (E166)
  - [ ] Linha da E166 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E167 — Homologação de fornecedores e transportadoras: no Singu ou no ERP

- **Rastreio:** VEND-138
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+23 no CSV)
- **Objetivo de negócio:** fica definido onde se homologa fornecedor; se for no Singu, a ação passa a existir com validade e motivo.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D47 — Homologação de fornecedores no Singu ou no ERP. Sem resposta: B (no ERP (Singu só mostra)) (só leitura, com aviso).
- **Contexto mínimo (da auditoria):**
  - **VEND-138** (médio ❓) Homologação de fornecedores/transportadoras só leitura. Falta: Ninguém consegue homologar, reprovar ou renovar fornecedor pelo sistema. O dono decide se isso fica no Singu (aí criamos a ação com validade e motivo) ou no ERP. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D47.
  2. No Singu: criar as ações homologar, reprovar e renovar com validade, motivo e registro de quem fez.
  3. No ERP: deixar as filas só de leitura com o aviso de onde a ação é feita.
- **Escopo — NÃO fazer:** não criar ação de homologação sem a decisão; não alterar as views das filas.
- **Arquivos/objetos esperados:** `src/hooks/useParceiros.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-138); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D47 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D47 registrada
  - [ ] Singu: teste novo das três ações com validade e motivo obrigatórios, e `rg -n "useMutation" src/hooks/useParceiros.ts` → ≥ 1
  - [ ] ERP: tela mostra o aviso (print)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: VEND-138 → resolvido (E167)
  - [ ] Linha da E167 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E168 — Trilha de auditoria: dividir por mês e decidir o arquivo

- **Rastreio:** BANC-062, BANC-163
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** a trilha de auditoria não degrada com o tempo e o dono sabe o que acontece com registro de mais de 1 ano.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D48 — Trilha de auditoria com mais de 1 ano. Sem resposta: C (manter tudo).
- **Contexto mínimo (da auditoria):**
  - **BANC-062** (médio 🟨) Particionamento mensal de audit_log (RANGE created_at + DEFAULT + ensure_audit_log_partition). Falta: A tabela de auditoria continua sem divisão por mês. Falta particionar ou remover a função e corrigir o documento.
  - **BANC-163** (baixo ❓) Arquivar audit_log > 1 ano acima de 10M linhas (cold storage parquet). Falta: Hoje a trilha de auditoria será apagada com 1 ano, sem cópia. O dono decide se quer arquivar antes de apagar.
- **Escopo — fazer:**
  1. Com a decisão D48 (arquivar antes de apagar ou só apagar): particionar `audit_log` por mês com rotina que cria a próxima partição — ou remover `ensure_audit_log_partition` e corrigir o documento.
  2. Se arquivar: rotina de exportação antes da retenção.
- **Escopo — NÃO fazer:** não apagar linha de auditoria nesta etapa.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D48 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select count(*) from pg_inherits where inhparent = 'public.audit_log'::regclass` → ≥ 2 (caminho particionar) ou `select count(*) from pg_proc where proname='ensure_audit_log_partition'` → 0 (caminho remover)
  - [ ] contagem de linhas de `audit_log` igual antes e depois (números registrados)
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-062, BANC-163 → resolvido (E168)
  - [ ] Linha da E168 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** restaurar a tabela original a partir da cópia mantida até a verificação.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E169 — Relatórios e painéis montados pelo usuário deixam de ficar presos a um navegador

- **Rastreio:** VEND-029, VEND-032, VEND-067, VEND-203, FRON-184, FRON-187, FRON-281, FRON-174
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+21 no CSV)
- **Objetivo de negócio:** o relatório montado hoje aparece amanhã em outro computador, e um painel pode ser incorporado com link que expira.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** G · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D49 — O que hoje fica só no navegador vai para a conta do usuário. Sem resposta: C (nada).
- **Contexto mínimo (da auditoria):**
  - **VEND-029** (baixo 🟦) Report Builder com widgets placeholder. Falta: Salvar os relatórios montados no banco (por usuário), para não se perderem ao trocar de navegador.
  - **VEND-032** (baixo 🟦) Dashboards embeddable (iframe /embed/dashboard/:id). Falta: Criar um link de incorporação com token que expira, para o painel abrir em site externo sem login e sem liberar qualquer site. 🔄 arquivo citado mudou após a auditoria.
  - **VEND-067** (baixo 🟦) BI Avançado com dashboards drag & drop. Falta: Hoje só dá para reordenar e esconder abas; falta montar painéis com blocos arrastáveis e confirmar que a tabela existe em produção.
  - **VEND-203** (baixo ❓) Prontidão (pesos/alvos) e presets só locais (E-H11). Falta: Os ajustes de prontidão ficam só no navegador de quem configurou. Dono decide se devem valer em qualquer computador do usuário.
  - **FRON-184** (médio ⬛) Report Builder: widgets com dados reais e layout persistido no banco. Falta: O montador de relatórios ainda perde o layout ao trocar de computador. Falta salvar no banco, por usuário e compartilhável.
  - **FRON-187** (médio 🟦) Dashboards embeddable (iframe em portais). Falta: O painel embutível existe, mas só abre para quem está logado. Falta o token de acesso para funcionar dentro de um portal externo. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-281** (médio 🟦) BI Avançado com dashboards customizáveis via drag & drop. Falta: Já dá para reordenar e esconder abas e isso fica salvo por usuário. Falta o painel de widgets arrastáveis (drag & drop) prometido. Conferir também se a tabela dashboard_layouts existe em produção (a migration diz que ela tinha… 🔄 arquivo citado mudou após a auditoria.
  - **FRON-174** (baixo ❓) Pesos de Prontidão por usuário só no localStorage. Falta: Os pesos de prontidão ficam só no navegador. O dono decide se devem ser salvos na conta (e valer em qualquer computador).
- **Escopo — fazer:**
  1. Salvar o layout do Report Builder em `dashboard_layouts` (tabela com regra de acesso que já existe) em vez de localStorage.
  2. Criar o link de incorporação com token que expira para /embed/dashboard/:id, sem liberar qualquer site.
  3. Confirmar em produção que `dashboard_layouts` existe e evoluir o BI para blocos arrastáveis.
  4. Aplicar a decisão D49 para pesos e alvos de prontidão.
- **Escopo — NÃO fazer:** não abrir /embed sem token; não migrar automaticamente o que está no localStorage de outros usuários.
- **Arquivos/objetos esperados:** `src/pages/ReportBuilder.tsx`, `src/app/AppRoutes.tsx`, `src/pages/EmbedDashboard.tsx`, `src/pages/BIAvancado.tsx`, `src/hooks/useDashboardLayout.ts`, `supabase/migrations/20261205170000_dashboard_layouts_rls.sql` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (VEND-032, FRON-187, FRON-281); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D49 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] `rg -n "localStorage" src/pages/ReportBuilder.tsx` → 0 gravações de layout
  - [ ] teste novo: token expirado em /embed → acesso negado; token válido → painel sem login
  - [ ] `select count(*) from dashboard_layouts` registrado (tabela existe em produção)
  - [ ] decisão D49 aplicada à prontidão (sincroniza ou fica local, registrado)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E169), um por linha
  - [ ] Linha da E169 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E170 — Ficha do contato e da empresa: graduação de autoridade de orçamento e benchmark do setor

- **Rastreio:** NOVO-05, VEND-048
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E143, E144, E145, E146, E147, E148 (+23 no CSV)
- **Objetivo de negócio:** fica decidido se o time precisa de "integral/parcial/sem" na autoridade de orçamento e se vale comparar a empresa com o setor.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D50 — Autoridade de orçamento graduada e benchmark do setor. Sem resposta: C (nenhum).
- **Contexto mínimo (da auditoria):**
  - **NOVO-05** (baixo ❓) Autoridade de orçamento do contato perdeu a graduação (Integral/Parcial/Sem). Falta: Hoje só se marca sim/não. Se o time precisa saber se a autoridade é integral ou parcial, falta voltar com as opções.
  - **VEND-048** (baixo ❓) Benchmark do setor na empresa. Falta: Dono decidir se vale comparar a empresa com o setor e de onde vem esse dado; só então criar o cálculo e o card.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D50 (as duas perguntas).
  2. Se sim para a graduação: voltar as três opções no campo (a coluna já é texto).
  3. Se sim para o benchmark: registrar a fonte de dados escolhida e criar o cálculo e o card; se não: tirar o radar que hoje só mostra dois números.
- **Escopo — NÃO fazer:** não inventar fonte setorial; não converter os valores já gravados sem regra aprovada.
- **Arquivos/objetos esperados:** `src/components/contact-detail/behavioral-tab/DecisionMakingSubTab.tsx`, `src/components/company-detail/CompanyBenchmarkRadar.tsx`.
- **Checklist de conclusão:**
  - [ ] Decisão D50 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D50 registrada
  - [ ] graduação: teste novo grava e exibe os três valores, ou item fechado como "não será feito"
  - [ ] benchmark: card com fonte citada na tela, ou `rg -n "CompanyBenchmarkRadar" src/` → 0 usos
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: NOVO-05, VEND-048 → resolvido (E170)
  - [ ] Linha da E170 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E171 — Extensões fora do schema público e buckets públicos decididos

- **Rastreio:** BANC-041, SEGU-150
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E145, E146, E150, E151, E152, E154 (+15 no CSV)
- **Objetivo de negócio:** o schema público não expõe função de rede nem de diagnóstico.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D51 — Quais buckets de arquivos continuam públicos. Sem resposta: nada muda nos buckets.
- **Contexto mínimo (da auditoria):**
  - **BANC-041** (baixo ❌) Mover extensões pg_net e plpgsql_check do schema public para extensions. Falta: Duas extensões continuam no schema público, o que é ponto de segurança. Falta a migration que as move, conferindo antes os crons que usam net.\*.
  - **SEGU-150** (baixo ⛔) pg_net no schema public (mover para schema extensions) e 2 buckets públicos. Falta: Mover pg_net e plpgsql_check para o schema extensions (testando antes crons e chamadas HTTP) e decidir se os buckets públicos continuam públicos.
- **Escopo — fazer:**
  1. Listar os crons e funções que usam `net.*`.
  2. Migration que move `pg_net` e `plpgsql_check` para `extensions`, testando antes os crons.
  3. Decisão BUCKETS: quais buckets continuam públicos.
- **Escopo — NÃO fazer:** não mover sem testar um cron HTTP logo depois.
- **Arquivos/objetos esperados:** `supabase/migrations/20261207390000_cria_bucket_logos.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D51 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select extname, extnamespace::regnamespace from pg_extension where extname in ('pg_net','plpgsql_check')` → `extensions`
  - [ ] query em `net._http_response` 1 hora depois → respostas 200 dos crons (contagem registrada)
  - [ ] query `select id, public from storage.buckets` anexada com a decisão
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: BANC-041, SEGU-150 → resolvido (E171)
  - [ ] Linha da E171 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** `ALTER EXTENSION ... SET SCHEMA public`.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E172 — O que hoje só existe no navegador passa a ser gravado no servidor

- **Rastreio:** IA_I-095, IA_I-038, IA_I-070, IA_I-069, IA_I-007, IA_I-081
- **Onda / ordem:** Onda 7 · depois de E001 e E002 · paralelizável com E146, E150, E151, E152, E154, E155 (+12 no CSV)
- **Objetivo de negócio:** âncoras, análises de coerência, registros do Intelligence Hub, alertas de compatibilidade e comandos de voz deixam de sumir ao recarregar ou de ser gerados cada vez que alguém abre a tela.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D49 — O que hoje fica só no navegador vai para a conta do usuário. Sem resposta: C (nada).
- **Contexto mínimo (da auditoria):**
  - **IA_I-095** (baixo ⬛) PNL: Âncoras e estados (4 componentes). Falta: Salvar as âncoras e os estados no banco, para não sumirem ao recarregar. Também tirar o modo demonstração da página Analytics.
  - **IA_I-038** (baixo ⬛) Coerência de comunicação VAK/DISC com sugestões sorteadas. Falta: Salvar as análises de coerência VAK/DISC no banco. Hoje a sugestão é só uma troca de palavras por palavra-chave e se perde ao recarregar a página.
  - **IA_I-070** (baixo ❓) Snapshots/telemetria do Intelligence Hub só em localStorage. Falta: Decidir se os registros do Intelligence Hub vão para o banco (e aparecem em qualquer computador) ou se basta o link compartilhável, e fechar o item.
  - **IA_I-069** (baixo 🟨) Alertas de compatibilidade de portfólio gerados no render do Dashboard (sem job). Falta: Os alertas de compatibilidade de carteira precisam ser gerados por uma rotina no servidor. O painel deve só ler o resultado, em vez de gerar alertas toda vez que alguém abre a tela.
  - **IA_I-007** (baixo ❌) Analytics de comandos de voz (tabela voice_commands + insert + painel). Falta: Criar o registro dos comandos de voz no banco (com regra de acesso), gravar cada comando e mostrar um painel para o admin.
  - **IA_I-081** (baixo 🟦) Global Search AI (busca semântica natural) sair de Beta. Falta: Medir a busca inteligente (quantas buscas voltam vazias, tempo de resposta, cliques no resultado) e definir quando ela deixa de ser Beta. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Levar ao dono a decisão D49: para cada um (âncoras/estados, coerência VAK/DISC, registros do Intelligence Hub, comandos de voz) criar tabela com regra de acesso ou aceitar que é só do navegador/link.
  2. Para o aprovado: migration com RLS e gravação pelo servidor.
  3. Mover a geração dos alertas de compatibilidade de carteira para rotina no servidor; o painel só lê.
  4. Medir a busca inteligente (buscas vazias, tempo, cliques) e registrar o critério para sair de Beta em `docs/TECH_DEBT.md`.
- **Escopo — NÃO fazer:** não criar tabela sem RLS; não gravar áudio nem transcrição de voz, só o comando reconhecido; não persistir o que o dono mandou ficar local.
- **Arquivos/objetos esperados:** `docs/TECH_DEBT.md`, `src/hooks/useCompatibilityAlerts.ts`, `src/components/nlp/AnchorTrackingSystem.tsx`, `src/pages/Analytics.tsx`, `src/components/nlp/CommunicationCoherencePanel.tsx`, `src/hooks/useIntelSnapshots.ts` (+3 nas evidências dos itens); migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (IA_I-081); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D49 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D49 registrada item a item
  - [ ] para cada tabela nova: `select relrowsecurity from pg_class where relname='<tabela>'` → true e ≥ 1 policy
  - [ ] `rg -n "\.insert\(newAlerts\)" src/hooks/useCompatibilityAlerts.ts` → 0 linhas e job/gatilho do servidor presente
  - [ ] telemetria da busca gravando (contagem registrada) e critério de saída de Beta escrito em `docs/TECH_DEBT.md`
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 6 itens do rastreio → resolvido (E172), um por linha
  - [ ] Linha da E172 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** reverter as migrations (tabelas novas vazias) e a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E173 — Verificação da onda 7: o que foi entregue funciona em produção

- **Rastreio:** os 143 itens das etapas E143–E172 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 7 · depois de E143–E172 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que entram os recursos aprovados que nunca começaram e os de esforço grande, depois das decisões do dono.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E143–E172; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E143–E172 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir a onda 8 / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E173)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Onda 8 — Limpeza de resíduos

_Objetivo: sai do repositório e do banco o que está morto; remoções em produção ficam por último e com aprovação._

#### E174 — Funções e arquivos de servidor sem ninguém chamando: ligar ou remover

- **Rastreio:** EDGE-077, A3-017, EDGE-014, INFR-093, EDGE-082, EDGE-144, IA_I-106, VEND-197
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E176, E177, E178, E179, E180, E181 (+6 no CSV)
- **Objetivo de negócio:** sai do repositório e do ar o que ninguém usa, e o que serve passa a ter dono.
- **Tipo:** remoção de código morto · **Risco:** R2 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-077** (médio 🟦) Auditar chamadores externos das edges órfãs antes de remover. Falta: Falta decidir health-aggregate (ligar ou remover) e anexar a prova de cron e logs das edges inconclusivas. 🔄 arquivo citado mudou após a auditoria.
  - **A3-017** (baixo 🟦) 9 edges órfãs (nenhum chamador). Falta: Três funções ganharam uso. Ainda sobram seis sem chamador: agendar o catálogo de produtos e os comportamentais, ou remover health-aggregate e as coop. 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-014** (baixo ⬛) health-aggregate (v3.1, bloco connections) sem chamador. Falta: Usar a função na tela de status, fundi-la com a system-health ou removê-la.
  - **INFR-093** (baixo ⬛) health-aggregate sem chamador / agregação para monitoramento externo. Falta: Ligar a função a um monitor, a um cron ou à tela de saúde, ou removê-la.
  - **EDGE-082** (baixo ⬛) Template de e-mail órfão password-migration-reset.tsx. Falta: Template de e-mail sem uso: ligar ao fluxo de reset da migração ou apagar.
  - **EDGE-144** (baixo ⬛) aiGatewayLogger.ts morto (duplica fetch-utils). Falta: Apagar o arquivo morto e ajustar o teste que o importa.
  - **IA_I-106** (baixo ⬛) Módulo _shared/aiGatewayLogger.ts duplicado (código morto). Falta: Apagar o módulo de log duplicado (ajustando o teste) ou juntá-lo ao log oficial do gateway de IA.
  - **VEND-197** (médio 🟦) 15 RPCs documentadas como disponíveis via external-data sem uso (FM-02, NV-01). Falta: Ligar na tela as funções de vendas que fazem sentido e tirar da lista as que ninguém usa.
- **Escopo — fazer:**
  1. Para cada função sem chamador (`health-aggregate` e as demais da lista da auditoria), anexar a prova: busca no código, `cron.job` e logs de chamada em produção.
  2. Propor na PR ligar ou remover, uma a uma.
  3. Apagar `_shared/aiGatewayLogger.ts` ajustando o teste que o importa, e o template `password-migration-reset.tsx` se não houver fluxo de reset que o use.
  4. Tirar de `ALLOWED_RPCS` as funções de vendas sem chamador que não serão ligadas.
- **Escopo — NÃO fazer:** não remover as funções `coop*` (etapa E165); não remover função com chamada nos logs dos últimos 30 dias sem registrar quem chama.
- **Arquivos/objetos esperados:** `supabase/functions/health-aggregate/`, `supabase/functions/external-data/tables.ts`, `src/components/enrichment/ExternalSyncCard.tsx`, `src/hooks/useAttribution.ts`, `supabase/functions/_shared/email-templates/password-migration-reset.tsx`, `supabase/functions/_shared/aiGatewayLogger.ts` (+1 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-077, A3-017); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] tabela função × chamadores × última chamada × decisão anexada
  - [ ] `rg -n "aiGatewayLogger" supabase/` → 0 linhas
  - [ ] `rg -n "health-aggregate" src/ supabase/migrations .github/` → ≥ 1 linha (ligada) ou pasta removida
  - [ ] `rg -c "'" supabase/functions/external-data/tables.ts` substituído por contagem da lista `ALLOWED_RPCS` registrada antes e depois
  - [ ] funções removidas não aparecem na lista de publicadas
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E174), um por linha
  - [ ] Linha da E174 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, saída do verificador de órfãos e dos comandos do checklist, id do deploy.
- **Rollback:** restaurar pelo commit anterior e republicar.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E175 — Regras de lint que os documentos prometem e não existem

- **Rastreio:** INFR-145, INFR-143, INFR-144, FRON-129, FRON-292
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E176, E178, E179, E180, E181, E183 (+4 no CSV)
- **Objetivo de negócio:** `console.log`, exceção sem motivo e regex frágil param de entrar.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-145** (médio ❌) Regra no-console e console.log nas edges trocado pelo logger. Falta: Proibir console.log no lint e trocar os das funções pelo log estruturado, sem gravar telefone ou URL.
  - **INFR-143** (baixo ⬛) ESLint cobrindo \*.{js,mjs,cjs} (scripts/). Falta: Fazer o lint também checar os arquivos .js dos scripts, corrigir o que ele apontar e apagar o tmp_view_check.js que sobrou.
  - **INFR-144** (baixo ❌) Toda supressão eslint-disable com '-- motivo' (eslint-comments/require-description). Falta: Ligar a regra que obriga escrever o motivo de cada exceção do lint e preencher o motivo nas ~79 exceções que ainda não têm. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-129** (baixo ⬛) Reduzir as 40 supressões @ts-ignore/@ts-nocheck/eslint-disable. Falta: Reduzir as supressões restantes e justificar as que ficarem.
  - **FRON-292** (baixo ⬛) Regex/escape em formatters.ts (6 warnings). Falta: Reescrever as 6 regex de forma segura ou aceitar formalmente a supressão e fechar o item.
- **Escopo — fazer:**
  1. Ligar `no-console` e trocar os `console.log` de `supabase/functions` pelo logger estruturado (sem telefone/URL).
  2. Incluir `*.js` no ESLint e corrigir o que apontar.
  3. Ligar `eslint-comments/require-description` e preencher o motivo nas supressões sem ele.
  4. Reescrever as 6 regex de `src/lib/formatters.ts` ou registrar a supressão com motivo.
- **Escopo — NÃO fazer:** não suprimir em massa para passar.
- **Arquivos/objetos esperados:** `src/lib/formatters.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-144); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "no-console|require-description" eslint.config.js` → 2 regras
  - [ ] `rg -n "console\.log" supabase/functions --glob "!*test*"` → 0
  - [ ] `npm run lint` → 0 erros/avisos
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E175), um por linha
  - [ ] Linha da E175 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E176 — Testes que testam cópia do código ou o próprio simulador

- **Rastreio:** INFR-036, SEGU-181, FNC-004, INFR-163
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E177, E178, E179, E180 (+7 no CSV)
- **Objetivo de negócio:** teste verde volta a significar código funcionando.
- **Tipo:** código-front · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-036** (médio 🟨) Substituir testes-espelho/grep por testes de comportamento real. Falta: Reescrever os testes que testam cópia do código (ou só procuram texto) para testar o código real, ou apagá-los.
  - **SEGU-181** (baixo 🟨) auth-flow.test.ts corrompido ('it' antes dos imports, asserts sobre o mock). Falta: Arrumar o teste de login: tirar o bloco solto do topo e testar o comportamento real, não o próprio simulador.
  - **FNC-004** (baixo 🟨) assertProviderOrder valida uma lista literal fixa, não a árvore real de providers. Falta: Tirar a checagem que sempre passa (ou derivá-la da árvore real). A proteção de verdade já roda no CI.
  - **INFR-163** (baixo ⬛) lint-providers.cjs / withProviderCheck plugado no CI. Falta: Decidir: ou o CI passa a rodar a checagem da ordem dos providers, ou apagar script/teste/componente e corrigir o texto da tela que diz que existe essa proteção. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de… 🔄 PR #788 já está na `main`.
- **Escopo — fazer:**
  1. Reescrever ou apagar os 4 testes-espelho de `src/test/telemetry/`.
  2. Consertar `src/__tests__/integration/auth-flow.test.ts` (bloco solto antes dos imports; asserts sobre o mock).
  3. Remover a chamada de `assertProviderOrder` com lista fixa em `src/app/AppProviders.tsx`.
  4. `scripts/lint-providers.cjs`: com aprovação registrada, ligar a checagem ao CI (mudança de workflow) ou apagar script, teste e `withProviderCheck`; nos dois casos, corrigir o texto da tela que afirma a proteção.
- **Escopo — NÃO fazer:** não alterar código de produção além dos pontos citados.
- **Arquivos/objetos esperados:** `src/__tests__/integration/auth-flow.test.ts`, `src/app/AppProviders.tsx`, `scripts/lint-providers.cjs`, `scripts/lint-providers.test.mjs`, `scripts/automation.config.json`, `src/pages/AdminKnowledgeExport.tsx`; ausentes no HEAD (⚠️ confirmar na execução): `src·components·hoc·withProviderCheck.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-163); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `ls src/test/telemetry/` → sem os 4 arquivos-espelho ou com testes que importam o código real
  - [ ] `sed -n 1p src/__tests__/integration/auth-flow.test.ts` → linha de import, não `it(`
  - [ ] `rg -n "assertProviderOrder" src/app/AppProviders.tsx` → 0
  - [ ] `npx vitest run` → 0 falhas
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: INFR-036, SEGU-181, FNC-004, INFR-163 → resolvido (E176)
  - [ ] Linha da E176 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E177 — Testes que faltam em pontos de risco já apontados

- **Rastreio:** FNC-034, INFR-120, A5-018, INFR-271
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E176, E178, E179, E180, E181 (+7 no CSV)
- **Objetivo de negócio:** concluir tarefa, mover negócio, desfazer, perfil DISC e envio de pesquisa ficam protegidos por teste.
- **Tipo:** código-front · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FNC-034** (médio ❌) Suíte Vitest da Rodada F não existe (useTasks.test, usePipeline.useMoveDeal.test… Falta: Faltam testes do concluir tarefa/mover negócio com desfazer em caso de erro e do botão Desfazer. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-120** (baixo ⬛) Testes Vitest de cálculo RFM e DISC. Falta: Testar a função que calcula o perfil DISC do contato. 🔄 arquivo citado mudou após a auditoria.
  - **A5-018** (baixo ❌) `send-survey` não tem teste. Falta: A função que envia pesquisa não tem teste próprio. Falta um teste de contrato da edge.
  - **INFR-271** (baixo ❌) Teste vitest falha no Windows (separador de path em architecture-compliance.test.ts:68). Falta: Normalizar o separador de pastas no teste para ele passar também no Windows.
- **Escopo — fazer:**
  1. Criar os testes de `useCompleteTask`/`useReopenTask` e de mover negócio com desfazer em erro, e do botão Desfazer.
  2. Testar `getDISCProfile` e `getDISCConfidence` de `src/lib/contact-utils.ts`.
  3. Criar o teste de contrato da edge `send-survey`.
  4. Normalizar o separador de pasta em `src/__tests__/architecture-compliance.test.ts`.
- **Escopo — NÃO fazer:** não mudar o comportamento testado.
- **Arquivos/objetos esperados:** `src/lib/contact-utils.ts`, `supabase/functions/send-survey/`, `src/__tests__/architecture-compliance.test.ts`, `src/hooks/__tests__/useTasks.test.tsx`, `src/types/__tests__/rapportEDisc.test.ts`, `src/hooks/useCSATSurveys.contract.test.tsx`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FNC-034, INFR-120); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -ln "useCompleteTask|useReopenTask" src --glob "*.test.*"` → ≥1
  - [ ] `rg -n "getDISCProfile" src --glob "*.test.*"` → ≥1
  - [ ] `ls supabase/functions/send-survey/` → inclui `*_test.ts` e ele roda no CI
  - [ ] `npx vitest run` → 0 falhas
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FNC-034, INFR-120, A5-018, INFR-271 → resolvido (E177)
  - [ ] Linha da E177 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E178 — Tipos do banco no lugar dos casts duplos

- **Rastreio:** FRON-128, BANC-002
- **Onda / ordem:** Onda 8 · depois de E084 · paralelizável com E174, E175, E176, E177, E180, E181 (+7 no CSV)
- **Objetivo de negócio:** mudança no banco que quebra uma tela é acusada pelo typecheck.
- **Tipo:** código-front · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-128** (médio ❌) Erradicar os 183 double-casts 'as unknown as'. Falta: Trocar os casts por tipos do banco ou validação de dados, começando pelos hooks de dados.
  - **BANC-002** (médio ❌) Regenerar types.ts a partir do banco canônico (drift total de tabelas). Falta: Checagem automática que reprova o CI quando os tipos divergem do banco, e retirada dos casts duplos.
- **Escopo — fazer:**
  1. Trocar `as unknown as` por tipos gerados ou validação Zod, começando pelos hooks de dados, um módulo por PR.
  2. Registrar a contagem a cada PR.
- **Escopo — NÃO fazer:** não trocar por `any`.
- **Arquivos/objetos esperados:** `src/hooks/useHealthAlerts.ts`.
- **Checklist de conclusão:**
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -c "as unknown as" src --glob "!*.test.*" | awk -F: '{s+=$2} END {print s}'` → menor que 211 a cada PR e 0 nos hooks de dados ao fim
  - [ ] `npm run typecheck` → 0 erros
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: FRON-128, BANC-002 → resolvido (E178)
  - [ ] Linha da E178 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E179 — Padrão de busca de dados e arquivos acima do limite

- **Rastreio:** FRON-147, FRON-148, FNC-033, FRON-036, FRON-104, FRON-105, FRON-233
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E176, E177, E180, E181 (+7 no CSV)
- **Objetivo de negócio:** telas ganham cache, nova tentativa e estado de erro padronizados, e os arquivos voltam a caber na regra de tamanho do repositório.
- **Tipo:** código-front · **Risco:** R2 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **FRON-147** (médio ⬛) Migrar data-fetching de useEffect para useQuery. Falta: Cerca de 69 telas/hooks ainda buscam dados do jeito antigo (sem cache nem nova tentativa). Falta migrar para o padrão do projeto.
  - **FRON-148** (médio 🟨) /insights e useLuxIntelligence buscam dados com useEffect. Falta: A tela de Insights foi corrigida. Falta migrar a busca da inteligência Lux, que ainda consulta o banco a cada 5 segundos por conta própria.
  - **FNC-033** (baixo 🟨) Páginas públicas (/lp, /f, /lm) buscam dados com useEffect em vez de TanStack Query. Falta: As 3 páginas públicas não seguem o padrão de busca de dados (sem estado de erro/carregamento padronizado).
  - **FRON-036** (baixo ❌) setInterval sem clearInterval em lib/errorReporting.ts. Falta: O envio de erros roda um temporizador que nunca é desligado. Falta guardar a referência e permitir desligar. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-104** (médio ❌) Quebrar arquivos acima de 400 linhas. Falta: A quantidade de arquivos grandes demais cresceu. Falta quebrar primeiro os 23 acima de 600 linhas.
  - **FRON-105** (baixo ❌) Telas novas de vendas acima de 400 linhas. Falta: As 5 telas continuam acima do limite de tamanho. Falta dividir em partes menores.
  - **FRON-233** (baixo ⬛) Refatorar ContactCardWithContext em subcomponentes (3 subproblemas). Falta: Quebrar o cartão de contato em partes menores e tirar a duplicação entre grade e lista.
- **Escopo — fazer:**
  1. Em PRs irmãs por módulo: migrar as telas e hooks que buscam dados com `useEffect` para o padrão do projeto, começando pela inteligência Lux (consulta a cada 5 s) e pelas três páginas públicas.
  2. Guardar e permitir desligar o temporizador do envio de erros.
  3. Quebrar primeiro os arquivos acima de 600 linhas, as 5 telas novas de vendas e o cartão de contato.
- **Escopo — NÃO fazer:** não mudar comportamento visível; não misturar refatoração com correção de regra na mesma PR.
- **Arquivos/objetos esperados:** `src/hooks/useLuxIntelligence.ts`, `src/lib/errorReporting.ts`, `src/components/contact-card/ContactCardWithContext.tsx`, `src/hooks/useHealthAlerts.ts`, `src/pages/Insights.tsx`, `src/pages/PublicLandingPage.tsx` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FRON-036); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] contagem registrada antes (69) e depois: arquivos com `useEffect` + `.from(` sem `useQuery`
  - [ ] `rg -n "setInterval\(fetchRecords" src/hooks/useLuxIntelligence.ts` → 0 linhas
  - [ ] `rg -n "setInterval\(flushErrorBuffer" src/lib/errorReporting.ts` → com handle e `clearInterval`
  - [ ] contagem registrada antes (23) e depois: arquivos acima de 600 linhas em `src`
  - [ ] `wc -l src/components/contact-card/ContactCardWithContext.tsx` ≤ 400
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E179), um por linha
  - [ ] Linha da E179 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, id do deploy, saída dos comandos do checklist e prova da conferência em produção.
- **Rollback:** reverter a PR (a Vercel volta ao deploy anterior).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E180 — Sobras no repositório e baseline do gate de órfãos

- **Rastreio:** INFR-061, INFR-242, INFR-009, A5-016, NOVO-09, INFR-217, INFR-179
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E176, E177, E178, E179 (+7 no CSV)
- **Objetivo de negócio:** o repositório fica sem lixo versionado e o gate de órfãos volta a travar com precisão.
- **Tipo:** remoção de código morto · **Risco:** R0 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-061** (baixo ❌) Remover lixo versionado (tmp_view_check.js, types.ts.lovable.bak). Falta: Apagar do repositório os 2 arquivos de lixo.
  - **INFR-242** (baixo ⬛) Repo enxuto: política de artefatos gerados. Falta: Tirar o arquivo .bak do repositório, ignorar \*.bak e decidir se o graph.html fica versionado.
  - **INFR-009** (baixo ❌) Mover @types/\* e ferramental de teste para devDependencies. Falta: Mover esses pacotes para as dependências de desenvolvimento e rodar build e auditoria. 🔄 arquivo citado mudou após a auditoria.
  - **A5-016** (baixo ⬛) `bump-toolchain.mjs` ainda monitora o bun. Falta: Tirar o bun da lista de ferramentas monitoradas.
  - **NOVO-09** (baixo 🟦) Baseline do gate de órfãos desatualizado. Falta: Atualizar a lista de referência do gate para ele voltar a travar órfãos novos com precisão.
  - **INFR-217** (baixo 🟦) 101 órfãos no depcruise: remover e promover a error (ratchet). Falta: A trava contra novos órfãos já existe; falta apagar os ~106 arquivos sem uso e endurecer a regra do depcruise. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de órfãos agora aponta 12 arquivos sem uso, todos de… 🔄 PR #788 já está na `main`.
  - **INFR-179** (baixo ❌) Gerador de inventário não detecta URL literal de edge. Falta: Ensinar o gerador de inventário a reconhecer chamadas de edge feitas por URL montada, para não listar como 'sem chamador' funções que são usadas.
- **Escopo — fazer:**
  1. Apagar `tmp_view_check.js` e `src/integrations/supabase/types.ts.lovable.bak` e ignorar `*.bak`.
  2. Mover `@types/*` e ferramental de teste para `devDependencies` e rodar build e `npm audit`.
  3. Tirar o `bun` de `scripts/ci/bump-toolchain.mjs`.
  4. Rodar `node scripts/check-orphan-modules.mjs --update` e endurecer `no-orphans` no `.dependency-cruiser.cjs`.
  5. Ensinar `scripts/inventario/gerar-repo.mjs` a reconhecer chamada de edge por URL montada.
- **Escopo — NÃO fazer:** não apagar arquivo com consumidor; não decidir sobre `graphify-out/graph.html` sem registrar.
- **Arquivos/objetos esperados:** `src/integrations/supabase/types.ts`, `tmp_view_check.js`, `src/integrations/supabase/types.ts.lovable.bak`, `scripts/ci/bump-toolchain.mjs`, `scripts/check-orphan-modules.mjs`, `.dependency-cruiser.cjs` (+2 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-009, INFR-217); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `git ls-files | rg "tmp_view_check.js|\.bak$"` → 0
  - [ ] `node scripts/check-orphan-modules.mjs` → exit 0 sem aviso de baseline desatualizado
  - [ ] `rg -n "'bun'" scripts/ci/bump-toolchain.mjs` → 0
  - [ ] `npm run build` → sucesso
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E180), um por linha
  - [ ] Linha da E180 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, saída do verificador de órfãos e dos comandos do checklist, id do deploy.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E181 — Código de tela sem uso: remover ou ligar

- **Rastreio:** A1-012, A1-015, A1-017, FRON-087, NOVO-12, VEND-207, FNC-043, A1-010
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E176, E177, E178, E179 (+7 no CSV)
- **Objetivo de negócio:** sai do repositório o que não aparece em lugar nenhum, para ninguém ligar por engano.
- **Tipo:** remoção de código morto · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **A1-012** (baixo ⬛) Subárvore "behavior" morta (6 sub-abas) e evidência do VEND-076 apoiada em código morto. Falta: Seis sub-abas comportamentais seguem no código sem aparecer em lugar nenhum. A remoção está na PR #788. Falta mergear e revisar a evidência do VEND-076. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de órfãos… 🔄 PR #788 já está na `main`.
  - **A1-015** (baixo ⬛) Componentes e hooks órfãos ainda não listados no relatório. Falta: Mergear a #788 e apagar ou usar os exports nomeados que sobrarem. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de órfãos agora aponta 12 arquivos sem uso, todos de tipos.]. 🔄 PR #788 já está na `main`.
  - **A1-017** (baixo ⬛) Hooks sem nenhum consumidor (funcionalidade escrita e não ligada). Falta: Apagar esses hooks sem uso ou ligar o ranking de leads na página de Lead Scoring. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-087** (baixo 🟦) Remover código morto (utilitários, componentes e hooks sem referência, órfãos do depcruise). Falta: Ainda há 106 arquivos sem uso; Seguir removendo até zerar. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de órfãos agora aponta 12 arquivos sem uso, todos de tipos.]. 🔄 PR #788 já está na `main`.
  - **NOVO-12** (baixo ⬛) Sobras sem consumidor após a limpeza: getLoadingMessage, getSuccessMessage e a classe… Falta: Remover essas três sobras (sem efeito para o usuário). 🔄 arquivo citado mudou após a auditoria.
  - **VEND-207** (baixo ⬛) Exports sem uso em Lead score, Empresas e Busca (E-M12, E-P06). Falta: Ligar o ranking de leads e a busca de contatos pela view na busca global, ou apagar os dois. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-043** (baixo ⬛) lib/celebrate: tipos deal-won, goal-reached, streak e level-up nunca acionados. Falta: Não há comemoração ao ganhar um negócio ou bater uma meta. Falta acionar a comemoração ou retirar esses tipos.
  - **A1-010** (baixo 🟨) Barra de ações em massa de Interações é montada duas vezes, e "Excluir em lote" nunca aparece. Falta: A barra de ações em massa aparece duplicada. Falta tirar a cópia e remover o 'Excluir' morto. Ligar a exclusão não é opção, porque interações nunca são apagadas. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Rodar o verificador de órfãos do repositório e partir do número atual (a auditoria registra 12 arquivos, todos de tipos, depois da PR #788).
  2. Remover as sub-abas comportamentais mortas, os hooks sem consumidor e as três sobras (`getLoadingMessage`, `getSuccessMessage`, `.skeleton-shimmer`).
  3. Ligar o ranking de leads na página de Lead Scoring ou apagar.
  4. Acionar a comemoração ao ganhar negócio/bater meta ou retirar os tipos.
  5. Tirar a segunda barra de ações em massa de Interações e a prop morta de "Excluir".
- **Escopo — NÃO fazer:** não ligar exclusão de interação; não remover arquivo com import dinâmico sem conferir.
- **Arquivos/objetos esperados:** `src/pages/interacoes/InteracoesContent.tsx`, `src/hooks/useBulkSelection.ts`, `src/hooks/useLeadScore.ts`, `scripts/orphan-modules-baseline.json`, `src/lib/ux-messages.ts`, `src/components/ui/skeleton.tsx` (+4 nas evidências dos itens); ausentes no HEAD (⚠️ confirmar na execução): `src·components·celebrations·index.ts`, `src·components·feedback·LoadingStates.tsx`, `src·lib·validationSchemas.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (A1-012, A1-015, A1-017, FRON-087, NOVO-12, VEND-207, A1-010); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] verificador de órfãos do CI: contagem registrada antes e depois (depois ≤ antes)
  - [ ] `rg -n "getLoadingMessage|getSuccessMessage|skeleton-shimmer" src/` → 0 linhas
  - [ ] `rg -c "<InteractionBatchActions" src/pages/interacoes/InteracoesContent.tsx` → 1
  - [ ] `rg -n "useAllLeadScores|useVimNavigation|useSimpleSearch" src/` → com consumidor ou ausentes
  - [ ] build e testes verdes
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E181), um por linha
  - [ ] Linha da E181 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, saída do verificador de órfãos e dos comandos do checklist, id do deploy.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E182 — Bitrix24: tirar os últimos resíduos depois de confirmado o desligamento

- **Rastreio:** A5-004, FNC-007
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E176, E177, E178, E179, E180 (+6 no CSV)
- **Objetivo de negócio:** o sistema deixa de carregar regra e índice de uma integração que saiu.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D52 — Confirmar o desligamento do Bitrix24. Sem resposta: os dois resíduos ficam.
- **Contexto mínimo (da auditoria):**
  - **A5-004** (médio 🧹) contacts.bitrix_contact_id tem duplicata e não tem índice. Falta: A duplicata foi tratada e o índice de busca foi criado. Falta o índice único, que só vale se o importador Bitrix continuar rodando. ⏳ PR aberta #1036 cita o item.
  - **FNC-007** (baixo 🧹) Aba Bitrix24 e testBitrix no módulo Conexões. Falta: A aba Bitrix24, o testBitrix/case "bitrix24" e a UI de template/snippet saíram em 21/12/2026 (#914). Falta só remover "bitrix24" do CHECK de connection_type (migration 20260420115057:5) — DDL, regra 8; inofensivo porque nenhuma… 🔄 commit `b87606c1` (2026-12-22) cita o item. ⏳ PR aberta #1036 cita o item.
- **Escopo — fazer:**
  1. Conferir o estado registrado pela PR #1036 (aberta em 25/12, documenta o desligamento conferido em produção).
  2. Com o desligamento confirmado pelo dono (decisão D52), remover `bitrix24` do CHECK de `connection_type` por migration, depois de conferir que nenhuma conexão usa o valor.
  3. Registrar que o índice único em `contacts.bitrix_contact_id` não será criado (o importador não roda mais) ou criá-lo, se o dono mantiver o importador.
- **Escopo — NÃO fazer:** não apagar a coluna `bitrix_contact_id` nem dados importados; não investir em melhoria do Bitrix24.
- **Arquivos/objetos esperados:** `src/pages/AdminConexoes.tsx`, `supabase/functions/connection-tester/index.ts`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (FNC-007); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D52 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] decisão D52 registrada
  - [ ] `select count(*) from connection_configs where connection_type = 'bitrix24'` → 0 antes da migration
  - [ ] `select pg_get_constraintdef(oid) from pg_constraint where conname ilike '%connection_type%'` → sem `bitrix24`
  - [ ] A5-004 fechado no inventário como "não será feito" ou índice único presente
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: A5-004, FNC-007 → resolvido (E182)
  - [ ] Linha da E182 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** recriar o CHECK com a definição anterior guardada na PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E183 — Gatilhos duplicados, desligados ou vazios

- **Rastreio:** A4-010, BANC-078, BANC-077, BANC-023, BANC-096, A4-021, BANC-129
- **Onda / ordem:** Onda 8 · depois de E085 · paralelizável com E174, E175, E176, E177, E178, E179 (+8 no CSV)
- **Objetivo de negócio:** cada gravação dispara um gatilho só, e nenhum gatilho finge fazer algo que não faz.
- **Tipo:** banco/migration · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D53 — Gatilhos de agregação que sumiram: recriar ou declarar removidos. Sem resposta: nenhum gatilho é criado nem apagado; a etapa só registra a lista de telas que dependem deles.
- **Contexto mínimo (da auditoria):**
  - **A4-010** (médio ⬛) 2 triggers desativados, e um também quebrado. Falta: Dois gatilhos de empresa seguem desligados (normalizar e-mail e sincronizar endereço): corrigir e religar ou remover.
  - **BANC-078** (médio ⬛) Trigger companies trg_singu_reverse_sync_company_address ausente. Falta: Criar o gatilho que sincroniza o endereço da empresa ou apagar a função que ninguém chama.
  - **BANC-077** (médio ❌) Triggers de contacts ausentes (tr_aggregate_nlp_on_contact_change… Falta: Decidir: recriar as funções e gatilhos de contato (agregação de PNL e histórico familiar) ou declarar a feature removida, já que a PNL agora roda pela edge.
  - **BANC-023** (médio ⛔) Triggers legados incompatíveis em produção (PR #82). Falta: Remover o gatilho de versão duplicado e os de updated_at redundantes, corrigir audit_trigger_fn e fazer o teste rodar com os gatilhos ligados. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-096** (baixo ❌) Remover trigger duplicado de version em contacts. Falta: Apagar um dos dois gatilhos de versão de contatos (redundância sem bug visível).
  - **A4-021** (baixo ❌) Triggers `updated_at` duplicados ou ausentes. Falta: Algumas tabelas atualizam a data 3 vezes por gravação e atividades e lembretes não atualizam nenhuma. Falta deixar um gatilho por tabela.
  - **BANC-129** (baixo 🟨) Trigger handle_recurring_life_event() com corpo vazio. Falta: Fazer o avanço anual dos eventos recorrentes (incluindo 29/fev) ou remover o trigger vazio.
- **Escopo — fazer:**
  1. Listar em produção os gatilhos de `contacts`, `companies`, `profiles`, `activities` e `reminders` com estado ligado/desligado.
  2. Confirmar que o gatilho de versão duplicado de `contacts` já saiu na etapa de integridade de contatos (se não saiu, remover aqui) e remover os de `updated_at` redundantes; criar o de `activities` e `reminders`.
  3. Corrigir e religar (ou remover) `trg_singu_sync_company_address` e `trg_company_emails_normalizar`; criar ou apagar o de sincronização reversa de endereço.
  4. Com a decisão D53: recriar ou declarar removidos os de agregação de PNL e histórico familiar.
  5. Implementar ou remover `handle_recurring_life_event`.
  6. Fazer `supabase/tests/get_contact_sidebar_by_phone.sql` rodar com os gatilhos ligados.
- **Escopo — NÃO fazer:** não desligar gatilho de auditoria.
- **Arquivos/objetos esperados:** `supabase/tests/get_contact_sidebar_by_phone.sql`, `supabase/migrations/20260417103206_singu_fix_14_sync_company_address_to_city_state.sql`, `supabase/migrations/20261209190000_barramento_produtor_cadastro.sql`; migration nova em `supabase/migrations/` (⚠️ nome definido na execução).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (BANC-023); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D53 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] query `select tgrelid::regclass, count(*) from pg_trigger where not tgisinternal and tgname ilike '%version%' group by 1 having count(*) > 1` → 0 linhas
  - [ ] update de teste em `contacts` → `version` sobe de 1 em 1 (linha de teste revertida)
  - [ ] query `select count(*) from pg_trigger where tgenabled = 'D' and tgrelid::regclass::text like 'public.%'` → 0 ou lista justificada
  - [ ] PR mergeada depois da aprovação, com CI e guard de RLS verdes (nº da PR e id do run)
  - [ ] Migration aplicada pelo caminho aprovado: versão presente em `supabase_migrations.schema_migrations` (consulta registrada) e comportamento conferido em produção
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E183), um por linha
  - [ ] Linha da E183 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação, versão da migration aplicada e consultas do checklist (antes e depois).
- **Rollback:** bloco de rollback recria os gatilhos removidos.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E184 — Workflows auxiliares: regras de alerta validadas, sobras desligadas e políticas registradas

- **Rastreio:** INFR-078, INFR-079, INFR-080, INFR-245, INFR-289, INFR-116, INFR-209, SEGU-173
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E176, E177, E178, E179 (+7 no CSV)
- **Objetivo de negócio:** nenhum workflow sobra ligado sem dono e cada regra de CI está escrita onde vale.
- **Tipo:** CI/workflow · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D54 — Regras miúdas de CI que precisam de palavra sua. Sem resposta: os workflows continuam ligados e a política fica sem registro.
- **Contexto mínimo (da auditoria):**
  - **INFR-078** (baixo ⛔) Lint de regras Prometheus/Alertmanager (promtool/amtool) e cobertura de runbook no CI. Falta: Validar também as regras de alerta da pasta scripts/monitoring e tornar esse check obrigatório.
  - **INFR-079** (baixo ⬛) Regras de alerta fora de lint/runbook/exporters. Falta: Juntar as regras num lugar só, exigir manual para todo alerta e agendar os coletores, ou tirar os alertas que dependem deles.
  - **INFR-080** (baixo ❌) Sobreposição de gatilhos entre ci.yml e monitoring-lint. Falta: Restringir o push à main e incluir o próprio workflow nos gatilhos de PR.
  - **INFR-245** (médio ⬛) Workflows temporários/one-off (diag-db, drop-update-company-fields, cron-run-details-retention). Falta: Desligar os workflows temporários (primeiro o que mexe em segredos), apagar as branches deles e tirar o one-off da main.
  - **INFR-289** (baixo ⛔) Produtores de contexto para agentes (contexto.yml a cada 10 min). Falta: Decidir se o retrato para agentes atualiza a cada 10 min ou a cada hora e deixar agenda e textos iguais.
  - **INFR-116** (baixo ⛔) Atualizações do Dependabot passam por gates (título válido, testes). Falta: O dono decide se PR do Dependabot também precisa de título válido e dos demais gates.
  - **INFR-209** (baixo ⛔) Commitlint só valida o título do PR. Falta: Ou validar também cada commit da PR, ou registrar oficialmente que basta validar o título porque o merge é squash.
  - **SEGU-173** (baixo ⬛) Inventário/template de secrets de backend (secrets.template.env) e snapshot semanal. Falta: Citar o modelo de secrets no README e criar a foto semanal da lista de nomes de secrets.
- **Escopo — fazer:**
  1. Incluir `scripts/monitoring/*.yml` no `promtool` de `monitoring-lint.yml`, restringir o push à `main` e incluir o próprio workflow nos gatilhos de PR.
  2. Remover `fix-jwt-proxies-externas.yml` e desativar os workflows temporários listados pela API (primeiro o que mexe em segredos).
  3. Igualar o cron e os textos de `contexto.yml` ao intervalo decidido.
  4. Registrar a decisão sobre gates para PR do Dependabot e sobre commitlint só no título.
  5. Citar `secrets.template.env` no README.
- **Escopo — NÃO fazer:** não apagar branch de outro agente nesta etapa.
- **Arquivos/objetos esperados:** `src/main.tsx`, `docs/agentes/contexto-ia.md`, `scripts/monitoring/ai-gateway-partitions-alerts.yml`, `scripts/monitoring/check-runbook-coverage.sh`, `docs/MIGRATION_EDGE_FUNCTIONS.md`; workflow em `.github/workflows/` (⚠️ confirmar o arquivo na execução).
- **Checklist de conclusão:**
  - [ ] Decisão D54 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `rg -n "scripts/monitoring" .github/workflows/monitoring-lint.yml` → ≥1
  - [ ] `ls .github/workflows/fix-jwt-proxies-externas.yml` → não existe
  - [ ] `gh api repos/adm01-debug/Singu_V2/actions/workflows --jq '.workflows[] | select(.state=="active") | .path'` → sem workflows temporários
  - [ ] `rg -n "10 min" .github/workflows/contexto.yml docs/agentes/contexto-ia.md` → coerente com o cron
  - [ ] PR mergeada depois da aprovação (nº) e run do workflow alterado com o resultado esperado (id)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E184), um por linha
  - [ ] Linha da E184 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, registro da aprovação e id do run que prova o comportamento.
- **Rollback:** reverter a PR; reativar workflow pela API.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E185 — Scripts avulsos de banco e da migração já encerrada

- **Rastreio:** INFR-062, BANC-115, INFR-215, INFR-247, INFR-276
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E177, E178, E179, E180 (+8 no CSV)
- **Objetivo de negócio:** ninguém aplica mudança no banco por script avulso, e o material da migração antiga fica arquivado.
- **Tipo:** remoção de código morto · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D55 — A migração do banco antigo está encerrada?. Sem resposta: os scripts ficam onde estão.
- **Contexto mínimo (da auditoria):**
  - **INFR-062** (baixo ⬛) Scripts órfãos (48 arquivos, 10 aplicadores mortos, 8 scripts de hardening SQL). Falta: Ligar os checks de hardening a um job com banco ou apagar os scripts e aplicadores órfãos. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-115** (médio ⛔) Remover 10 scripts apply-\*.js ad-hoc. Falta: Os scripts avulsos que aplicam mudanças direto no banco continuam no repositório. Falta removê-los ou restringir a emergência documentada. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-215** (baixo ⛔) Automatizar scripts de runbook de migração (~63 só manuais). Falta: Decidir quais roteiros de migração restantes viram automação e arquivar os que já não servem (a migração terminou). 🔄 caminho citado não existe mais.
  - **INFR-247** (baixo ⬛) CDC / RPO 0 via WAL lógico (drain/replay) e sincronização incremental. Falta: Arquivar como obsoletos os scripts de replicação da migração já feita, ou registrar a prova de que a migração não perdeu dados. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-276** (baixo ⛔) Decisões pendentes da migração (janela, rollback pós-T+30min, status page). Falta: O dono dizer se a migração está encerrada (aí o documento é arquivado) ou se há nova migração prevista.
- **Escopo — fazer:**
  1. Com a decisão D55 (migração encerrada?), arquivar `scripts/migration/cdc/` e os roteiros manuais que não viram automação, e atualizar `docs/MIGRATION_EXECUTIVE_BRIEF.md`.
  2. Remover os `scripts/apply-*.js` e suas entradas em `scripts/automation.config.json` (ou restringi-los a emergência documentada).
  3. Ligar `scripts/hardening/*.sql` a um job com banco ou apagá-los.
- **Escopo — NÃO fazer:** não apagar scripts usados por `restore-drill.yml` ou `ci.yml`.
- **Arquivos/objetos esperados:** `docs/MIGRATION_EXECUTIVE_BRIEF.md`, `scripts/automation.config.json`, `scripts/migration/cdc/README.md`, `scripts/migration/functions/secrets-leak-scan.sh`, `scripts/migration/dr/replay-from-empty.sh`, `docs/MIGRATION_MASTER_RUNBOOK.md`; ausentes no HEAD (⚠️ confirmar na execução): `tests·run-all.sh`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-062, BANC-115, INFR-215, INFR-247); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D55 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `ls scripts/apply-*.js 2>/dev/null | wc -l` → 0 (ou README de emergência presente)
  - [ ] `rg -n "apply-" scripts/automation.config.json` → 0
  - [ ] `rg -n "RPO=0" scripts/migration/cdc/README.md` → 0 ou pasta arquivada
  - [ ] run do CI verde (id)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 5 itens do rastreio → resolvido (E185), um por linha
  - [ ] Linha da E185 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, saída do verificador de órfãos e dos comandos do checklist, id do deploy.
- **Rollback:** reverter a PR (arquivos voltam do histórico).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E186 — Rotinas de segurança que só existem no papel

- **Rastreio:** SEGU-004, SEGU-003, SEGU-139, SEGU-140, SEGU-038, SEGU-039, SEGU-174, SEGU-124
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E176, E177, E178, E179 (+8 no CSV)
- **Objetivo de negócio:** existe data registrada da última troca de cada segredo, da última revisão de acessos e um endereço para relatar falha.
- **Tipo:** documentação · **Risco:** R3 · **Esforço:** M · **Aprovação humana:** sim
- **Decisão pendente:** D56 — Primeira troca real de segredos e canal para relatar falha. Sem resposta: a tela vira "diário de rotação" e os documentos deixam de afirmar que a rotação existe.
- **Contexto mínimo (da auditoria):**
  - **SEGU-004** (médio ⛔) Política e rotina de rotação periódica de segredos (CRON_SECRET trimestral, terceiros anual… Falta: Fazer e registrar a primeira troca real de segredos, criar o aviso de vencimento, tirar GEMINI_API_KEY e implementar a troca com chave dupla por 48h. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-003** (médio ⛔) /admin/secrets-management: rotação real integrada a Vault/Management API (hoje só diário manual com… Falta: A tela continua sendo só um diário manual. Ou integrar com a API do Supabase para girar as chaves de fato, ou renomear a tela para 'diário de rotação' e corrigir HANDOFF e RUNBOOK.
  - **SEGU-139** (médio ⛔) Rotação de signing keys JWT (HS256→ES256) e métrica auth.token.verify_failed. Falta: Girar as chaves de assinatura do login no painel e trocar a métrica do runbook pelos logs do Auth.
  - **SEGU-140** (baixo ❌) Rotação preventiva anual de signing key e após saída de engenheiro. Falta: Definir a troca anual da chave de assinatura e um checklist de saída de engenheiro, registrando a data da última troca.
  - **SEGU-038** (baixo ❌) Auditoria mensal de acessos privilegiados (AdminAuditTrail). Falta: Criar a rotina mensal de revisão de quem tem acesso de admin, com registro, ou um relatório automático mensal.
  - **SEGU-039** (baixo ❌) Checklist trimestral de segurança do RUNBOOK nunca registrado. Falta: Rodar o checklist trimestral de segurança e registrar o resultado em docs·security-audits·AAAA-Q.md. 🔄 caminho citado não existe mais.
  - **SEGU-174** (baixo ❓) Canal de responsible disclosure definido em SECURITY.md. Falta: Dono define o e-mail para relato de vulnerabilidades; depois publicar .github/SECURITY.md. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-124** (médio 🟦) Auditoria do Supabase Linter (100 issues classificados). Falta: Rodar de novo o linter do Supabase e reclassificar os avisos que sobraram.
- **Escopo — fazer:**
  1. Dono faz a primeira troca real de segredos e das chaves de assinatura; agente registra as datas e tira `GEMINI_API_KEY` de `docs/RUNBOOK.md`.
  2. Renomear `/admin/secrets-management` para diário de rotação (ou integrar à API, se o dono fornecer o token) e corrigir HANDOFF/RUNBOOK.
  3. Corrigir a métrica de `docs/SIGNING_KEY_ROTATION.md`.
  4. Rodar o checklist trimestral e registrar em `docs/security-audits/`.
  5. Rodar de novo o linter do Supabase e reclassificar.
  6. Publicar `.github/SECURITY.md` com o e-mail definido pelo dono.
- **Escopo — NÃO fazer:** não inventar data de rotação; não publicar e-mail sem o dono definir.
- **Arquivos/objetos esperados:** `docs/RUNBOOK.md`, `docs/SIGNING_KEY_ROTATION.md`, `src/hooks/useSecretRotation.ts`, `scripts/migration/auth/rotate-jwt.sh`, `docs/SECURITY.md`; ausentes no HEAD (⚠️ confirmar na execução): `docs·security-audits·AAAA-Q.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-004, SEGU-039, SEGU-174); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D56 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `ls docs/security-audits/` → arquivo do trimestre presente
  - [ ] `rg -n "GEMINI_API_KEY" docs/RUNBOOK.md` → 0
  - [ ] `ls .github/SECURITY.md` → existe com endereço de contato
  - [ ] `rg -n "auth.token.verify_failed" docs/SIGNING_KEY_ROTATION.md` → 0
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 8 itens do rastreio → resolvido (E186), um por linha
  - [ ] Linha da E186 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR de documentos.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E187 — Funções do banco sem uso ou que nem compilam

- **Rastreio:** A4-014, A4-015, BANC-009, BANC-093, A4-005, VEND-226, A4-025
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E176, E177, E178, E179, E180, E181 (+6 no CSV)
- **Objetivo de negócio:** o banco fica só com função viva, e ninguém chama por engano uma função quebrada.
- **Tipo:** remoção de código morto · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D57 — Objetos do banco que podem ser de outro sistema. Sem resposta: só sai da lista liberada do proxy o que não tem chamador; nada é apagado.
- **Contexto mínimo (da auditoria):**
  - **A4-014** (médio ⬛) 825 funções sem chamador (111 do Singu). Falta: Começou a limpeza de funções sem uso, mas faltam quase todas. Falta remover em lotes as do Singu e combinar as do outro sistema.
  - **A4-015** (médio ⛔) 278 funções com erro de compilação estática. Falta: As funções quebradas continuam no banco. Falta apagar em lotes as do Singu e combinar com o dono do outro sistema as demais.
  - **BANC-009** (baixo ⛔) Funções SQL/RPCs sem consumidor. Falta: As funções citadas ganharam tela. Falta revisar as demais sem uso e apagar o que sobrar, com aprovação do dono.
  - **BANC-093** (médio ⬛) REV-024: RPCs approve/reject_follow_up v1 órfãs. Falta: Tirar as 4 RPCs antigas da allowlist e depois dropá-las, ou reescrever aprovar/rejeitar sobre a versão v2.
  - **A4-005** (baixo 🟦) RPCs sobrecarregadas: `get_yoy_comparison` ambígua e 56 nomes com overload. Falta: As chamadas ambíguas acabaram. Falta apagar as versões antigas sem uso e ficar com uma assinatura por nome.
  - **VEND-226** (baixo 🟦) Funções SQL de Busca. Falta: Duas das quatro funções de busca ganharam uso. global_search e search_companies_fuzzy ainda não são chamadas por nada: ligar ou apagar.
  - **A4-025** (baixo ⛔) Enums e extensão sem uso. Falta: Os 10 tipos sem uso e a extensão que permite o banco fazer chamadas de rede continuam lá. Falta confirmar com o outro sistema e remover.
- **Escopo — fazer:**
  1. Gerar a lista atual de funções sem chamador e com erro de compilação estática, separando as do Singu das do outro sistema.
  2. Tirar da allowlist do proxy as RPCs v1 órfãs (`approve_follow_up`, `reject_follow_up`, `assign_territory`, `get_ai_recommendation_logs`) ou reescrever sobre a v2.
  3. Remover em lotes aprovados as do Singu; para `global_search` e `search_companies_fuzzy`: ligar ou apagar.
  4. Apagar as versões antigas dos nomes com overload.
  5. Enums sem uso e extensão `http`: só com a confirmação do outro sistema.
- **Escopo — NÃO fazer:** não apagar função do outro sistema sem o acordo registrado; não apagar função citada em `src/` ou em `supabase/functions/`.
- **Arquivos/objetos esperados:** `supabase/functions/_shared/promo-tarefas/http.ts`, `supabase/migrations/20261209150000_remove_funcoes_duplicadas_orfas.sql`, `supabase/functions/external-data/tables.ts`, `src/hooks/useFollowUpApprovals.ts`, `src/hooks/useConsoleDados.ts`, `src/hooks/useEstruturaComercial.ts` (+3 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Decisão D57 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] lista "função × dono × chamador × decisão" anexada
  - [ ] para cada função removida, `rg -n "<nome>" src supabase/functions` → 0 (saída anexada)
  - [ ] query `select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public'` → número antes e depois registrados
  - [ ] CI verde e telas de busca/aprovação sem erro em produção (ids)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 7 itens do rastreio → resolvido (E187), um por linha
  - [ ] Linha da E187 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, saída do verificador de órfãos e dos comandos do checklist, id do deploy.
- **Rollback:** recriar as funções a partir de `supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql`.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E188 — Tabelas sem uso: triagem e remoção aprovada

- **Rastreio:** BANC-008, BANC-108, VEND-254, VEND-255, VEND-256, BANC-171, SEGU-123, BANC-172, BANC-152, BANC-176, A4-029, BANC-006, BANC-111
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E183, E185
- **Objetivo de negócio:** o banco deixa de carregar tabela abandonada, e o inventário diz a verdade.
- **Tipo:** remoção de código morto · **Risco:** R3 · **Esforço:** G · **Aprovação humana:** sim
- **Decisão pendente:** D58 — Tabelas sem uso: apagar com cópia. Sem resposta: C (não apagar).
- **Contexto mínimo (da auditoria):**
  - **BANC-008** (baixo 🟦) Tabelas órfãs: ligar ou dropar. Falta: A maioria das tabelas sem uso ganhou tela. Sobram login_attempts e as tabelas \*_upload_mapping. O dono precisa decidir: apagar essas tabelas ou dar uso a elas. Falta também tirar as partições ai_gateway_metrics da lista de órfãs…
  - **BANC-108** (baixo ⬛) Caches órfãos (search_products_cache, attribution_models_cache). Falta: Dropar os dois caches ou criar quem os use.
  - **VEND-254** (baixo ⛔) Tabela órfã handoff_requests (integrar ou dropar). Falta: A tabela antiga continua no banco sem uso. Falta o dono aprovar a remoção.
  - **VEND-255** (baixo ⛔) Tabela órfã lead_assignments (integrar ou dropar). Falta: A tabela antiga continua no banco. Falta aprovar a remoção, antes de lead_routing_rules.
  - **VEND-256** (baixo ⛔) Tabela órfã lead_routing_rules (integrar ou dropar). Falta: A tabela antiga continua no banco. Falta aprovar a remoção, depois de lead_assignments.
  - **BANC-171** (baixo ⛔) public._stg_pac_nums com RLS sem policy (staging órfã). Falta: A tabela de rascunho já não é acessível, mas continua no banco sem regra. Apagar (com aval do dono) ou criar regra.
  - **SEGU-123** (baixo ⛔) _stg_pac_nums com RLS e 0 policy (ignorada pelo guard) — dropar. Falta: Apagar a tabela temporária _stg_pac_nums por migration aprovada pelo dono. 🔄 caminho citado não existe mais.
  - **BANC-172** (baixo ⛔) 213 FKs sem índice no schema _dormant. Falta: Decidir se o schema de tabelas adormecidas é apagado ou se recebe índices.
  - **BANC-152** (médio ❌) 38 tabelas vazias (features incompletas / dados demo). Falta: Fazer a lista de tabelas vazias em produção e separar as que são funcionalidade morta das que só aguardam dados. 🔄 arquivo citado mudou após a auditoria.
  - **BANC-176** (médio 🟦) 184 tabelas sem .from() em src/ nem edges. Falta: Fazer a triagem das 126 tabelas restantes entre abandonada (drop) e uso indireto, e atualizar o inventário, que é de 30/11. 🔄 arquivo citado mudou após a auditoria.
  - **A4-029** (baixo 🟨) Tabela sem chave primária. Falta: A tabela de snapshot de permissões segue sem chave primária. Adicionar a chave ou apagar se for cópia avulsa.
  - **BANC-006** (médio ❓) Neutralizar migrations escritas contra o banco estrangeiro (carrier_\*, supplier_score_history). Falta: Nada foi neutralizado, e hoje essas tabelas alimentam a tela de Parceiros e dois crons diários. Dropar agora quebraria a tela. O dono precisa decidir: se elas ficam, o item vira 'manter e documentar'; se saem, é preciso aposentar… 🔄 arquivo citado mudou após a auditoria.
  - **BANC-111** (baixo 🟦) Views de auditoria v_contact_\*_audit sem consumidor. Falta: Falta usar ou aposentar a view de auditoria de parentes, que ninguém lê.
- **Escopo — fazer:**
  1. Contar linhas em produção das tabelas sem referência em `src/` e nas edges e atualizar `inventario/estado/tabelas-uso.json`.
  2. Classificar: aguardando dado, uso indireto, morta.
  3. Levar ao dono a lista das mortas (inclui `handoff_requests`, `lead_assignments`, `lead_routing_rules`, os dois caches, `_stg_pac_nums`, `login_attempts`, `*_upload_mapping`, schema `_dormant`) e a decisão sobre `carrier_*`/`supplier_*` (hoje alimentam `/parceiros`).
  4. Dump de cada tabela antes do drop; migration de remoção.
  5. PK em `ops_backup.acl_snapshot` ou drop.
  6. Usar ou aposentar a view de auditoria de parentes.
- **Escopo — NÃO fazer:** não dropar `carrier_*`/`supplier_*` enquanto `/parceiros` existir; não dropar sem dump registrado.
- **Arquivos/objetos esperados:** `inventario/estado/tabelas-uso.json`, `src/hooks/useParceiros.ts`, `src/hooks/useClientesAvulsos.ts`, `supabase/migrations/20261006120000_least_privilege_canonical.sql`, `src/hooks/useContactBehavior.ts`, `src/components/crm/behavior/BehavioralAuditSubTab.tsx`; ausentes no HEAD (⚠️ confirmar na execução): `supabase·migrations·20261206031500_...sql`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (SEGU-123, BANC-152, BANC-176, BANC-006); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D58 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] `inventario/estado/tabelas-uso.json` com data nova e contagem de linhas
  - [ ] aprovação do dono registrada por tabela
  - [ ] para cada tabela removida: `rg -n "<tabela>" src supabase/functions` → 0 e dump anexado
  - [ ] em produção, `/parceiros` abre sem erro (id)
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: os 13 itens do rastreio → resolvido (E188), um por linha
  - [ ] Linha da E188 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, saída do verificador de órfãos e dos comandos do checklist, id do deploy.
- **Rollback:** restaurar a tabela a partir do dump registrado.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E189 — Branches e PRs redundantes

- **Rastreio:** A5-009, A5-021
- **Onda / ordem:** Onda 8 · depois de E001 e E002 · paralelizável com E174, E175, E176, E177, E178, E179 (+7 no CSV)
- **Objetivo de negócio:** o repositório fica só com trabalho vivo.
- **Tipo:** remoção de código morto · **Risco:** R3 · **Esforço:** P · **Aprovação humana:** sim
- **Decisão pendente:** D59 — Apagar branches já absorvidas pela main. Sem resposta: nada é apagado.
- **Contexto mínimo (da auditoria):**
  - **A5-009** (baixo ⛔) A PR #508 e várias branches abandonadas repetem o mesmo trabalho. Falta: A duplicação foi conferida e o trabalho está salvo. Falta apagar as branches redundantes.
  - **A5-021** (baixo ⚠️) 55 branches remotas candidatas, a maioria resto de squash-merge. Falta: Conferir a issue semanal de higiene, apagar as branches já mergeadas e decidir o destino das não mergeadas.
- **Escopo — fazer:**
  1. Ler a issue semanal `[branch-hygiene]` e `docs/auditoria/infra-20261212/RECONCILIACAO-PRS-E-BRANCHES.md`.
  2. Listar as branches já absorvidas pela `main` com a prova de cada uma.
  3. Com autorização do dono, apagar as redundantes.
- **Escopo — NÃO fazer:** não apagar branch com commit fora da `main`; não tocar em branch com PR aberta.
- **Arquivos/objetos esperados:** `docs/auditoria/infra-20261212/RECONCILIACAO-PRS-E-BRANCHES.md`, `src/main.tsx`.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (A5-021): resultado + decisão de fluxo
  - [ ] Decisão D59 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] Estado anterior registrado na PR (backup, definição ou consulta) antes de mudar produção
  - [ ] Aprovação humana registrada (quem/quando) antes de aplicar em produção ou mergear
  - [ ] lista de branches com prova "conteúdo na main" anexada
  - [ ] aprovação do dono registrada
  - [ ] `gh api repos/adm01-debug/Singu_V2/branches --paginate --jq 'length'` → número antes e depois registrados
  - [ ] PR mergeada por squash com CI verde (nº da PR e id do run)
  - [ ] Deploy da Vercel READY no commit do merge (id) e comportamento conferido em produção (prova colada)
  - [ ] Inventário atualizado: A5-009, A5-021 → resolvido (E189)
  - [ ] Linha da E189 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, saída do verificador de órfãos e dos comandos do checklist, id do deploy.
- **Rollback:** recriar a branch a partir do SHA registrado na lista.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E190 — Verificação da onda 8: o que foi entregue funciona em produção

- **Rastreio:** os 97 itens das etapas E174–E189 (matriz de rastreabilidade, coluna "Etapa").
- **Onda / ordem:** Onda 8 · depois de E174–E189 · sequencial (fecha a onda)
- **Objetivo de negócio:** confirmar, antes de abrir a onda seguinte, que sai do repositório e do banco o que está morto; remoções em produção ficam por último e com aprovação.
- **Tipo:** verificação (somente leitura) · **Risco:** R1 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma (a etapa lista as decisões que ainda seguram etapas da onda).
- **Contexto mínimo (da auditoria):** os itens estão descritos nas etapas E174–E189; esta etapa não traz escopo novo.
- **Escopo — fazer:**
  1. Rodar de novo em produção o item de checklist que prova o comportamento de cada etapa `✅ concluída` da onda: todas as R3 e uma em cada três das demais.
  2. Conferir que o CI da `main` está verde e que o último deploy da Vercel está READY.
  3. Listar as etapas `⛔ bloqueada` com a decisão (Dnn) ou o motivo e enviar a lista ao dono em uma mensagem só.
  4. Cruzar `plano_200_etapas.csv` com a planilha da auditoria: item de etapa concluída tem de estar `resolvido` lá.
- **Escopo — NÃO fazer:** não corrigir o que falhar (reabrir a etapa de origem); não executar etapa bloqueada.
- **Arquivos/objetos esperados:** `docs/plano-execucao-2026-12-25/plano_200_etapas.csv` e `docs/auditoria/atualizacao-2026-12-14/itens.csv` (só as linhas conferidas).
- **Checklist de conclusão:**
  - [ ] Nenhuma etapa E174–E189 com status vazio ou "em andamento" no CSV
  - [ ] Tabela etapa × prova rodada de novo × passou/falhou anexada (todas as R3 + amostra das demais)
  - [ ] Run de CI da `main` verde (id) e deploy da Vercel READY (id) registrados
  - [ ] Lista de etapas bloqueadas × decisão enviada ao dono (registro do envio)
  - [ ] Cruzamento CSV × planilha com 0 divergências (saída anexada)
  - [ ] Resultado registrado no plano + decisão de fluxo (abrir o fechamento / reabrir as etapas listadas)
  - [ ] Inventário atualizado: itens das etapas concluídas da onda → resolvido (conferido em E190)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** não se aplica (somente leitura).
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

### Fechamento (E191–E200)

#### E191 — Manual de operação e plano de desastre dizem o que existe hoje

- **Rastreio:** INFR-190, INFR-195, INFR-185, INFR-189, INFR-193, INFR-200, INFR-096, INFR-246, INFR-239, INFR-014, EDGE-005, INFR-227 · se reabertos na E002: INFR-040, INFR-249, INFR-250, INFR-251
- **Onda / ordem:** Fechamento · depois de E190
- **Objetivo de negócio:** quem opera o sistema numa emergência segue um manual que bate com a realidade (Vercel e Supabase atual, não Lovable).
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-190** (médio 🟨) RUNBOOK: crons de health/system-health-snapshot inexistentes (RUNBOOK.md:487-490). Falta: Corrigir o manual (ou criar o cron de limpeza). Sem limpeza, os registros de saúde passam de 60 dias a partir de jan/2027. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-195** (médio 🟨) Corrigir RUNBOOK v2.2.0 sobre observabilidade ativa (RUNBOOK.md:5). Falta: Corrigir o cabeçalho do manual ou agendar de fato o orçamento de erro e a limpeza. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-185** (baixo ❌) RUNBOOK: conversation-coaching-digest (RUNBOOK.md:189). Falta: Mover essa função, no RUNBOOK, para o grupo das que exigem login. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-189** (baixo ⬛) RUNBOOK: lista de crons inexistentes (RUNBOOK.md:186-189). Falta: Tirar da lista de rotinas agendadas do RUNBOOK as duas funções que não têm agendamento. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-193** (baixo ❌) RUNBOOK: classificação de auth de revops-snapshot-builder e mql-evaluator. Falta: Reclassificar as duas funções no RUNBOOK como 'cron ou usuário logado'. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-200** (baixo ❌) GEMINI_API_KEY fantasma no inventário (RUNBOOK.md:405). Falta: Remover do inventário de segredos do RUNBOOK a chave Gemini que nenhum código usa. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-096** (baixo 🟨) Contagem de ADRs desatualizada no RUNBOOK (18 ADRs). Falta: Corrigir a contagem ou tirar o número. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-246** (baixo 🟨) Limites citados (insights etc.) divergentes nos docs. Falta: Alinhar os limites escritos no ADR, RUNBOOK e plano de desastre com os valores que o código usa. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-239** (baixo ⬛) Atualizar documentos/diagramas contraditórios ou vazios (B/P8, B/S46, B/F30..33). Falta: Juntar os documentos duplicados numa fonte só e tirar do RUNBOOK as instruções de Lovable, que não é mais a infraestrutura. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-014** (baixo ❌) DEST_REF placeholder no runbook de migração de edges. Falta: Registrar o projeto real (pgxfvjmuubtbowutlide) ou marcar o manual como histórico.
  - **EDGE-005** (baixo 🟦) Proxycurl e GEMINI_API_KEY prometidos sem código. Falta: Tirar Proxycurl do HANDOFF e GEMINI do RUNBOOK; o código já não usa. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-227** (baixo ⬛) Memória performance-budget e post-mortem em docs/incidents. Falta: A pasta de incidentes já existe; falta criar a nota de orçamento de performance ou tirar a referência a ela.
  - **INFR-040** (alto ❌ ↩️) Corrigir URLs de produção/status e rollback no RUNBOOK (Lovable -> Vercel). Falta: Trocar no manual de operação as URLs de produção e de status pela Vercel, explicar como voltar versão pela Vercel e corrigir a nota de CORS. Evidência: `docs/RUNBOOK.md:22`.
  - **INFR-249** (médio ❌ ↩️) Cutover/hotfix/status via .env do projeto Lovable. Falta: Reescrever os passos de virada, hotfix, rollback e preview para a Vercel e o Supabase atual. 🔄 PR #941 já está na `main`.
  - **INFR-250** (baixo ⬛ ↩️) Registro de post-mortems dos incidentes reais (docs/postmortems). Falta: Registrar os demais incidentes reais (ex.: deploy travado na Vercel) e corrigir o RUNBOOK para apontar a pasta de incidentes que existe. 🔄 PR #941 já está na `main`.
  - **INFR-251** (baixo ⛔ ↩️) Template de postmortem e escala on-call. Falta: Definir quem atende incidente e por qual canal, escrever isso no plano de desastre e trocar 'Suporte Lovable' por Vercel/Supabase. 🔄 PR #941 já está na `main`.
- **Escopo — fazer:**
  1. Em `docs/RUNBOOK.md`, `docs/HOTFIX_PROCEDURE.md` e `docs/DISASTER_RECOVERY.md`: trocar as instruções de Lovable por Vercel e Supabase atual (virada, hotfix, volta de versão, preview).
  2. Corrigir a lista de rotinas agendadas e a classificação de login das funções conforme o código e o `cron.job` depois das ondas 3 e 5.
  3. Corrigir o cabeçalho "observabilidade ativa", a contagem de ADRs, os limites de uso divergentes e remover a chave Gemini e o Proxycurl.
  4. Registrar o projeto real no roteiro de migração de funções ou marcá-lo histórico.
  5. Apontar para a pasta de incidentes que existe e criar (ou retirar a referência a) a nota de orçamento de performance.
- **Escopo — NÃO fazer:** não descrever como existente o que as ondas não entregaram; não mexer em código.
- **Arquivos/objetos esperados:** `docs/RUNBOOK.md`, `docs/HOTFIX_PROCEDURE.md`, `docs/DISASTER_RECOVERY.md`, `scripts/docs/verificar-citacoes.mjs`, `supabase/functions/conversation-coaching-digest/index.ts`, `supabase/functions/_shared/rate-limit.ts` (+6 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-190, INFR-195, INFR-185, INFR-189, INFR-193, INFR-200, INFR-096, INFR-246, INFR-239, EDGE-005); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -c -i "lovable" docs/RUNBOOK.md docs/HOTFIX_PROCEDURE.md docs/DISASTER_RECOVERY.md` → 0 em instrução vigente (menções históricas marcadas)
  - [ ] cada rotina listada no RUNBOOK existe em `cron.job` (consulta anexada) e cada função está no grupo de login que o código usa
  - [ ] `rg -n "GEMINI_API_KEY|Proxycurl|18 Architecture Decision Records|SEU_DEST_REF_AQUI" docs/ HANDOFF.md` → 0 linhas
  - [ ] `node scripts/docs/verificar-citacoes.mjs` → exit 0
  - [ ] docs-ci verde na PR
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 12 itens do rastreio → resolvido (E191), um por linha
  - [ ] Linha da E191 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E192 — Documentos de segurança sem afirmação falsa

- **Rastreio:** EDGE-045, SEGU-048, SEGU-035, SEGU-014, INFR-244, INFR-202, EDGE-047, FNC-021, SEGU-165, INFR-147, INFR-148, BANC-061 · se reabertos na E002: INFR-243
- **Onda / ordem:** Fechamento · depois de E190
- **Objetivo de negócio:** o documento de segurança descreve o modelo real, para ninguém tomar decisão em cima de "100% protegido" que não é.
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **EDGE-045** (baixo ❌) Corrigir doc 'JWT obrigatório em todas as Edge Functions'. Falta: Corrigir o SECURITY.md para listar as exceções (webhooks, crons, proxies e públicas) e apontar para o config.toml. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-048** (baixo 🟨) JWT obrigatório em todas as edges via withAuth vs lista de funções públicas. Falta: Corrigir o SECURITY.md para explicar o modelo real (login na maioria, e funções públicas protegidas por segredo de cron/webhook ou token) e apontar para o config.toml. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-035** (baixo 🟨) Corrigir SECURITY.md '212 políticas, 100% escopadas por auth.uid()'. Falta: Reescrever a seção de RLS do SECURITY.md com os números reais de políticas e as exceções. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-014** (baixo 🟨) Corrigir afirmação '0 CVEs em dependências' e triar PRs de dependências. Falta: Corrigir a frase para '0 falhas altas/críticas em dependências de produção' e revisar os alertas e PRs do Dependabot. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-244** (baixo 🟨) SECURITY.md: '0 CVEs em dependências'. Falta: Trocar a frase por '0 vulnerabilidades altas/críticas' ou zerar as vulnerabilidades leves e médias de desenvolvimento. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-202** (médio ❌) Corrigir doc sobre EVOLUTION_WEBHOOK_SECRET (nome real é outro). Falta: Corrigir os dois documentos para o nome real do segredo (EVOLUTION_API_SECRET, no cabeçalho apikey). 🔄 arquivo citado mudou após a auditoria.
  - **EDGE-047** (baixo 🟨) evolution-webhook sem autenticação. Falta: O documento diz um nome de cabeçalho e o código espera outro, o que confunde quem for reconectar o WhatsApp. Falta alinhar o documento ao código. 🔄 arquivo citado mudou após a auditoria.
  - **FNC-021** (baixo 🟨) verify_jwt=false declarado para conversation-analyzer/digest não está no config.toml (deploy usa… Falta: Corrigir o documento: as duas funções exigem login, que é o comportamento mais seguro. 🔄 arquivo citado mudou após a auditoria.
  - **SEGU-165** (baixo 🟨) Policy escopada em realtime.messages (realtime.topic() LIKE '%uid%'). Falta: Corrigir o ADR-006 (a regra descrita não existe) ou recriar a regra antes de usar canais privados; confirmar em produção que zz_rt_pol sumiu. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-147** (baixo ⬛) Aviso de não vigência em documentos históricos de '10/10'. Falta: Pôr no topo desses 3 documentos antigos um aviso de que as notas '10/10' não valem mais. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-148** (baixo ❌) Consolidar séries hardening/10_10 concorrentes. Falta: Juntar as séries antigas de 'hardening/10 de 10' numa pasta de histórico, com um índice que aponte para a auditoria atual.
  - **BANC-061** (baixo 🟨) 11 views com security_invoker e security_barrier. Falta: Corrigir o documento ou aplicar a proteção extra nas views que filtram por usuário.
  - **INFR-243** (médio 🟨 ↩️) docs/SECURITY.md fiel (JWT não é universal). Falta: Reescrever o SECURITY.md com as exceções reais (cron, webhook, funções públicas), a contagem real de políticas e o domínio real (Vercel). 🔄 PR #941 já está na `main`.
- **Escopo — fazer:**
  1. Reescrever em `docs/SECURITY.md` o modelo de login das funções (login na maioria; públicas protegidas por segredo de cron/webhook ou token), apontando para `supabase/config.toml`, a seção de RLS com a contagem real de políticas e as exceções, o domínio real e a frase sobre dependências ("0 falhas altas/críticas em produção", com a saída do `npm audit` do dia).
  2. Corrigir o nome do segredo e do cabeçalho do webhook do WhatsApp nos documentos de hardening e na documentação das funções.
  3. Corrigir a memória que diz `verify_jwt=false` para as funções de conversa.
  4. Corrigir o ADR-006 (a regra de realtime descrita não existe) ou registrar a recriação.
  5. Corrigir em `docs/TECH_DEBT.md` a afirmação sobre as 11 views.
  6. Pôr aviso de não vigência nos documentos "10/10" e juntá-los numa pasta de histórico com índice.
- **Escopo — NÃO fazer:** não aplicar proteção nova no banco nesta etapa (se a view precisar, vira item das ondas); não triar PRs do Dependabot aqui além de registrar a contagem.
- **Arquivos/objetos esperados:** `docs/SECURITY.md`, `supabase/config.toml`, `docs/TECH_DEBT.md`, `docs/adr/006-realtime-scoped-policies.md`, `docs/HARDENING_PHASE3_FINAL.md`, `docs/HARDENING_PHASE2_20260410.md` (+6 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (EDGE-045, SEGU-048, SEGU-035, SEGU-014, INFR-244, INFR-202, EDGE-047, FNC-021, SEGU-165, INFR-147); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "JWT obrigatório. em todas|212 políticas|0 CVEs em dependências" docs/SECURITY.md` → 0 linhas
  - [ ] saída de `npm audit --omit=dev` do dia anexada e igual ao que o documento afirma
  - [ ] `rg -n "x-evolution-secret|EVOLUTION_WEBHOOK_SECRET" docs/` → 0 linhas em instrução vigente
  - [ ] `docs/adr/006-realtime-scoped-policies.md` com status coerente com o banco (consulta de policies de `realtime.messages` anexada)
  - [ ] os 3 documentos históricos abrem com o aviso de não vigência
  - [ ] docs-ci verde na PR
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 12 itens do rastreio → resolvido (E192), um por linha
  - [ ] Linha da E192 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E193 — Um documento de arquitetura, HANDOFF e decisões (ADRs) atualizados

- **Rastreio:** INFR-012, INFR-186, INFR-011, INFR-013, INFR-182, INFR-199, INFR-083, INFR-084, INFR-085, INFR-086, INFR-087, INFR-205, IA_I-111, INFR-095, INFR-161, INFR-172, INFR-231, EDGE-004, FRON-329, INFR-230 · se reabertos na E002: INFR-094
- **Onda / ordem:** Fechamento · depois de E190
- **Objetivo de negócio:** quem chega ao projeto entende de onde vêm os dados e quais decisões valem, sem ser enganado por documento de abril.
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-012** (médio ❌) HANDOFF descreve backend Lovable Cloud e banco 'externo' via proxy. Falta: Reescrever a seção de arquitetura do HANDOFF: o Supabase pgxf é o banco principal, não um banco externo.
  - **INFR-186** (médio ❌) Corrigir HANDOFF:25 (IA sem API key; todas exigem secret). Falta: Corrigir o HANDOFF: as funções de IA exigem chave e usam modelos específicos.
  - **INFR-011** (baixo ❌) HANDOFF.md com contagens desatualizadas (30 EFs / 40+ tabelas). Falta: Atualizar os números ou marcar o HANDOFF como histórico.
  - **INFR-013** (baixo ❌) Setup dev dependente de .env auto-gerenciado pelo Lovable Cloud. Falta: Apontar o passo de instalação para o .env.example e as variáveis reais.
  - **INFR-182** (baixo ❌) Corrigir HANDOFF.md sobre deals/tasks locais (HANDOFF.md:173). Falta: Corrigir o HANDOFF dizendo de onde negócios e tarefas realmente vêm.
  - **INFR-199** (baixo 🟨) Proxycurl/VoIP documentados sem código (HANDOFF.md:127). Falta: A tela de segredos já foi limpa; falta tirar VoIP e Proxycurl do HANDOFF, porque não existem no sistema.
  - **INFR-083** (baixo ❌) Eleger um único ARCHITECTURE.md (raiz x docs/). Falta: Eleger um único documento de arquitetura e transformar o outro em ponteiro.
  - **INFR-084** (baixo ❌) ARCHITECTURE: stack 'Vite 5' e 'Deno + Zod + esm.sh' desatualizada. Falta: Atualizar para Vite 6 e imports npm: nos dois arquivos.
  - **INFR-085** (baixo ❌) ARCHITECTURE: corrigir fluxo local/externo. Falta: Descrever, por área, o modelo real: banco local primeiro e o externo como reserva.
  - **INFR-086** (baixo ❌) ARCHITECTURE: corrigir error-logs e telemetria (docs/ARCHITECTURE.md:63,77). Falta: Corrigir as linhas e incluir /admin/telemetria na tabela de rotas.
  - **INFR-087** (baixo ❌) ARQ-02: 'Leaflet 4.2.1 (pinned)' e 'Zustand (sidebar)'. Falta: Corrigir para react-leaflet 4.2.1/leaflet 1.9 e listar os stores reais. [Atualização: a PR #788 foi mergeada em 14/12 (39558d8); o gate de órfãos agora aponta 12 arquivos sem uso, todos de tipos.]. 🔄 PR #788 já está na `main`.
  - **INFR-205** (baixo ❌) Atualizar diagrama de integrações (5 vs 24). Falta: Atualizar o desenho de integrações com as ~24 integrações reais.
  - **IA_I-111** (baixo 🟨) Doc falsa do fluxo 'Nova Interação -> analyze-interaction, analyze-sentiment, vieses' (ARQ-01). Falta: Corrigir o desenho do fluxo 'Nova Interação' no ARCHITECTURE.md da raiz e registrar o que acontece com a análise emocional e de vieses, que hoje não roda.
  - **INFR-095** (baixo ❌) Índice de ADRs incompleto e com número duplicado. Falta: Indexar todas as ADRs e renumerar a 010 duplicada. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-161** (baixo ⬛) Corrigir contagem do full-audit.sh (66 checks vs 63). Falta: Corrigir o número de verificações no documento de decisão (69 = 26 + 43) e na memória .lovable correspondente.
  - **INFR-172** (baixo 🟨) ONBOARDING sem contagem de ADRs. Falta: Corrigir o número de decisões no guia de entrada ou tirar a contagem fixa.
  - **INFR-231** (baixo ❌) Field mapping: 'contatos armazenados diretamente no Supabase local'. Falta: Reescrever o parágrafo dizendo de onde vêm de fato os contatos, e-mails e telefones.
  - **EDGE-004** (médio ⛔) Identidade/credencial do proxy external-data (banco único, service_role x JWT do usuário). Falta: A documentação do proxy de dados não reflete o modelo atual. Falta atualizar e avaliar se a chave do 'banco externo' ainda é necessária. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-329** (baixo 🟨) Padrões obrigatórios: zero dangerouslySetInnerHTML e limite de 400 linhas. Falta: A regra das 400 linhas já foi corrigida no documento. Falta trocar 'zero dangerouslySetInnerHTML' por 'só com sanitização' e continuar quebrando os arquivos grandes.
  - **INFR-230** (baixo ❌) Doc de useSidebarState (sidebar colapsável). Falta: Corrigir os dois documentos para a implementação real da barra lateral ou marcá-los como histórico.
  - **INFR-094** (baixo ❌ ↩️) Revisar conteúdo dos ADRs frente ao estado atual. Falta: Revisar cada decisão de arquitetura e marcar as superadas (Supabase atual, Vercel, gateway de IA). 🔄 PR #945 já está na `main`.
- **Escopo — fazer:**
  1. Eleger um único `ARCHITECTURE.md` (o outro vira ponteiro) com stack atual, fluxo real de dados (banco principal primeiro; proxy como reserva, conforme a decisão de fonte única), rotas de admin, integrações reais e o fluxo verdadeiro de "Nova Interação".
  2. Reescrever em `HANDOFF.md` backend, IA (exige chave), origem de negócios e tarefas, setup pelo `.env.example`, e remover VoIP/Proxycurl — ou marcá-lo histórico com data.
  3. Indexar todas as ADRs, renumerar a 010 duplicada, marcar as superadas e corrigir as contagens em ONBOARDING e ADR-019.
  4. Corrigir `FIELD_MAPPING.md` (origem dos contatos e credencial do proxy) e avaliar, registrando, se a chave do "banco externo" ainda é necessária.
  5. Trocar "zero dangerouslySetInnerHTML" por "só com sanitização".
  6. Corrigir as citações de `useSidebarState`.
- **Escopo — NÃO fazer:** não mudar código nem remover a chave do "banco externo" aqui (se for desnecessária, registrar em "Achados fora de escopo"); não apagar ADR — marcar como superada.
- **Arquivos/objetos esperados:** `ARCHITECTURE.md`, `HANDOFF.md`, `.env.example`, `FIELD_MAPPING.md`, `docs/ARCHITECTURE.md`, `supabase/functions/external-data/database.ts` (+7 nas evidências dos itens); ausentes no HEAD (⚠️ confirmar na execução): `src·stores·useUIStore.ts`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-087, INFR-095, EDGE-004); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `ls ARCHITECTURE.md docs/ARCHITECTURE.md` → um deles é ponteiro de até 10 linhas
  - [ ] `rg -n "Vite 5|esm\.sh|Lovable AI Gateway|sem API key|auto-gerenciado" ARCHITECTURE.md docs/ARCHITECTURE.md HANDOFF.md` → 0 linhas vigentes
  - [ ] `ls docs/adr | wc -l` = número de linhas do índice + 1 e nenhum número de ADR repetido
  - [ ] `rg -n "useSidebarState|armazenados diretamente no Supabase local" docs/ FIELD_MAPPING.md FUNCIONALIDADES_SISTEMA.md` → 0 linhas
  - [ ] docs-ci verde na PR
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 20 itens do rastreio → resolvido (E193), um por linha
  - [ ] Linha da E193 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E194 — Relatórios antigos marcados como históricos e promessas falsas retiradas

- **Rastreio:** INFR-234, INFR-218, INFR-184, INFR-204, INFR-207, INFR-208, INFR-219, INFR-053, INFR-050, INFR-174, INFR-175, INFR-132, INFR-220, INFR-236, INFR-237, INFR-082, INFR-222, INFR-224, BANC-097, IA_I-073, FRON-276
- **Onda / ordem:** Fechamento · depois de E190
- **Objetivo de negócio:** nenhum documento do repositório continua afirmando "100% implementado" ou "10/10" como se valesse hoje.
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** M · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D60 — Simulador de negociação citado nos documentos. Sem resposta: A (corrigir os documentos).
- **Contexto mínimo (da auditoria):**
  - **INFR-234** (médio ⬛) Reescrever documentação de auditoria/excelência em relatório reconciliado honesto. Falta: Colocar aviso de 'documento histórico' em AUDITORIA_SISTEMA.md e nos demais docs de 'excelência 10/10'.
  - **INFR-218** (baixo ❌) AUDITORIA_SISTEMA diz 100% implementado (contradição interna). Falta: Marcar o documento como superado e apontar para ESTADO_ATUAL.md.
  - **INFR-184** (baixo ❌) Corrigir contagens no AUDITORIA_COMPLETA_SISTEMA.md (262 vs 390 migrations). Falta: Atualizar os números ou marcar o documento como histórico, com data.
  - **INFR-204** (baixo ❌) Atualizar AUDITORIA_COMPLETA sobre evolution-webhook (já implementado). Falta: Marcar esse achado como resolvido no documento, citando a proteção que já existe no webhook.
  - **INFR-207** (baixo ❌) Atualizar números defasados de docs/auditoria/04. Falta: Pôr aviso de 'retrato antigo' ou atualizar os números.
  - **INFR-208** (baixo ❌) Marcar DATABASE_ANALYSIS como obsoleto ('RelateIQ'). Falta: Marcar o documento como obsoleto e apontar para o retrato atual do banco.
  - **INFR-219** (baixo ❌) audit_report.md duplicado e divergente: eleger canônico. Falta: Manter só um relatório de auditoria e redirecionar o outro.
  - **INFR-053** (baixo 🟨) Corrigir docs/audit_report.md (cobertura 70% 'concluído'). Falta: Corrigir ou apagar a cópia docs/audit_report.md.
  - **INFR-050** (baixo 🟨) Corrigir CERTIFICATION_10_10.md (3 jornadas 'certificadas'). Falta: Corrigir a linha: hoje nenhuma jornada que grava dados roda no CI.
  - **INFR-174** (baixo 🟨) QA_ANALYSIS_REPORT: 'arquivos não utilizados: ZERO' falso. Falta: O código já foi resolvido; falta corrigir a linha do relatório que afirma 100% de código morto removido (há órfãos no baseline). 🔄 arquivo citado mudou após a auditoria.
  - **INFR-175** (baixo 🟨) QA_ANALYSIS_REPORT: 'TODO/FIXME ZERO, 100% production-ready' falso. Falta: Tirar do relatório de QA as alegações de '100% pronto/perfeição', ou arquivá-lo como histórico.
  - **INFR-132** (baixo 🟨) Relatório auditoria-singu-v2.7.0 fora do repo. Falta: Tirar do CHANGELOG a referência ao relatório que não existe no repositório (ou trazer o relatório para dentro do repo).
  - **INFR-220** (baixo ❌) .lovable/memory sem índice de veracidade (99 arquivos). Falta: Pôr no índice da memória antiga um aviso de que não é documentação confiável do sistema.
  - **INFR-236** (baixo ⬛) Docs AUDIT_REPORT_2026-04-09 e ARQUITETURA ausentes. Falta: POPs e KPIs já foram recriados; falta recuperar o relatório de auditoria de 09/04 ou tirar a referência a ele. 🔄 caminho citado não existe mais.
  - **INFR-237** (baixo ⬛) Evidências apontando para docs inexistentes (AR-1, AR-4, CS-REF, QA-1..7, PR3-5). Falta: Marcar a lista como histórica e trocar as duas referências mortas restantes pelos documentos atuais. 🔄 caminho citado não existe mais.
  - **INFR-082** (baixo ❌) Corrigir FUNCIONALIDADES_SISTEMA.md (Big Five/MBTI/Eneagrama automáticos, logs DISC). Falta: Reescrever as seções para dizer que esses perfis são preenchidos à mão.
  - **INFR-222** (baixo ⬛) Corrigir números no ESTADO_ATUAL e no doc 07 (verificação de dados). Falta: Aplicar as correções de números que a verificação adversarial de dados já apontou. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-224** (baixo ❌) Corrigir redações do doc 03 (itens 3 a 10). Falta: Aplicar no documento de marketing as correções 3 a 10 que a verificação adversarial já listou.
  - **BANC-097** (médio 🟨) Tabelas documentadas inexistentes (edge_function_logs, health_check_history, ai_cost_budget, notes). Falta: Notas e runbook já usam as tabelas reais. Ainda há três documentos citando tabelas que não existem. Falta corrigir esses documentos ou criar as tabelas. 🔄 arquivo citado mudou após a auditoria.
  - **IA_I-073** (médio ❓) Simulador de negociação (NegotiationSimulator / useNegotiationSimulator). Falta: O simulador de negociação não existe, mas dois documentos dizem que existe. Falta decidir entre construir ou corrigir os documentos.
  - **FRON-276** (baixo 🟨) Divergência na contagem de rotas (114 medidas x 130 declaradas; cobertura 104/111). Falta: Regenerar a contagem de rotas do documento a partir do inventário automático. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Pôr no topo de cada relatório antigo (auditorias de abril, QA, certificação, análise de banco "RelateIQ", `.lovable/memory`) o aviso "documento histórico — não reflete o estado atual; ver a auditoria vigente", com data.
  2. Eleger um `audit_report.md` e redirecionar o outro.
  3. Corrigir as linhas pontuais que a verificação apontou (jornadas "certificadas", "código morto zero", relatório citado que não está no repositório, contagem de rotas, números do estado atual e do documento de marketing, tabelas que não existem, perfis "automáticos" que são manuais).
  4. Aplicar a decisão D60 (recomendação: corrigir os dois documentos que dizem que o simulador de negociação existe).
  5. Trocar as referências mortas pelos documentos atuais.
- **Escopo — NÃO fazer:** não reescrever relatório histórico por dentro além do aviso e das linhas apontadas; não apagar histórico.
- **Arquivos/objetos esperados:** `audit_report.md`, `docs/audit_report.md`, `src/pages/DocsPage.tsx`, `docs/DISASTER_RECOVERY.md`, `docs/LOAD_TESTING.md`, `docs/MIGRATION_MASTER_RUNBOOK.md` (+18 nas evidências dos itens); ausentes no HEAD (⚠️ confirmar na execução): `docs·AUDIT_REPORT_2026-04-09.md`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-174, INFR-236, INFR-237, INFR-222, BANC-097, FRON-276); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] Decisão D60 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] cada um dos documentos listados na PR abre com o aviso de histórico (lista × primeira linha anexada)
  - [ ] `diff -q audit_report.md docs/audit_report.md` → um deles é ponteiro
  - [ ] `rg -n "100% DAS FUNCIONALIDADES|PERFEIÇÃO TÉCNICA SUPREMA|/mnt/documents/" . --glob "*.md" --glob "!docs/plano-execucao-*/**"` → só em documento com aviso de histórico
  - [ ] `rg -n "NegotiationSimulator" docs/ AUDITORIA_SISTEMA.md` → coerente com a decisão
  - [ ] docs-ci verde na PR
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 21 itens do rastreio → resolvido (E194), um por linha
  - [ ] Linha da E194 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E195 — Documentação gerada do código: funções, dicionário de dados, README e variáveis

- **Rastreio:** INFR-067, INFR-070, INFR-073, BANC-177, INFR-037, INFR-025, INFR-026, INFR-292, INFR-158, FRON-268, FRON-269, INFR-221, BANC-148
- **Onda / ordem:** Fechamento · depois de E190
- **Objetivo de negócio:** os números e listas dos documentos passam a sair do código e do banco, e param de envelhecer.
- **Tipo:** documentação · **Risco:** R1 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **INFR-067** (médio ⬛) Completar/regerar docs/EDGE_FUNCTIONS_API.md a partir do código. Falta: Regerar a documentação das funções a partir do código. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-070** (baixo ❌) Corrigir docs sobre evolution-api em produção (EDGE_FUNCTIONS_API:25,324). Falta: Marcar no doc que a função não é chamada pelo front ou avaliar removê-la. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-073** (baixo ⬛) Dicionários de dados: consolidar três congelados e automatizar geração. Falta: Gerar um único dicionário a partir do banco real, aposentar os outros dois e corrigir a afirmação falsa.
  - **BANC-177** (baixo ❌) Drift schema x dicionário de dados (PM-45, RA-4, DD-1, DG-1/2/4). Falta: Conferir o dicionário de dados contra o banco real, tabela por tabela. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-037** (baixo ⬛) Atualizar contagens do README e docs (EFs, migrations, testes, TS). Falta: Gerar os números do README automaticamente, para não ficarem velhos de novo.
  - **INFR-025** (baixo ❌) Documentar secrets de backend/Edge Functions no .env.example e inventário. Falta: Documentar num lugar só os segredos que as funções usam e conferir no projeto que estão cadastrados.
  - **INFR-026** (baixo ❌) Variáveis VITE_\* do front documentadas (.env.example). Falta: Acrescentar ao .env.example as 2 variáveis que faltam.
  - **INFR-292** (baixo ⬛) 184 citações arquivo:linha quebradas em baseline (catraca docs-ci). Falta: Corrigir as 179 citações arquivo:linha quebradas restantes nos documentos e baixar a lista de exceções até zero. 🔄 arquivo citado mudou após a auditoria.
  - **INFR-158** (baixo 🟦) Docs internas dinâmicas (/admin/docs, knowledge export, field mapping). Falta: Fazer as telas de documentação interna, exportação de conhecimento e mapeamento de campos lerem a lista real do banco/inventário, em vez de listas escritas à mão. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-268** (baixo ⬛) /admin/knowledge-export com conteúdo estático. Falta: A tela de exportar conhecimento mostra texto fixo. Falta gerar o conteúdo a partir de dados reais. 🔄 arquivo citado mudou após a auditoria.
  - **FRON-269** (baixo 🟨) /admin/docs com array estático. Falta: Os exemplos errados foram corrigidos; falta incluir withAuth e, de preferência, gerar a página a partir de docs/.
  - **INFR-221** (baixo ❌) Varreduras de código morto devem checar produtor/consumidor e GRANT. Falta: Registrar como verificar se algo está mesmo morto (quem grava, quem lê e permissões no banco) antes de apagar.
  - **BANC-148** (baixo ❌) Reexecutar EXPLAIN --analyze em volume real. Falta: A análise de desempenho das consultas usa estimativa e não volume real. Falta rodar de novo com dados de verdade.
- **Escopo — fazer:**
  1. Regerar `docs/EDGE_FUNCTIONS_API.md` a partir do código (marcando as funções sem chamador no front).
  2. Gerar um único dicionário de dados a partir do banco real e aposentar os outros dois.
  3. Gerar os números do README por script.
  4. Completar `.env.example` com as variáveis do front que faltam e documentar num lugar só os nomes dos segredos das funções.
  5. Baixar a lista de exceções de citações quebradas (`scripts/docs/citacoes-baseline.json`) corrigindo as citações.
  6. Fazer as telas de documentação interna, exportação de conhecimento e mapeamento lerem a lista real.
  7. Registrar o método para declarar código morto (quem grava, quem lê, permissões).
  8. Rodar de novo a análise de desempenho das consultas com volume real e atualizar `docs/perf/explain-analyze.md`.
- **Escopo — NÃO fazer:** não documentar valor de segredo, só nome; não rodar `EXPLAIN ANALYZE` de comando que escreve.
- **Arquivos/objetos esperados:** `docs/EDGE_FUNCTIONS_API.md`, `.env.example`, `scripts/docs/citacoes-baseline.json`, `docs/perf/explain-analyze.md`, `docs/data-dictionary.md`, `docs/DATA_DICTIONARY.md` (+10 nas evidências dos itens).
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-067, INFR-070, BANC-177, INFR-292, INFR-158, FRON-268); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] script gerador versionado e `docs/EDGE_FUNCTIONS_API.md` sem "30 endpoints"
  - [ ] `ls docs | rg -i "data.dictionary|DATABASE_ANALYSIS"` → 1 dicionário vigente
  - [ ] `rg -n "VITE_APP_VERSION|VITE_VAPID_PUBLIC_KEY" .env.example` → 2 linhas
  - [ ] total de `scripts/docs/citacoes-baseline.json` registrado antes (179) e depois (menor)
  - [ ] `docs/perf/explain-analyze.md` com data e saída de execução real (somente leitura)
  - [ ] docs-ci verde na PR
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: os 13 itens do rastreio → resolvido (E195), um por linha
  - [ ] Linha da E195 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E196 — Regras de negócio: dúvidas respondidas e alçadas definidas

- **Rastreio:** INFR-139, FRON-074
- **Onda / ordem:** Fechamento · depois de E190
- **Objetivo de negócio:** as regras que o sistema deve seguir ficam escritas por quem decide, sem dúvida em aberto.
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** P · **Aprovação humana:** sim (decisão do dono)
- **Decisão pendente:** D61 — Dúvidas abertas das regras de negócio e alçadas. Sem resposta: as dúvidas continuam listadas como abertas.
- **Contexto mínimo (da auditoria):**
  - **INFR-139** (alto ❓) Regras de negócio manuais (docs·contexto/regras/manual/regras.md). Falta: Responder as dúvidas pendentes do §9 e definir alçadas de desconto e aprovação comercial. Evidência: `docs/contexto/regras/manual/regras.md`.
  - **FRON-074** (baixo ❓) Vídeos tutoriais. Falta: O dono decide se faz os vídeos tutoriais (com entrada na tela) ou tira o item do plano.
- **Escopo — fazer:**
  1. Levar ao dono as dúvidas pendentes do §9 de `docs/contexto/regras/manual/regras.md` e as alçadas de desconto e aprovação comercial (decisão D61).
  2. Registrar as respostas no documento.
  3. Registrar a decisão sobre vídeos tutoriais (fazer, com entrada na tela, ou tirar do plano).
- **Escopo — NÃO fazer:** não responder as dúvidas pelo dono; não implementar regra nova aqui (o que virar trabalho entra em "Achados fora de escopo").
- **Arquivos/objetos esperados:** `docs/contexto/regras/manual/regras.md`.
- **Checklist de conclusão:**
  - [ ] Decisão D61 respondida e registrada na PR (quem/quando); sem resposta, só o caminho "sem resposta" foi executado
  - [ ] decisão D61 registrada
  - [ ] `rg -n -i "pendente|a definir|\?\?" docs/contexto/regras/manual/regras.md` → 0 linhas no §9, ou cada dúvida remanescente com data e responsável
  - [ ] FRON-074 fechado como "será feito (item novo)" ou "não será feito"
  - [ ] docs-ci verde na PR
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: INFR-139, FRON-074 → resolvido (E196)
  - [ ] Linha da E196 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E197 — Itens sem ação agora: registrar como aceitos, com o gatilho que os reabre

- **Rastreio:** BANC-162, BANC-174
- **Onda / ordem:** Fechamento · depois de E190
- **Objetivo de negócio:** o que a auditoria mandou "não fazer agora" sai da lista de pendências com o motivo e a condição de reabertura escritos.
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma.
- **Contexto mínimo (da auditoria):**
  - **BANC-162** (baixo ❌) Particionar interactions acima de 5M linhas. Falta: Nada agora. Só será preciso se a tabela de interações passar de 5 milhões de linhas.
  - **BANC-174** (baixo ❌) REPLICA IDENTITY FULL nas tabelas publicadas no Realtime. Falta: O front não usa a versão antiga da linha. Então basta registrar o item como aceito na auditoria e no inventário, sem mexer no banco.
- **Escopo — fazer:**
  1. Medir em produção o número de linhas de `interactions` e registrar o gatilho de particionamento (5 milhões) em `docs/TECH_DEBT.md`.
  2. Registrar que REPLICA IDENTITY FULL não é necessário porque o front não lê a versão antiga da linha (com o `rg` que prova).
  3. Fechar os dois itens no inventário como "aceito — sem ação", e listar junto todo item fechado como "não será feito" por decisão do dono ao longo do plano.
- **Escopo — NÃO fazer:** não alterar o banco.
- **Arquivos/objetos esperados:** `docs/TECH_DEBT.md`.
- **Checklist de conclusão:**
  - [ ] `select count(*) from interactions` registrado com a data
  - [ ] `rg -n "payload\.old" src/` → 0 linhas (prova anexada)
  - [ ] `docs/TECH_DEBT.md` contém os dois gatilhos de reabertura
  - [ ] lista "não será feito" × decisão × data anexada
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: BANC-162, BANC-174 → resolvido (E197)
  - [ ] Linha da E197 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E198 — Inventário reconciliado: todo item em resolvido, bloqueado ou descartado, e o que sobrar vira backlog

- **Rastreio:** INFR-089
- **Onda / ordem:** Fechamento · depois de E191, E192, E193, E194, E195, E196, E197
- **Objetivo de negócio:** o dono vê, item a item, o que foi resolvido, o que ficou bloqueado por decisão e o que foi descartado — sem item "em aberto" sem dono.
- **Tipo:** documentação · **Risco:** R0 · **Esforço:** M · **Aprovação humana:** não
- **Decisão pendente:** nenhuma própria; parada enquanto D60, D61 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **INFR-089** (médio ⚠️) Backlog em Issues (repo sem Issues). Falta: Conferir no GitHub e, se ainda não houver, levar o backlog verificado para Issues com área e prioridade.
- **Escopo — fazer:**
  1. Cruzar `docs/auditoria/atualizacao-2026-12-14/itens.csv` com `plano_200_etapas.csv`: todo ID em aberto deve terminar como resolvido (com etapa e PR), bloqueado (com a decisão Dnn) ou descartado (com motivo).
  2. Conferir no GitHub se o repositório usa Issues; se sim, levar o que ficou bloqueado ou novo ("Achados fora de escopo") para Issues com área e prioridade; se não, registrar no próprio inventário.
  3. Atualizar a matriz de rastreabilidade do plano com o estado final.
- **Escopo — NÃO fazer:** não fechar item sem a evidência da etapa; não abrir Issue com detalhe de falha de segurança explorável.
- **Arquivos/objetos esperados:** `docs/auditoria/atualizacao-2026-12-14/itens.csv`.
- **Checklist de conclusão:**
  - [ ] Verificação somente leitura registrada para os itens ⚠️ (INFR-089): resultado + decisão de fluxo
  - [ ] script de cruzamento anexado e sua saída: 0 IDs em aberto sem destino
  - [ ] contagens finais registradas: resolvidos, bloqueados por decisão, descartados
  - [ ] cada bloqueado cita a decisão; cada descartado cita o motivo
  - [ ] se Issues em uso: uma Issue por item remanescente (lista de números); senão: registro "Issues não usadas" com a consulta à API
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: INFR-089 → resolvido (E198)
  - [ ] Linha da E198 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E199 — Mini-auditoria só dos itens tocados, com veredito único

- **Rastreio:** INFR-141
- **Onda / ordem:** Fechamento · depois de E198
- **Objetivo de negócio:** um agente que não executou as etapas confere se o que foi marcado como resolvido funciona de verdade.
- **Tipo:** verificação (somente leitura) · **Risco:** R0 · **Esforço:** G · **Aprovação humana:** não
- **Decisão pendente:** nenhuma própria; parada enquanto D60, D61 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **INFR-141** (médio ⬛) Reauditoria final de verificação e conformidade (Fase V etapa 50). Falta: Fechar a reauditoria com um veredito único e atual (esta reverificação de 14/12 é parte disso).
- **Escopo — fazer:**
  1. Para cada item marcado como resolvido neste plano, rodar de novo o item de checklist que prova o comportamento (comando, consulta, request), por um agente diferente do executor.
  2. Registrar divergências e reabrir o item no inventário quando a prova falhar.
  3. Escrever o veredito único e datado em `docs/auditoria/` (o que foi planejado, o que está no ar, o que ficou), substituindo o "rascunho incompleto" da reauditoria.
- **Escopo — NÃO fazer:** não corrigir nada durante a auditoria; não reauditar itens que o plano não tocou.
- **Arquivos/objetos esperados:** nenhum arquivo existente citado pela auditoria para estes itens.
- **Checklist de conclusão:**
  - [ ] planilha item × prova rodada de novo × passou/falhou anexada, cobrindo 100% dos itens resolvidos pelo plano
  - [ ] todo item que falhou está reaberto no inventário com a etapa de origem
  - [ ] documento de veredito publicado em `docs/auditoria/` com data e HEAD
  - [ ] docs-ci verde na PR
  - [ ] Resultado registrado no plano + decisão de fluxo por item (seguir para a etapa indicada / fechar o item)
  - [ ] Inventário atualizado: INFR-141 → verificado (E199)
  - [ ] Linha da E199 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** tabela de resultados com a consulta ou comando de cada linha e a decisão de fluxo de cada item.
- **Rollback:** reverter a PR do documento.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

#### E200 — Versão fechada no CHANGELOG e relatório final de cobertura para o dono

- **Rastreio:** A5-032, INFR-176
- **Onda / ordem:** Fechamento · depois de E199
- **Objetivo de negócio:** o dono recebe em uma página o que o plano entregou, e o sistema volta a ter versão identificável.
- **Tipo:** documentação · **Risco:** R1 · **Esforço:** P · **Aprovação humana:** não
- **Decisão pendente:** nenhuma própria; parada enquanto D60, D61 não for respondida (herdada de etapa anterior).
- **Contexto mínimo (da auditoria):**
  - **A5-032** (baixo ❌) O CHANGELOG não tem release desde 2.7.4 (2026-04-20) e não há ROADMAP. Falta: Fechar uma versão no CHANGELOG com o que já foi entregue e apontar o roadmap para o relatório de auditoria.
  - **INFR-176** (baixo 🟨) CHANGELOG Keep-a-Changelog estrito + SemVer (package.json, tags, releases vinculados a SHA/deploy). Falta: Alinhar a versão do sistema, fechar uma versão no CHANGELOG e criar marcações de versão ligadas ao que está no ar. 🔄 arquivo citado mudou após a auditoria.
- **Escopo — fazer:**
  1. Fechar uma versão no `CHANGELOG.md` com o que foi entregue (hoje parado em 2.7.4, de abril), alinhar a versão do `package.json` e criar a marcação de versão ligada ao commit que está no ar.
  2. Apontar o roteiro do produto para o veredito da E199.
  3. Escrever o relatório final de cobertura (itens em aberto no início, resolvidos, bloqueados por decisão, descartados, etapas concluídas por onda) e entregá-lo ao dono.
- **Escopo — NÃO fazer:** não publicar pacote; não criar release com nota que afirme o que a E199 não comprovou.
- **Arquivos/objetos esperados:** `CHANGELOG.md`, `package.json`.
- **Checklist de conclusão:**
  - [ ] Evidência reconfirmada no HEAD atual para os itens 🔄 (INFR-176); o que já estiver resolvido é fechado com a prova, sem refazer
  - [ ] `rg -n "^## \[" CHANGELOG.md | head -2` → versão nova acima de 2.7.4 com data
  - [ ] `node -p "require('./package.json').version"` = versão do CHANGELOG
  - [ ] `git tag --list "v*"` contém a versão e aponta para o commit do deploy em produção (id do deploy registrado)
  - [ ] relatório final anexado com as cinco contagens
  - [ ] CI verde, PR mergeada
  - [ ] PR mergeada por squash com docs-ci verde (nº da PR e id do run)
  - [ ] Inventário atualizado: A5-032, INFR-176 → resolvido (E200)
  - [ ] Linha da E200 atualizada em `plano_200_etapas.csv` (status, agente, PR, deploy, data)
- **Evidência a anexar no fechamento:** link da PR, run do docs-ci e saída dos comandos do checklist.
- **Rollback:** apagar a marcação de versão criada e reverter a PR.
- **Se travar:** regra 22 — registrar o erro exato, marcar `⛔ bloqueada — motivo` e parar; não contornar regra.

## 7. Matriz de rastreabilidade

Os 899 itens em aberto da planilha, em ordem de ID. "Etapa" é a que fecha o item. ↩️ = a planilha já tinha dado o item como resolvido (a E002 reconfere; se continuar aberto, vai para a etapa indicada). 🔄 revalidar · ⚠️ não verificável · Dnn decisão que segura a etapa.

| ID | Gravidade | Classe | Etapa | Obs. |
|---|---|---|---|---|
| A1-002 | médio | 🟨 | E002 → E070 | ↩️ fechado em `667b175e` (#954) |
| A1-004 | médio | 🟨 | E041 | 🔄 |
| A1-005 | médio | 🟨 | E002 → E041 | ↩️ fechado em `8d730638` (#976) |
| A1-006 | médio | 🟨 | E041 |  |
| A1-007 | médio | 🟨 | E040 |  |
| A1-008 | médio | 🟦 | E077 | 🔄 |
| A1-010 | baixo | 🟨 | E181 | 🔄 |
| A1-011 | baixo | 🟦 | E070 |  |
| A1-012 | baixo | ⬛ | E181 | 🔄 |
| A1-013 | baixo | 🟨 | E040 |  |
| A1-014 | baixo | 🟨 | E069 |  |
| A1-015 | baixo | ⬛ | E181 | 🔄 |
| A1-016 | baixo | ⬛ | E084 | 🔄 |
| A1-017 | baixo | ⬛ | E181 | 🔄 |
| A2-004 | alto | 🟨 | E067 | 🔄 |
| A2-006 | médio | 🟨 | E113 |  |
| A2-007 | médio | 🟨 | E072 | 🔄 |
| A2-008 | médio | 🟨 | E037 |  |
| A2-009 | médio | 🟨 | E081 |  |
| A2-010 | médio | 🟨 | E034 | 🔄 |
| A2-012 | médio | 🟨 | E032 |  |
| A2-013 | baixo | 🟨 | E071 | 🔄 |
| A2-014 | baixo | 🟨 | E067 | 🔄 |
| A3-001 | médio | 🟨 | E062 | 🔄 D21 |
| A3-003 | médio | 🟨 | E033 | 🔄 |
| A3-005 | médio | ⛔ | E100 | 🔄 D29 |
| A3-006 | médio | ⚠️ | E004 | ⚠️ |
| A3-007 | médio | ⚠️ | E083 | ⚠️ |
| A3-008 | médio | ⚠️ | E004 | ⚠️ |
| A3-011 | baixo | ⚠️ | E083 | ⚠️ |
| A3-012 | baixo | ⚠️ | E083 | 🔄 ⚠️ |
| A3-017 | baixo | 🟦 | E174 | 🔄 |
| A4-002 | crítico | ⛔ | E016 | 🔄 D06 |
| A4-003 | alto | 🟨 | E007 | 🔄 |
| A4-004 | médio | 🟨 | E053 |  |
| A4-005 | baixo | 🟦 | E187 | D57 |
| A4-006 | baixo | 🟨 | E038 |  |
| A4-008 | médio | ⛔ | E021 | D10 |
| A4-009 | médio | 🟨 | E025 |  |
| A4-010 | médio | ⬛ | E183 | D53 |
| A4-013 | médio | ⛔ | E100 | 🔄 D29 |
| A4-014 | médio | ⬛ | E187 | D57 |
| A4-015 | médio | ⛔ | E187 | D57 |
| A4-016 | médio | ⛔ | E016 | 🔄 D06 |
| A4-017 | médio | ❌ | E043 | D12 |
| A4-020 | baixo | 🟦 | E011 |  |
| A4-021 | baixo | ❌ | E183 | D53 |
| A4-022 | baixo | ⚠️ | E144 | 🔄 ⚠️ |
| A4-025 | baixo | ⛔ | E187 | D57 |
| A4-029 | baixo | 🟨 | E188 | D58 |
| A4-030 | info | ⚠️ | E143 | ⚠️ |
| A5-002 | médio | ❌ | E081 |  |
| A5-003 | médio | 🟦 | E106 | D30 |
| A5-004 | médio | 🧹 | E182 | D52 |
| A5-007 | baixo | ⬛ | E090 |  |
| A5-008 | baixo | 🟦 | E165 | D45 |
| A5-009 | baixo | ⛔ | E189 | D59 |
| A5-011 | médio | ⛔ | E065 | D24 |
| A5-012 | médio | ⚠️ | E056 | ⚠️ D18 |
| A5-013 | médio | ❓ | E134 | D37 |
| A5-016 | baixo | ⬛ | E180 |  |
| A5-017 | baixo | 🟨 | E124 | 🔄 |
| A5-018 | baixo | ❌ | E177 |  |
| A5-021 | baixo | ⚠️ | E189 | ⚠️ D59 |
| A5-027 | médio | ❌ | E154 |  |
| A5-028 | médio | 🟦 | E090 | 🔄 |
| A5-032 | baixo | ❌ | E200 |  |
| BANC-002 | médio | ❌ | E178 |  |
| BANC-004 | médio | 🟦 | E105 | 🔄 |
| BANC-006 | médio | ❓ | E188 | 🔄 D58 |
| BANC-007 | médio | 🟦 | E115 |  |
| BANC-008 | baixo | 🟦 | E188 | D58 |
| BANC-009 | baixo | ⛔ | E187 | D57 |
| BANC-010 | alto | ⛔ | E095 | 🔄 D26 |
| BANC-011 | médio | ⛔ | E103 | D24 |
| BANC-013 | médio | ⛔ | E051 |  |
| BANC-014 | médio | 🟦 | E105 | 🔄 |
| BANC-016 | médio | ❓ | E135 | D38 |
| BANC-017 | baixo | ❓ | E141 | D43 |
| BANC-019 | médio | 🟦 | E086 | 🔄 |
| BANC-020 | médio | 🟦 | E115 |  |
| BANC-021 | alto | ⬛ | E002 → E051 | ↩️ fechado em `7617e1d7` (#965) |
| BANC-023 | médio | ⛔ | E183 | 🔄 D53 |
| BANC-025 | médio | ⛔ | E063 | ⚠️ D22 |
| BANC-027 | alto | ❓ | E127 | 🔄 D31 |
| BANC-028 | crítico | 🟨 | E015 | 🔄 D05 |
| BANC-030 | médio | ⛔ | E144 |  |
| BANC-032 | médio | ⛔ | E149 |  |
| BANC-034 | baixo | ❌ | E136 | 🔄 D39 |
| BANC-037 | médio | 🟦 | E104 |  |
| BANC-039 | baixo | ❌ | E147 |  |
| BANC-041 | baixo | ❌ | E171 | D51 |
| BANC-061 | baixo | 🟨 | E192 |  |
| BANC-062 | médio | 🟨 | E168 | D48 |
| BANC-064 | médio | 🟨 | E105 | 🔄 |
| BANC-065 | médio | ❌ | E136 | D39 |
| BANC-066 | baixo | ⛔ | E144 |  |
| BANC-067 | baixo | ❌ | E147 |  |
| BANC-068 | baixo | ❌ | E147 |  |
| BANC-071 | médio | ❌ | E105 |  |
| BANC-074 | baixo | ⬛ | E144 |  |
| BANC-077 | médio | ❌ | E183 | D53 |
| BANC-078 | médio | ⬛ | E183 | D53 |
| BANC-080 | médio | ❌ | E148 |  |
| BANC-081 | médio | ⬛ | E105 |  |
| BANC-083 | alto | 🟦 | E026 | 🔄 |
| BANC-088 | médio | 🟦 | E153 |  |
| BANC-089 | baixo | ❌ | E136 | D39 |
| BANC-090 | médio | 🟦 | E159 | 🔄 |
| BANC-091 | médio | ⬛ | E037 |  |
| BANC-093 | médio | ⬛ | E187 | D57 |
| BANC-094 | médio | 🟦 | E106 | D30 |
| BANC-096 | baixo | ❌ | E183 | D53 |
| BANC-097 | médio | 🟨 | E194 | 🔄 D60 |
| BANC-098 | baixo | 🟨 | E027 | 🔄 |
| BANC-102 | baixo | ❌ | E049 | 🔄 |
| BANC-103 | baixo | ❌ | E049 |  |
| BANC-108 | baixo | ⬛ | E188 | D58 |
| BANC-111 | baixo | 🟦 | E188 | D58 |
| BANC-112 | alto | 🟦 | E081 | 🔄 |
| BANC-114 | baixo | ❌ | E105 |  |
| BANC-115 | médio | ⛔ | E185 | 🔄 D55 |
| BANC-117 | médio | 🟦 | E058 |  |
| BANC-118 | baixo | 🟨 | E144 |  |
| BANC-121 | médio | 🟨 | E027 |  |
| BANC-122 | médio | ⚠️ | E004 | 🔄 ⚠️ |
| BANC-123 | médio | 🟦 | E050 |  |
| BANC-127 | médio | 🟦 | E081 | 🔄 |
| BANC-128 | médio | ⛔ | E043 | D12 |
| BANC-129 | baixo | 🟨 | E183 | D53 |
| BANC-134 | baixo | ⛔ | E060 | D19 |
| BANC-137 | médio | ⛔ | E133 | D36 |
| BANC-138 | alto | ⛔ | E054 | D16 |
| BANC-139 | baixo | 🟦 | E053 |  |
| BANC-141 | baixo | 🟨 | E027 |  |
| BANC-147 | baixo | ❌ | E144 |  |
| BANC-148 | baixo | ❌ | E195 |  |
| BANC-152 | médio | ❌ | E188 | 🔄 D58 |
| BANC-156 | médio | 🟦 | E045 | 🔄 D14 |
| BANC-159 | médio | 🟦 | E116 | 🔄 |
| BANC-161 | baixo | 🟦 | E098 | D27 |
| BANC-162 | baixo | ❌ | E197 |  |
| BANC-163 | baixo | ❓ | E168 | D48 |
| BANC-165 | médio | 🟦 | E106 | D30 |
| BANC-166 | médio | ⛔ | E147 |  |
| BANC-167 | baixo | ❌ | E147 |  |
| BANC-170 | baixo | 🟦 | E009 | 🔄 |
| BANC-171 | baixo | ⛔ | E188 | D58 |
| BANC-172 | baixo | ⛔ | E188 | D58 |
| BANC-174 | baixo | ❌ | E197 |  |
| BANC-176 | médio | 🟦 | E188 | 🔄 D58 |
| BANC-177 | baixo | ❌ | E195 | 🔄 |
| BANC-178 | baixo | 🟨 | E086 |  |
| EDGE-001 | médio | ❌ | E150 |  |
| EDGE-002 | alto | ❓ | E164 | 🔄 D44 |
| EDGE-004 | médio | ⛔ | E193 | 🔄 |
| EDGE-005 | baixo | 🟦 | E191 | 🔄 |
| EDGE-006 | baixo | ⚠️ | E057 | ⚠️ D19 |
| EDGE-008 | alto | 🟦 | E048 |  |
| EDGE-009 | médio | 🟦 | E048 |  |
| EDGE-010 | médio | 🟦 | E139 | D42 |
| EDGE-013 | médio | 🟦 | E064 | D23 |
| EDGE-014 | baixo | ⬛ | E174 |  |
| EDGE-016 | médio | 🟨 | E133 | 🔄 D36 |
| EDGE-017 | alto | ⛔ | E062 | D21 |
| EDGE-018 | médio | ⚠️ | E062 | ⚠️ D21 |
| EDGE-019 | médio | ⛔ | E120 |  |
| EDGE-021 | baixo | 🟨 | E071 | 🔄 |
| EDGE-022 | médio | ❌ | E057 | D19 |
| EDGE-023 | alto | ⛔ | E112 |  |
| EDGE-024 | alto | ⛔ | E063 | 🔄 D22 |
| EDGE-025 | alto | ❓ | E056 | 🔄 D18 |
| EDGE-026 | médio | ❌ | E151 | 🔄 |
| EDGE-031 | alto | ⛔ | E052 | D16 |
| EDGE-034 | médio | 🟨 | E032 | 🔄 |
| EDGE-035 | médio | 🟨 | E032 | 🔄 |
| EDGE-037 | baixo | 🟨 | E009 |  |
| EDGE-040 | médio | 🟦 | E087 | 🔄 |
| EDGE-044 | médio | ⛔ | E018 | 🔄 D08 |
| EDGE-045 | baixo | ❌ | E192 | 🔄 |
| EDGE-046 | médio | 🟦 | E018 | D08 |
| EDGE-047 | baixo | 🟨 | E192 | 🔄 |
| EDGE-053 | alto | 🟨 | E002 → E025 | ↩️ fechado em `4f82ce06` (#964) |
| EDGE-060 | médio | ⛔ | E133 | D36 |
| EDGE-065 | médio | 🟨 | E028 |  |
| EDGE-066 | baixo | ⬛ | E150 | 🔄 |
| EDGE-069 | baixo | ⬛ | E150 |  |
| EDGE-070 | baixo | ⬛ | E150 |  |
| EDGE-071 | baixo | ❌ | E150 | 🔄 |
| EDGE-072 | baixo | ❌ | E151 | 🔄 |
| EDGE-073 | médio | ⬛ | E117 |  |
| EDGE-074 | baixo | 🟦 | E032 |  |
| EDGE-077 | médio | 🟦 | E174 | 🔄 |
| EDGE-079 | médio | 🟨 | E033 | 🔄 |
| EDGE-082 | baixo | ⬛ | E174 |  |
| EDGE-083 | médio | ❓ | E165 | D45 |
| EDGE-086 | alto | ⛔ | E019 | D08 |
| EDGE-087 | alto | 🟦 | E018 | 🔄 D08 |
| EDGE-103 | alto | ⛔ | E060 | 🔄 ⚠️ D19 |
| EDGE-104 | alto | ⚠️ | E057 | ⚠️ D19 |
| EDGE-106 | baixo | ⛔ | E099 | D28 |
| EDGE-107 | médio | ⬛ | E011 | 🔄 |
| EDGE-114 | baixo | 🟨 | E026 | 🔄 |
| EDGE-115 | médio | ⛔ | E062 | D21 |
| EDGE-120 | médio | ⛔ | E061 | D20 |
| EDGE-121 | médio | ⚠️ | E083 | 🔄 ⚠️ |
| EDGE-123 | médio | ❌ | E010 |  |
| EDGE-127 | alto | 🟦 | E140 | D42 |
| EDGE-128 | alto | ❌ | E055 | D17 |
| EDGE-130 | médio | 🟦 | E164 | D44 |
| EDGE-131 | médio | 🟦 | E112 |  |
| EDGE-132 | baixo | ❌ | E165 | D45 |
| EDGE-134 | médio | 🟨 | E034 | 🔄 |
| EDGE-135 | médio | ⚠️ | E121 | 🔄 ⚠️ |
| EDGE-136 | médio | ⛔ | E063 | D22 |
| EDGE-137 | médio | ❌ | E150 |  |
| EDGE-139 | médio | ❌ | E123 |  |
| EDGE-140 | baixo | ❌ | E123 |  |
| EDGE-143 | baixo | ⛔ | E101 | D19 |
| EDGE-144 | baixo | ⬛ | E174 |  |
| EDGE-145 | médio | 🟨 | E051 | 🔄 |
| EDGE-148 | baixo | 🟦 | E097 | D24 |
| EDGE-154 | médio | 🟦 | E097 | D24 |
| EDGE-156 | alto | 🟦 | E053 |  |
| EDGE-157 | médio | ⚠️ | E083 | ⚠️ |
| EDGE-158 | médio | ❌ | E109 |  |
| EDGE-159 | alto | ❓ | E057 | D19 |
| EDGE-161 | baixo | ⛔ | E063 | 🔄 D22 |
| EDGE-163 | médio | ❌ | E087 |  |
| EDGE-164 | alto | 🟨 | E002 → E009 | ↩️ fechado em `667b175e` (#954) |
| EDGE-165 | médio | 🟨 | E009 | 🔄 |
| EDGE-166 | médio | 🟦 | E115 |  |
| EDGE-167 | médio | 🟦 | E049 |  |
| EDGE-168 | baixo | ❌ | E116 | 🔄 |
| EDGE-171 | médio | 🟦 | E019 | D08 |
| EDGE-173 | médio | ⛔ | E140 | D42 |
| EDGE-186 | médio | ❌ | E151 |  |
| EDGE-189 | baixo | 🟨 | E071 | 🔄 |
| EDGE-190 | alto | 🟨 | E025 | 🔄 |
| FNC-001 | médio | 🟨 | E081 | 🔄 |
| FNC-002 | alto | 🟨 | E015 | 🔄 D05 |
| FNC-003 | baixo | 🟨 | E008 |  |
| FNC-004 | baixo | 🟨 | E176 |  |
| FNC-005 | alto | 🟨 | E007 | 🔄 |
| FNC-006 | médio | 🟨 | E071 | 🔄 |
| FNC-007 | baixo | 🧹 | E182 | 🔄 D52 |
| FNC-008 | médio | 🟨 | E136 | D39 |
| FNC-009 | médio | 🟨 | E072 | 🔄 |
| FNC-010 | médio | 🟦 | E072 |  |
| FNC-011 | baixo | ⚠️ | E005 | 🔄 ⚠️ |
| FNC-012 | médio | 🟨 | E002 → E118 | ↩️ fechado em `b7082bd9` (#979) |
| FNC-013 | baixo | 🟨 | E009 |  |
| FNC-014 | médio | ⚠️ | E128 | ⚠️ D28 |
| FNC-015 | médio | ⚠️ | E078 | ⚠️ |
| FNC-016 | médio | 🟨 | E002 → E031 | ↩️ fechado em `667b175e` (#954) |
| FNC-017 | médio | 🟨 | E002 → E031 | ↩️ fechado em `667b175e` (#954) |
| FNC-018 | baixo | 🟨 | E031 | 🔄 |
| FNC-019 | baixo | 🟨 | E031 |  |
| FNC-020 | médio | 🟨 | E136 | D39 |
| FNC-021 | baixo | 🟨 | E192 | 🔄 |
| FNC-022 | médio | 🟨 | E002 → E078 | ↩️ fechado em `439eb56f` (#973) |
| FNC-023 | baixo | 🟨 | E126 |  |
| FNC-025 | médio | ❌ | E002 → E078 | ↩️ fechado em `33d218eb` |
| FNC-026 | baixo | 🟨 | E009 |  |
| FNC-027 | baixo | 🟨 | E029 |  |
| FNC-028 | alto | 🟨 | E008 |  |
| FNC-029 | alto | 🟨 | E024 | 🔄 |
| FNC-030 | médio | 🟨 | E024 |  |
| FNC-031 | médio | 🟨 | E073 | 🔄 |
| FNC-032 | baixo | ❓ | E064 | D23 |
| FNC-033 | baixo | 🟨 | E179 |  |
| FNC-034 | médio | ❌ | E177 | 🔄 |
| FNC-035 | médio | 🟨 | E074 |  |
| FNC-036 | baixo | 🟦 | E076 | 🔄 |
| FNC-037 | baixo | 🟨 | E071 | 🔄 |
| FNC-039 | médio | 🟨 | E131 | D34 |
| FNC-040 | médio | 🟨 | E017 | D07 |
| FNC-041 | baixo | ⚠️ | E059 | ⚠️ |
| FNC-042 | baixo | 🟨 | E160 |  |
| FNC-043 | baixo | ⬛ | E181 |  |
| FRON-010 | médio | 🟨 | E002 → E041 | ↩️ fechado em `8fe7d0d6` (#974) |
| FRON-012 | médio | 🟦 | E075 | 🔄 |
| FRON-016 | médio | 🟦 | E002 → E123 | ↩️ fechado em `d527d6fb` (#978) |
| FRON-017 | baixo | ❓ | E166 | D46 |
| FRON-018 | baixo | 🟦 | E123 |  |
| FRON-020 | médio | 🟦 | E075 |  |
| FRON-023 | médio | 🟦 | E076 | 🔄 |
| FRON-024 | baixo | 🟨 | E076 | 🔄 |
| FRON-026 | baixo | 🟦 | E076 | 🔄 |
| FRON-030 | baixo | 🟦 | E070 |  |
| FRON-032 | médio | 🟦 | E077 | 🔄 |
| FRON-033 | baixo | ⬛ | E077 |  |
| FRON-035 | baixo | ❌ | E038 | 🔄 |
| FRON-036 | baixo | ❌ | E179 | 🔄 |
| FRON-037 | médio | 🟨 | E038 |  |
| FRON-038 | médio | 🟨 | E002 → E156 | ↩️ fechado em `b7082bd9` (#979) |
| FRON-039 | baixo | 🟨 | E156 |  |
| FRON-041 | baixo | ⬛ | E160 |  |
| FRON-042 | baixo | 🟦 | E160 |  |
| FRON-043 | baixo | ⬛ | E160 |  |
| FRON-044 | baixo | ⬛ | E160 |  |
| FRON-045 | baixo | ⬛ | E160 |  |
| FRON-051 | baixo | ❌ | E158 | 🔄 |
| FRON-053 | baixo | ❌ | E157 |  |
| FRON-054 | baixo | ⬛ | E157 |  |
| FRON-056 | médio | ⬛ | E125 | 🔄 |
| FRON-057 | baixo | ⬛ | E124 |  |
| FRON-058 | médio | ❌ | E158 |  |
| FRON-060 | baixo | ❌ | E158 | 🔄 |
| FRON-063 | médio | 🟨 | E124 |  |
| FRON-064 | baixo | ⬛ | E125 |  |
| FRON-065 | baixo | ⬛ | E156 |  |
| FRON-066 | baixo | ⬛ | E156 |  |
| FRON-067 | médio | ⬛ | E146 |  |
| FRON-068 | baixo | ⬛ | E146 |  |
| FRON-069 | baixo | ⛔ | E146 | 🔄 |
| FRON-070 | baixo | ⬛ | E146 |  |
| FRON-071 | médio | ❓ | E166 | D46 |
| FRON-072 | médio | 🟨 | E041 | 🔄 |
| FRON-073 | médio | 🟦 | E157 |  |
| FRON-074 | baixo | ❓ | E196 | D61 |
| FRON-075 | médio | ❌ | E157 |  |
| FRON-076 | médio | 🟨 | E156 | 🔄 |
| FRON-078 | médio | ⬛ | E117 |  |
| FRON-079 | baixo | 🟦 | E117 | 🔄 |
| FRON-081 | baixo | ⬛ | E145 |  |
| FRON-083 | baixo | ⛔ | E145 |  |
| FRON-084 | baixo | ⬛ | E146 | 🔄 |
| FRON-087 | baixo | 🟦 | E181 | 🔄 |
| FRON-090 | médio | ❌ | E093 |  |
| FRON-091 | baixo | 🟨 | E124 | 🔄 |
| FRON-092 | médio | 🟨 | E124 |  |
| FRON-096 | baixo | 🟦 | E124 |  |
| FRON-097 | baixo | ⬛ | E124 |  |
| FRON-098 | baixo | ⬛ | E124 | 🔄 |
| FRON-099 | baixo | ❌ | E124 | 🔄 |
| FRON-102 | médio | ⬛ | E125 |  |
| FRON-103 | baixo | ❓ | E166 | 🔄 D46 |
| FRON-104 | médio | ❌ | E179 |  |
| FRON-105 | baixo | ❌ | E179 |  |
| FRON-109 | baixo | 🟦 | E076 |  |
| FRON-128 | médio | ❌ | E178 |  |
| FRON-129 | baixo | ⬛ | E175 |  |
| FRON-141 | baixo | 🟦 | E077 |  |
| FRON-145 | baixo | ⬛ | E160 | 🔄 |
| FRON-147 | médio | ⬛ | E179 |  |
| FRON-148 | médio | 🟨 | E179 |  |
| FRON-154 | baixo | ⚠️ | E092 | ⚠️ |
| FRON-160 | médio | 🟨 | E031 | 🔄 |
| FRON-161 | médio | 🟨 | E067 |  |
| FRON-164 | médio | 🟦 | E070 |  |
| FRON-167 | médio | 🟨 | E041 |  |
| FRON-170 | baixo | 🟦 | E125 | 🔄 |
| FRON-174 | baixo | ❓ | E169 | D49 |
| FRON-176 | médio | 🟦 | E002 → E075 | ↩️ fechado em `5cd128eb` (#983) |
| FRON-183 | médio | 🟦 | E137 | D40 |
| FRON-184 | médio | ⬛ | E169 | D49 |
| FRON-185 | médio | 🟦 | E122 |  |
| FRON-187 | médio | 🟦 | E169 | 🔄 D49 |
| FRON-189 | médio | ❌ | E077 | 🔄 |
| FRON-190 | médio | ❌ | E077 |  |
| FRON-191 | médio | ❌ | E077 |  |
| FRON-192 | médio | 🟦 | E077 | 🔄 |
| FRON-193 | médio | 🟦 | E077 | 🔄 |
| FRON-194 | médio | ❌ | E077 |  |
| FRON-195 | baixo | 🟦 | E077 |  |
| FRON-198 | médio | ❌ | E077 | 🔄 |
| FRON-199 | baixo | 🟨 | E031 |  |
| FRON-204 | médio | 🟦 | E077 | 🔄 |
| FRON-205 | baixo | ❓ | E133 | 🔄 D36 |
| FRON-206 | médio | ❌ | E077 | 🔄 |
| FRON-207 | baixo | 🟦 | E077 |  |
| FRON-208 | baixo | ❓ | E139 | 🔄 D42 |
| FRON-209 | baixo | 🟦 | E077 | 🔄 |
| FRON-210 | baixo | 🟦 | E077 |  |
| FRON-213 | médio | 🟦 | E156 | 🔄 |
| FRON-217 | médio | 🟨 | E157 |  |
| FRON-218 | baixo | ❌ | E158 |  |
| FRON-219 | baixo | 🟨 | E160 |  |
| FRON-220 | baixo | ❌ | E160 |  |
| FRON-221 | baixo | ❌ | E160 |  |
| FRON-222 | médio | ❌ | E077 | 🔄 |
| FRON-224 | baixo | ❌ | E158 |  |
| FRON-225 | baixo | ❌ | E157 |  |
| FRON-226 | baixo | ❌ | E156 | 🔄 |
| FRON-227 | baixo | ❌ | E156 |  |
| FRON-228 | baixo | ❌ | E160 |  |
| FRON-229 | baixo | 🟦 | E157 | 🔄 |
| FRON-230 | baixo | ⬛ | E160 |  |
| FRON-232 | baixo | ❌ | E070 | 🔄 |
| FRON-233 | baixo | ⬛ | E179 |  |
| FRON-234 | baixo | ❌ | E158 |  |
| FRON-236 | baixo | ❌ | E158 |  |
| FRON-237 | baixo | ⚠️ | E092 | ⚠️ |
| FRON-238 | médio | ❌ | E157 |  |
| FRON-239 | médio | ❌ | E093 |  |
| FRON-262 | baixo | 🟨 | E121 |  |
| FRON-263 | médio | 🟦 | E045 | 🔄 D14 |
| FRON-264 | baixo | ❌ | E045 | 🔄 D14 |
| FRON-267 | baixo | 🟨 | E041 |  |
| FRON-268 | baixo | ⬛ | E195 | 🔄 |
| FRON-269 | baixo | 🟨 | E195 |  |
| FRON-273 | baixo | 🟨 | E041 |  |
| FRON-274 | médio | ❌ | E120 |  |
| FRON-276 | baixo | 🟨 | E194 | 🔄 D60 |
| FRON-277 | baixo | 🟨 | E041 |  |
| FRON-280 | baixo | ❓ | E166 | D46 |
| FRON-281 | médio | 🟦 | E169 | 🔄 D49 |
| FRON-282 | médio | ❌ | E154 |  |
| FRON-288 | médio | ⚠️ | E092 | 🔄 ⚠️ |
| FRON-289 | baixo | ⚠️ | E092 | ⚠️ |
| FRON-290 | baixo | ⚠️ | E092 | ⚠️ |
| FRON-291 | médio | ❌ | E093 |  |
| FRON-292 | baixo | ⬛ | E175 |  |
| FRON-294 | médio | 🟦 | E154 |  |
| FRON-303 | baixo | ⬛ | E077 |  |
| FRON-315 | médio | 🟦 | E123 | 🔄 |
| FRON-318 | médio | ⬛ | E125 | 🔄 |
| FRON-327 | médio | ❌ | E041 | 🔄 |
| FRON-329 | baixo | 🟨 | E193 |  |
| FRON-331 | baixo | 🟨 | E035 |  |
| FRON-333 | baixo | 🟦 | E041 |  |
| FRON-336 | baixo | 🟨 | E035 |  |
| IA_I-001 | médio | ⛔ | E101 | 🔄 D19 |
| IA_I-002 | médio | 🟨 | E002 → E099 | ↩️ fechado em `4f82ce06` (#964) |
| IA_I-007 | baixo | ❌ | E172 | D49 |
| IA_I-017 | baixo | ❓ | E044 | D13 |
| IA_I-018 | alto | 🟦 | E059 |  |
| IA_I-019 | baixo | ⛔ | E099 | D28 |
| IA_I-023 | crítico | 🟨 | E015 | 🔄 D05 |
| IA_I-026 | baixo | ❌ | E099 | 🔄 D28 |
| IA_I-028 | alto | ⛔ | E058 |  |
| IA_I-029 | baixo | ⛔ | E058 |  |
| IA_I-032 | médio | ⛔ | E060 | D19 |
| IA_I-038 | baixo | ⬛ | E172 | D49 |
| IA_I-041 | médio | 🟨 | E153 |  |
| IA_I-042 | baixo | 🟦 | E044 | D13 |
| IA_I-043 | médio | 🟨 | E041 |  |
| IA_I-046 | médio | ❌ | E162 | D28 |
| IA_I-048 | alto | ⛔ | E162 | D28 |
| IA_I-049 | médio | 🟦 | E153 |  |
| IA_I-050 | médio | ❌ | E162 | D28 |
| IA_I-051 | médio | ❌ | E153 |  |
| IA_I-052 | médio | ❌ | E162 | D28 |
| IA_I-053 | médio | ❌ | E162 | D28 |
| IA_I-054 | médio | ❌ | E153 |  |
| IA_I-055 | médio | ⬛ | E153 |  |
| IA_I-056 | alto | ⛔ | E055 | D17 |
| IA_I-057 | alto | ⛔ | E111 |  |
| IA_I-058 | médio | ⚠️ | E059 | 🔄 ⚠️ |
| IA_I-059 | alto | ⚠️ | E083 | ⚠️ |
| IA_I-061 | alto | ⚠️ | E059 | ⚠️ |
| IA_I-062 | médio | 🟦 | E137 | D40 |
| IA_I-064 | médio | ❓ | E137 | D40 |
| IA_I-065 | baixo | 🟨 | E137 | 🔄 D40 |
| IA_I-066 | médio | ⛔ | E048 |  |
| IA_I-067 | baixo | 🟨 | E035 |  |
| IA_I-068 | médio | 🟨 | E159 | 🔄 |
| IA_I-069 | baixo | 🟨 | E172 | D49 |
| IA_I-070 | baixo | ❓ | E172 | D49 |
| IA_I-071 | baixo | ❓ | E139 | 🔄 D42 |
| IA_I-073 | médio | ❓ | E194 | D60 |
| IA_I-075 | médio | 🟦 | E044 | D13 |
| IA_I-081 | baixo | 🟦 | E172 | 🔄 D49 |
| IA_I-085 | médio | 🟨 | E036 |  |
| IA_I-087 | baixo | 🟦 | E036 | 🔄 |
| IA_I-088 | médio | 🟨 | E036 |  |
| IA_I-089 | alto | 🟦 | E108 |  |
| IA_I-090 | alto | 🟦 | E108 |  |
| IA_I-092 | médio | 🟦 | E108 |  |
| IA_I-093 | médio | 🟨 | E044 | D13 |
| IA_I-094 | baixo | 🟦 | E044 | D13 |
| IA_I-095 | baixo | ⬛ | E172 | D49 |
| IA_I-097 | médio | 🟦 | E035 |  |
| IA_I-098 | alto | ⛔ | E061 | ⚠️ D20 |
| IA_I-099 | baixo | 🟨 | E073 |  |
| IA_I-103 | baixo | ⛔ | E098 | D27 |
| IA_I-105 | médio | ❌ | E152 |  |
| IA_I-106 | baixo | ⬛ | E174 |  |
| IA_I-107 | alto | 🟨 | E002 → E099 | ↩️ fechado em `4f82ce06` (#964) |
| IA_I-108 | alto | ❌ | E099 | D28 |
| IA_I-109 | alto | 🟨 | E002 → E073 | ↩️ fechado em `667b175e` (#954) |
| IA_I-110 | alto | ⛔ | E128 | D28 |
| IA_I-111 | baixo | 🟨 | E193 |  |
| IA_I-112 | médio | 🟨 | E031 |  |
| IA_I-115 | médio | 🟨 | E041 |  |
| IA_I-118 | médio | 🟨 | E073 |  |
| IA_I-122 | baixo | 🟨 | E073 | 🔄 |
| IA_I-124 | médio | ⚠️ | E059 | ⚠️ |
| IA_I-130 | médio | 🟨 | E036 |  |
| IA_I-131 | médio | 🟦 | E108 |  |
| IA_I-133 | médio | 🟦 | E108 |  |
| IA_I-135 | médio | 🟦 | E108 |  |
| IA_I-137 | médio | ⛔ | E111 |  |
| IA_I-140 | médio | 🟨 | E037 |  |
| IA_I-145 | médio | 🟨 | E037 | 🔄 |
| IA_I-150 | baixo | ⬛ | E051 |  |
| IA_I-151 | baixo | ⬛ | E051 |  |
| IA_I-152 | baixo | ⬛ | E051 |  |
| IA_I-153 | baixo | ⬛ | E051 |  |
| IA_I-154 | baixo | ⬛ | E051 |  |
| INFR-003 | alto | ⚠️ | E003 | ⚠️ D01 |
| INFR-009 | baixo | ❌ | E180 | 🔄 |
| INFR-011 | baixo | ❌ | E193 |  |
| INFR-012 | médio | ❌ | E193 |  |
| INFR-013 | baixo | ❌ | E193 |  |
| INFR-014 | baixo | ❌ | E191 |  |
| INFR-018 | médio | 🟦 | E091 |  |
| INFR-019 | alto | ⛔ | E097 | D24 |
| INFR-020 | médio | ⛔ | E097 | D24 |
| INFR-021 | médio | ❌ | E103 | D24 |
| INFR-022 | baixo | 🟦 | E104 | 🔄 |
| INFR-024 | médio | 🟦 | E082 | 🔄 |
| INFR-025 | baixo | ❌ | E195 |  |
| INFR-026 | baixo | ❌ | E195 |  |
| INFR-029 | médio | 🟦 | E090 | 🔄 |
| INFR-032 | médio | ❌ | E152 |  |
| INFR-033 | crítico | ❌ | E002 → E071 | ↩️ fechado em `667b175e` (#954) |
| INFR-035 | baixo | ⬛ | E090 |  |
| INFR-036 | médio | 🟨 | E176 |  |
| INFR-037 | baixo | ⬛ | E195 |  |
| INFR-039 | alto | ⚠️ | E005 | 🔄 ⚠️ |
| INFR-040 | alto | ❌ | E002 → E191 | ↩️ fechado em `667b175e` (#954) |
| INFR-041 | crítico | ⚠️ | E012 | ⚠️ D02 |
| INFR-042 | alto | ⚠️ | E012 | 🔄 ⚠️ D02 |
| INFR-044 | baixo | ⚠️ | E005 | ⚠️ |
| INFR-047 | médio | ❌ | E084 |  |
| INFR-048 | alto | ⛔ | E100 | D29 |
| INFR-049 | alto | ⛔ | E163 | D29 |
| INFR-050 | baixo | 🟨 | E194 | D60 |
| INFR-051 | médio | ❌ | E163 | D29 |
| INFR-053 | baixo | 🟨 | E194 | D60 |
| INFR-055 | médio | ⬛ | E088 |  |
| INFR-058 | médio | 🟦 | E086 |  |
| INFR-059 | médio | 🟨 | E089 | 🔄 |
| INFR-061 | baixo | ❌ | E180 |  |
| INFR-062 | baixo | ⬛ | E185 | 🔄 D55 |
| INFR-063 | baixo | 🟦 | E089 |  |
| INFR-067 | médio | ⬛ | E195 | 🔄 |
| INFR-070 | baixo | ❌ | E195 | 🔄 |
| INFR-073 | baixo | ⬛ | E195 |  |
| INFR-074 | alto | 🟦 | E002 → E087 | ↩️ fechado em `4f82ce06` (#964) |
| INFR-075 | médio | 🟦 | E045 | 🔄 D14 |
| INFR-076 | alto | ⛔ | E098 | D27 |
| INFR-077 | médio | ⛔ | E098 | D27 |
| INFR-078 | baixo | ⛔ | E184 | D54 |
| INFR-079 | baixo | ⬛ | E184 | D54 |
| INFR-080 | baixo | ❌ | E184 | D54 |
| INFR-081 | alto | ❌ | E002 → E094 | ↩️ fechado em `92f7e432` (#953) |
| INFR-082 | baixo | ❌ | E194 | D60 |
| INFR-083 | baixo | ❌ | E193 |  |
| INFR-084 | baixo | ❌ | E193 |  |
| INFR-085 | baixo | ❌ | E193 |  |
| INFR-086 | baixo | ❌ | E193 |  |
| INFR-087 | baixo | ❌ | E193 | 🔄 |
| INFR-089 | médio | ⚠️ | E198 | ⚠️ |
| INFR-090 | médio | 🟨 | E029 |  |
| INFR-092 | médio | ❌ | E161 | 🔄 D27 |
| INFR-093 | baixo | ⬛ | E174 |  |
| INFR-094 | baixo | ❌ | E002 → E193 | ↩️ fechado em `667b175e` (#954) |
| INFR-095 | baixo | ❌ | E193 | 🔄 |
| INFR-096 | baixo | 🟨 | E191 | 🔄 |
| INFR-097 | alto | 🟦 | E080 |  |
| INFR-098 | crítico | ⛔ | E096 | D25 |
| INFR-099 | crítico | ⛔ | E094 | 🔄 D25 |
| INFR-101 | médio | ⛔ | E102 | D25 |
| INFR-102 | médio | ❌ | E102 | D25 |
| INFR-103 | médio | ❌ | E102 | D25 |
| INFR-104 | baixo | ⛔ | E094 | D25 |
| INFR-105 | médio | ⛔ | E094 | D25 |
| INFR-106 | médio | ❓ | E094 | 🔄 D25 |
| INFR-107 | médio | ❌ | E094 | D25 |
| INFR-108 | baixo | ⛔ | E094 | D25 |
| INFR-109 | médio | 🟦 | E145 | 🔄 |
| INFR-110 | médio | ❌ | E087 | 🔄 |
| INFR-111 | médio | ❌ | E145 |  |
| INFR-112 | médio | ⛔ | E161 | D27 |
| INFR-114 | baixo | ❌ | E116 |  |
| INFR-116 | baixo | ⛔ | E184 | D54 |
| INFR-117 | médio | 🟦 | E091 |  |
| INFR-118 | médio | 🟦 | E049 |  |
| INFR-120 | baixo | ⬛ | E177 | 🔄 |
| INFR-121 | médio | 🟦 | E109 | 🔄 |
| INFR-122 | baixo | ❌ | E080 |  |
| INFR-132 | baixo | 🟨 | E194 | D60 |
| INFR-133 | médio | ❌ | E152 |  |
| INFR-135 | médio | ❌ | E093 | 🔄 |
| INFR-138 | médio | ❌ | E082 | 🔄 |
| INFR-139 | alto | ❓ | E196 | D61 |
| INFR-141 | médio | ⬛ | E199 |  |
| INFR-143 | baixo | ⬛ | E175 |  |
| INFR-144 | baixo | ❌ | E175 | 🔄 |
| INFR-145 | médio | ❌ | E175 |  |
| INFR-147 | baixo | ⬛ | E192 | 🔄 |
| INFR-148 | baixo | ❌ | E192 |  |
| INFR-150 | médio | ⚠️ | E097 | ⚠️ D24 |
| INFR-151 | alto | 🟦 | E049 |  |
| INFR-152 | médio | 🟦 | E049 |  |
| INFR-153 | médio | ❌ | E049 | 🔄 |
| INFR-154 | médio | 🟨 | E017 | 🔄 D07 |
| INFR-156 | médio | 🟦 | E116 | 🔄 |
| INFR-158 | baixo | 🟦 | E195 | 🔄 |
| INFR-159 | médio | 🟦 | E115 |  |
| INFR-160 | médio | 🟦 | E086 | 🔄 |
| INFR-161 | baixo | ⬛ | E193 |  |
| INFR-162 | baixo | 🟦 | E089 | 🔄 |
| INFR-163 | baixo | ⬛ | E176 | 🔄 |
| INFR-164 | alto | ⛔ | E017 | D07 |
| INFR-165 | médio | ⛔ | E012 | D02 |
| INFR-166 | médio | ⛔ | E091 |  |
| INFR-172 | baixo | 🟨 | E193 |  |
| INFR-174 | baixo | 🟨 | E194 | 🔄 D60 |
| INFR-175 | baixo | 🟨 | E194 | D60 |
| INFR-176 | baixo | 🟨 | E200 | 🔄 |
| INFR-179 | baixo | ❌ | E180 |  |
| INFR-180 | médio | ⚠️ | E004 | ⚠️ |
| INFR-182 | baixo | ❌ | E193 |  |
| INFR-184 | baixo | ❌ | E194 | D60 |
| INFR-185 | baixo | ❌ | E191 | 🔄 |
| INFR-186 | médio | ❌ | E193 |  |
| INFR-189 | baixo | ⬛ | E191 | 🔄 |
| INFR-190 | médio | 🟨 | E191 | 🔄 |
| INFR-193 | baixo | ❌ | E191 | 🔄 |
| INFR-195 | médio | 🟨 | E191 | 🔄 |
| INFR-196 | médio | 🟦 | E049 |  |
| INFR-199 | baixo | 🟨 | E193 |  |
| INFR-200 | baixo | ❌ | E191 | 🔄 |
| INFR-202 | médio | ❌ | E192 | 🔄 |
| INFR-204 | baixo | ❌ | E194 | D60 |
| INFR-205 | baixo | ❌ | E193 |  |
| INFR-207 | baixo | ❌ | E194 | D60 |
| INFR-208 | baixo | ❌ | E194 | D60 |
| INFR-209 | baixo | ⛔ | E184 | D54 |
| INFR-212 | médio | 🟨 | E074 |  |
| INFR-215 | baixo | ⛔ | E185 | 🔄 D55 |
| INFR-217 | baixo | 🟦 | E180 | 🔄 |
| INFR-218 | baixo | ❌ | E194 | D60 |
| INFR-219 | baixo | ❌ | E194 | D60 |
| INFR-220 | baixo | ❌ | E194 | D60 |
| INFR-221 | baixo | ❌ | E195 |  |
| INFR-222 | baixo | ⬛ | E194 | 🔄 D60 |
| INFR-224 | baixo | ❌ | E194 | D60 |
| INFR-227 | baixo | ⬛ | E191 |  |
| INFR-228 | médio | 🟨 | E038 |  |
| INFR-230 | baixo | ❌ | E193 |  |
| INFR-231 | baixo | ❌ | E193 |  |
| INFR-234 | médio | ⬛ | E194 | D60 |
| INFR-235 | alto | ⚠️ | E012 | ⚠️ D02 |
| INFR-236 | baixo | ⬛ | E194 | 🔄 D60 |
| INFR-237 | baixo | ⬛ | E194 | 🔄 D60 |
| INFR-238 | médio | 🟦 | E089 | 🔄 |
| INFR-239 | baixo | ⬛ | E191 | 🔄 |
| INFR-241 | médio | ❌ | E091 | 🔄 |
| INFR-242 | baixo | ⬛ | E180 |  |
| INFR-243 | médio | 🟨 | E002 → E192 | ↩️ fechado em `667b175e` (#954) |
| INFR-244 | baixo | 🟨 | E192 | 🔄 |
| INFR-245 | médio | ⬛ | E184 | D54 |
| INFR-246 | baixo | 🟨 | E191 | 🔄 |
| INFR-247 | baixo | ⬛ | E185 | 🔄 D55 |
| INFR-248 | alto | 🟦 | E056 | 🔄 D18 |
| INFR-249 | médio | ❌ | E002 → E191 | ↩️ fechado em `667b175e` (#954) |
| INFR-250 | baixo | ⬛ | E002 → E191 | ↩️ fechado em `667b175e` (#954) |
| INFR-251 | baixo | ⛔ | E002 → E191 | ↩️ fechado em `667b175e` (#954) |
| INFR-252 | alto | ❌ | E161 | 🔄 D27 |
| INFR-253 | médio | 🟨 | E017 | 🔄 D07 |
| INFR-254 | médio | ❌ | E086 |  |
| INFR-257 | médio | 🟦 | E080 |  |
| INFR-261 | baixo | 🟨 | E086 |  |
| INFR-262 | baixo | 🟨 | E086 |  |
| INFR-263 | baixo | 🟨 | E086 |  |
| INFR-271 | baixo | ❌ | E177 |  |
| INFR-273 | médio | ❌ | E145 |  |
| INFR-276 | baixo | ⛔ | E185 | D55 |
| INFR-281 | médio | ⚠️ | E004 | ⚠️ |
| INFR-282 | médio | ❌ | E094 | 🔄 D25 |
| INFR-283 | médio | ⛔ | E098 | D27 |
| INFR-284 | baixo | ⛔ | E098 | D27 |
| INFR-286 | alto | 🟦 | E109 | 🔄 |
| INFR-289 | baixo | ⛔ | E184 | D54 |
| INFR-291 | baixo | ⛔ | E091 |  |
| INFR-292 | baixo | ⬛ | E195 | 🔄 |
| INFR-295 | médio | ❌ | E074 |  |
| INFR-296 | médio | ⛔ | E163 | D29 |
| INFR-297 | baixo | ⬛ | E154 |  |
| INFR-298 | médio | ⛔ | E163 | D29 |
| INFR-299 | alto | ❌ | E002 → E154 | ↩️ fechado em `667b175e` (#954) |
| INFR-300 | médio | ⛔ | E163 | D29 |
| INFR-301 | baixo | ⬛ | E154 |  |
| INFR-302 | baixo | ⬛ | E154 |  |
| INFR-303 | baixo | ⬛ | E154 |  |
| INFR-304 | baixo | ⬛ | E154 |  |
| MARK-001 | crítico | 🟨 | E002 → E064 | ↩️ fechado em `667b175e` (#954) |
| MARK-003 | alto | ❓ | E064 | D23 |
| MARK-004 | médio | 🟨 | E064 | D23 |
| MARK-005 | baixo | 🟦 | E064 | 🔄 D23 |
| MARK-008 | médio | 🟦 | E064 | 🔄 D23 |
| MARK-020 | baixo | ❌ | E053 | 🔄 |
| MARK-021 | crítico | ⛔ | E052 | ⚠️ D16 |
| MARK-023 | alto | 🟦 | E053 | 🔄 |
| MARK-025 | alto | ⛔ | E053 | 🔄 |
| MARK-030 | médio | 🟨 | E053 |  |
| MARK-032 | crítico | ⛔ | E054 | D16 |
| MARK-036 | médio | ⛔ | E133 | D36 |
| MARK-037 | alto | ⛔ | E133 | 🔄 D36 |
| MARK-039 | alto | ⛔ | E133 | D36 |
| MARK-040 | médio | ⛔ | E133 | D36 |
| MARK-044 | crítico | 🟦 | E024 | 🔄 |
| MARK-050 | alto | ❌ | E024 |  |
| MARK-054 | médio | 🟦 | E069 |  |
| MARK-058 | alto | 🟦 | E113 |  |
| MARK-061 | médio | 🟦 | E069 |  |
| MARK-063 | alto | 🟨 | E113 | 🔄 |
| MARK-066 | médio | 🟨 | E011 |  |
| MARK-072 | médio | ⛔ | E122 | ⚠️ |
| MARK-073 | médio | ❌ | E122 |  |
| MARK-076 | alto | ⛔ | E063 | 🔄 ⚠️ D22 |
| MARK-079 | médio | ❌ | E050 |  |
| MARK-080 | baixo | 🟨 | E050 |  |
| MARK-081 | médio | ❌ | E050 |  |
| MARK-082 | médio | ❌ | E112 |  |
| MARK-084 | baixo | ❓ | E133 | D36 |
| MARK-085 | baixo | ❌ | E113 |  |
| MARK-087 | médio | 🟨 | E002 → E032 | ↩️ fechado em `b7082bd9` (#979) |
| MARK-090 | baixo | ⚠️ | E029 | ⚠️ |
| MARK-113 | médio | 🟨 | E067 |  |
| MARK-120 | baixo | 🟦 | E129 | D32 |
| NOVO-02 | médio | 🟨 | E046 | 🔄 D15 |
| NOVO-04 | baixo | 🟦 | E044 | 🔄 D13 |
| NOVO-05 | baixo | ❓ | E170 | D50 |
| NOVO-06 | alto | ⛔ | E163 | 🔄 D29 |
| NOVO-07 | crítico | ⛔ | E013 | D03 |
| NOVO-08 | alto | ⛔ | E003 | D01 |
| NOVO-09 | baixo | 🟦 | E180 |  |
| NOVO-12 | baixo | ⬛ | E181 | 🔄 |
| SEGU-003 | médio | ⛔ | E186 | D56 |
| SEGU-004 | médio | ⛔ | E186 | 🔄 D56 |
| SEGU-005 | alto | ⛔ | E014 | 🔄 D04 |
| SEGU-008 | crítico | ⛔ | E014 | ⚠️ D04 |
| SEGU-009 | alto | ⛔ | E014 | ⚠️ D04 |
| SEGU-010 | alto | 🟦 | E082 |  |
| SEGU-011 | médio | ⛔ | E012 | D02 |
| SEGU-014 | baixo | 🟨 | E192 | 🔄 |
| SEGU-022 | alto | ❌ | E130 | D33 |
| SEGU-023 | médio | ❓ | E130 | D33 |
| SEGU-027 | médio | 🟦 | E045 | 🔄 D14 |
| SEGU-028 | alto | ❓ | E056 | 🔄 D18 |
| SEGU-034 | crítico | 🟦 | E006 | 🔄 |
| SEGU-035 | baixo | 🟨 | E192 | 🔄 |
| SEGU-036 | alto | ❌ | E134 | D37 |
| SEGU-037 | médio | 🟦 | E088 |  |
| SEGU-038 | baixo | ❌ | E186 | D56 |
| SEGU-039 | baixo | ❌ | E186 | 🔄 D56 |
| SEGU-044 | médio | 🟨 | E089 | 🔄 |
| SEGU-045 | médio | ⛔ | E019 | 🔄 D08 |
| SEGU-046 | médio | ⛔ | E018 | 🔄 D08 |
| SEGU-047 | alto | ⛔ | E018 | 🔄 ⚠️ D08 |
| SEGU-048 | baixo | 🟨 | E192 | 🔄 |
| SEGU-050 | médio | ⛔ | E008 | 🔄 |
| SEGU-058 | alto | 🟦 | E129 | D32 |
| SEGU-059 | médio | ⬛ | E020 | D09 |
| SEGU-060 | baixo | ❓ | E020 | 🔄 D09 |
| SEGU-061 | médio | ⛔ | E020 | 🔄 D09 |
| SEGU-063 | médio | 🟨 | E002 → E039 | ↩️ fechado em `f401c9c8` (#984) |
| SEGU-064 | baixo | 🟦 | E039 |  |
| SEGU-066 | médio | 🟨 | E039 | 🔄 |
| SEGU-067 | alto | ❌ | E114 |  |
| SEGU-068 | médio | ❌ | E002 → E114 | ↩️ fechado em `33d218eb` |
| SEGU-070 | baixo | 🟦 | E129 | 🔄 D32 |
| SEGU-075 | médio | ❌ | E118 |  |
| SEGU-077 | alto | 🟦 | E110 | 🔄 |
| SEGU-078 | baixo | ❌ | E110 | 🔄 |
| SEGU-080 | baixo | ❓ | E022 | 🔄 D11 |
| SEGU-081 | baixo | ⛔ | E056 | 🔄 D18 |
| SEGU-087 | médio | 🟨 | E010 | 🔄 |
| SEGU-091 | alto | ⬛ | E143 | 🔄 |
| SEGU-097 | médio | 🟨 | E009 | 🔄 |
| SEGU-099 | médio | 🟨 | E009 |  |
| SEGU-100 | médio | 🟦 | E011 |  |
| SEGU-101 | médio | ❌ | E155 |  |
| SEGU-102 | médio | ❓ | E138 | 🔄 D41 |
| SEGU-105 | baixo | ❌ | E138 | 🔄 D41 |
| SEGU-107 | baixo | 🟨 | E138 | 🔄 D41 |
| SEGU-109 | baixo | 🟨 | E119 |  |
| SEGU-111 | médio | 🟦 | E134 | D37 |
| SEGU-112 | baixo | ❌ | E134 | 🔄 D37 |
| SEGU-115 | alto | ⚠️ | E014 | ⚠️ D04 |
| SEGU-121 | baixo | ⬛ | E134 | D37 |
| SEGU-122 | baixo | ⛔ | E006 |  |
| SEGU-123 | baixo | ⛔ | E188 | 🔄 D58 |
| SEGU-124 | médio | 🟦 | E186 | D56 |
| SEGU-127 | médio | 🟨 | E143 |  |
| SEGU-139 | médio | ⛔ | E186 | D56 |
| SEGU-140 | baixo | ❌ | E186 | D56 |
| SEGU-144 | médio | 🟨 | E143 |  |
| SEGU-145 | baixo | ⬛ | E143 | 🔄 |
| SEGU-146 | médio | ❌ | E143 |  |
| SEGU-147 | baixo | ❓ | E021 | D10 |
| SEGU-148 | médio | 🟨 | E088 | 🔄 |
| SEGU-149 | alto | 🟦 | E006 |  |
| SEGU-150 | baixo | ⛔ | E171 | D51 |
| SEGU-153 | alto | 🟨 | E008 |  |
| SEGU-154 | baixo | ❌ | E119 |  |
| SEGU-161 | baixo | ⚠️ | E014 | ⚠️ D04 |
| SEGU-162 | médio | 🟦 | E119 | 🔄 |
| SEGU-165 | baixo | 🟨 | E192 | 🔄 |
| SEGU-166 | médio | ❌ | E011 |  |
| SEGU-169 | baixo | ⚠️ | E004 | ⚠️ |
| SEGU-173 | baixo | ⬛ | E184 | D54 |
| SEGU-174 | baixo | ❓ | E186 | 🔄 D56 |
| SEGU-177 | baixo | 🟨 | E039 |  |
| SEGU-178 | baixo | 🟨 | E134 | 🔄 D37 |
| SEGU-179 | médio | 🟨 | E039 | 🔄 |
| SEGU-181 | baixo | 🟨 | E176 |  |
| SEGU-183 | médio | ⚠️ | E005 | 🔄 ⚠️ |
| SEGU-186 | alto | 🟨 | E015 | 🔄 D05 |
| SEGU-187 | médio | 🟦 | E011 |  |
| SEGU-189 | baixo | 🟨 | E082 | 🔄 |
| SEGU-190 | médio | ❌ | E102 | D25 |
| SEGU-196 | médio | 🟨 | E030 |  |
| SEGU-197 | médio | 🟨 | E030 |  |
| SEGU-202 | baixo | ❌ | E148 |  |
| SEGU-206 | médio | 🟨 | E008 |  |
| VEND-001 | médio | ❓ | E141 | D43 |
| VEND-003 | médio | ⚠️ | E131 | ⚠️ D34 |
| VEND-006 | médio | ⛔ | E140 | D42 |
| VEND-008 | médio | 🟦 | E106 | D30 |
| VEND-012 | alto | 🟨 | E068 | 🔄 |
| VEND-013 | médio | 🟦 | E070 | 🔄 |
| VEND-014 | alto | 🟦 | E132 | 🔄 D35 |
| VEND-023 | médio | 🟨 | E002 → E026 | ↩️ fechado em `9149671f` (#981) |
| VEND-025 | médio | 🟨 | E027 |  |
| VEND-026 | médio | ❌ | E136 | D39 |
| VEND-028 | médio | 🟨 | E085 |  |
| VEND-029 | baixo | 🟦 | E169 | D49 |
| VEND-030 | médio | 🟦 | E122 |  |
| VEND-031 | médio | 🟨 | E002 → E078 | ↩️ fechado em `73e7351d` (#982) |
| VEND-032 | baixo | 🟦 | E169 | 🔄 D49 |
| VEND-033 | médio | ⚠️ | E078 | 🔄 ⚠️ |
| VEND-034 | alto | ❓ | E131 | D34 |
| VEND-035 | médio | ⛔ | E131 | D34 |
| VEND-039 | médio | ⚠️ | E122 | ⚠️ |
| VEND-040 | crítico | 🟦 | E055 | 🔄 D17 |
| VEND-041 | médio | ❓ | E132 | D35 |
| VEND-043 | médio | 🟦 | E126 |  |
| VEND-044 | médio | ⚠️ | E121 | ⚠️ |
| VEND-045 | médio | 🟦 | E121 |  |
| VEND-048 | baixo | ❓ | E170 | D50 |
| VEND-052 | médio | ⚠️ | E083 | ⚠️ |
| VEND-053 | médio | ⚠️ | E126 | ⚠️ |
| VEND-054 | alto | ⛔ | E055 | D17 |
| VEND-055 | médio | 🟦 | E121 |  |
| VEND-058 | médio | ❓ | E139 | 🔄 D42 |
| VEND-067 | baixo | 🟦 | E169 | D49 |
| VEND-075 | médio | ⬛ | E111 | 🔄 |
| VEND-076 | médio | ⬛ | E162 | 🔄 D28 |
| VEND-081 | médio | 🟦 | E123 |  |
| VEND-082 | médio | 🟦 | E159 | 🔄 |
| VEND-090 | médio | ⬛ | E159 |  |
| VEND-102 | médio | 🟦 | E055 | D17 |
| VEND-120 | médio | ⛔ | E085 | 🔄 |
| VEND-124 | médio | 🟨 | E028 |  |
| VEND-126 | médio | ⛔ | E135 | D38 |
| VEND-128 | alto | ⛔ | E043 | D12 |
| VEND-132 | médio | ❌ | E159 | 🔄 |
| VEND-136 | médio | ⛔ | E140 | D42 |
| VEND-137 | médio | 🟦 | E078 |  |
| VEND-138 | médio | ❓ | E167 | 🔄 D47 |
| VEND-140 | baixo | ❌ | E113 |  |
| VEND-142 | baixo | 🟦 | E070 |  |
| VEND-143 | médio | 🟦 | E126 |  |
| VEND-144 | médio | ❓ | E141 | D43 |
| VEND-148 | médio | 🟨 | E022 | 🔄 D11 |
| VEND-149 | médio | 🟨 | E078 |  |
| VEND-151 | médio | 🟨 | E050 |  |
| VEND-154 | médio | 🟨 | E031 |  |
| VEND-160 | médio | 🟦 | E158 |  |
| VEND-166 | crítico | ⛔ | E095 | 🔄 D26 |
| VEND-170 | baixo | ⬛ | E046 | 🔄 D15 |
| VEND-180 | médio | 🟨 | E068 | 🔄 |
| VEND-195 | alto | ❌ | E050 |  |
| VEND-197 | médio | 🟦 | E174 |  |
| VEND-198 | médio | 🟦 | E111 |  |
| VEND-201 | baixo | ⬛ | E075 | 🔄 |
| VEND-203 | baixo | ❓ | E169 | D49 |
| VEND-206 | médio | 🟦 | E075 | 🔄 |
| VEND-207 | baixo | ⬛ | E181 | 🔄 |
| VEND-208 | médio | 🟦 | E126 |  |
| VEND-209 | médio | ⬛ | E132 | D35 |
| VEND-214 | médio | 🟨 | E026 | 🔄 |
| VEND-223 | médio | 🟦 | E159 | 🔄 |
| VEND-226 | baixo | 🟦 | E187 | D57 |
| VEND-228 | médio | ⚠️ | E078 | ⚠️ |
| VEND-230 | médio | ❌ | E042 |  |
| VEND-231 | médio | 🟨 | E042 | 🔄 |
| VEND-252 | médio | ❓ | E139 | 🔄 D42 |
| VEND-253 | médio | 🟦 | E051 |  |
| VEND-254 | baixo | ⛔ | E188 | D58 |
| VEND-255 | baixo | ⛔ | E188 | D58 |
| VEND-256 | baixo | ⛔ | E188 | D58 |

## 8. Apêndice — Excluídos

**187 itens com status `resolvido` na planilha no HEAD `a0d432e`** ficam fora do plano. Motivo de cada um: a evidência de resolução que a própria auditoria registrou na linha do item (coluna `o_que_falta_hoje`).

- **Telas e UX (45):** A1-001, FRON-003, FRON-004, FRON-013, FRON-021, FRON-046, FRON-050, FRON-088, FRON-093, FRON-095, FRON-125, FRON-126, FRON-150, FRON-162, FRON-163, FRON-169, FRON-173, FRON-188, FRON-196, FRON-197, FRON-200, FRON-201, FRON-202, FRON-211, FRON-212, FRON-215, FRON-216, FRON-223, FRON-270, FRON-271, FRON-272, FRON-278, FRON-279, FRON-285, FRON-286, FRON-293, FRON-306, FRON-338, FRON-339, FRON-340, FRON-341, FRON-342, FRON-344, MARK-089, NOVO-11
- **Segurança, LGPD e acesso (20):** EDGE-039, EDGE-095, FRON-283, FRON-322, MARK-045, SEGU-002, SEGU-043, SEGU-074, SEGU-076, SEGU-079, SEGU-086, SEGU-103, SEGU-118, SEGU-119, SEGU-120, SEGU-129, SEGU-132, SEGU-141, SEGU-163, SEGU-176
- **Vendas, pipeline e RevOps (19):** A1-003, A3-004, FNC-024, FRON-168, NOVO-01, VEND-024, VEND-038, VEND-042, VEND-062, VEND-139, VEND-175, VEND-202, VEND-204, VEND-224, VEND-225, VEND-229, VEND-235, VEND-236, VEND-258
- **Contatos e empresas (18):** A2-001, A4-001, BANC-100, FRON-029, FRON-052, FRON-157, FRON-158, FRON-165, FRON-214, FRON-335, MARK-083, MARK-118, NOVO-10, VEND-021, VEND-098, VEND-121, VEND-196, VEND-211
- **Marketing e automação (14):** FRON-186, FRON-343, MARK-002, MARK-028, MARK-029, MARK-031, MARK-033, MARK-043, MARK-051, MARK-057, MARK-059, MARK-067, MARK-069, VEND-141
- **Edge functions e integrações (13):** A3-014, EDGE-033, EDGE-057, EDGE-058, EDGE-075, EDGE-085, EDGE-097, EDGE-129, IA_I-074, MARK-065, VEND-194, VEND-238, VEND-247
- **IA e inteligência comportamental (12):** A2-002, A2-003, A2-005, FRON-334, IA_I-008, IA_I-040, IA_I-060, IA_I-084, IA_I-113, IA_I-141, IA_I-155, IA_I-156
- **Tarefas, agenda e alertas (12):** A3-002, A3-009, A3-010, A5-005, EDGE-118, EDGE-126, FRON-337, MARK-074, MARK-075, VEND-077, VEND-079, VEND-257
- **Bitrix24 (10):** A2-015, EDGE-020, EDGE-049, EDGE-084, EDGE-160, EDGE-185, FNC-038, INFR-068, INFR-201, SEGU-053
- **Infra, CI, testes e deploy (10):** A3-013, A5-001, A5-006, BANC-116, FRON-080, FRON-144, INFR-030, INFR-034, INFR-056, INFR-211
- **Dados e banco (5):** A2-011, BANC-036, BANC-109, BANC-130, BANC-173
- **Interações e WhatsApp (5):** FRON-159, FRON-172, NOVO-03, VEND-027, VEND-240
- **Documentação (4):** INFR-064, INFR-149, INFR-191, INFR-229

**Itens das auditorias anteriores que não chegaram à planilha como abertos:** 76 linhas da auditoria de 28/11 e 76 da de 11–12/10 foram classificadas "implementado OK" pela auditoria de 05/12; 1 e 2 linhas, respectivamente, como obsoletas. Não entram no plano.

**Não será feito, salvo decisão em contrário:** itens que a auditoria manda não fazer agora (BANC-162, BANC-174) são fechados como "aceitos" na E197; do Bitrix24 só saem os resíduos (E182); nada é religado sem decisão do dono.

## 9. Achados fora de escopo

_Seção para os executores. Formato: data · etapa · agente · o que foi visto (arquivo:linha) · por que não é desta etapa._

- (vazio)
