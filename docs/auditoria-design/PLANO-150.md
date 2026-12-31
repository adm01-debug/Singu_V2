# Plano de refinamento em 150 etapas

Refina o que existe; não troca identidade, menu, fluxo nem regra de negócio. Origem de cada etapa: [AUDITORIA.md](AUDITORIA.md). Valores e tokens citados: [PADRAO-ALVO.md](PADRAO-ALVO.md). Base: commit `1669325`, auditado em 23/12/2026.

## Como usar

- Uma etapa = uma branch = uma PR. Toda etapa pode ser publicada sozinha depois das que estão em "Depende de".
- A ordem já respeita dependência, peso da tela no dia a dia e impacto dividido por esforço.
- As linhas citadas valem para o commit base. Antes de executar, confira se a linha andou e rode o comando do aceite.
- "hoje N" no aceite é a contagem atual; o alvo vem ao lado. Altura e linhas visíveis são metas, conferidas em 1366×768 com dados cheios.
- Impacto e risco: A alto, M médio, B baixo. Esforço: P até meio dia, M até dois dias, G mais que isso, em tempo de uma pessoa desenvolvedora (estimativa).
- "NÃO VERIFICADO VISUALMENTE" = confirmado só no código.
- Ao concluir, marque `[x]` em Status, com o número da PR.

## Índice por onda

| Onda | Tema | Etapas | Quantidade |
|---|---|---|---:|
| 1 | **Quebras de design**: o que está quebrado na tela hoje | E001 a E044 | 44 |
| 2 | **Fundação**: tokens de cor, texto, canto, foco e camada | E045 a E054 | 10 |
| 3 | **Fontes e proporções globais**: tamanho de letra, título, ícone, largura e espaço no sistema todo | E055 a E063 | 9 |
| 4 | **Componentes base**: botão, campo, card, tabela, aba, janela e selo | E064 a E084 | 21 |
| 5 | **Telas das tarefas frequentes**: o caminho de vendedor, SDR, gestor e IC | E085 a E106 | 22 |
| 6 | **Demais telas**: telas de uso eventual | E107 a E115 | 9 |
| 7 | **Estados e retorno**: carregando, vazio, erro, confirmação e aviso | E116 a E125 | 10 |
| 8 | **Navegação e acessibilidade**: voltar, abas, nomes, foco e teclado | E126 a E137 | 12 |
| 9 | **Responsivo, textos e formatos**: celular, português, moeda e data | E138 a E147 | 10 |
| 10 | **Blindagem**: regras automáticas para não voltar atrás | E148 a E150 | 3 |
| | **Total** | | **150** |

Por tipo: 83 correções, 36 ajustes, 31 padronizações.
Por impacto: 122 alto, 28 médio, 0 baixo. Por esforço: 78 pequeno, 64 médio, 8 grande.

## As 15 primeiras, se só der para fazer 15

Escolhidas por quantas telas melhoram, peso da tarefa e esforço. Podem ser feitas nesta ordem.

| # | Etapa | O que muda para quem usa | Esforço |
|---:|---|---|:-:|
| 1 | **E001** Pôr o cabeçalho do celular em cima do conteúdo, e não ao lado | O sistema passa a funcionar no celular; hoje quase toda tela aparece espremida e ilegível. | P |
| 2 | **E003** Fazer rolar as listas com altura máxima e segurar o texto longo dentro delas | Dá para rolar e ver todos os itens dos avisos, dos eventos e dos cartões do Painel, e título, prévia e data aparecem inteiros ou com reticências dentro do cartão. | P |
| 3 | **E002** Pôr o sino dentro do cabeçalho e centralizar a busca, sem faixa vazia à direita | A página ocupa a largura inteira, o sino fica junto do usuário com o número visível e o topo fica equilibrado em qualquer largura. | P |
| 4 | **E005** Fazer a barra de abas começar pela primeira aba e rolar dentro dela no celular | Voltam a aparecer "Contatos", "Dados" e "Stakeholders" na ficha da empresa e "Coorte" no BI; no celular a página fica parada e só as abas deslizam com o dedo. | P |
| 5 | **E013** Trocar a fileira de 5 colunas do Painel por 3 e dar largura cheia ao "Seu dia" | Na tela inicial, dá para ler o nome de quem procurar hoje e clicar em aprovar sem texto por cima de texto. | P |
| 6 | **E011** Tornar o menu lateral legível no tema claro | No tema claro dá para ler o nome dos itens do menu, das seções e o próprio usuário. | P |
| 7 | **E010** Devolver o fundo do menu lateral do celular, que hoje abre transparente | No celular o menu abre sobre um fundo sólido e os itens deixam de se misturar com a tela de trás. | P |
| 8 | **E022** Trocar a cor do texto dos selos que somem no tema claro ou no escuro | A prioridade do chamado, o porte da conta, "Promotor", "Neutro", "Detrator" e o prazo "(3d)" passam a ser lidos nos dois temas. | P |
| 9 | **E027** Devolver o fundo escuro ao painel da marca no login em tema claro | Quem usa o tema claro volta a ler o nome e o slogan do sistema na tela de entrada. | P |
| 10 | **E045** Trocar o texto branco por azul-noite em cima das cores de botão e selo | Os botões principais e os selos coloridos ficam fáceis de ler, com a mesma cor de marca. | P |
| 11 | **E046** Criar o tom legível das cores para quando elas viram texto ou ícone | No tema claro, links, valores, avisos e ícones coloridos deixam de parecer apagados. | P |
| 12 | **E009** Pôr o cursor no campo ao abrir a busca rápida (Ctrl+K) | Dá para abrir a busca e já sair digitando o nome da tela, sem clicar no campo. | P |
| 13 | **E120** Avisar "Tarefa concluída" só depois que a gravação der certo | O aviso passa a dizer a verdade: concluída só quando ficou gravada. | P |
| 14 | **E119** Mostrar erro em Tarefas e Inbox em vez de "Inbox Zero" quando a busca falha | Se as tarefas não carregarem, a tela avisa e oferece "Tentar de novo", em vez de dizer que está tudo em dia. | M |
| 15 | **E020** Fazer valores em reais, contagens e nomes caberem inteiros nos cartões de indicador | O valor aparece em uma linha, inteiro ou na forma curta ("R$ 4,1 mi") com o valor completo ao passar o mouse, e cada número diz o que conta. | M |

## Etapas


### Onda 1: Quebras de design (44 etapas)

#### E001 — Pôr o cabeçalho do celular em cima do conteúdo, e não ao lado

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A casca do sistema alinha cabeçalho e conteúdo lado a lado também no celular, então o cabeçalho ocupa a tela e o conteúdo vira uma tira na direita.
* Usuário percebe: O sistema passa a funcionar no celular; hoje quase toda tela aparece espremida e ilegível.
* Evidência: `src/components/layout/AppLayout.tsx:164`, `src/components/layout/AppLayout.tsx:180`, `src/components/layout/MobileHeader.tsx:67` (144 de 159 rotas com o conteúdo espremido em 375 px; largura útil mediana de 42 px (de 20 a 86 px))
* Mudança: AppLayout.tsx:164: `min-h-screen flex w-full bg-background` → `min-h-screen flex w-full flex-col md:flex-row bg-background` · nada muda a partir de 768 px
* Arquivos: src/components/layout/AppLayout.tsx
* Aceite: `grep -c 'min-h-screen flex w-full bg-background' src/components/layout/AppLayout.tsx` deve retornar 0 (hoje 1); em 375×812, `main#main-content` tem 375 px de largura em /, /contatos e /pipeline (hoje de 42 a 86 px)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [x] PR 1000

#### E002 — Pôr o sino dentro do cabeçalho e centralizar a busca, sem faixa vazia à direita

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O sino é desenhado solto, como uma coluna ao lado da página, o que deixa uma faixa morta em toda tela e corta o número do sino, e a busca do topo é empurrada para a esquerda por uma folga fixa de 30%.
* Usuário percebe: A página ocupa a largura inteira, o sino fica junto do usuário com o número visível e o topo fica equilibrado em qualquer largura.
* Evidência: `src/components/layout/AppLayout.tsx:307`, `src/components/layout/AppLayout.tsx:196`, `src/components/layout/AppLayout.tsx:218`, `src/components/notifications/NotificationCenter.tsx:111` (Faixa de cerca de 44 px à direita em toda tela da casca em 1366 e 1920 px; número do sino 4 px para fora da janela; 1 ocorrência da folga de 30%, visível em todas as telas da casca)
* Mudança: AppLayout.tsx:307: tirar `<NotificationCenter />` dali e renderizá-lo como primeiro item do bloco direito do cabeçalho do computador (`flex items-center gap-1.5 sm:gap-2`, linha 218), antes do menu do usuário · no celular nada a fazer: o MobileHeader já tem o sino, que abre /notificacoes · os outros dois sinos, de Header.tsx:103 e 104, ficam como estão: cada um lê avisos próprios e tem ações próprias, e juntá-los é proposta, não refinamento · AppLayout.tsx:196: `flex-1 flex items-center justify-center gap-2 pr-[30%]` → `flex-1 flex items-center justify-center gap-2 px-4`
* Arquivos: src/components/layout/AppLayout.tsx
* Aceite: `grep -c 'pr-\[30%\]' src/components/layout/AppLayout.tsx` deve retornar 0 (hoje 1); em 1366×768 a borda direita de `main#main-content` fica em x=1366 e o número do sino aparece inteiro dentro do cabeçalho
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E003 — Fazer rolar as listas com altura máxima e segurar o texto longo dentro delas

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A área de rolagem do kit só limita a moldura: a parte de dentro cresce até o tamanho do conteúdo, então a lista é cortada sem rolar e a linha com texto longo passa da borda direita sem reticências.
* Usuário percebe: Dá para rolar e ver todos os itens dos avisos, dos eventos e dos cartões do Painel, e título, prévia e data aparecem inteiros ou com reticências dentro do cartão.
* Evidência: `src/components/ui/scroll-area.tsx:11`, `src/pages/AdminConexoesLogs.tsx:233`, `src/components/notifications/NotificationCenter.tsx:144`, `src/components/dashboard/widgets/AIApprovalsWidget.tsx:38`, `src/components/contact-detail/RelationshipTimeline.tsx:142`, `src/pages/Historico.tsx:58` (33 usos da área de rolagem com altura máxima. Em 1366 cheio: eventos de conexão com caixa de 461 px e conteúdo de 5.759 px sem rolar (cerca de 8 de 96 eventos alcançáveis); Painel com 10 de 10 listas cortadas (a maior, 350 de 7.716 px); linha do tempo do contato com 500 de 5.152 px. No conteúdo extremo, a data de /historico passa 44 px da borda em 1366 e há 331 textos cortados em 375)
* Mudança: scroll-area.tsx:11, no Viewport: `h-full w-full rounded-[inherit]` → `h-full max-h-[inherit] w-full rounded-[inherit] [&>div]:!block` · único uso com barra horizontal (src/components/recently-viewed/RecentlyViewedSection.tsx:36): no `<ScrollArea className="w-full">` acrescentar `[&>[data-radix-scroll-area-viewport]>div]:!table`, para manter o comportamento atual · nenhuma outra tela muda
* Arquivos: src/components/ui/scroll-area.tsx, src/components/recently-viewed/RecentlyViewedSection.tsx
* Aceite: `grep -c 'className="h-full w-full rounded-' src/components/ui/scroll-area.tsx` deve retornar 0 (hoje 1); em 1366, em /admin/conexoes/logs, a roda do mouse sobre a lista chega ao último dos 96 eventos; no Painel, as 10 listas cortadas rolam por dentro (hoje 0); com título de 80 letras, a data de cada item de /historico fica visível
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E004 — Fazer grudar no topo, no computador, os filtros e índices já marcados para isso

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O contêiner principal da casca tem rolagem própria declarada, mas quem rola é a página, por isso todo elemento marcado para grudar dentro das telas é ignorado e some ao descer.
* Usuário percebe: No computador, os filtros de Conversas, as abas do Painel e o índice da Documentação continuam à vista ao rolar, sem voltar ao topo para filtrar.
* Evidência: `src/components/layout/AppLayout.tsx:255`, `src/pages/DocsPage.tsx:198`, `src/components/interactions/AdvancedSearchBar.tsx:142`, `src/components/interactions/TimelineFilterBar.tsx:44`, `src/components/layout/Header.tsx:50`, `src/pages/Index.tsx:142` (Em 1366, rolando 1.200 px: o índice da Documentação vai de y=88 para y=−1.112 e a busca de Conversas de y=1.034 para y=−166; com a rolagem da página, simulado, os dois param logo abaixo do cabeçalho (y=72 e y=56). No celular a barra de Conversas mede 421 px de 812, por isso lá nada passa a grudar)
* Mudança: AppLayout.tsx:255: `overflow-auto` → `overflow-auto md:overflow-visible` (a partir de 768 px quem rola é a página; o que passar da largura continua alcançável pela rolagem da página) · descontar o cabeçalho fixo de 56 px: AdvancedSearchBar.tsx:142 e TimelineFilterBar.tsx:44, `sticky top-0 z-10` → `md:sticky md:top-14 z-20` (as bolinhas da linha do tempo são `z-10` e passariam por cima da barra); Ficha360ProfileHeader.tsx:32, `sticky top-0` → `md:sticky md:top-14` · Index.tsx:142: `md:top-0` → `md:top-14`, e em validate-dashboard-improvements.test.ts:35 o texto esperado `md:top-0` → `md:top-14` · ContatosContent.tsx:169: `top-[57px]` → `top-[57px] md:top-14` · DocsPage.tsx:198: `top-4` → `top-[4.5rem]` · ImportantDatesCalendar.tsx:147: `sticky top-0` → `md:sticky md:top-[8.5rem]`, abaixo do cabeçalho e das abas do Painel · Header.tsx:50 (segundo cabeçalho, da página): `sticky top-0 z-30` → `relative`, para não haver dois presos · contador de itens carregados, que ficaria escondido atrás dos filtros: InteracoesContent.tsx:599 `className="top-24"` → `className="static"` e UltimasInteracoesCard.tsx:238 recebe `className="static"` · InteracoesContent.tsx:593: `scroll-mt-24` → `scroll-mt-24 md:scroll-mt-72`, porque a barra presa e o cabeçalho somam 275 px · IntelStatusBar.tsx:52 não muda: já é `sticky bottom-0` e passa a grudar no rodapé de /intelligence
* Arquivos: src/components/layout/AppLayout.tsx, src/components/layout/Header.tsx, src/components/interactions/AdvancedSearchBar.tsx, src/components/interactions/TimelineFilterBar.tsx, src/components/dashboard/ImportantDatesCalendar.tsx, src/components/ficha-360/Ficha360ProfileHeader.tsx, src/components/ficha-360/UltimasInteracoesCard.tsx, src/pages/DocsPage.tsx, src/pages/Index.tsx, src/pages/contatos/ContatosContent.tsx, src/pages/interacoes/InteracoesContent.tsx, src/__tests__/validate-dashboard-improvements.test.ts
* Aceite: `grep -c 'flex-1 overflow-auto pb-24' src/components/layout/AppLayout.tsx` deve retornar 0 (hoje 1); em 1366, depois de rolar 1.200 px, o índice de /admin/docs está em y=72 (hoje −1.112), a barra de filtros de /interacoes e as abas do Painel em y=56; em 375 nada muda; os testes do Painel passam
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E005 — Fazer a barra de abas começar pela primeira aba e rolar dentro dela no celular

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A barra de abas centraliza o conteúdo e não tem limite de largura: quando as abas não cabem, as primeiras ficam fora pela esquerda, onde a rolagem não alcança, ou a barra empurra a página inteira para o lado.
* Usuário percebe: Voltam a aparecer "Contatos", "Dados" e "Stakeholders" na ficha da empresa e "Coorte" no BI; no celular a página fica parada e só as abas deslizam com o dedo.
* Evidência: `src/components/ui/tabs.tsx:15`, `src/components/ui/tabs.tsx:30`, `src/pages/BIAvancado.tsx:109`, `src/pages/Cadastro.tsx:31`, `src/pages/CarteiraLote.tsx:28`, `src/pages/EmpresaDetalhe.tsx:313` (Ficha da empresa cheia: 3 abas inalcançáveis em 1366 (a ativa começa 258 px antes da borda) e 1 em 1920. Em 375, rolagem lateral da página de 555 px em Copywriting, 357 em Sucesso do cliente, 251 na sala de negociação, 185 em /tarefas-vendas, 178 em /admin/ia e /admin/qualidade-cadastral, 115 em /oportunidades, 101 em /tarefas, 82 em /forecasting, 74 em /lead-scoring/automations, 62 em Salas, 40 em Playbooks e Clientes, 28 em /notificacoes e 12 em Minha carteira; no BI a primeira aba começa em −131 px; no contato, "Resumo" em −348 px; em /carteira-lote as abas tomam 3 linhas; em /meu-dia a barra tem 383 px em 341)
* Mudança: tabs.tsx:15 (TabsList): `inline-flex min-h-12 items-center justify-center` → `relative inline-flex min-h-12 max-w-full items-center justify-start overflow-x-auto overflow-y-hidden [scrollbar-width:none]`, mantendo o resto da classe (`overflow-y-hidden` evita uma rolagem vertical de 3 a 6 px nas barras que passam `h-8` ou `h-9`) · tabs.tsx:30 (TabsTrigger): acrescentar `shrink-0` · ao abrir e ao trocar de aba, trazer a aba ativa para a área visível mexendo só na barra: `lista.scrollLeft = aba.offsetLeft - (lista.clientWidth - aba.offsetWidth) / 2` · quando houver mais abas à direita, a TabsList recebe `data-mais-abas="true"` (recalculado ao rolar e ao mudar de largura) e a classe `data-[mais-abas=true]:[mask-image:linear-gradient(to_right,black_calc(100%-24px),transparent)]`, um esmaecido de 24 px · Cadastro.tsx:31: `grid grid-cols-4 w-full` → `w-full sm:grid sm:grid-cols-4` · CarteiraLote.tsx:28: `flex h-auto flex-wrap justify-start` → `justify-start sm:h-auto sm:flex-wrap` · BIAvancado.tsx:109: `w-full overflow-x-auto scrollbar-hide flex h-auto gap-1 bg-muted/50 p-1` → `flex w-full justify-start gap-1 overflow-x-auto md:w-fit` · barras em grade (`grid grid-cols-N`) e com `flex-wrap` não mudam
* Arquivos: src/components/ui/tabs.tsx, src/pages/Cadastro.tsx, src/pages/CarteiraLote.tsx, src/pages/BIAvancado.tsx
* Aceite: `grep -c 'justify-center rounded-2xl' src/components/ui/tabs.tsx` deve retornar 0 (hoje 1); `grep 'overflow-x-auto' src/pages/BIAvancado.tsx | grep -vc 'justify-start'` deve retornar 0 (hoje 1); em 1366, em /empresas/:id, a primeira aba começa dentro da barra; em 375, `main.scrollWidth - main.clientWidth` = 0 nas 15 telas listadas com rolagem lateral da página, nenhuma barra tem scrollHeight maior que clientHeight e a última aba é alcançada rolando só a barra
* Impacto: A · Esforço: P · Risco: M
* Depende de: E001
* Status: [ ]

#### E006 — Desempilhar os avisos e botões que disputam o canto inferior direito

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Até 8 elementos disputam o mesmo canto, cada um com posição própria (aviso, Novidades, saudação, dois botões "+", Ask CRM, voltar ao topo, "Lento" e "Sincronizando…"), e no celular cobrem também a barra de navegação, enquanto a transição de página joga a saudação e o segundo "+" para o fim da página.
* Usuário percebe: Dá para clicar no "+" e ler os avisos sem um cobrir o outro, e os botões "Conversas" e "Mais" ficam sempre visíveis no celular.
* Evidência: `src/components/layout/AppLayout.tsx:298`, `src/components/ask-crm/AskCrmChat.tsx:127`, `src/components/quick-actions/FloatingQuickActions.tsx:130`, `src/components/features/WhatsNewModal.tsx:119`, `src/components/dashboard/WelcomeGreetingPopup.tsx:74`, `src/components/navigation/PageTransition.tsx:29` (Medido com movimento reduzido. Em 1366×768, 18 pares de elementos fixos sobrepostos no Painel (29 após 3 s) e 15 na ficha do contato; o "+" fica 100% coberto por Novidades e pelo aviso, 96% pela saudação e 51% pelo segundo "+". Em 375, o "+" e o Ask CRM se cobrem em 83% e "Sincronizando…" (y 770 a 800) e a saudação (301 × 70 px por 5 s) ficam sobre a barra inferior, que começa em y≈750. Com movimento normal, a saudação e o segundo "+" ficam em y=8.878, fora da tela, no Painel em 1366, porque a transição de página deixa `filter: blur(0px)` no contêiner)
* Mudança: PageTransition.tsx:29: `filter: 'blur(0px)'` → `filter: 'blur(0px)', transitionEnd: { filter: 'none' }`, para o que é fixo dentro das telas voltar a se posicionar pela janela · uma pilha só, a de AppLayout.tsx:296, na ordem de baixo para cima "+", Ask CRM, voltar ao topo: trazer `<AskCrmChat />` da linha 319 para dentro dela (com o mesmo `deferredReady` e `Suspense`), entre `ScrollToTopButton` e `QuickAddButton`, e em AskCrmChat.tsx:127 tirar `fixed bottom-24 right-8 lg:bottom-28 lg:right-10 z-40`; o painel aberto (linha 136) não muda · apagar o segundo "+": remover `<FloatingQuickActions />` e o import em Index.tsx:220, Contatos.tsx:389 e Empresas.tsx:298, apagar src/components/quick-actions/FloatingQuickActions.tsx, tirar o `vi.mock` dele dos três testes de tela e o caso "FloatingQuickActions uses semantic tokens" de design-system-audit.test.ts:200 a 206, que lê o arquivo · "Agendar" vira o quarto item de `menuItems` em QuickAddButton.tsx (ícone `CalendarPlus`, cor `bg-info`, `navigate("/calendario")` em vez de abrir formulário) · sonner.tsx: acrescentar ao `<Sonner>` `position="top-right"`, `offset={64}`, `mobileOffset={{ top: 77 }}` e `visibleToasts={3}` · WhatsNewModal.tsx:119: `bottom-20 md:bottom-6 right-4 md:right-6 z-50` → `bottom-[17rem] right-4 z-40 md:bottom-6 md:right-28 [body[data-scroll-locked]_&]:hidden` (à esquerda da pilha no computador, acima dela no celular e fora de vista enquanto houver janela aberta) · WelcomeGreetingPopup.tsx:74: `bottom-6 right-6 z-[100]` → as mesmas classes; a saudação só aparece se a versão atual de Novidades já foi vista (mesma chave do localStorage que o WhatsNewModal grava), para nunca haver as duas juntas · "Lento" e "Sincronizando…" viram um indicador só dentro da casca: um contêiner `fixed bottom-20 left-3 z-40 md:bottom-3` com `md:left-[calc(var(--sidebar-width)+0.75rem)]` (menu recolhido: `md:left-[calc(var(--sidebar-width-icon)+0.75rem)]`) que mostra o SlowQueryIndicator quando há lentidão e, senão, o GlobalSyncIndicator; os dois perdem as classes `fixed`, `bottom-*`, `right-*` e `z-40`, e AppChrome.tsx:50 deixa de renderizar o segundo
* Arquivos: src/components/layout/AppLayout.tsx, src/components/ask-crm/AskCrmChat.tsx, src/components/quick-add/QuickAddButton.tsx, src/components/quick-actions/FloatingQuickActions.tsx, src/pages/Index.tsx, src/pages/Contatos.tsx, src/pages/Empresas.tsx, src/pages/{Contatos.search,Empresas.novo,Empresas.errors}.test.tsx, src/components/features/WhatsNewModal.tsx, src/components/dashboard/WelcomeGreetingPopup.tsx, src/components/feedback/{SlowQueryIndicator,GlobalSyncIndicator}.tsx, src/components/ui/sonner.tsx, src/app/AppChrome.tsx, src/components/navigation/PageTransition.tsx, src/__tests__/design-system-audit.test.ts
* Aceite: `grep -rn '<FloatingQuickActions' src/pages --include=*.tsx | grep -v test | wc -l` deve retornar 0 (hoje 3); `grep -c transitionEnd src/components/navigation/PageTransition.tsx` deve retornar 1 (hoje 0); no Painel e na ficha do contato, em 1366 e 375, com aviso, Novidades e carregamento ao mesmo tempo, com movimento normal e reduzido, 0 pares de elementos fixos sobrepostos (hoje 18 e 15 em 1366) e o clique no centro do "+" abre o menu; em 375 nenhum aviso cobre a barra inferior
* Impacto: A · Esforço: M · Risco: M
* Depende de: E001
* Status: [ ]

#### E007 — Devolver às teclas Enter e Ctrl+A a função normal e tirar os 15 atalhos sem efeito

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O atalho "Abrir item" captura o Enter mesmo com o foco num botão ou link, e outros 15 atalhos sem efeito cancelam a tecla, entre eles o Ctrl+A dentro dos campos e um Alt+C registrado duas vezes.
* Usuário percebe: Quem navega com Tab consegue abrir link e acionar botão com Enter, o Ctrl+A volta a selecionar o texto do campo e a lista de atalhos mostra só o que funciona na tela.
* Evidência: `src/hooks/useKeyboardShortcutsEnhanced.ts:171`, `src/hooks/useKeyboardShortcutsEnhanced.ts:180`, `src/hooks/useKeyboardShortcutsEnhanced.ts:186`, `src/hooks/useKeyboardShortcutsEnhanced.ts:195`, `src/hooks/useKeyboardShortcutsEnhanced.ts:244`, `src/components/interactions/SortChips.tsx:35` (1 atalho sem tecla auxiliar capturando o Enter, que só /contatos escuta (3 de 3 botões testados não respondem ao Enter); 15 atalhos sem efeito: 3 eventos sem ouvinte e 12 com ação vazia; 1 combinação duplicada (Alt+C); com "maria" no campo de busca, Ctrl+A seleciona 0 caracteres)
* Mudança: em `handleKeyDown`, antes do laço dos atalhos: se `event.key === "Enter"` e `target.closest('a,button,select,summary,[role="button"],[role="menuitem"],[role="option"],[role="tab"]')` existir → `return` sem `preventDefault`; o "Abrir item" de /contatos continua quando o foco está fora desses elementos · apagar os atalhos E, D e Ctrl+A (linhas 177 a 199) · tirar da lista percorrida pelo ouvinte os 12 de canal e de ordenação (linhas 230 a 244) e passá-los, sem o campo `action`, para uma constante exportada só de exibição (`Omit<ShortcutConfig, "action">[]`, tipo que `formatShortcut` passa a aceitar), que o KeyboardShortcutsDialogEnhanced mostra apenas quando a rota é /interacoes · SortChips.tsx:35: atalho de "Por canal" `C` → `K` (e `k` na constante de exibição); Alt+C fica só para Contatos · acrescentar ao teste de contrato dois casos: Enter com foco num botão não dispara `open-selected-item`, e Ctrl+A não é cancelado
* Arquivos: src/hooks/useKeyboardShortcutsEnhanced.ts, src/hooks/useKeyboardShortcutsEnhanced.contract.test.tsx, src/components/keyboard/KeyboardShortcutsDialogEnhanced.tsx, src/components/interactions/SortChips.tsx
* Aceite: `grep -cE "action: \(\) => \{\}|'(select-all|edit-selected-item|delete-selected-item)'" src/hooks/useKeyboardShortcutsEnhanced.ts` deve retornar 0 (hoje 15); `grep -c 'target.closest(' src/hooks/useKeyboardShortcutsEnhanced.ts` deve retornar 1 (hoje 0); Enter com foco no link Contatos, a partir de /empresas, abre /contatos
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E008 — Tirar o corte de 500 px das seções do menu lateral e esconder de verdade a seção fechada

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A seção aberta do menu é cortada em 500 px sem rolagem, e a fechada só fica com altura zero, então o Tab continua passando pelos links invisíveis dela.
* Usuário percebe: Todas as telas do menu voltam a aparecer (hoje parte de "Operacional", "Análise" e "Administração" some), e quem usa teclado não passa mais por dezenas de links que não vê.
* Evidência: `src/components/layout/AppSidebar.tsx:161`, `src/components/layout/AppSidebar.tsx:162` (Em 1366×768, 4 de 5 seções passam de 500 px: Principal 516 px (1 de 13 itens cortado), Análise 956 (12 de 24), Operacional 1.676 (30 de 42) e Administração 716 (6 de 18); com as seções fechadas, 100 de 100 links escondidos recebem foco)
* Mudança: no `SidebarGroupContent` (linhas 158 a 163): trocar o `className={cn("transition-all duration-200 overflow-hidden", isCollapsedSection && !collapsed ? "max-h-0 opacity-0" : "max-h-[500px] opacity-100")}` → `hidden={isCollapsedSection && !collapsed}`, sem teto de altura, sem `overflow-hidden` e sem `transition-all` · a rolagem continua sendo a do `SidebarContent`
* Arquivos: src/components/layout/AppSidebar.tsx
* Aceite: `grep -cE 'max-h-(0|\[500px\])' src/components/layout/AppSidebar.tsx` deve retornar 0 (hoje 1); em 1366×768, com Operacional aberta, os 42 itens são alcançados rolando o menu (hoje 12); com as seções fechadas, o Tab não entra em nenhum link delas
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E009 — Pôr o cursor no campo ao abrir a busca rápida (Ctrl+K)

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Ao abrir a busca rápida, o foco vai para o botão "Navegar", que vem antes do campo, e o que a pessoa digita se perde.
* Usuário percebe: Dá para abrir a busca e já sair digitando o nome da tela, sem clicar no campo.
* Evidência: `src/components/command/GlobalCommandBar.tsx:232`, `src/components/command/GlobalCommandBar.tsx:227`, `src/components/command/GlobalCommandBar.tsx:276` (Em 1366×768, claro e escuro, aberta pela tecla e pelo clique: depois de digitar "empre" o campo continua vazio (0 de 5 letras) e o foco está num botão; o selo de atalho fica embaixo do X de fechar (x 906, y 207))
* Mudança: linha 232: `<CommandInput placeholder=…` → `<CommandInput autoFocus placeholder=…` · linha 227: `ml-auto text-[10px] font-mono` → `ml-auto mr-8 text-xs font-mono` (12 px, a medida de text-small), para o selo sair de baixo do X · linha 276: remover o `<span>` com o endereço técnico (`{r.url}`) ao lado do nome da tela
* Arquivos: src/components/command/GlobalCommandBar.tsx
* Aceite: `grep -cE '\{r\.url\}</span>|ml-auto text-\[10px\] font-mono' src/components/command/GlobalCommandBar.tsx` deve retornar 0 (hoje 2); em 1366 e 375, Ctrl+K (ou o botão de busca) seguido de "empre" deixa "empre" no campo e a lista mostra Empresas
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E010 — Devolver o fundo do menu lateral do celular, que hoje abre transparente

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A gaveta do menu no celular e o assistente de boas-vindas usam uma classe de fundo que não existe no projeto, então abrem sem cor de fundo.
* Usuário percebe: No celular o menu abre sobre um fundo sólido e os itens deixam de se misturar com a tela de trás.
* Evidência: `src/components/layout/MobileSidebarDrawer.tsx:81`, `src/components/onboarding/OnboardingWizard.tsx:197` (2 linhas em 2 arquivos; em 375, claro e escuro, o fundo da gaveta de 280 px mede rgba(0,0,0,0), e no claro o texto do campo Buscar some)
* Mudança: MobileSidebarDrawer.tsx:81: `bg-sidebar-background` → `bg-sidebar` (nome definido em tailwind.config.ts:53) · OnboardingWizard.tsx:197: `bg-gradient-to-b from-sidebar-background to-sidebar-background/95` → `bg-sidebar` · os textos dos dois já usam as cores próprias do menu e não mudam
* Arquivos: src/components/layout/MobileSidebarDrawer.tsx, src/components/onboarding/OnboardingWizard.tsx
* Aceite: `grep -rnE '(bg|from|to)-sidebar-background' src --include=*.tsx | wc -l` deve retornar 0 (hoje 2); em 375, a gaveta aberta tem fundo opaco nos dois temas
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E011 — Tornar o menu lateral legível no tema claro

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O menu lateral continua escuro no tema claro, mas os textos usam as cores do tema claro: letra escura sobre fundo escuro.
* Usuário percebe: No tema claro dá para ler o nome dos itens do menu, das seções e o próprio usuário.
* Evidência: `src/components/layout/AppSidebar.tsx:111`, `src/components/layout/AppSidebar.tsx:135`, `src/components/layout/AppSidebar.tsx:191`, `src/components/layout/AppSidebar.tsx:224`, `src/components/layout/SidebarQuickAccess.tsx:56`, `src/components/docs/VersionBadge.tsx:13` (Em 1366×768 claro, sobre rgb(17,19,34): "SINGU", nome do usuário e versão com contraste 1,03:1, itens do menu 2,43:1, seções e "Recolher" 1,8:1 (mínimo 4,5:1); com as cores do menu, simulado, 10,29:1 em todos; no escuro tudo já passa de 5:1)
* Mudança: só dentro do menu lateral (AppSidebar.tsx linhas 111, 131, 135, 149, 190, 191, 219, 224, 225, 230 e 247; SidebarQuickAccess.tsx linhas 56, 68 e 82) · `text-foreground` → `text-sidebar-accent-foreground` · `text-muted-foreground`, `text-muted-foreground/70` e `text-muted-foreground/30` → `text-sidebar-foreground` · `hover:text-foreground hover:bg-muted/50` → `hover:text-sidebar-accent-foreground hover:bg-sidebar-accent` (na linha 247, só a cor do texto) · `hover:bg-muted/50` da linha 131 e `hover:bg-muted/40` da linha 219 → `hover:bg-sidebar-accent` · AppSidebar.tsx:100: `border-border/60` → `border-sidebar-border` · VersionBadge.tsx, usado só no menu: linha 13 `text-muted-foreground/70` → `text-sidebar-foreground` e no Badge acrescentar `border-sidebar-border text-sidebar-foreground` · fundo do menu e `hover:text-destructive` da linha 230 não mudam
* Arquivos: src/components/layout/AppSidebar.tsx, src/components/layout/SidebarQuickAccess.tsx, src/components/docs/VersionBadge.tsx
* Aceite: `grep -hE 'text-(muted-)?foreground' src/components/layout/AppSidebar.tsx src/components/layout/SidebarQuickAccess.tsx src/components/docs/VersionBadge.tsx | wc -l` deve retornar 0 (hoje 13); no tema claro, todo texto do menu com contraste de 4,5:1 ou mais
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E012 — Corrigir os textos que mostram códigos ou "?" no lugar do acento

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Textos escritos direto na tela usam o código \u00xx, que aparece cru ("Pr\u00f3ximos eventos"), e a janela "Novo Workflow", o cartão de sincronização e três gráficos têm textos gravados com "?" no lugar da letra acentuada.
* Usuário percebe: Somem os códigos e as interrogações no meio das palavras; o título da tela de BI, os botões e a janela de nutrição ficam legíveis.
* Evidência: `src/components/ficha-360/DadosPessoaisCard.tsx:622`, `src/components/bi/BiLayoutEditor.tsx:170`, `src/components/territory-optimization/TerritoryRecommendationCard.tsx:71`, `src/pages/BIAvancado.tsx:81`, `src/pages/EmbedDashboard.tsx:44`, `src/pages/Nurturing.tsx:166` (13 textos com código em 5 arquivos (12 pegos pelo comando e 1 em BiLayoutEditor.tsx:77) e 5 linhas com "?" em Nurturing.tsx (166, 167, 178, 180 e 243), mais 7 linhas em 3 arquivos: ExternalSyncCard.tsx (43 e 56), YoyComparisonWidget.tsx (40, 41 e 44) e NeuroPortfolioTabs.tsx (57 e 83). NÃO VERIFICADO VISUALMENTE)
* Mudança: trocar cada código pelo caractere real: "Próximos eventos (Agenda)", "aniversário", "Restaurar padrão", "preferência", "Revisar território", "Criar território", "Não foi possível", "está", "sessão", "estágio", "negócios", "BI Avançado", "geográficos", "visível" · códigos dentro de texto entre aspas em JavaScript (objeto, aviso) funcionam e não mudam · Nurturing.tsx: "v?rgula" → "vírgula" (166); "Est?gio" → "Estágio" e "mudan?a" → "mudança" (167); "n?o" → "não" (178); "n?mero" → "número" (180); "conte?do ? sem isso o fluxo n?o nutre ningu?m" → "conteúdo: sem isso o fluxo não nutre ninguém" (243) · ExternalSyncCard.tsx: "est?gio" → "estágio" (43); "correspond?ncia" → "correspondência" (56) · YoyComparisonWidget.tsx: "Compara??o" → "Comparação" (40 e 41), "m?s a m?s" → "mês a mês" (41), "M?s" → "Mês" (44) · NeuroPortfolioTabs.tsx: "Estrat?gias" → "Estratégias", "estrat?gia" → "estratégia", "portf?lio" → "portfólio", "Relev?ncia" → "Relevância" (57); "neuroqu?mico" → "neuroquímico", "Neuroqu?micos" → "Neuroquímicos", "n?mero" → "número" (83)
* Arquivos: src/components/ficha-360/DadosPessoaisCard.tsx, src/components/bi/BiLayoutEditor.tsx, src/components/territory-optimization/TerritoryRecommendationCard.tsx, src/pages/BIAvancado.tsx, src/pages/EmbedDashboard.tsx, src/pages/Nurturing.tsx, src/components/enrichment/ExternalSyncCard.tsx, src/components/analytics/YoyComparisonWidget.tsx, src/components/analytics/neuro-portfolio/NeuroPortfolioTabs.tsx
* Aceite: `LC_ALL=C.UTF-8 grep -rnP '^(?!\s*(//|\*))(.*>[^<{\x27\x22\x60]*|\s+[^\x27\x22\x60=:({]*|.*\w=\x22[^\x22]*)\\u00[0-9a-f]{2}' src --include=*.tsx --exclude=*.test.tsx | wc -l` deve retornar 0 (hoje 12); `sed -n 77p src/components/bi/BiLayoutEditor.tsx | grep -c 'u00ea'` deve retornar 0 (hoje 1); `grep -cE 'v\?rgula|Est\?gio|mudan\?a|n\?o |n\?mero' src/pages/Nurturing.tsx` deve retornar 0 (hoje 5); `grep -hE '[A-Za-z][?]{1,2}[a-z]' src/components/enrichment/ExternalSyncCard.tsx src/components/analytics/YoyComparisonWidget.tsx src/components/analytics/neuro-portfolio/NeuroPortfolioTabs.tsx | wc -l` deve retornar 0 (hoje 7)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E013 — Trocar a fileira de 5 colunas do Painel por 3 e dar largura cheia ao "Seu dia"

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Sete blocos são espremidos em 5 colunas de 191 px: nomes somem, selos e botões saem do cartão e 3 das 5 posições da segunda linha ficam vazias.
* Usuário percebe: Na tela inicial, dá para ler o nome de quem procurar hoje e clicar em aprovar sem texto por cima de texto.
* Evidência: `src/components/dashboard/tabs/OverviewTab.tsx:109`, `src/components/dashboard/YourDaySection.tsx:173` (Em 1366 cheio: colunas de 191 px com conteúdo de até 284 px, 85 elementos estourados na fileira e cerca de 620 px vazios na segunda linha; em 1920 ainda corta 30 textos; com 3 colunas, simulado, 85 → 11)
* Mudança: OverviewTab.tsx:109: `grid gap-4 md:grid-cols-2 lg:grid-cols-5` → `grid grid-cols-1 items-start gap-4 md:grid-cols-2 xl:grid-cols-3` · envolver o primeiro bloco (`DashboardErrorBoundary` "Seu Dia", com o YourDaySection) em `<div className="md:col-span-2 xl:col-span-3">` · os outros 6 blocos fecham 2 linhas de 3 (329 px cada em 1366); a ordem não muda
* Arquivos: src/components/dashboard/tabs/OverviewTab.tsx
* Aceite: `grep -c 'lg:grid-cols-5' src/components/dashboard/tabs/OverviewTab.tsx` deve retornar 0 (hoje 1); em 1366 nenhum nome do "Seu dia" aparece só com as iniciais e a última linha da grade fica completa
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E014 — Mostrar há quanto tempo cada item da Inbox chegou e segurar textos longos nas colunas

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O tempo de cada item fica fora da área visível da lista, um nome longo faz o detalhe passar da tela, e os filtros ficam colados no cabeçalho.
* Usuário percebe: O vendedor vê "há 4 dias" em cada linha e consegue priorizar; nenhum título é cortado no meio da letra.
* Evidência: `src/pages/Inbox.tsx:189`, `src/pages/Inbox.tsx:192`, `src/pages/Inbox.tsx:218`, `src/pages/Inbox.tsx:284`, `src/pages/Inbox.tsx:165` (Tempo visível em 0 de 44 itens: lista de 346 px com conteúdo de 534 px em 1366 e de 309 com 534 em 375; em 1366 extremo a página rola 220 px para o lado e a lista encolhe para 280 px; filtros a 0 px do cabeçalho em todas as larguras)
* Mudança: linha 189: `lg:grid-cols-[minmax(280px,380px)_1fr]` → `lg:grid-cols-[minmax(280px,380px)_minmax(0,1fr)]` · linha 284 (título do detalhe): `truncate` → `line-clamp-2` · linha 165: acrescentar `pt-3` (12 px entre cabeçalho e filtros) · a lista (linha 192) não muda: a largura do texto dentro dela já vem corrigida no kit pela etapa de que esta depende
* Arquivos: src/pages/Inbox.tsx
* Aceite: `grep -c '380px)_1fr' src/pages/Inbox.tsx` deve retornar 0 (hoje 1); em 1366 e 375, os 44 tempos ficam dentro da lista (hoje 0); em 1366 extremo, main.scrollWidth = main.clientWidth (hoje 220 px a mais)
* Impacto: A · Esforço: P · Risco: B
* Depende de: E001, E003
* Status: [ ]

#### E015 — Descobrir os botões do topo de Contatos e Empresas, meio escondidos sob o cabeçalho

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A linha de botões sobe 8 px por margem negativa e fica por baixo do cabeçalho.
* Usuário percebe: Os botões "Views", "Exportar CSV" e "Excluídas" aparecem inteiros e o clique na parte de cima funciona.
* Evidência: `src/pages/Contatos.tsx:306`, `src/pages/Empresas.tsx:238` (2 telas; em 1366, botão de y=116 a 152 e cabeçalho até y=124 (8 px cobertos); em 375, de 130 a 162 e cabeçalho até 138; em todos os cenários e nos dois temas)
* Mudança: nas duas linhas: `-mt-2 mb-3` → `pt-3 mb-3` (12 px entre cabeçalho e botões)
* Arquivos: src/pages/Contatos.tsx, src/pages/Empresas.tsx
* Aceite: `grep -rn -e "-mt-2 mb-3" src/pages | wc -l` deve retornar 0 (hoje 2); em 1366 e 375, `document.elementFromPoint` no topo do botão devolve o próprio botão
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E016 — Encaixar os indicadores de Empresas na largura da tela

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A grade tem 5 colunas para até 6 indicadores: os dois últimos dividem uma coluna e "Fornecedores" sai da tela.
* Usuário percebe: O total de fornecedores deixa de ficar cortado e a página não anda mais para o lado.
* Evidência: `src/components/companies/CompaniesStatsBar.tsx:37`, `src/components/companies/CompaniesStatsBar.tsx:42`, `src/components/companies/CompaniesStatsBar.tsx:47` (Em 1366 (cheio, extremo, claro e um item) a página rola 35 px para o lado e "Fornecedores" aparece como "Forneced"; vazio e 1920 sem problema; com 6 colunas iguais, simulado, 35 → 0)
* Mudança: linha 37: `grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-2` → `grid grid-cols-2 sm:grid-cols-3 lg:grid-flow-col lg:auto-cols-fr lg:grid-cols-none gap-2` (uma coluna igual por indicador: 6 quando há Transportadoras e Fornecedores, 4 ou 5 quando faltam, sem coluna vazia) · remover o `<div className="flex items-center gap-2">` das linhas 42 a 49, para cada indicador ocupar a própria coluna
* Arquivos: src/components/companies/CompaniesStatsBar.tsx
* Aceite: `grep -c 'lg:grid-cols-5' src/components/companies/CompaniesStatsBar.tsx` deve retornar 0 (hoje 1); em 1366 cheio, em /empresas, main.scrollWidth = main.clientWidth (hoje 35 px a mais) e "Fornecedores" aparece inteiro
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E017 — Fazer filtros, endereços e resumo da ficha da empresa caberem nos cartões da lateral

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Nos cartões estreitos da ficha da empresa, quatro filtros, a dupla endereço e botão e três caixas de números disputam a mesma linha, e textos e botões se sobrepõem ou passam da borda.
* Usuário percebe: Dá para usar os quatro filtros do histórico, ler o endereço em poucas linhas com "Tornar principal" embaixo dele e ver saúde, segmento e propensão um por linha.
* Evidência: `src/components/company-detail/timeline/UnifiedTimelineSection.tsx:88`, `src/components/company-detail/CompanyProfileCard.tsx:258`, `src/components/company-detail/TornarEnderecoPrincipalButton.tsx:12`, `src/components/company-detail/CompanyExecutiveSummary.tsx:41`, `src/components/company-detail/CompanyExecutiveSummary.tsx:53`, `src/components/company-detail/CompanyExecutiveSummary.tsx:59` (Em 1366: 55 px por filtro e a data passa 63 px do cartão (16 px em 1920); botão de 135 px termina 3 e 7 px fora do cartão, com endereço em 8 e 10 linhas; no resumo, 3 textos passam 7, 4 e 11 px das caixas)
* Mudança: UnifiedTimelineSection.tsx:88: `grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-2` → `grid-cols-2 gap-2`; nos dois `SelectTrigger`, acrescentar `min-w-0 [&_span]:truncate`, com `min-w-0` no `div` interno e `shrink-0` no ícone; no botão de data, acrescentar `min-w-0` e pôr o texto em `<span className="truncate">` · CompanyProfileCard.tsx:258: `flex items-start gap-2` → `flex flex-wrap items-start gap-2`, e o `<span>` do endereço ganha `min-w-0 flex-1 basis-40` · TornarEnderecoPrincipalButton.tsx:12: `ml-auto` → `-ml-2`, para o botão descer alinhado ao texto · CompanyExecutiveSummary.tsx:41: `grid grid-cols-2 sm:grid-cols-3 gap-3` → `divide-y divide-border`; cada caixa → linha `flex items-baseline justify-between gap-3 py-2`, com rótulo e legenda à esquerda em `text-xs text-muted-foreground` (medida de text-small, sem maiúsculas) e o valor à direita em `text-base font-semibold tabular-nums` (medida de text-h3); os três dados, os textos e a ordem ficam
* Arquivos: src/components/company-detail/timeline/UnifiedTimelineSection.tsx, src/components/company-detail/CompanyProfileCard.tsx, src/components/company-detail/TornarEnderecoPrincipalButton.tsx, src/components/company-detail/CompanyExecutiveSummary.tsx
* Aceite: `grep -c 'lg:grid-cols-4' src/components/company-detail/timeline/UnifiedTimelineSection.tsx` deve retornar 0 (hoje 1); `grep -c 'sm:grid-cols-3' src/components/company-detail/CompanyExecutiveSummary.tsx` deve retornar 0 (hoje 1); em 1366 cheio, cada filtro tem uma linha de texto, nenhum filtro nem botão passa do cartão, nenhum endereço passa de 4 linhas e nenhum parágrafo do resumo tem scrollWidth maior que clientWidth (hoje 3)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E018 — Mostrar as notas DISC uma por linha e deixar legível a "Ação Sugerida" na ficha do contato

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Quatro caixas de 36 px recebem palavras como "Conformidade", que invadem a caixa vizinha, e a sugestão de cada alerta fica em texto vermelho sobre cinza médio no tema escuro.
* Usuário percebe: Os quatro traços do perfil ficam legíveis e a recomendação do alerta, que é a parte útil dele, é lida sem esforço.
* Evidência: `src/components/contact-detail/ContactIntelligenceWidget.tsx:115`, `src/components/contact-detail/ContactIntelligenceWidget.tsx:118`, `src/components/contact-detail/CRMAlertsWidget.tsx:54` (Em 1366, 4 de 4 rótulos DISC passam 32, 22, 33 e 43 px da caixa (9 px em 1920; 5, 6 e 16 px em 375); caixa da sugestão com contraste de 1,51:1 no escuro (mínimo 4,5:1) e 4,53:1 no claro, repetida em 48 alertas no cenário cheio)
* Mudança: ContactIntelligenceWidget.tsx:115: `grid grid-cols-4 gap-1.5` → `space-y-2` (uma nota por linha: o cartão tem 161 px em 1366, e em 2 colunas "Conformidade" e a nota pedem até 100 px em 77); cada caixa (linha 117): `rounded-lg bg-muted/20 p-1.5 text-center` → `flex items-baseline justify-between gap-2 rounded-lg bg-muted/20 p-2`, com o rótulo em `text-xs text-muted-foreground` (medida de text-small) e a nota como está; apagar a letra repetida da linha 120 · CRMAlertsWidget.tsx:54: `bg-white/50 p-2 rounded text-[11px] border border-current/10 mt-1` → `bg-muted text-foreground p-2 rounded text-xs border border-border mt-1`
* Arquivos: src/components/contact-detail/ContactIntelligenceWidget.tsx, src/components/contact-detail/CRMAlertsWidget.tsx
* Aceite: `grep -c 'grid grid-cols-4' src/components/contact-detail/ContactIntelligenceWidget.tsx` deve retornar 0 (hoje 1); `grep -c 'bg-white/50' src/components/contact-detail/CRMAlertsWidget.tsx` deve retornar 0 (hoje 1); em 1366 e 375 nenhum rótulo DISC passa da caixa e o texto da sugestão tem contraste de 4,5:1 ou mais nos dois temas
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E019 — Dar espaço aos valores em "Velocidade do Pipeline" e "Deals Parados"

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Quatro caixas estreitas não comportam valor em reais e, na lista ao lado, o nome do negócio encosta no valor.
* Usuário percebe: O ticket médio aparece dentro da caixa, e nome e valor do negócio não se misturam.
* Evidência: `src/pages/Pipeline.tsx:239`, `src/pages/Pipeline.tsx:250`, `src/pages/Pipeline.tsx:294`, `src/pages/Pipeline.tsx:296` (Em 1366 cheio, "R$ 12.840" pede 89 px em 70 (19 px a mais) e, no extremo, "R$ 987.654.322" passa 69 px; "Velocity Score" quebra em 2 linhas e desce o número; 0 px entre nome e valor nas 4 linhas visíveis de "Deals Parados"; 1920 sem problema)
* Mudança: linha 239: `grid-cols-2 md:grid-cols-4 gap-3` → `grid-cols-2 2xl:grid-cols-4 gap-3` · nos 4 valores (linhas 242, 246, 250 e 254): acrescentar `truncate tabular-nums` e `title` com o valor completo · linha 294: acrescentar `gap-3` · linha 296: acrescentar `title={deal.titulo}`
* Arquivos: src/pages/Pipeline.tsx
* Aceite: `grep -cE '^ {8}<div className="grid grid-cols-2 md:grid-cols-4 gap-3">' src/pages/Pipeline.tsx` deve retornar 0 (hoje 1); em 1366 cheio, nenhum `p.text-lg` do painel tem scrollWidth maior que clientWidth (hoje 1) e há ao menos 12 px entre nome e valor em "Deals Parados" (hoje 0)
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E020 — Fazer valores em reais, contagens e nomes caberem inteiros nos cartões de indicador

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Em 17 telas o número do cartão de indicador não cabe: passa da borda, vira "R$ 4.079.…" ou parte o "R$" para outra linha, e em várias o nome do indicador também é cortado.
* Usuário percebe: O valor aparece em uma linha, inteiro ou na forma curta ("R$ 4,1 mi") com o valor completo ao passar o mouse, e cada número diz o que conta.
* Evidência: `src/pages/Comissoes.tsx:59`, `src/pages/FunilVendas.tsx:86`, `src/pages/WinLoss.tsx:210`, `src/components/performance/ManagementPanel.tsx:68`, `src/components/sequences/SequenceMetricsCard.tsx:27`, `src/pages/AdminBarramento.tsx:92` (Em 1366 cheio: Comissões passa 10 e 26 px, ERP 40 px (93 em 375), gestão 7 a 26 px com os 6 rótulos cortados, 3 porcentagens fora da caixa na sequência, 6 de 6 nomes cortados no Barramento e 3 de 4 em Conexões, 4 textos cortados no Funil e 3 em Ramos, motivo de perda cortado em Ganhos e perdas, "R$" e valor em duas linhas em RevOps. No extremo: Comissões +79 px, ERP +94, Marketing +33, Grupos +35 a +56, relatórios +57, ABM +36. Em 375, "R$" sozinho na linha em 3 de 4 cartões da Previsão)
* Mudança: Em src/lib/formatters.ts criar `formatarMoedaCurta(v)` = `Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL", notation: "compact", maximumFractionDigits: 1 })` e `formatarNumeroCurto(v)`, igual sem `style` e `currency` · regra comum do número: `whitespace-nowrap text-lg font-semibold tabular-nums` (medida de text-h2, fixa em qualquer largura), `min-w-0` no contêiner; a partir de 1 milhão mostrar a forma curta ("R$ 1,4 mi", "987,7 mi") com o valor completo no `title`; abaixo de 1 milhão fica o formato de hoje · aplicar a regra em Comissoes.tsx:59, ErpViewer.tsx:31, MarketingStats.tsx:49 (texto como "Sem dado" fica igual), MarketingHub.tsx:273, 277, 281 e 285, CustomerSuccess.tsx:52 a 55, GruposEconomicos.tsx:164, WinLoss.tsx:210 (quando for número), Forecasting.tsx:80 e ManagementPanel.tsx:40 · ErpViewer.tsx:26: caixa do ícone `flex` → `hidden shrink-0 sm:flex` · SmsMarketing.tsx:145 a 147: os três números com `.toLocaleString("pt-BR")`, forma curta a partir de 1 milhão, e `tabular-nums` · FunilVendas.tsx:77 a 88 e InteligenciaRamos.tsx:172 a 183: ícone sai da coluna própria e vai para a direita da linha do título; título `text-xs text-muted-foreground` sem maiúsculas; valor `truncate text-xl font-semibold` → `whitespace-nowrap text-2xl font-semibold tabular-nums`, com a forma curta a partir de 1 milhão; legenda `truncate` → `line-clamp-2`; em Ramos, "classificados em ramo_atividade" → "ramos com empresa" · WinLoss.tsx:210: motivo (texto) em `text-base font-semibold line-clamp-2` com `title`; linha 212, `truncate` sai · QuotaProgressBar.tsx:17: `flex justify-between` → `flex flex-wrap justify-between gap-x-3`, com `whitespace-nowrap` nos três valores · KPIComparisonGrid.tsx:19: `lg:grid-cols-3 xl:grid-cols-6` → `lg:grid-cols-3 2xl:grid-cols-6`; linhas 68 e 71: `R$ …k` → formatarMoedaCurta · WidgetShell.tsx:55 e ABM.tsx:177: `text-3xl font-bold` e `text-2xl font-bold` → `whitespace-nowrap text-2xl font-semibold tabular-nums`, com a forma curta a partir de 1 milhão na Receita-alvo (ABM.tsx:70) e no valor em aberto (ReportWidgets.tsx:77); ABM.tsx:146: acrescentar `whitespace-nowrap tabular-nums` · SequenceMetricsCard.tsx:27: `grid grid-cols-2 sm:grid-cols-4 gap-3` → `grid grid-cols-2 gap-2`; ícone com `shrink-0`; número `text-lg font-bold` → `text-sm font-semibold tabular-nums` (medida de text-h4) · ManagementPanel.tsx:68: `grid-cols-2 gap-3 lg:grid-cols-3 xl:grid-cols-6` → `grid-cols-2 gap-4 lg:grid-cols-3 2xl:grid-cols-6`; linha 38, `truncate` sai · AdminBarramento.tsx:88 e 92: `xl:grid-cols-6` → `2xl:grid-cols-6`; linha 23, ícone com `shrink-0`; linha 25, número com `toLocaleString("pt-BR")` e `tabular-nums`; linha 26, `truncate` sai · AdminConexoes.tsx:50: `md:grid-cols-5 gap-3` → `md:grid-cols-4 gap-4`; linha 59, `w-10 h-10` → `h-8 w-8 shrink-0`; linha 63, `truncate` sai
* Arquivos: src/pages/{Comissoes,ErpViewer,MarketingHub,CustomerSuccess,GruposEconomicos,SmsMarketing,FunilVendas,InteligenciaRamos,WinLoss,Forecasting,ABM,AdminBarramento,AdminConexoes}.tsx, src/components/crm/marketing/components/MarketingStats.tsx, src/components/forecasting/QuotaProgressBar.tsx, src/components/revops/KPIComparisonGrid.tsx, src/components/reports/widgets/{WidgetShell,ReportWidgets}.tsx, src/lib/formatters.ts, src/components/sequences/SequenceMetricsCard.tsx, src/components/performance/ManagementPanel.tsx
* Aceite: `grep -hE '<p className="truncate text-(xl|xs)|text-2xl font-bold tabular-nums">\{formatarReal|text-2xl font-bold">\{value\}| xl:grid-cols-6|md:grid-cols-5 gap-3|sm:grid-cols-4 gap-3|text-3xl font-bold (tabular-nums|tracking-tight">\{stat)' src/pages/{FunilVendas,InteligenciaRamos,Comissoes,ABM,AdminBarramento,AdminConexoes}.tsx src/components/sequences/SequenceMetricsCard.tsx src/components/performance/ManagementPanel.tsx src/components/revops/KPIComparisonGrid.tsx src/components/reports/widgets/WidgetShell.tsx src/components/crm/marketing/components/MarketingStats.tsx | wc -l` deve retornar 0 (hoje 15); em 375, 1366 e 1920, com o cenário extremo, nenhum número de cartão das telas listadas tem scrollWidth maior que clientWidth, termina em "…" ou ocupa duas linhas
* Impacto: A · Esforço: M · Risco: B
* Depende de: E001
* Status: [ ]

#### E021 — Dar a margem padrão às 8 telas que começam coladas no menu e no topo

* Onda: 1 Quebras de design
* Tipo: Padronização
* Problema: Oito telas não têm respiro na raiz: título, abas e cartões encostam no menu lateral, no cabeçalho e, no celular, nas bordas do aparelho, onde o botão "Verificar Agora" ainda espreme o título.
* Usuário percebe: O conteúdo começa no mesmo lugar das outras telas e não encosta na borda.
* Evidência: `src/pages/Documentos.tsx:168`, `src/pages/EventosCliente.tsx:114`, `src/pages/QualidadeCadastro.tsx:13`, `src/pages/AdminEmailDiagnostics.tsx:157`, `src/pages/GovernancaIA.tsx:101`, `src/pages/QualidadeCadastral.tsx:458` (8 telas com 0 px de sobra à esquerda em 375, 1366 e 1920 e título a menos de 10 px do cabeçalho; as demais usam 16 px no celular e 24 px no computador. Em 375, título em 2 linhas nas duas telas de diagnóstico)
* Mudança: raiz `space-y-6` → `mx-auto w-full max-w-[1400px] space-y-6 p-4 md:p-6` em EventosCliente.tsx:114, QualidadeCadastro.tsx:13, AdminEmailDiagnostics.tsx:157, AdminVoiceDiagnostics.tsx:79, GovernancaIA.tsx:101, Workspaces.tsx:111 e QualidadeCadastral.tsx:458 · Documentos.tsx: envolver PageHeader (linha 158) e Tabs (linha 168) num `<div>` com essas mesmas classes e tirar o `className="mt-6"` das Tabs · AdminEmailDiagnostics.tsx:158 e AdminVoiceDiagnostics.tsx:80: `flex items-center justify-between` → `flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between` · QualidadeCadastro.tsx:19: descrição `text-muted-foreground` → `text-sm text-muted-foreground` (14 px, a medida de text-body; hoje sai a 16 px)
* Arquivos: src/pages/{Documentos,EventosCliente,QualidadeCadastro,AdminEmailDiagnostics,AdminVoiceDiagnostics,GovernancaIA,Workspaces,QualidadeCadastral}.tsx
* Aceite: `{ grep -hE '^      <div className="space-y-6">|^    <div className="space-y-6">$' src/pages/{EventosCliente,QualidadeCadastro,AdminEmailDiagnostics,AdminVoiceDiagnostics,GovernancaIA,Workspaces,QualidadeCadastral}.tsx; grep -h 'className="mt-6"' src/pages/Documentos.tsx; } | wc -l` deve retornar 0 (hoje 8); nas 8 telas o título começa a 16 px da borda em 375 e a 24 px do menu e do cabeçalho em 1366
* Impacto: A · Esforço: P · Risco: B
* Depende de: E001
* Status: [ ]

#### E022 — Trocar a cor do texto dos selos que somem no tema claro ou no escuro

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Selos de fundo quase transparente usam a letra feita para fundo cheio (branca ou quase preta), e os selos de nota do NPS e de etapa de nutrição põem letra colorida ou cinza sobre azul cheio, tudo ilegível em pelo menos um tema.
* Usuário percebe: A prioridade do chamado, o porte da conta, "Promotor", "Neutro", "Detrator" e o prazo "(3d)" passam a ser lidos nos dois temas.
* Evidência: `src/pages/Suporte.tsx:30`, `src/components/abm/AccountTierBadge.tsx:7`, `src/components/support/SLABadge.tsx:54`, `src/components/companies/CompanyListItem.tsx:85`, `src/pages/NPS.tsx:141`, `src/pages/Nurturing.tsx:118` (16 linhas com letra de fundo cheio sobre fundo translúcido (13 na mesma linha, 3 com o fundo em outra), vistas em /suporte no escuro ("Média") e /abm no claro ("Enterprise"); selo do NPS ilegível em 24 de 48 pesquisas e prazo ilegível em toda etapa "Aguardar", nos dois temas)
* Mudança: nas 13 linhas do comando de aceite e em TourPreferencesPanel.tsx:224, onde o fundo é `bg-accent/N` ou `bg-warning/N`: `text-accent-foreground` e `text-warning-foreground` → `text-foreground`; a cor do estado continua no fundo e na borda, e onde o fundo é cheio (`bg-accent`, `bg-warning`) nada muda · ícones sem texto em Sequencias.tsx:38 e SequenceMetricsCard.tsx:18: `text-accent-foreground` → `text-accent`, como os ícones vizinhos da mesma lista · NPS.tsx:141: `variant="secondary"` → `variant="outline"` e tirar `cat.cls` do selo, que fica com a letra padrão; a cor da nota continua no círculo ao lado (linha 129) · Nurturing.tsx:118: `variant="secondary"` → `variant="muted"`; linha 121, `text-muted-foreground` → `tabular-nums`
* Arquivos: src/pages/{Suporte,Sequencias,NPS,Nurturing}.tsx, src/components/support/SLABadge.tsx, src/components/abm/{AccountTierBadge,BuyingCommitteeBoard,WhitespaceOpportunities}.tsx, src/components/sequences/{SequenceMetricsCard,SequenceDetailDrawer}.tsx, src/components/companies/{CompanyListItem,CompaniesTableView}.tsx, src/components/interactions/SentimentQuickFilter.tsx, src/components/ficha-360/CopyScriptMenu.tsx, src/components/contact-detail/relacionamento/SugestoesDeGatilhoCard.tsx, src/components/features/WhatsNewModal.tsx, src/components/carnegie/AppreciationPanel.tsx, src/components/settings/TourPreferencesPanel.tsx
* Aceite: `grep -rnE '(bg-accent/[1-3][05]? .*text-accent-foreground|text-accent-foreground bg-accent/|bg-warning/[1-3]0 .*text-warning-foreground)' src --include=*.tsx | grep -v 'components/ui/' | grep -vc 'hover:'` deve retornar 0 (hoje 13); `grep -h 'variant="secondary"' src/pages/NPS.tsx src/pages/Nurturing.tsx | wc -l` deve retornar 0 (hoje 2); "Média", "Enterprise", "Promotor", "Neutro" e "Detrator" com contraste de 4,5:1 ou mais nos dois temas
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E023 — Mostrar o nome da aba aberta no formulário de empresa

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A aba aberta troca o fundo azul por branco e mantém a letra branca do kit, então no tema claro ela vira um retângulo vazio.
* Usuário percebe: Dá para saber em qual aba do cadastro da empresa se está.
* Evidência: `src/components/forms/CompanyForm.tsx:177`, `src/components/ui/tabs.tsx:30` (Em 1366 claro, em Nova Empresa, aba "Básico" com letra branca sobre branco (contraste 1:1); o mesmo em 375, onde o ícone some; no escuro a aba aberta quase não se distingue das outras)
* Mudança: CompanyForm.tsx:177: remover `data-[state=active]:bg-card data-[state=active]:border-border`; a aba herda do kit `data-[state=active]:bg-primary data-[state=active]:text-primary-foreground`, igual ao formulário de contato
* Arquivos: src/components/forms/CompanyForm.tsx
* Aceite: `grep -c 'data-\[state=active\]:bg-card' src/components/forms/CompanyForm.tsx` deve retornar 0 (hoje 1); em Nova e Editar Empresa, no tema claro, lê-se "Básico" na aba aberta, com o mesmo fundo azul das outras barras de abas
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E024 — Acabar com o painel em branco abaixo do cadastro de contato no celular

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: No celular, a gaveta do cadastro rola junto com o fundo extra que a biblioteca desenha embaixo dela, então depois do botão "Criar Contato" sobra um vazio maior que a tela.
* Usuário percebe: Quem rola até o fim encontra os botões de salvar, não uma tela em branco.
* Evidência: `src/components/ui/responsive-dialog.tsx:51`, `src/components/ui/drawer.tsx:40`, `src/pages/Contatos.tsx:365`, `src/pages/Contatos.tsx:371`, `src/pages/ContatoDetalhe.tsx:248` (Em 375×812, Novo Contato: conteúdo de 2.186 px numa gaveta de 729 px e, no fim da rolagem, 100% da gaveta vazia (os botões sobem para y=−486); com a caixa interna, simulado, conteúdo de 933 px e "Criar Contato" visível em y de 751 a 795)
* Mudança: responsive-dialog.tsx:51, a rolagem sai da gaveta e vai para uma caixa interna: `<DrawerContent className={className}>{children}</DrawerContent>` → `<DrawerContent className={cn(className, "overflow-visible")}><div className="flex min-h-0 flex-1 flex-col overflow-y-auto px-4 pb-4">{children}</div></DrawerContent>` · importar `cn` de `@/lib/utils` · a caixa é `flex flex-col` para Nova Empresa (Empresas.tsx:290) e a janela de interações da empresa (CompanyInteractionsModal.tsx:71), que têm rolagem própria por dentro, continuarem com topo e rodapé presos; `px-4 pb-4` afasta os campos e os botões da borda da tela, onde hoje encostam · em ResponsiveDialogHeader e ResponsiveDialogFooter, no celular, passar `className={cn("px-0", props.className)}`, para a margem não dobrar
* Arquivos: src/components/ui/responsive-dialog.tsx
* Aceite: `grep -c '<DrawerContent className={className}>' src/components/ui/responsive-dialog.tsx` deve retornar 0 (hoje 1); em 375, rolando Novo Contato e Editar Contato até o fim, "Cancelar" e "Criar Contato" ficam visíveis dentro da tela, e os campos começam a 16 px da borda; em Nova Empresa, "Criar Empresa" fica à vista no fim da rolagem
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E025 — Fazer o painel do sino caber na tela e mostrar "Limpar todos"

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O painel tem 384 px fixos e o cabeçalho de cada grupo não encolhe: com título longo, "Limpar todos" sai pela direita e, no celular, o painel é mais largo que a tela.
* Usuário percebe: Dá para ler o aviso com reticências e encontrar o botão de limpar.
* Evidência: `src/components/notifications/NotificationCenter.tsx:123`, `src/components/feedback/NotificationGroup.tsx:72`, `src/components/feedback/NotificationGroup.tsx:77`, `src/components/feedback/NotificationGroup.tsx:83`, `src/components/feedback/NotificationGroup.tsx:88`, `src/components/feedback/NotificationGroup.tsx:94` (Cenário extremo: conteúdo de 774 px num visor de 382 (392 px cortados) em 1366 e 375, e painel de 384 px numa tela de 375; com a área de rolagem já corrigida, "Alertas (20 itens)" e "20 novos" ainda quebram em duas linhas)
* Mudança: NotificationCenter.tsx:123: `w-96 p-0` → `w-[min(24rem,calc(100vw-1rem))] p-0` · NotificationGroup.tsx:72: acrescentar `gap-2` · linha 77: `flex items-center gap-3` → `flex min-w-0 items-center gap-2` · linhas 83 a 85: "(20 itens)" só aparece quando não há selo de novos (`unreadCount === 0`), porque o selo já traz a contagem · linha 88: Badge `text-xs` → `shrink-0 whitespace-nowrap text-xs` · linha 94: acrescentar `shrink-0`
* Arquivos: src/components/notifications/NotificationCenter.tsx, src/components/feedback/NotificationGroup.tsx
* Aceite: `grep -c 'w-96 p-0' src/components/notifications/NotificationCenter.tsx` deve retornar 0 (hoje 1); no cenário extremo, em 1366, e com a janela do computador reduzida a 768 px, o painel fica dentro da tela, a lista tem scrollWidth = clientWidth, "Limpar todos" aparece e o cabeçalho do grupo ocupa uma linha
* Impacto: M · Esforço: P · Risco: B
* Depende de: E003
* Status: [ ]

#### E026 — Impedir que e-mail e quadro DISC estourem no relatório do contato

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: As grades de dados do contato, DISC e VAK têm número fixo de colunas em qualquer largura: o e-mail invade a coluna ao lado e os textos do DISC saem do quadro.
* Usuário percebe: E-mail, porcentagens e nomes dos perfis ficam inteiros, no celular e no computador.
* Evidência: `src/pages/RelatorioContato.tsx:297`, `src/pages/RelatorioContato.tsx:300`, `RelatorioContato.tsx:434`, `:439` e `:681` na versão anterior à #1101; "Dominância (D)" hoje em `src/pages/relatorio/SecoesComportamentais.tsx:48` (Em 375, o e-mail passa 30 px (cheio) e 296 px (extremo, com a página rolando 101 px de lado), "Dominância (D)" 44 px e "85%" 21 px; em 1366 extremo, o e-mail passa 36 px sobre a coluna ao lado)
* Mudança: linha 297: `grid grid-cols-2 gap-4` → `grid grid-cols-1 gap-4 sm:grid-cols-2 print:grid-cols-2`, e cada item ganha `min-w-0 [overflow-wrap:anywhere]` · linha 434: `grid grid-cols-4 gap-4` → `grid grid-cols-2 gap-4 md:grid-cols-4 print:grid-cols-4` · linha 681: `grid grid-cols-3 gap-4` → `grid grid-cols-1 gap-4 sm:grid-cols-3 print:grid-cols-3` · a impressão continua igual
* Arquivos: src/pages/RelatorioContato.tsx
* Aceite: `grep -c 'sm:grid-cols-2 print:grid-cols-2' src/pages/RelatorioContato.tsx` deve retornar 1 (hoje 0); `grep -cE '"grid grid-cols-[34] gap-4 ?(mb-4)?"' src/pages/RelatorioContato.tsx` deve retornar 0 (hoje 2); em 375, e em 1366 com e-mail de 60 letras, nada passa da própria coluna e a página não rola de lado
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E027 — Devolver o fundo escuro ao painel da marca no login em tema claro

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O painel esquerdo do login usa um degradê que não existe em lugar nenhum do projeto: no claro ele fica cinza-claro com letra branca, e o nome, o slogan e os quatro destaques somem.
* Usuário percebe: Quem usa o tema claro volta a ler o nome e o slogan do sistema na tela de entrada.
* Evidência: `src/pages/auth/AuthBranding.tsx:20`, `src/pages/auth/AuthBranding.tsx:21`, `src/pages/auth/AuthBranding.tsx:47`, `src/pages/auth/AuthBranding.tsx:96` (Em 1366 claro, metade da tela (683 px) com texto branco sobre cinza-claro; 0 definições de `--gradient-primary` em src/)
* Mudança: linha 20: tirar o `style={{ background: "var(--gradient-primary)" }}` e acrescentar `dark bg-background text-foreground` (a classe `dark` troca as cores só dentro do painel) · linha 21: remover o `<div>` com `bg-black/5` · dentro do painel, `text-primary-foreground` → `text-foreground` e `text-primary-foreground/60`, `/65`, `/70` e `/80` → `text-muted-foreground`; `/90` → `text-foreground`; as iniciais nos avatares coloridos ficam como estão · o tema escuro não muda de aparência
* Arquivos: src/pages/auth/AuthBranding.tsx
* Aceite: `grep -c 'gradient-primary)' src/pages/auth/AuthBranding.tsx` deve retornar 0 (hoje 1); em 1366 no tema claro, nome, slogan e os quatro destaques com contraste de 4,5:1 ou mais
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E028 — Separar os botões da nota de 0 a 10 no celular e igualar o tamanho no computador

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A pesquisa põe os 11 botões em uma linha, mas o toque exige 44 px por botão, então cada um cobre parte do vizinho e o 10 sai da coluna; na escala de 1 a 5 acontece o oposto no computador, com quadrados enormes.
* Usuário percebe: O cliente acerta a nota que quer dar, sem tocar na do lado.
* Evidência: `src/pages/PublicSurvey.tsx:135`, `src/pages/PublicSurvey.tsx:156`, `src/pages/PublicSurvey.tsx:165`, `src/index.css:537` (Em 375, na pesquisa NPS, passo de 25 px para botões de 44 px (19 px de sobreposição) e o "10" passa 25 px da coluna; em 1366, na escala de 1 a 5, botões de 94 × 94 px)
* Mudança: linha 135: tirar o `gridTemplateColumns` fixo e `gap-1.5` e escolher a classe pela quantidade de notas: 11 notas, `grid grid-cols-6 gap-1 sm:grid-cols-11 sm:gap-2`; 7 notas, `grid grid-cols-4 gap-2 sm:grid-cols-7`; 5 notas, `mx-auto grid max-w-sm grid-cols-5 gap-2`; outra quantidade mantém o `gridTemplateColumns` de N colunas com `grid gap-2` · linha 156: `aspect-square rounded-md border-2 text-sm font-semibold` → `h-11 min-w-0 rounded-md border-2 text-base font-medium` (44 px de altura; com `h-` e `min-w-0` na classe, a largura mínima de 44 px de src/index.css:537 deixa de valer) · linha 165: `text-[11px]` → `text-xs` (12 px, a medida de text-small)
* Arquivos: src/pages/PublicSurvey.tsx
* Aceite: `grep -c 'aspect-square' src/pages/PublicSurvey.tsx` deve retornar 0 (hoje 1); em 375, nenhum par de botões se sobrepõe, cada botão tem ao menos 40 px de largura e 44 de altura, as 11 notas ficam em 2 linhas e a última termina dentro da coluna de 269 px; em 1366, botões com 44 px de altura
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E029 — Mostrar inteiro o conteúdo da página de captação, no celular e no computador

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O conteúdo entra em um quadro de altura fixa de 500 px e largura interna fixa de 600 px: no celular título e texto são cortados à direita e, em qualquer largura, o que passa de 500 px some.
* Usuário percebe: O visitante lê a oferta completa antes de deixar o contato.
* Evidência: `src/lib/emailBuilderRenderer.ts:28`, `src/pages/PublicLandingPage.tsx:164`, `src/pages/PublicLandingPage.tsx:165` (Em 375, quadro de 343 px com tabela de 600 px (257 px cortados: "Kit de boas-vindas", "colaborad…"); conteúdo de teste de 863 px de altura num quadro de 500 px; simulado, largura interna 343 = 343)
* Mudança: emailBuilderRenderer.ts, antes do `<title>` da linha 23: `<style>@media only screen and (max-width:640px){table[width="600"]{width:100%!important}}</style>` (em tela estreita a tabela acompanha a largura; no computador e no Outlook, que ignora essa regra, segue com 600 px; o e-mail aberto no celular ganha o mesmo ajuste) · PublicLandingPage.tsx:165: `sandbox=""` → `sandbox="allow-same-origin"`, que continua sem permitir script · no `<iframe>`, `onLoad` grava em estado a altura `event.currentTarget.contentDocument?.body.scrollHeight`, medida de novo quando a janela muda de largura · linha 164: `style={{ minHeight: '500px' }}` → `style={{ height: altura, minHeight: 240 }}` · os links do conteúdo seguem sem permissão de navegar, como hoje
* Arquivos: src/lib/emailBuilderRenderer.ts, src/pages/PublicLandingPage.tsx
* Aceite: `grep -c "minHeight: '500px'" src/pages/PublicLandingPage.tsx` deve retornar 0 (hoje 1); `grep -c 'max-width:640px' src/lib/emailBuilderRenderer.ts` deve retornar 1 (hoje 0); em 375 nenhuma palavra cortada e nenhuma rolagem dentro do quadro
* Impacto: A · Esforço: M · Risco: M
* Depende de: —
* Status: [ ]

#### E030 — Conter tabela, nome e e-mail longos na página de assinatura no celular

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Nome e e-mail longos não quebram e a tabela do contrato não rola dentro do cartão: a página inteira fica com o dobro da largura e o selo de situação sai da tela.
* Usuário percebe: O cliente lê e assina no celular sem arrastar a página para os lados.
* Evidência: `src/pages/PublicSignaturePage.tsx:138`, `src/pages/PublicSignaturePage.tsx:139`, `src/pages/PublicSignaturePage.tsx:145`, `src/pages/PublicSignaturePage.tsx:162` (Em 375, conteúdo longo: página com 746 px de largura (371 px de sobra), nome em uma linha de 541 px e selo "Visualizado" a partir de x=655; simulado, 746 → 375)
* Mudança: linha 138: `flex items-start justify-between gap-3` → `flex flex-wrap items-start justify-between gap-2` · linha 139, bloco do nome: `<div>` → `<div className="min-w-0 [overflow-wrap:anywhere]">` · linha 162, contrato: `prose prose-sm max-w-none dark:prose-invert` → `prose prose-sm max-w-none overflow-x-auto [overflow-wrap:break-word] dark:prose-invert`
* Arquivos: src/pages/PublicSignaturePage.tsx
* Aceite: `grep -c 'max-w-none dark:prose-invert' src/pages/PublicSignaturePage.tsx` deve retornar 0 (hoje 1); em 375, no cenário extremo, `document.documentElement.scrollWidth` = 375 (hoje 746) e o selo aparece inteiro
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E031 — Dar linha própria à busca de Insights, mostrar todas as categorias e caber no celular

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Busca e 11 filtros de categoria dividem uma linha só, que espreme a busca e esconde quatro categorias, e no celular as abas, o botão de gerar e os rótulos dos indicadores passam da borda.
* Usuário percebe: A busca volta a servir, dá para filtrar por qualquer categoria e, no celular, o botão de gerar aparece sem arrastar a tela para o lado.
* Evidência: `src/pages/insights/InsightsContent.tsx:58`, `src/pages/insights/InsightsContent.tsx:62`, `src/pages/insights/InsightsContent.tsx:63`, `src/pages/insights/InsightsContent.tsx:68`, `src/pages/Insights.tsx:173`, `src/pages/Insights.tsx:180` (1366 px: campo de busca com 54 px e 4 de 11 opções (Sentimento, Ação, Padrão, Sugestão) fora da vista; 1920 px: busca com 193 px; 375 px: conteúdo de 786 px em 375, botão "Gerar Novos Insights" em x=590 e o rótulo "Oportunidades" terminando em x=387)
* Mudança: InsightsContent.tsx:62: `flex flex-col sm:flex-row items-start sm:items-center gap-4` → `flex flex-col gap-3` · linha 63: `relative flex-1 max-w-md w-full` → `relative w-full max-w-md` · linhas 68 e 71: `<ScrollArea className="w-full sm:w-auto"><div className="flex items-center gap-2 pb-2">` → um só `<div className="flex gap-2 overflow-x-auto pb-1 sm:flex-wrap sm:overflow-visible sm:pb-0">`, apagando o import de ScrollArea · linhas 53 a 56: em `cls`, apagar o `bg-…/10` e deixar só a cor de texto (`text-primary`, `text-warning`, `text-destructive`, `text-success`) · linha 58: CardContent `p-4 flex items-center gap-4` → `p-4`, com dois blocos dentro: `<div className="flex items-center gap-2">` com o ícone (`w-5 h-5` na caixa `p-3 rounded-xl` → `h-4 w-4 shrink-0` com `s.cls`, sem caixa) e o número como está; embaixo, o rótulo, `text-sm` → `text-xs` · Insights.tsx:173: `flex items-center justify-between` → `flex flex-wrap items-center justify-between gap-3` (a rolagem interna das abas já vem do kit, pela E005)
* Arquivos: src/pages/Insights.tsx, src/pages/insights/InsightsContent.tsx
* Aceite: `grep -c 'ScrollArea className="w-full sm:w-auto"' src/pages/insights/InsightsContent.tsx` deve retornar 0 (hoje 1). A 1366 px a busca tem ao menos 320 px (hoje 54) e as 11 opções aparecem; a 375 px a área principal não rola para o lado (hoje 786 em 375) e os 4 rótulos ficam dentro do cartão
* Impacto: A · Esforço: P · Risco: B
* Depende de: E001, E005
* Status: [ ]

#### E032 — Mostrar conversão e LTV inteiros no Funil de vendas, no notebook e no celular

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: As duas grades não definem coluna para tela estreita, então a tabela mais larga estica os quadros além da tela, e no notebook a porcentagem de conversão e o LTV total ficam escondidos dentro do quadro.
* Usuário percebe: Dá para comparar canais e segmentos de relance, sem rolar tabela para o lado, e o gráfico aparece inteiro no celular.
* Evidência: `src/pages/FunilVendas.tsx:248`, `src/pages/FunilVendas.tsx:334`, `src/pages/FunilVendas.tsx:273`, `src/pages/FunilVendas.tsx:286`, `src/pages/FunilVendas.tsx:292`, `src/pages/FunilVendas.tsx:423` (375 px: 200 px de rolagem lateral (213 px com dado longo) e 4 quadros cortados à direita; 1366 px: 5 de 5 porcentagens de conversão invisíveis e a coluna LTV total cortada nas 5 linhas; em 1920 px cabem)
* Mudança: Linhas 248 e 334: `grid gap-4 lg:grid-cols-2` → `grid grid-cols-1 gap-4 xl:grid-cols-2` · tabela de canal: cabeçalho "Primeiros contatos" → "Contatos"; cabeçalho "Conversão" com `text-right`; na célula (linhas 285 a 293), a porcentagem vem antes da barra, `tabular-nums text-xs text-muted-foreground` → `text-sm font-medium tabular-nums`, contêiner `flex items-center justify-end gap-2`; barra `h-2 w-24` → `hidden h-2 w-16 2xl:block` · nas tabelas de canal e de LTV, cada TableHead e TableCell recebe `px-2` · células de LTV médio e LTV total (422 e 423) recebem `whitespace-nowrap`
* Arquivos: src/pages/FunilVendas.tsx
* Aceite: `grep -c 'grid gap-4 lg:grid-cols-2' src/pages/FunilVendas.tsx` deve retornar 0 (hoje 2). A 375 px a área principal não rola para o lado (hoje 200 px); a 1366 px as 5 porcentagens e os 5 valores de LTV total aparecem inteiros sem rolar a tabela
* Impacto: A · Esforço: P · Risco: B
* Depende de: E001
* Status: [ ]

#### E033 — Fazer o mapa de relacionamento ocupar o quadro, sem nomes empilhados e com indicadores legíveis

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A largura do mapa é medida uma única vez, durante o carregamento, e fica presa em 800 px; todo ponto escreve o nome numa tarja branca que cobre os vizinhos; e no celular os quatro indicadores ficam em colunas de 54 px.
* Usuário percebe: O mapa fica centrado e usa a tela inteira, o nome aparece quando a pessoa aproxima ou aponta, e os números e o botão de atualizar cabem no celular.
* Evidência: `src/components/network/NetworkVisualization.tsx:36`, `src/components/network/NetworkVisualization.tsx:40`, `src/components/network/NetworkVisualization.tsx:121`, `src/components/network/NetworkVisualization.tsx:155`, `src/components/network/NetworkVisualization.tsx:170`, `src/components/network/NetworkVisualization.tsx:177` (Desenho de 800 px em quadro de 936 px (1366) e de 1.490 px (1920), faixa vazia de 136 e 690 px; com 97 pontos mais da metade dos nomes fica parcialmente coberta e com 601 nenhum ponto aparece atrás das tarjas; 375 px: colunas com 30 px úteis, "Conexões" passa 27 px e o botão de atualizar termina em x=367 num quadro que acaba em 351)
* Mudança: Largura: trocar `window.addEventListener("resize")` (linhas 35 a 40) por ResizeObserver no contêiner, com `height` e `loading` nas dependências do efeito e largura 0 ignorada; contêiner da linha 196 com `min-w-0` · Nomes (linhas 118 a 124): escrever só em "Você", nos 5 de `stats.topInfluencers`, no ponto apontado, no selecionado, nos do caminho destacado, ou em todos quando `globalScale >= 1.5`; nome com mais de 24 letras termina em "…", inteiro no ponto apontado · Tarja `rgba(255, 255, 255, 0.9)` e texto `#1e293b` → `hsl()` dos tokens `--card` e `--foreground`, lidos com getComputedStyle uma vez por quadro, em `onRenderFramePre`, e guardados em `useRef`; `theme` de `useTheme()` entra nas dependências de `nodeCanvasObject`, para o mapa redesenhar ao trocar de tema · Cabeçalho (155): `flex items-center justify-between` → `flex flex-wrap items-center justify-between gap-2` · Indicadores (170): `grid grid-cols-4 gap-3` → `grid grid-cols-2 gap-2 sm:grid-cols-4`; cartão (177): `text-center` sai e o fundo por item vira `bg-muted/30`, e `motion.div` vira `div`, sem `whileHover` nem `whileTap`; `motion` sai do import da linha 3, que fica só com `AnimatePresence`; número (178): `text-2xl font-bold` com cor por item → `text-2xl font-semibold tabular-nums text-foreground`
* Arquivos: src/components/network/NetworkVisualization.tsx
* Aceite: `grep -cE 'rgba\(255, 255, 255, 0\.9\)|"grid grid-cols-4' src/components/network/NetworkVisualization.tsx` deve retornar 0 (hoje 2). A 375, 1366 e 1920 px, sem redimensionar a janela, a largura do desenho é igual à do contêiner (hoje 800 em 936 a 1366); a 1366 px com 97 pontos, no zoom inicial aparecem no máximo 7 nomes; a 375 px rótulos e números ficam dentro do próprio cartão
* Impacto: A · Esforço: M · Risco: B
* Depende de: E001
* Status: [ ]

#### E034 — Fazer a chave desligada aparecer no tema escuro e no claro

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Desligada, a chave tem trilho quase da cor do cartão e bolinha quase da cor do trilho; no tema escuro parece que não existe chave ali.
* Usuário percebe: Dá para ver de longe o que está ligado e o que está desligado.
* Evidência: `src/components/ui/switch.tsx:12`, `src/components/ui/switch.tsx:20`, `src/pages/NotificacoesConfig.tsx:92`, `src/pages/NotificacoesConfig.tsx:133`, `src/components/lead-scoring/ScoreRulesEditor.tsx:74` (Contraste calculado pelos tokens: no escuro, trilho sobre cartão 1,05:1 e bolinha sobre trilho 1,17:1; no claro, 1,31:1 e 1,25:1 (mínimo 3:1). Visto a 375, 1366 e 1920 px)
* Mudança: Trilho desligado: `data-[state=unchecked]:bg-input` → `data-[state=unchecked]:bg-muted-foreground/70` (calculado: trilho sobre cartão 3,60:1 no claro e 4,75:1 no escuro; bolinha sobre trilho 3,43:1 e 5,27:1) · bolinha `bg-background` e trilho ligado `bg-primary` não mudam
* Arquivos: src/components/ui/switch.tsx
* Aceite: `grep -c "data-\[state=unchecked\]:bg-input" src/components/ui/switch.tsx` deve retornar 0 (hoje 1). Em /notificacoes/configuracoes, nos dois temas, trilho desligado sobre cartão e bolinha sobre trilho medem ao menos 3:1
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E035 — Tornar legível a diferença encontrada na Auditoria de relacionamento

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O texto que diz qual dado diverge sai branco sobre rosa claro, em letra de 10 px, com data e nome de campo em formato técnico.
* Usuário percebe: A pessoa consegue ler o que está errado em cada contato, que é o motivo da tela existir.
* Evidência: `src/pages/CRMRelationshipAuditPage.tsx:127`, `src/pages/CRMRelationshipAuditPage.tsx:128` (1 bloco, repetido em toda linha de diferença; contraste calculado de 1,15:1 no tema claro (mínimo 4,5:1); visto a 1366 px claro)
* Mudança: Linha 127: `text-[10px] text-destructive-foreground bg-destructive/10 p-1.5 rounded` → `text-xs text-foreground bg-destructive/10 p-2 rounded-sm` · linha 128: rótulo `font-bold` → `font-semibold text-destructive` · valor de `expected` e `actual` que seja texto começando por `AAAA-MM-DDT` → `format(new Date(valor), "dd/MM/yyyy HH:mm")` do date-fns · `issue.type` passa por um mapa local: `last_contact_mismatch` → "Último contato", `count_mismatch` → "Quantidade de conversas", `relationship_score` → "Nota de relacionamento", tipo fora do mapa continua como vem · com `contact_not_found`, a linha mostra só "Contato não encontrado", sem "Diferença em" nem os dois valores
* Arquivos: src/pages/CRMRelationshipAuditPage.tsx
* Aceite: `grep -c "text-destructive-foreground bg-destructive/10" src/pages/CRMRelationshipAuditPage.tsx` deve retornar 0 (hoje 1). A 1366 px no tema claro o texto da diferença mede ao menos 4,5:1 (hoje 1,15:1) e tem 12 px
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E036 — Abrir o relatório escolhido à vista de quem clicou na Biblioteca de relatórios

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O painel do relatório abre depois da grade inteira de cartões, fora da tela, e quem clica só vê a borda do cartão mudar.
* Usuário percebe: Clicou no relatório, os filtros e o botão "Gerar relatório" aparecem na hora.
* Evidência: `src/pages/BibliotecaRelatorios.tsx:65`, `src/pages/BibliotecaRelatorios.tsx:67`, `src/pages/BibliotecaRelatorios.tsx:75` (1366×768: clique no 1º dos 73 cartões da aba (y=318) e o botão "Gerar relatório" aparece em y=2579, 1.811 px abaixo da dobra, com a página ainda no topo; a 375 px a página tem 6.746 px)
* Mudança: Em `lista()`, mover a linha 75 (PainelRelatorio) para antes da grade da linha 65 · o Card do painel ganha `ref`, `tabIndex={-1}` e `scroll-mt-20`; em um `useEffect` que roda ao montar o PainelRelatorio (ele já tem `key` por relatório), chamar `scrollIntoView({ block: "nearest" })` e depois `focus({ preventScroll: true })` no Card · botão "Fechar" (`variant="ghost" size="sm"`) no cabeçalho do painel, que chama a nova propriedade `onFechar`, passada por `lista()` como `() => setAberto(null)`
* Arquivos: src/pages/BibliotecaRelatorios.tsx
* Aceite: A 1366×768, clicar em qualquer cartão, inclusive no último da aba, deixa o botão "Gerar relatório" dentro da tela, com y menor que 768 (hoje 2579)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E037 — Fazer o painel lateral do Intelligence caber no notebook e deixar uma legenda só, com as cores certas

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O mapa empurra a coluna da direita para fora da tela do notebook, e o quadro mostra duas legendas que dizem cores diferentes das desenhadas.
* Usuário percebe: Os painéis de favoritos e de telas salvas aparecem inteiros e a legenda diz o que cada cor significa de verdade.
* Evidência: `src/pages/Intelligence.tsx:257`, `src/pages/Intelligence.tsx:258`, `src/components/intelligence/GraphTab.tsx:284`, `src/components/intelligence/GraphTab.tsx:286`, `src/components/network/NetworkVisualization.tsx:217`, `src/hooks/useNetworkGraph.ts:47` (1366 px, todos os cenários: a área principal rola 122 px para o lado e o painel de 240 px mostra cerca de 118; 2 legendas em conflito: empresa é desenhada em roxo (#8b5cf6), uma legenda diz azul e a outra ciano, e "Deal" está na legenda mas não existe no mapa; em 1920 px a coluna cabe)
* Mudança: Intelligence.tsx:257: `lg:grid-cols-[1fr_240px]` → `lg:grid-cols-[minmax(0,1fr)_240px]`; linha 258: `<div>` → `<div className="min-w-0">` · GraphTab.tsx: tirar o bloco `<GraphLegend … />` (284 a 290) e o import da linha 9, e apagar src/components/intel/GraphLegend.tsx, que fica sem uso (`kpis` continua usado nas linhas 118 a 127) · useNetworkGraph.ts:45: exportar NODE_COLORS · NetworkVisualization.tsx:217 e 218: a bolinha da legenda troca a classe `bg-*` por `style={{ backgroundColor }}` lendo NODE_COLORS (you, company, contact_high, contact_medium, contact_low) · a regra de quais nomes aparecem e a medida da largura já vêm da E033
* Arquivos: src/pages/Intelligence.tsx, src/components/intelligence/GraphTab.tsx, src/components/intel/GraphLegend.tsx, src/components/network/NetworkVisualization.tsx, src/hooks/useNetworkGraph.ts
* Aceite: `grep -hF -e "grid-cols-[1fr_240px]" -e "<GraphLegend" src/pages/Intelligence.tsx src/components/intelligence/GraphTab.tsx | wc -l` deve retornar 0 (hoje 2). Em 1366×768, /intelligence não rola para o lado (hoje 122 px) e mostra uma legenda, com a cor de Empresas igual à dos pontos de empresa
* Impacto: A · Esforço: M · Risco: M
* Depende de: E033
* Status: [ ]

#### E038 — Fazer as barras do gráfico DISC aparecerem no Marketing

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A barra tem altura em porcentagem dentro de uma caixa sem altura, então fica com 0 px e o cartão mostra só as letras D, I, S e C.
* Usuário percebe: O gráfico mostra quantos contatos há em cada perfil, em vez de um cartão vazio no topo da tela.
* Evidência: `src/pages/MarketingHub.tsx:139`, `src/pages/MarketingHub.tsx:145`, `src/pages/MarketingHub.tsx:146`, `src/pages/MarketingHub.tsx:149` (375, 1366 e 1920 px, cenários cheio e extremo: 0 de 4 barras visíveis em um cartão de cerca de 247 px de altura, o primeiro bloco da tela)
* Mudança: Linha 139: `flex items-end gap-2 h-24 pt-4` → `flex items-end gap-2 h-32` · linha 145: `flex-1 flex flex-col items-center gap-2` → acrescentar `h-full` · linha 146: `w-full bg-primary/10 rounded-t-sm relative group` → `flex w-full flex-1 items-end rounded-t-sm bg-muted` · acima do trilho, a contagem do perfil em `text-xs tabular-nums` · se as quatro contagens forem 0, no lugar das colunas entra a frase "Nenhum contato com perfil DISC ainda." em `text-sm text-muted-foreground`
* Arquivos: src/pages/MarketingHub.tsx
* Aceite: `grep -c "w-full bg-primary/10 rounded-t-sm relative group" src/pages/MarketingHub.tsx` deve retornar 0 (hoje 1). A 1366 px, cenário cheio, a barra do perfil com maior contagem mede ao menos 40 px de altura (hoje 0)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E039 — Devolver largura ao nome da pergunta no editor de formulário

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Chave, rótulo, tipo e lixeira dividem uma linha só, e o rótulo, que é o texto que o cliente lê, fica com quase nada.
* Usuário percebe: O nome da pergunta aparece inteiro enquanto é editado, no notebook e no celular.
* Evidência: `src/components/marketing/FormBuilder.tsx:63`, `src/components/marketing/FormBuilder.tsx:69`, `src/components/marketing/FormBuilder.tsx:75`, `src/components/marketing/FormBuilder.tsx:78`, `src/components/marketing/FormBuilder.tsx:87` (1366 px, cenário cheio: o campo do rótulo fica com cerca de 10 px de texto útil e "Nome" aparece cortado; a 375 px os campos saem da tela)
* Mudança: Linha 63: `flex items-center gap-2` → `grid grid-cols-[16px_minmax(0,1fr)_32px] items-center gap-2 sm:grid-cols-[16px_minmax(0,1fr)_128px_32px]` · linha 64: GripVertical ganha `shrink-0` · rótulo (75): `flex-1 text-sm` → `w-full min-w-0 text-sm` · tipo (78): `w-32 text-xs` → `order-last col-span-2 col-start-2 w-full text-xs sm:order-none sm:col-auto`, para descer de linha só no celular · o campo da chave (65 a 70, `w-32`) sai da primeira linha e vira o primeiro item da segunda · linha 87: `flex items-center gap-3 pl-6` → `flex flex-wrap items-center gap-2 pl-6`; texto de exemplo (96): `flex-1 text-xs` → `min-w-40 flex-1 text-xs`
* Arquivos: src/components/marketing/FormBuilder.tsx
* Aceite: `grep -c 'className="flex-1 text-sm"' src/components/marketing/FormBuilder.tsx` deve retornar 0 (hoje 1). Em /marketing/forms/:id, a 1366 e a 375 px, o campo do rótulo tem ao menos 120 px de largura e nenhum campo sai do cartão
* Impacto: A · Esforço: P · Risco: B
* Depende de: E001
* Status: [ ]

#### E040 — Tornar legíveis as prévias de WhatsApp, e-mail e redes no tema escuro

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: O fundo da prévia é branco fixo e o texto segue o tema, então no escuro fica quase branco sobre branco, e o horário sai da bolha.
* Usuário percebe: Quem escreve consegue ler a mensagem do jeito que ela vai chegar, em qualquer tema.
* Evidência: `src/components/crm/copywriting/CopyAnalyzer.tsx:142`, `src/components/crm/copywriting/CopyAnalyzer.tsx:143`, `src/components/crm/copywriting/CopyAnalyzer.tsx:145`, `src/components/crm/copywriting/CopyAnalyzer.tsx:168`, `src/components/crm/copywriting/CopyAnalyzer.tsx:178` (3 prévias (WhatsApp, e-mail e redes); 1366 px escuro, todos os cenários: 1,16:1 no texto (mínimo 4,5:1); no claro está legível)
* Mudança: Fundo da conversa (142): `bg-[#e5ddd5]` → `bg-muted` · bolha (143): `bg-white` → `flow-root bg-card text-card-foreground`, para o horário caber dentro · e-mail (168) e rede (178): `bg-white` → `bg-card text-card-foreground`
* Arquivos: src/components/crm/copywriting/CopyAnalyzer.tsx
* Aceite: `sed -n '141,148p;167,190p' src/components/crm/copywriting/CopyAnalyzer.tsx | grep -cE 'bg-white|#e5ddd5'` deve retornar 0 (hoje 4). Em /crm/copywriting, nos dois temas, o texto das três prévias mede ao menos 4,5:1 (hoje 1,16:1 no escuro) e o "12:00" fica dentro da bolha
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E041 — Prender o campo de pergunta na tela do Assistente e arrumar a lista de conversas

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: Os dois painéis crescem junto com a lista de conversas e levam o campo de digitar para o fim da página, e na lista o título longo é cortado seco e empurra o alfinete, fixar e excluir para fora.
* Usuário percebe: Quem abre o Assistente vê sempre o campo de pergunta; a lista rola sozinha ao lado, o nome comprido termina em "…" e os botões de fixar e excluir voltam a aparecer.
* Evidência: `src/pages/Assistente.tsx:69`, `src/pages/Assistente.tsx:71`, `src/pages/Assistente.tsx:77`, `src/pages/Assistente.tsx:91`, `src/pages/Assistente.tsx:108`, `src/pages/Assistente.tsx:109` (1366 px com 48 conversas: página de 2.679 px, campo de pergunta fora da primeira tela e painel direito vazio; cenário extremo: 5.383 px; 1366 e 1920 px: título cortado sem reticências e nenhum alfinete visível)
* Mudança: Grade (69): acrescentar `grid-rows-[minmax(0,10rem)_minmax(0,1fr)] lg:grid-rows-[minmax(0,1fr)]` · os dois `Card className="flex flex-col"` (71 e 108) → `flex min-h-0 flex-col` · as duas `ScrollArea className="flex-1"` (77 e 131) → `min-h-0 flex-1` · linha 109: `!activeThreadId && messages.length === 0` → `messages.length === 0 && !sending`, para a tela "Como posso ajudar hoje?" valer também em conversa aberta sem mensagem · linha 91: `<span className="text-xs flex-1 truncate">` → `<span className="min-w-0 flex-1 truncate text-xs" title={t.title}>` · as reticências dependem do ajuste da área de rolagem do kit, feito na E003
* Arquivos: src/pages/Assistente.tsx
* Aceite: `grep -cE 'Card className="flex flex-col"|ScrollArea className="flex-1"|text-xs flex-1 truncate' src/pages/Assistente.tsx` deve retornar 0 (hoje 5). Em 1366×768 com 48 conversas o campo de pergunta está visível sem rolar a página, o título longo termina em "…" e o alfinete das conversas fixadas aparece
* Impacto: A · Esforço: P · Risco: B
* Depende de: E003
* Status: [ ]

#### E042 — Parar o selo de situação que sai do cartão na Central de Administração

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: No notebook os quatro cartões do topo ficam estreitos e a linha de título e selo não quebra: o selo cobre o fim do título e sai pela direita.
* Usuário percebe: Dá para ler de relance se sistema, banco, integrações e segurança estão bem, sem um cartão em cima do outro.
* Evidência: `src/pages/AdminDashboard.tsx:47`, `src/pages/AdminDashboard.tsx:52`, `src/pages/AdminDashboard.tsx:186` (1366 px, claro e escuro, em todos os cenários: 4 de 4 cartões com cerca de 183 px de largura e selo passando de 14 a 29 px da borda; em 1920 e 375 px está certo)
* Mudança: Linha 186: `sm:grid-cols-2 lg:grid-cols-4 gap-4` → `sm:grid-cols-2 2xl:grid-cols-4 gap-4` · linha 47: `flex items-start justify-between mb-2` → `flex flex-wrap items-center justify-between gap-2 mb-2` · linha 52: Badge ganha `className="shrink-0"`
* Arquivos: src/pages/AdminDashboard.tsx
* Aceite: `grep -c "sm:grid-cols-2 lg:grid-cols-4 gap-4" src/pages/AdminDashboard.tsx` deve retornar 0 (hoje 1). Em /admin a 1366 px nenhum dos 4 selos passa da borda do próprio cartão (hoje 14 a 29 px) nem encosta no título
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E043 — Trazer de volta para a tela do celular os botões Aprovar e Rejeitar da redefinição de senha

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A linha do pedido põe e-mail e dois botões lado a lado sem permitir quebra: no celular os botões cobrem o e-mail e "Rejeitar" sai da tela.
* Usuário percebe: Quem recebe o aviso no celular consegue aprovar ou rejeitar o pedido ali mesmo.
* Evidência: `src/pages/admin/AdminSegurancaPage.tsx:41`, `src/pages/admin/AdminSegurancaPage.tsx:43`, `src/pages/admin/AdminSegurancaPage.tsx:48`, `src/pages/admin/AdminSegurancaPage.tsx:55`, `src/components/admin/PasswordResetApproval.tsx:26`, `src/components/admin/PasswordResetApproval.tsx:31` (375 px: a área principal rola 90 px para o lado em /admin/seguranca (361 no cenário extremo) e 63 px em /admin (334 no extremo))
* Mudança: AdminSegurancaPage.tsx:41: `flex items-center justify-between p-3` → `flex flex-col gap-2 p-3 sm:flex-row sm:items-center sm:justify-between`; PasswordResetApproval.tsx:26: a mesma troca, mantendo `p-2` · nas duas, o bloco do e-mail (42 e 27) ganha `min-w-0`, o e-mail (43 e 28) ganha `truncate` e `title={r.email}`, e o bloco dos botões (48 e 31) ganha `shrink-0` · na linha dos já resolvidos de AdminSegurancaPage.tsx (55 a 60): `gap-2` no contêiner, `min-w-0` no bloco, `truncate` com `title` no e-mail e `shrink-0` no selo
* Arquivos: src/pages/admin/AdminSegurancaPage.tsx, src/components/admin/PasswordResetApproval.tsx
* Aceite: A 375 px, nos cenários cheio e extremo, a área principal rola 0 px para o lado em /admin/seguranca e em /admin (hoje 90 e 63) e os dois botões aparecem inteiros
* Impacto: A · Esforço: P · Risco: B
* Depende de: E001
* Status: [ ]

#### E044 — Pôr em linha as 15 abas de Análise de PNL, que hoje caem uma embaixo da outra

* Onda: 1 Quebras de design
* Tipo: Correção
* Problema: A lista de abas pede `grid-cols-14`, que o Tailwind não gera porque o padrão vai até 12, e sem colunas as abas caem uma embaixo da outra.
* Usuário percebe: As abas ficam numa faixa só, como nas outras telas, em vez de empurrar o conteúdo para baixo.
* Evidência: `src/pages/NLPAnalytics.tsx:142`, `src/pages/NLPAnalytics.tsx:146` (1 uso da classe, ausente do CSS de produção, com 15 abas dentro. NÃO VERIFICADO VISUALMENTE)
* Mudança: Linha 142: `grid w-full grid-cols-14` → `flex h-auto w-full flex-wrap justify-start`, sem mudar a ordem nem o conteúdo das abas
* Arquivos: src/pages/NLPAnalytics.tsx
* Aceite: `grep -rhoE 'grid-cols-1[3-9]' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx | wc -l` deve retornar 0 (hoje 1). Em /nlp-analytics a 1366 px as 15 abas ocupam no máximo duas linhas
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]


### Onda 2: Fundação (10 etapas)

#### E045 — Trocar o texto branco por azul-noite em cima das cores de botão e selo

* Onda: 2 Fundação
* Tipo: Correção
* Problema: Texto branco sobre o azul da marca, o céu, o turquesa e o verde fica abaixo do contraste mínimo nos dois temas.
* Usuário percebe: Os botões principais e os selos coloridos ficam fáceis de ler, com a mesma cor de marca.
* Evidência: `src/index.css:69`, `src/index.css:73`, `src/index.css:86`, `src/index.css:265`, `src/index.css:387`, `src/components/crm/commercial/components/SocialMatchDetails.tsx:72` (Branco sobre primary 2,85:1; secondary 2,94:1; accent 2,84:1 no claro e 1,87:1 no escuro; success 2,30:1 (mínimo 4,5:1); 15 declarações de texto branco em 3 blocos de tema)
* Mudança: Em src/index.css, nos três blocos de tema (`:root`, `.dark`, `html:not(.light)`): `--primary-foreground`, `--secondary-foreground`, `--accent-foreground`, `--success-foreground` e `--info-foreground` de `0 0% 100%` → `232 38% 12%` · o vermelho não muda aqui e nenhuma cor de fundo da marca muda · fundos escuros fixos, que precisam seguir com letra branca, recebem a classe `[--primary-foreground:0_0%_100%]` no mesmo elemento: SocialMatchDetails.tsx:72 e 194, NeuroDominanceTab.tsx:172 e os dois avatares de CompanyCardWithContext.tsx:135 e 181 (se o fundo desses blocos for trocado depois, a classe sai junto) · FloatingQuickActions.tsx:101, se o arquivo ainda existir (a E006 o apaga): `bg-muted-foreground hover:bg-muted-foreground/90` → a mesma classe mais `text-background` · BestTimeHeatmapCard.tsx:13: `bg-success/55 text-success-foreground` → `bg-success/55 text-foreground` · onde a cor de texto do botão era usada sobre card: DailyKpisWidget.tsx:14 e CompleteDashboardWidget.tsx:13, `text-accent-foreground` → `text-accent` (ícones); ProactiveIntelligencePanel.tsx:186, `text-accent-foreground` → `text-foreground`; annotationCategories.ts:32, `hsl(var(--accent-foreground))` → `hsl(var(--accent))`
* Arquivos: src/index.css, src/components/crm/commercial/components/SocialMatchDetails.tsx, src/components/contact-detail/behavioral-tab/NeuroDominanceTab.tsx, src/components/company-card/CompanyCardWithContext.tsx, src/components/quick-actions/FloatingQuickActions.tsx, src/components/dashboard/BestTimeHeatmapCard.tsx, src/components/dashboard/widgets/DailyKpisWidget.tsx, src/components/dashboard/widgets/CompleteDashboardWidget.tsx, src/components/proactive-intelligence/ProactiveIntelligencePanel.tsx, src/components/interactions/insights/annotationCategories.ts
* Aceite: `grep -cE "^ +--(primary|secondary|accent|success|info)-foreground: 0 0% 100%" src/index.css` deve retornar 0 (hoje 15) e `grep -rhoF "[--primary-foreground:0_0%_100%]" src --include=*.tsx | wc -l` deve retornar 5 (hoje 0). O botão "Novo" de /contatos mede ao menos 4,5:1 nos dois temas (hoje 2,85:1)
* Impacto: A · Esforço: P · Risco: M
* Depende de: E022, E027
* Status: [ ]

#### E046 — Criar o tom legível das cores para quando elas viram texto ou ícone

* Onda: 2 Fundação
* Tipo: Correção
* Problema: A mesma cor serve de fundo e de texto: como texto, no tema claro, nenhuma das sete alcança o contraste mínimo, e o vermelho é claro demais para a letra branca que leva em cima.
* Usuário percebe: No tema claro, links, valores, avisos e ícones coloridos deixam de parecer apagados.
* Evidência: `tailwind.config.ts:41`, `tailwind.config.ts:46`, `src/index.css:68`, `src/index.css:85`, `src/index.css:88`, `src/index.css:91` (61 de 75 pares de cor reprovam no tema claro e 19 de 75 no escuro; 9.074 textos com falha de contraste nas 159 telas em tema claro; branco sobre o vermelho a 2,75:1 no claro e 3,78:1 no escuro)
* Mudança: Em src/index.css, no `:root`: `--primary-text: 214 100% 43%`, `--secondary-text: 206 88% 37%`, `--accent-text: 28 80% 34%`, `--success-text: 142 55% 30%`, `--warning-text: 48 95% 25%`, `--destructive-text: 0 72% 45%`, `--info-text: 214 100% 43%` · nos dois blocos escuros, na mesma ordem: `214 100% 65%`, `206 88% 56%`, `172 66% 50%`, `142 71% 45%`, `38 92% 50%`, `0 84% 66%`, `217 91% 64%` · no fim do `@layer base`, a regra `.bg-sidebar, .intel-surface { … }` com os mesmos sete valores do escuro, porque o menu lateral e a área Intelligence são escuros também no tema claro · `--destructive`: `0 72% 70%` → `0 72% 45%` no claro e `0 84% 60%` → `0 84% 50%` nos dois blocos escuros; `--destructive-foreground` continua branco · em tailwind.config.ts, dentro de `theme.extend`: `textColor: { primary: { DEFAULT: "hsl(var(--primary-text))" }, … }` para as sete cores; `text-<cor>-foreground` e `text-<cor>/70` seguem funcionando (testado no Tailwind do projeto) · a letra D do perfil DISC, sobre o vermelho, volta a branco: ContactDetailHeader.tsx:55, `bg-destructive` → `bg-destructive text-destructive-foreground`; DISCTrainingMode.tsx:65 e 66, o texto de cada perfil vai para dentro de `color` (`text-destructive-foreground` no D, `text-primary-foreground` nos outros três) e sai da classe da linha 66 · nenhuma outra tela é editada
* Arquivos: src/index.css, tailwind.config.ts, src/components/contact-detail/ContactDetailHeader.tsx, src/components/disc/DISCTrainingMode.tsx
* Aceite: `grep -cE -- "--(primary|secondary|accent|success|warning|destructive|info)-text:" src/index.css` deve retornar 28, 7 em cada um dos 3 blocos de tema e 7 na regra das áreas escuras (hoje 0); `grep -c "textColor" tailwind.config.ts` deve retornar 1 (hoje 0); `grep -cE "^ +--destructive: 0 (72% 70%|84% 60%);" src/index.css` deve retornar 0 (hoje 3). `text-primary` sobre card no tema claro mede ao menos 4,5:1 (hoje 2,85:1) e, sobre o menu lateral, o mesmo que no escuro
* Impacto: A · Esforço: P · Risco: M
* Depende de: E010, E045
* Status: [ ]

#### E047 — Impedir que o tamanho do texto suma quando ele também recebe cor

* Onda: 2 Fundação
* Tipo: Correção
* Problema: A função que junta classes (`twMerge`) não conhece os papéis de texto do projeto e os confunde com cor: `text-h1 text-muted-foreground` vira só `text-muted-foreground`, e o tamanho some.
* Usuário percebe: Títulos e textos passam a sair no tamanho certo mesmo quando também recebem cor.
* Evidência: `src/lib/utils.ts:5`, `src/components/ui/typography.tsx:31`, `src/index.css:552` (1 chamada de twMerge sem extensão; 10 papéis de texto afetados, mais o canto `rounded-card`, as sombras `shadow-soft` a `shadow-intense` e as camadas `z-modal` e afins, que não se anulam com as classes padrão (medido em node). NÃO VERIFICADO VISUALMENTE)
* Mudança: Em src/lib/utils.ts, `twMerge(clsx(inputs))` → função criada com `extendTailwindMerge({ extend: { classGroups: { "font-size": [{ text: ["display","h1","h2","h3","h4","lead","body","small","caption","eyebrow","metric"] }], rounded: [{ rounded: ["card"] }], shadow: [{ shadow: ["soft","medium","strong","intense","inner-sm"] }], z: [{ z: ["dropdown","sticky","fixed","overlay","modal-backdrop","modal","popover","tooltip","toast","max"] }] } } })` · criar utils.test.ts (arquivo novo em src/lib/__tests__/) com quatro pares: `text-h1 text-muted-foreground` mantém os dois; `text-sm text-h1` fica `text-h1`; `z-50 z-modal` fica `z-modal`; `shadow-md shadow-soft` fica `shadow-soft`
* Arquivos: src/lib/utils.ts, utils.test.ts (arquivo novo em src/lib/__tests__/)
* Aceite: `grep -L 'extendTailwindMerge' src/lib/utils.ts | wc -l` deve retornar 0 (hoje 1) e `npx vitest run utils.test.ts (arquivo novo em src/lib/__tests__/)` passa com os quatro pares
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E048 — Fixar os papéis de texto na escala do padrão e criar o de número de destaque

* Onda: 2 Fundação
* Tipo: Padronização
* Problema: Os papéis de texto crescem com a largura da tela e trazem peso 700, maiúsculas, espaçamento de letra e cor embutidos, e falta o papel de número de destaque.
* Usuário percebe: Título e corpo ficam com o mesmo tamanho em todas as telas, no notebook e no monitor grande.
* Evidência: `src/index.css:554`, `src/index.css:551`, `src/index.css:552`, `src/index.css:555`, `src/index.css:559`, `src/index.css:560` (7 dos 10 papéis com tamanho variável, maiúsculas ou espaçamento largo; `.text-metric` não existe; só o componente Typography os escreve, usado em 4 arquivos do Painel e na página /design-system. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em src/index.css:551-560, cada papel passa a ter tamanho, linha, peso e `letter-spacing` fixos: small 12/16 px 400 0 · body 14/20 400 0 · lead 16/24 400 0 · h4 14/20 600 0 · h3 16/24 600 0 · h2 18/24 600 -0.01em · h1 24/32 600 -0.02em · metric 30/36 600 -0.02em (novo) · display 36/44 700, só em vitrine · caption e eyebrow 12/16 500 0, sem maiúsculas · sai toda cor de dentro dos papéis; para o Painel não mudar de cor, em typography.tsx lead, small e caption recebem `text-muted-foreground` e eyebrow recebe `text-primary` · nas telas que já usem `text-small` ou `text-lead` sem classe de cor, acrescentar `text-muted-foreground`
* Arquivos: src/index.css, src/components/ui/typography.tsx; conferir `grep -rnE "text-(small|lead)" src --include=*.tsx`
* Aceite: `grep -cE '^ *\.text-(display|h[1-4]|lead|body|small|caption|eyebrow) .*(md:text|uppercase|tracking-wide)' src/index.css` deve retornar 0 (hoje 7) e `grep -c '\.text-metric' src/index.css` deve retornar 1 (hoje 0). Um `text-h1` mede 24 px a 375, 1366 e 1920 px
* Impacto: A · Esforço: P · Risco: B
* Depende de: E047
* Status: [ ]

#### E049 — Unir os dois blocos de cores do tema escuro em um só

* Onda: 2 Fundação
* Tipo: Padronização
* Problema: O tema escuro está escrito duas vezes, em `.dark` e em `html:not(.light)`, e mudar uma cor num bloco só deixa o tema diferente conforme a classe aplicada.
* Usuário percebe: O tema escuro fica igual do primeiro instante ao fim do carregamento, e um ajuste de cor vale de uma vez.
* Evidência: `src/index.css:248`, `src/index.css:374`, `src/index.css:277`, `src/index.css:395` (1 bloco repetido, linhas 248 a 371 e 374 a 479: 81 variáveis em cada, com os mesmos nomes e valores (conferido por script). NÃO VERIFICADO VISUALMENTE)
* Mudança: Seletor `.dark {` da linha 248 → `html:not(.light), .dark {` na mesma linha · apagar o segundo bloco inteiro, da linha 373 à 479 (a chave da linha 480 fecha o `@layer base` e fica) · antes de apagar, comparar por script os nomes e valores dos dois blocos; se algum diferir, vale o de `.dark` · o texto `.dark` precisa continuar no arquivo, porque src/__tests__/ui-improvements-verification.test.ts o procura
* Arquivos: src/index.css
* Aceite: `grep -cE '^  html:not\(\.light\) \{' src/index.css` deve retornar 0 (hoje 1) e `grep -cE '^ *--background: 232 33% 6%;' src/index.css` deve retornar 1 (hoje 2). Com a classe `dark` e sem classe nenhuma no `<html>`, a cor de fundo é a mesma
* Impacto: M · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E050 — Deixar um único contorno de foco, visível no tema claro e sem deformar o canto

* Onda: 2 Fundação
* Tipo: Correção
* Problema: Há seis regras globais de foco disputando: a última troca o canto do elemento focado pelo do elemento pai, e no tema claro sobra um contorno quase invisível.
* Usuário percebe: Quem navega com a tecla Tab enxerga sempre onde está, e o botão ou campo não muda de forma ao ser selecionado.
* Evidência: `src/index.css:103`, `src/index.css:512`, `src/index.css:520`, `src/index.css:526`, `src/index.css:1006`, `src/index.css:1135` (6 regras globais (512, 520, 526, 1003, 1008 e 1135); medido em tela: o canto do item do menu passa de 10 para 0 px ao receber foco e o do aviso de 8 para 0; contorno no claro com 20% de opacidade; `--ring` a 2,85:1 sobre branco (mínimo 3:1); 258 dos 294 botões sem estilo próprio dependem delas)
* Mudança: Em `@layer base`, linhas 512 a 514 → `*:focus-visible { outline: 2px solid hsl(var(--ring)); outline-offset: 2px; }`, sem sombra e sem canto · apagar as linhas 520 a 529 e 1002 a 1010 · em 1135 a 1139, `.intel-surface :focus-visible` fica só com `outline-color: hsl(var(--intel-accent))` · no `:root` (103): `--ring: 214 100% 65%` → `214 100% 43%` (5,73:1 sobre branco); no escuro continua 65% · `--sidebar-ring` não muda, porque a barra lateral é escura nos dois temas · os componentes do kit com `focus-visible:ring-2 ring-ring` não mudam
* Arquivos: src/index.css
* Aceite: `grep -cE '^ *(\.dark )?\*:focus-visible|^ +button:focus-visible|^ +border-radius: inherit;|\.dark button:focus-visible' src/index.css` deve retornar 1 (hoje 6) e `grep -cE -- '--ring: 214 100% 43%;' src/index.css` deve retornar 1 (hoje 0). Com Tab em /contatos, nos dois temas, o contorno aparece inteiro e o canto do item continua com o mesmo raio
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E051 — Fixar os cantos em 4, 8 e 12 px e trocar os que estão fora dessa escala

* Onda: 2 Fundação
* Tipo: Padronização
* Problema: Os três passos de canto valem 8, 10 e 12 px, quase iguais, o que faz a caixa de seleção parecer botão redondo; e as telas ainda usam cantos maiores e valores soltos.
* Usuário percebe: A caixa de seleção volta a ser quadrada e se distingue da opção única; cards, botões e selos lado a lado deixam de ter curvas diferentes.
* Evidência: `tailwind.config.ts:97`, `src/components/ui/checkbox.tsx:14`, `src/components/ui/tabs.tsx:15`, `src/components/ui/stat-card.tsx:108`, `src/components/analytics/AnalyticsShared.tsx:94`, `src/components/ui/drawer.tsx:40` (1 linha de configuração que atinge 422 usos de rounded-md e 110 de rounded-sm; 635 usos fora da escala: 409 `rounded`, 159 `rounded-xl`, 43 `2xl`, 6 `3xl` e 18 outros. NÃO VERIFICADO VISUALMENTE)
* Mudança: tailwind.config.ts:97: `md: "calc(var(--radius) - 2px)"` → `"calc(var(--radius) - 4px)"` (8 px); `sm: "calc(var(--radius) - 4px)"` → `"calc(var(--radius) - 8px)"` (4 px); `lg` segue 12 px · nas telas: `rounded-xl`, `rounded-2xl`, `rounded-3xl`, `rounded-card`, `rounded-[20px]`, `rounded-[24px]` e `rounded-[28px]` → `rounded-lg`; `rounded-t-xl` e `rounded-t-[10px]` → `rounded-t-lg`; `rounded` e `rounded-[2px]` → `rounded-sm` · depois, tirar `card`, `2xl` e `3xl` de tailwind.config.ts:99-100 e `--radius-card` de src/index.css:215
* Arquivos: tailwind.config.ts, src/index.css e `grep -rlE 'rounded(-[trbl]{1,2})?-(xl|2xl|3xl|card|\[)|rounded[" ]' src --include=*.tsx`
* Aceite: `grep -cE 'md: "calc\(var\(--radius\) - 2px\)"' tailwind.config.ts` deve retornar 0 (hoje 1) e `grep -rhoP '(?<![\w-])rounded(-[trbl]{1,2})?(-(xl|2xl|3xl|card|\[[0-9.]+(px|rem)\]))(?![\w-])|(?<![\w-])rounded(?=[\s"\x60])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` deve retornar 0 (hoje 635)
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E052 — Usar a escala nomeada de camadas no kit e nos elementos flutuantes

* Onda: 2 Fundação
* Tipo: Padronização
* Problema: O projeto já tem camadas com nome (`z-modal`, `z-tooltip`), mas ninguém usa: janela, menu, dica, gaveta e botões flutuantes disputam o mesmo `z-50`, e outros pulam para 100, 1000 e 9999.
* Usuário percebe: Janela aberta cobre os botões flutuantes e a saudação; dica e menu aparecem por cima dela, sempre.
* Evidência: `src/components/ui/dialog.tsx:39`, `src/components/ui/tooltip.tsx:20`, `src/components/quick-add/QuickAddButton.tsx:186`, `src/components/companies/CompaniesInlineMap.tsx:59`, `src/components/onboarding/OnboardingTour.tsx:226`, `src/components/dashboard/WelcomeGreetingPopup.tsx:74` (67 usos de camada numérica de 20 para cima e 0 usos da escala nomeada; medido a 375 px: a saudação (camada 100) aparece por cima da janela de criação rápida e cobre o botão Salvar)
* Mudança: Fundo de dialog, alert-dialog, sheet, drawer, menu do celular (MobileSidebarDrawer:71) e "Mais opções" (MobileBottomNav:88) → `z-modal-backdrop`; o conteúdo deles → `z-modal` · select, dropdown-menu, context-menu, popover e FeatureSpotlight → `z-popover`; ExportFormatMenu → `z-dropdown`; tooltip → `z-tooltip`; toast, comemorações (MiniCelebration, CelebrationProvider) e SkipNav (`focus:`) → `z-toast` · cabeçalhos (AppLayout:185 e MobileHeader:67) → `z-sticky`; Header:50 só se a E004 ainda não tiver sido feita, porque ela o passa para `relative`, sem camada · pilha de botões (AppLayout:298), barra inferior (MobileBottomNav:152), AskCrmChat, FloatingQuickActions (se ainda existir; a E006 o apaga), SlowQueryIndicator, GlobalSyncIndicator, WelcomeGreetingPopup, WhatsNewModal, InstallPrompt, NetworkComponents, NotificationAndMisc:40, 89 e 153, PreContactBriefing, SwipeBackIndicator, BulkActionsBar, InteractionBatchActions, RouteProgressBar e ScrollProgressBar → `z-fixed` · telas cheias (OnboardingTour:197, VoiceSearchOverlay, MeetingMode, IntelTourOverlay, KeyboardMapOverlay, NotificationAndMisc:197) → `z-modal` · dentro do próprio componente: QuickAddButton:177 → `z-0`; QuickAddButton:186, ScrollToTopButton, OnboardingTour:226, calendar, sidebar-layout, CompanyCardWithContext e ContactCardWithContext → `z-10`; faixas coladas de ContatosContent:169, AdvancedSearchBar:142 e TimelineFilterBar:44 → `z-dropdown`, que fica acima dos cartões e abaixo do cabeçalho · CompaniesInlineMap:59 → `z-10`, com `className="isolate"` no MapContainer da linha 65 · em src/index.css, `focus:z-[100]` (517) → `focus:z-toast` e `z-index: 100` (1152) → `var(--z-toast)`, para o atalho "Pular para o conteúdo" não ficar atrás do cabeçalho
* Arquivos: src/index.css e `grep -rlE 'z-(20|30|40|50|\[)' src --include=*.tsx`
* Aceite: `grep -rhoP '(?<![\w-])z-(20|30|40|50|\[[0-9]{2,}\])(?![\w-])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx | wc -l` deve retornar 0 (hoje 67). A 375 px, com a janela de criação rápida aberta, a saudação fica atrás dela e o botão Salvar é clicável; um seletor aberto dentro de janela aparece por cima dela
* Impacto: A · Esforço: M · Risco: M
* Depende de: E047
* Status: [ ]

#### E053 — Escurecer a borda dos campos para que se veja onde começam e terminam

* Onda: 2 Fundação
* Tipo: Correção
* Problema: A borda dos campos usa o mesmo tom da borda decorativa no tema claro e quase o tom do card no escuro.
* Usuário percebe: Dá para ver o contorno de cada campo, nos dois temas.
* Evidência: `src/index.css:102`, `src/index.css:298`, `src/components/ui/input.tsx:11` (`--input` a 1,31:1 no claro e 1,05:1 no escuro sobre card (mínimo 3:1), em 3 declarações. NÃO VERIFICADO VISUALMENTE)
* Mudança: `--input` no `:root`: `220 24% 89%` → `220 14% 58%` (calculado 3,26:1 sobre card) · `--input` no escuro: `232 28% 14%` → `232 16% 44%` (3,01:1), nos dois blocos ou no bloco único da E049 · `--border` não muda, porque é decoração
* Arquivos: src/index.css
* Aceite: `grep -cE -- '--input: (220 24% 89%|232 28% 14%);' src/index.css` deve retornar 0 (hoje 3). Em /contatos, nos dois temas, a borda do campo de busca mede ao menos 3:1 sobre o fundo
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E054 — Criar a paleta de gráfico de seis cores e usá-la em todos os gráficos

* Onda: 2 Fundação
* Tipo: Padronização
* Problema: Duas telas pedem cores de gráfico que não existem no CSS, e a série sai sem cor, enquanto os demais gráficos trazem cor escrita à mão, diferente do tema.
* Usuário percebe: A mesma categoria tem a mesma cor em qualquer gráfico, legível no claro e no escuro.
* Evidência: `src/pages/Performance.tsx:19`, `src/components/company-analytics/ActivityTimeline.tsx:16`, `src/components/crm/RelationshipKPIsDashboard.tsx:67`, `src/components/win-loss/CompetitorWinRateChart.tsx:9`, `src/components/conversation-intel/TopicsChart.tsx:4`, `src/components/contact-detail/life-events/LifeEventsVisualSummary.tsx:32` (153 cores fixas em 28 arquivos de gráfico; 0 declarações de `--chart-*`. NÃO VERIFICADO VISUALMENTE)
* Mudança: No `:root` de src/index.css, valendo para os dois temas: `--chart-1: var(--primary-text)`, `--chart-2: var(--success-text)`, `--chart-3: var(--warning-text)`, `--chart-4: 262 60% 60%`, `--chart-5: 188 70% 42%`, `--chart-6: var(--muted-foreground)` (todas com ao menos 3:1 sobre card nos dois temas, calculado) · em tailwind.config.ts, `chart: { 1: "hsl(var(--chart-1))", … 6 }` dentro de `colors` · nos gráficos: cor de categoria → `hsl(var(--chart-n))` na ordem da série, recomeçando em 1 depois da sexta; cor de estado (positivo, atenção, negativo, risco, nota) → `hsl(var(--success))`, `hsl(var(--warning))` ou `hsl(var(--destructive))`; cinza de eixo e de "sem dado" → `hsl(var(--muted-foreground))`; linha de grade (`#E2E8F0`, `#f0f0f0`) e borda da dica (`#e2e8f0`) → `hsl(var(--border))`; fundo da dica em PerformanceHistory.tsx:96 e 127 (`#fff`) → `hsl(var(--card))`, com `color: "hsl(var(--card-foreground))"`
* Arquivos: src/index.css, tailwind.config.ts e `grep -rlE 'recharts' src --include=*.tsx`
* Aceite: `grep -rlE 'recharts' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx | xargs grep -ohE '#[0-9a-fA-F]{6}\b|hsla?\([0-9]+' | wc -l` deve retornar 0 (hoje 153) e `grep -cE -- '--chart-[1-6]:' src/index.css` deve retornar 6 (hoje 0). Em /performance, no claro e no escuro, toda série do gráfico por canal aparece colorida
* Impacto: A · Esforço: M · Risco: B
* Depende de: E046
* Status: [ ]


### Onda 3: Fontes e proporções globais (9 etapas)

#### E055 — Subir para 12 px todo texto de 7 a 11 px

* Onda: 3 Fontes e proporções globais
* Tipo: Padronização
* Problema: Um em cada cinco textos do sistema é menor que 12 px, muitas vezes justamente no dado que a pessoa precisa ler.
* Usuário percebe: Dá para ler datas, selos e legendas sem forçar a vista.
* Evidência: `src/components/contact-detail/data-tab/CadencePreferencesCard.tsx:26`, `src/components/contact-detail/behavioral-tab/PersonalitySubTab.tsx:70`, `src/components/ficha-360/UltimasInteracoesCard.tsx:283`, `src/components/territories/TerritoryMap.tsx:98`, `src/components/ui/stat-card.tsx:116` (2.091 usos: 1.531 de 10 px, 346 de 11 px, 193 de 9 px, 19 de 8 px e 2 de 7 px; mais 3 tamanhos em src/index.css; 19,9% dos caracteres vistos nas 159 telas)
* Mudança: `text-[7px]`, `text-[8px]`, `text-[9px]`, `text-[10px]` e `text-[11px]` → `text-xs` (12/16 px), por busca e troca · se a mesma classe já tiver `text-xs`, deixar uma só · em src/index.css: `.intel-eyebrow` (1083) `0.625rem` → `0.75rem`; `.intel-skip-link` (1151) `11px` → `12px`; no modo compacto (1162), apagar `font-size: 0.6875rem;` e manter a altura de linha · no selo (Badge) que tinha letra pequena com altura `h-3`, `h-3.5` ou `h-4` na mesma linha, trocar a altura por `h-5`, porque a linha de 16 px não cabe · depois, conferir o contador do sino, os selos da Ficha 360 e os nomes no mapa de territórios
* Arquivos: src/index.css e `grep -rlE "text-\[(7|8|9|10|11)px\]" src --include=*.tsx`
* Aceite: `grep -rhoE 'text-\[(7|8|9|10|11)px\]' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx | wc -l` deve retornar 0 (hoje 2091) e `grep -cE "font-size: (0\.6[0-9]*rem|11px)" src/index.css` deve retornar 0 (hoje 3). Em /contatos/:id e /empresas/:id a 1366 px, nenhum selo tem texto cortado em cima ou embaixo
* Impacto: A · Esforço: M · Risco: M
* Depende de: —
* Status: [ ]

#### E056 — Carregar as fontes uma vez só, com os pesos usados

* Onda: 3 Fontes e proporções globais
* Tipo: Padronização
* Problema: As três famílias de letra são pedidas duas vezes ao Google Fonts, no CSS e na página, com listas de pesos diferentes e um peso 300 que ninguém usa.
* Usuário percebe: A tela aparece antes e o texto não troca de letra depois de carregar.
* Evidência: `src/index.css:1`, `index.html:23`, `index.html:24` (1 `@import` repetindo o link do index.html; 0 usos de peso 300. NÃO VERIFICADO VISUALMENTE)
* Mudança: Apagar o `@import` de src/index.css:1 · nas linhas 23 e 24 de index.html, o mesmo endereço nas duas: `family=Inter:wght@400;500;600;700&family=JetBrains+Mono:wght@400&family=Space+Grotesk:wght@600;700&display=swap`
* Arquivos: src/index.css, index.html
* Aceite: `grep -cE '@import url\(.*fonts\.googleapis' src/index.css` deve retornar 0 (hoje 1). Ao abrir /auth, a aba de rede mostra uma só folha de estilo de fonts.googleapis.com (hoje 2)
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E057 — Subir para 12 px os textos de eixo, legenda e dica dos gráficos

* Onda: 3 Fontes e proporções globais
* Tipo: Ajuste
* Problema: Os rótulos dos gráficos têm o tamanho escrito como número em propriedade, fora das classes de texto, e vão de 8 a 11 px.
* Usuário percebe: Datas e valores dos gráficos ficam legíveis sem aproximar o rosto da tela.
* Evidência: `src/components/analytics/ReportsTab.tsx:124`, `src/components/nlp/nlp-evolution/NLPEvolutionCharts.tsx:72`, `src/components/admin/telemetry/TelemetryCharts.tsx:138`, `src/pages/ConversationIntelligence.tsx:79`, `src/components/crm/RelationshipKPIsDashboard.tsx:467` (137 valores: 71 de 11 px, 59 de 10, 5 de 9 e 2 de 8. NÃO VERIFICADO VISUALMENTE)
* Mudança: `fontSize` de 8, 9, 10 e 11 → 12, em `tick`, `label`, `contentStyle`, `fontSize={}` e nos textos `"10px"` e `"11px"` (viram `"12px"`) · se um rótulo de eixo passar a cortar ou encostar no vizinho, usar `interval="preserveStartEnd"` no eixo, nunca reduzir a letra
* Arquivos: `grep -rlE 'fontSize' src --include=*.tsx`
* Aceite: `grep -rhoP 'fontSize(=\{|: *)["\x27]?(7|8|9|10|11)(px)?(?![0-9])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx | wc -l` deve retornar 0 (hoje 137). Em /analytics a 1366 px nenhum rótulo de eixo se sobrepõe ao vizinho
* Impacto: M · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E058 — Reduzir títulos e números de 30 px ou mais nas telas de trabalho

* Onda: 3 Fontes e proporções globais
* Tipo: Ajuste
* Problema: Pontuações e títulos usam de 30 a 48 px em telas de uso diário, maiores que o dado que a pessoa procura.
* Usuário percebe: O número continua em destaque, mas não domina a tela nem empurra o resto para baixo.
* Evidência: `src/components/ui/company-health-score.tsx:204`, `src/components/neuromarketing/NeuroScore.tsx:275`, `src/components/deal-rooms/RoomHealthCard.tsx:24`, `src/pages/SmsMarketing.tsx:58`, `src/pages/AdminConexoes.tsx:40`, `src/components/abm/AccountScoreCard.tsx:28` (43 usos de `text-3xl` a `text-5xl` fora de login, páginas públicas, boas-vindas, comemoração e 404, 8 deles em `<h1>`. NÃO VERIFICADO VISUALMENTE)
* Mudança: Os 8 `<h1>` (ErrorBudget:59 e 95, SmsMarketing:58, AdminConexoes:40, AdminConexoesLogs:158, ComponentGallery:36, CopywritingEnterprise:19, RelatorioContato:283) → `text-h1` (24/32) · nota principal da tela → `text-metric` (30/36), só em: company-health-score:204, NeuroScore:275, CopyAnalyzer:207, RoomHealthCard:24, AccountScoreCard:28, ScoreProntidaoCard:54, TerritoryHealthBanner:54, CarnegieScorePanel:99, ChurnSingleAccountView:31, LeadScoreCard:40, HealthScoreGauge:7 (tamanho `lg`), MeetingMode:171 e NPS.tsx:63 · todos os demais → `text-h1` · em cada linha, apagar junto `font-bold`, `font-black` e `tracking-*`, porque o papel já traz peso e espaçamento · vitrine não muda
* Arquivos: `grep -rlE 'text-[3-7]xl' src --include=*.tsx`, menos login, páginas públicas, boas-vindas, comemoração e 404
* Aceite: `grep -rhoP '(?<![\w-])text-[3-7]xl\b' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude-dir=auth --exclude-dir=celebrations --exclude-dir=onboarding --exclude=Public*.tsx --exclude=NotFound.tsx --exclude=Auth.tsx --exclude=DesignSystem.tsx | wc -l` deve retornar 0 (hoje 43)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E047, E048
* Status: [ ]

#### E059 — Trocar os tamanhos soltos de título pelos papéis de título

* Onda: 3 Fontes e proporções globais
* Tipo: Padronização
* Problema: Títulos de página, de seção e números de card são montados à mão com três tamanhos e pesos variados, e a mesma função aparece com tamanho diferente de tela para tela.
* Usuário percebe: O título da página, o da seção e o do card têm sempre o mesmo tamanho, e dá para achar cada um de relance.
* Evidência: `src/components/analytics/AnalyticsShared.tsx:100`, `src/components/ui/stat-card.tsx:130`, `src/components/ui/dialog.tsx:70`, `src/components/analytics/AdvancedAnalyticsTab.tsx:201` (740 usos nas telas de trabalho: 330 de `text-2xl`, 322 de `text-lg` e 88 de `text-xl`. NÃO VERIFICADO VISUALMENTE)
* Mudança: `text-2xl` → `text-h1` · `text-xl` em número → `text-h1`; nos demais → `text-h2` · `text-lg` em CardTitle, DialogTitle, AlertDialogTitle, SheetTitle, DrawerTitle e `<h3>` → `text-h3`; nos demais → `text-h2` · todo `<h1>` → `text-h1` · em cada linha, apagar junto `font-medium`, `font-semibold`, `font-bold`, `font-black`, `leading-none` e `tracking-*` · os dois `<h1>` que mudam de tamanho em tela larga (Ficha360ProfileHeader:42, `text-xl md:text-2xl`; Intelligence:225, `text-base md:text-lg`) ficam só com `text-h1` · aplicar em três commits: src/pages; src/components/analytics, crm e nlp; o resto · atualizar src/__tests__/validate-dashboard-improvements.test.ts:193, que procura o texto `text-xl font-bold` e passa a procurar `text-h1`
* Arquivos: `grep -rlE 'text-(lg|xl|2xl)' src --include=*.tsx`, menos login, páginas públicas, boas-vindas, comemoração e 404
* Aceite: `grep -rhoP '(?<![\w-])text-(lg|xl|2xl)\b' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude-dir=auth --exclude-dir=celebrations --exclude-dir=onboarding --exclude=Public*.tsx --exclude=NotFound.tsx --exclude=Auth.tsx --exclude=DesignSystem.tsx | wc -l` deve retornar 0 (hoje 740) e `npx vitest run src/__tests__` passa
* Impacto: A · Esforço: G · Risco: B
* Depende de: E047, E048
* Status: [ ]

#### E060 — Tirar as maiúsculas forçadas e o espaçamento de letra dos rótulos

* Onda: 3 Fontes e proporções globais
* Tipo: Ajuste
* Problema: Rótulos de seção e de indicador são escritos em maiúsculas com letras afastadas ou apertadas, em cinco espaçamentos diferentes e quase sempre em letra miúda.
* Usuário percebe: Rótulos viram frases normais, mais rápidas de ler e que ocupam menos espaço na linha.
* Evidência: `src/components/ui/stat-card.tsx:116`, `src/components/ui/dropdown-menu.tsx:159`, `src/components/contact-detail/SocialIntelligencePanel.tsx:47`, `src/components/crm/CadenceRulesConfig.tsx:199`, `src/components/contact-detail/behavioral-tab/PersonalitySubTab.tsx:61` (693 usos: 481 de `uppercase` e 212 de espaçamento (84 `wider`, 67 `wide`, 38 `widest`, 22 `tighter` e 1 solto). NÃO VERIFICADO VISUALMENTE)
* Mudança: Apagar `uppercase`, `tracking-wide`, `tracking-wider`, `tracking-widest`, `tracking-tighter` e `tracking-[…]` · no rótulo pequeno que os usava, o peso passa a `font-medium`, com `text-xs` · se o texto do rótulo estiver escrito todo em maiúsculas ou todo em minúsculas, reescrever com só a primeira letra maiúscula · sigla que vem do dado (UF, moeda) usa `.toUpperCase()` no valor, não classe
* Arquivos: `grep -rlE 'uppercase|tracking-' src --include=*.tsx`
* Aceite: `grep -rhoP '(?<![\w-])(uppercase|tracking-(wide|wider|widest|tighter|\[[^\]]+\]))(?![\w-])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` deve retornar 0 (hoje 693)
* Impacto: M · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E061 — Unificar a largura máxima das páginas em 1400 px

* Onda: 3 Fontes e proporções globais
* Tipo: Padronização
* Problema: Cada tela escolhe a própria largura: 23 contêineres têm limite próprio, de 896 a 1600 px, e outros 63 usam `container`, então o conteúdo pula de lugar ao trocar de tela.
* Usuário percebe: O conteúdo começa e termina no mesmo ponto em qualquer tela, sem laterais mortas no monitor grande.
* Evidência: `src/pages/Clientes.tsx:170`, `src/pages/Leads.tsx:51`, `src/pages/Territorios.tsx:106`, `src/pages/AdminSistema.tsx:13`, `src/pages/Intelligence.tsx:217`, `src/pages/AvaliacaoParceiros.tsx:74` (86 contêineres com largura própria em páginas de trabalho. NÃO VERIFICADO VISUALMENTE)
* Mudança: src/index.css, em `@layer components`: criar `.page-container { @apply mx-auto w-full max-w-[1400px] px-4 md:px-6; }` · na raiz de cada página, `container mx-auto` ou `mx-auto max-w-{3xl…7xl,[1600px]}` → `page-container`, e todo `p-*`, `px-*` e `py-*` da mesma raiz (`p-4 md:p-6`, `p-6`, `px-4 py-6`, `py-8`, `lg:p-8` e outros) → `py-4 md:py-6` (o lateral já vem do utilitário) · páginas que receberam `mx-auto max-w-[1400px] … p-4 md:p-6` na etapa das margens → `page-container … py-4 md:py-6` · `py-12` fica nos estados de carregando e de não encontrado (BattleCardDetail:31 e :32, BattleCardForm:104, PlaybookForm:83, PlaybookDetail:53 e :56) · em RelatorioContato.tsx:280, manter `print:p-4 print:max-w-none` · `space-y-*` da raiz não muda aqui · ficam como estão: páginas Public*, telas de entrada (auth), DesignSystem e `max-w-prose` de texto corrido
* Arquivos: src/index.css e grep -rlE 'container mx-auto|mx-auto[^"]*max-w-|max-w-[^"]*mx-auto' src/pages --include=*.tsx
* Aceite: `grep -rhoE 'className="[^"]*(container mx-auto|mx-auto[^"]*max-w-([3-7]xl|\[1600px\])|max-w-([3-7]xl|\[1600px\])[^"]*mx-auto)' src/pages --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=Public*.tsx --exclude=DesignSystem.tsx --exclude-dir=auth | wc -l` retorna 0 (hoje 86)
* Impacto: A · Esforço: M · Risco: M
* Depende de: E021
* Status: [ ]

#### E062 — Padronizar os ícones em 16 e 20 px

* Onda: 3 Fontes e proporções globais
* Tipo: Ajuste
* Problema: Ícones de 10, 12, 14, 28 e 36 px aparecem ao lado de texto de 12 e 14 px; os menores somem e o traço fica irregular.
* Usuário percebe: Todo ícone tem o mesmo peso ao lado do texto e dá para reconhecer o desenho.
* Evidência: `src/components/ui/stat-card.tsx:148`, `src/components/interactions/insights/SentimentChartTooltip.tsx:247`, `src/components/lux/LuxSharedComponents.tsx:23`, `src/components/dashboard/StrategicNextStepsCard.tsx:210` (2.211 ícones com 10, 12, 14, 28 ou 36 px, contando os de classe escrita por condição e fora os blocos de carregamento, que não são ícones. NÃO VERIFICADO VISUALMENTE)
* Mudança: Primeiro, em src/components/ui/badge.tsx:9, somar `[&_svg]:size-3` à base do Badge · depois, nas telas: `h-2.5 w-2.5`, `h-3 w-3` e `h-3.5 w-3.5` → `h-4 w-4` · `h-7 w-7` e `h-9 w-9` → `h-5 w-5` · ícone de estado vazio (centralizado acima do texto) → `h-8 w-8` · ícone dentro de `<Badge>`: apagar a classe de tamanho, porque o Badge já o fixa em 12 px · vale também para ícone com `size-*` e para classe montada por condição ou por texto com variável · as duas caixas pequenas que seguram ícone crescem com ele: SentimentChartTooltip.tsx:242 (`h-3.5 w-3.5`) e SentimentTrendChart.tsx:536 (`h-4 w-4`) → `h-5 w-5` · apagar `strokeWidth` do ícone de SentimentChartTooltip.tsx:247 e do ícone de categoria logo abaixo de SentimentTrendChart.tsx:536 (o padrão 2 basta); o DotIcon do mesmo gráfico (:732), desenhado dentro do ponto, fica · `<Skeleton>` não entra
* Arquivos: src/components/ui/badge.tsx e grep -rlP '(?<![\w-])(h|size)-(2\.5|3|3\.5|7|9)(?![\w.])' src --include=*.tsx, só onde a classe está em um ícone
* Aceite: `find src -name '*.tsx' -not -path '*__tests__*' -not -name '*.test.tsx' -not -path '*skeletons*' -not -name '*Skeleton*' | sort | xargs cat | perl -0777 -ne 'while (/<(?!Skeleton|Input|Progress|Textarea|Separator|SelectTrigger|SelectValue|Checkbox|Avatar|Slider|Switch|Button|Badge)[A-Z]\w*\b(?:=>|[^<>])*?className=(?:"[^"]*?|\{[^{}]*?)(?<![\w-])(?:h|size)-(?:2\.5|3|3\.5|7|9)(?![\w.])(?:=>|[^<>])*?\/>/g) { $t++ } END { print $t+0 }'` retorna 0 (hoje 2211)
* Impacto: M · Esforço: G · Risco: B
* Depende de: —
* Status: [ ]

#### E063 — Trazer os espaços fora da grade para a escala de 4, 8, 12, 16 e 24 px

* Onda: 3 Fontes e proporções globais
* Tipo: Padronização
* Problema: Espaços de 10, 14, 20, 28, 36, 44 e 56 px convivem com a escala e deixam blocos vizinhos com respiros diferentes.
* Usuário percebe: As telas ficam com o mesmo ritmo de espaço entre um bloco e outro.
* Evidência: `src/pages/Leads.tsx:51`, `src/pages/Leads.tsx:105`, `src/pages/Territorios.tsx:129`, `src/pages/contatos/ContatosContent.tsx:226`, `src/components/csat/CSATPanel.tsx:65`, `src/components/admin/RpcPerfCard.tsx:126` (329 linhas em telas, fora do kit; 87,6% dos usos de espaço já estão na escala)
* Mudança: Em padding, margem, gap e space: 2.5 → 3 · 3.5 → 4 · 5 → 4 · 7 → 6 · 9 → 8 · 11 e 14 → 12 · exceção de encaixe: campo com ícone dentro, `pl-9` → `pl-8` e o ícone `left-2.5` ou `left-3` → `left-2`, para sobrar 8 px entre ícone e texto · o que está posicionado com `top-2.5` dentro de um campo (26 usos): ícone → `inset-y-0 my-auto`; botão → `inset-y-0 my-auto h-fit` (não usar `-translate-y-1/2`, que briga com o giro do ícone de carregando e com o encolhimento do botão ao clicar). Arquivos de src/components/ui não entram
* Arquivos: grep -rlE '(p|px|py|pt|pb|pl|pr|m|mx|my|mt|mb|ml|mr|gap|gap-x|gap-y|space-x|space-y)-(2\.5|3\.5|5|7|9|11|14)\b' src --include=*.tsx, sem testes e sem src/components/ui
* Aceite: `grep -rnE "(p|px|py|pt|pb|pl|pr|m|mx|my|mt|mb|ml|mr|gap|gap-x|gap-y|space-x|space-y)-(2\.5|3\.5|5|7|9|11|14)\b" src --include=*.tsx | grep -v test | grep -v components/ui | wc -l` retorna 0 (hoje 329)
* Impacto: M · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]


### Onda 4: Componentes base (21 etapas)

#### E064 — Fixar a margem interna do Card em 16 px no kit e apagar os ajustes de tela

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: O Card soma 16 px do estilo global com 20 a 24 px das suas partes, e as telas corrigem à mão com 10 valores diferentes de `p-*` no CardContent.
* Usuário percebe: Cards vizinhos têm a mesma margem interna e cabe mais informação sem rolar.
* Evidência: `src/components/ui/card.tsx:52`, `src/components/ui/card.tsx:72`, `src/components/analytics/AnalyticsShared.tsx:92`, `src/components/nlp/NLPCalibrationCard.tsx:48`, `src/pages/Inbox.tsx:191`, `src/pages/Assistente.tsx:71` (239 CardContent com `p-2` a `p-12` próprio. NÃO VERIFICADO VISUALMENTE)
* Mudança: src/index.css:761: tirar o `p-4` de `.nexus-card` e, em `@layer components` (não ao lado, porque em `@layer utilities` ela venceria o `p-0` da tela), criar `.nexus-card-content { @apply p-4; }` e `:where(.card-header, .nexus-card-content) + .nexus-card-content { @apply pt-0; }` · card.tsx: CardHeader `p-5 md:p-6` → `p-4`; CardContent `p-5 pt-0 md:p-6 md:pt-0` → `nexus-card-content`; CardFooter → `p-4 pt-0` · nas telas, apagar `p-1…p-6` do CardContent, com ou sem `md:`; `p-8` → `py-8`, `p-10` → `py-10` e `p-12` → `py-12` (são mensagens de lista vazia); sem CardHeader antes, apagar também `pt-4`, `pt-5` e `pt-6`; `p-0` fica em tabela colada na borda e `pt-0` fica onde está · os 27 Cards com `p-*` próprio, hoje anulado pelo estilo global, passam a obedecer: `p-2`, `p-3`, `p-5`, `p-6` e `p-8` → `p-4`, e `p-12` fica nos de estado vazio · os 7 Cards sem CardContent ganham `p-4`: EmailBuilder.tsx:79, ClientesAvulsosPanel.tsx:63, Assistente.tsx:71 e :108, EmpresasLixeira.tsx:37, Inbox.tsx:191 e NLPCalibrationCard.tsx:48 (este com `px-4 py-10`) · DesignSystem.tsx, que usa a classe `nexus-card` direto (linhas 59, 66, 73, 82, 87, 92, 359 e 365), ganha `p-4` ao lado
* Arquivos: src/index.css, src/components/ui/card.tsx, src/pages/DesignSystem.tsx, os 7 Cards sem CardContent e grep -rlE '<CardContent[^>]*\bp-[1-9]' src --include=*.tsx; os Cards com margem própria: grep -rnE '<Card [^>]*\bp[xy]?-[0-9]' src --include=*.tsx
* Aceite: `find src -name '*.tsx' -not -path '*__tests__*' -not -name '*.test.tsx' | sort | xargs cat | perl -0777 -ne '$n++ while /<CardContent\b(?:=>|[^>])*?(?<![\w-])p-[1-9][\d.]*/g; END{print $n+0}'` retorna 0 (hoje 239); em /empresas a 1366 px, o texto do card fica a 17 px da borda externa (16 de margem mais 1 de linha)
* Impacto: A · Esforço: M · Risco: M
* Depende de: —
* Status: [ ]

#### E065 — Parar de acender cards que não são clicáveis

* Onda: 4 Componentes base
* Tipo: Correção
* Problema: A regra global `.nexus-card:hover` muda o fundo de todo Card ao passar o mouse, mas só 23 dos 1.521 respondem a clique, e o StatCard repete o efeito.
* Usuário percebe: Só o que abre alguma coisa reage ao mouse; acaba a dúvida de onde clicar.
* Evidência: `src/index.css:764`, `src/components/ui/stat-card.tsx:108`, `src/components/ui/card.tsx:6` (1 regra global atinge 1.521 usos de Card, 23 deles clicáveis (4 já usam a variante própria); visto na tela em "Contatos Duplicados" e "Base de empresas por status")
* Mudança: src/index.css:764-767: apagar `.nexus-card:hover` · card.tsx: apagar `hover:border-*` e `hover:bg-*` das variantes que não são `interactive`; `interactive` (linha 15) → `bg-card border border-border/60 shadow-none cursor-pointer hover:bg-muted/50`, sem o encolhimento ao clicar · aplicar `variant="interactive"` em 17 cards clicáveis e apagar deles `hover:shadow-*`, `hover:border-*`, `card-hover` e `cursor-pointer`: AccountPortfolioCard:32, RFMSubComponents:151, AutomationTemplates:160, CompanyCardWithContext:92, ContactCardWithContext:166 e :325, ContactInteractionsTab:259 e :426, UnifiedTimeline:255, MilestoneKanban:57, VisualSearchButton:231, SequenceCard:36, ReminderCard:64, TerritoryCard:19, SmsMarketing:136, empresa-detalhe/ContactsTabContent:29 e tarefas/TaskCard:43 · CoalitionSubComponents:82 e StakeholderMapComponents:69 ficam como estão, porque a cor de fundo deles é informação · stat-card.tsx:108: `hover:bg-muted/30 hover:border-border/80` só quando há `onClick`, como `hover:bg-muted/50`
* Arquivos: src/index.css, src/components/ui/card.tsx, src/components/ui/stat-card.tsx e os 17 cards citados na mudança
* Aceite: `grep -cE '\.nexus-card:hover' src/index.css` retorna 0 (hoje 1); em /empresas, passar o mouse em "Base de empresas por status" não muda a cor do card
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E066 — Reduzir o botão a 5 tamanhos, com 32, 36 e 40 px de altura

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: O botão tem 8 tamanhos e nenhum bate com o campo ao lado: o padrão mede 40 px, o de ícone 44, o pequeno 36, e o ícone interno é sempre 16 px.
* Usuário percebe: Botão, busca e filtro na mesma linha ficam da mesma altura.
* Evidência: `src/components/ui/button.tsx:29`, `src/components/ui/button.tsx:30`, `src/components/ui/button.tsx:31`, `src/components/ui/button.tsx:32`, `src/components/ui/button.tsx:33`, `src/components/ui/button.tsx:34` (7 tamanhos do kit fora de 32, 36 e 40 px, em 1.852 botões. NÃO VERIFICADO VISUALMENTE)
* Mudança: button.tsx: `default` → `h-11 md:h-9 px-4 text-sm` · `sm` → `h-10 md:h-8 px-3 text-xs` · `lg` → `h-12 md:h-10 px-6 text-sm [&_svg]:size-5` · `icon` → `relative h-9 w-9 after:absolute after:-inset-1 after:content-[''] md:after:hidden` (36 px de desenho e 44 de toque no celular) · `icon-sm` → `h-8 w-8` · nas telas, `size="xs"` (35 usos) → `size="sm"`; `xl` e `icon-lg` não têm uso em botão (`size="xl"` do OptimizedAvatar fica); depois apagar `xs`, `xl` e `icon-lg` do kit · skeleton.tsx:109-111 (SkeletonButton): sm `h-8`, padrão `h-9`, lg `h-10`. Abaixo de 768 px a altura maior continua, por causa do toque
* Arquivos: src/components/ui/button.tsx, src/components/ui/skeleton.tsx e grep -rlE 'size="(xs|xl|icon-lg)"' src --include=*.tsx
* Aceite: `grep -cE '"h-11 md:h-10 |"h-10 md:h-9 |"h-12 md:h-11 |"h-11 w-11"|^ +(xs|xl): |"icon-lg": ' src/components/ui/button.tsx` retorna 0 (hoje 7); `npm run typecheck` sem erro novo
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E067 — Apagar as alturas de botão escritas nas telas

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: Um em cada três botões ignora o tamanho do kit e define a própria altura, em 10 valores de 16 a 56 px.
* Usuário percebe: Os botões param de variar de altura dentro da mesma tela e ficam fáceis de acertar com o mouse.
* Evidência: `src/components/admin/BehavioralRegenAlertBanner.tsx:115`, `src/components/admin/RpcPlanChurnCard.tsx:139`, `src/components/ai/AIEmailComposer.tsx:365`, `src/components/ask-crm/AskCrmChat.tsx:148`, `src/components/abm/BuyingCommitteeBoard.tsx:94`, `src/components/nlp/copywriting/CopywritingAiGeneratorTab.tsx:135` (586 botões com altura própria (h-7 226, h-8 158, h-6 141, h-9 42, h-11 12, h-5 11 e outros). NÃO VERIFICADO VISUALMENTE)
* Mudança: Botão com texto e `h-4…h-8` → `size="sm"` · botão só com ícone e `h-4…h-8` → `size="icon-sm"` · `h-9` ou `h-10` → sem altura (com ícone só, `size="icon"`) · `h-11` ou `h-12` → `size="lg"` · na mesma classe, apagar `w-*` de botão de ícone, `px-*` e `text-[…]`; `w-full` fica · `h-auto` fica em botão de várias linhas · o × dentro do selo de tag (EmpresaCard.tsx:63), que não cabe em 32 px, vira `<button type="button" className="inline-flex h-4 w-4 items-center justify-center rounded-sm hover:bg-foreground/10">`, com o mesmo `aria-label`, `disabled` e `onClick` · os botões flutuantes de FloatingQuickActions (h-12 e h-14) ficam, se o arquivo ainda existir (a E006 o apaga)
* Arquivos: src/**/*.tsx com `<Button … h-N>`, menos FloatingQuickActions.tsx; lista: grep -rlE '<Button' src --include=*.tsx
* Aceite: `find src -name '*.tsx' -not -path '*__tests__*' -not -name '*.test.tsx' -not -name 'FloatingQuickActions.tsx' | sort | xargs cat | perl -0777 -ne '$n++ while /<Button\b(?:=>|[^>])*?(?<![\w-])h-(?:\d|\[)/g; END{print $n+0}'` retorna 0 (hoje 586)
* Impacto: A · Esforço: G · Risco: B
* Depende de: E066
* Status: [ ]

#### E068 — Reduzir o botão a 5 variantes

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: O kit oferece 14 variantes, mas quatro delas cobrem 1.700 dos 1.852 botões; gradiente, premium e vidro criam botões mais fortes que a ação principal.
* Usuário percebe: A ação principal é sempre o único botão cheio da tela.
* Evidência: `src/components/ui/button.tsx:15`, `src/components/ui/button.tsx:18`, `src/components/ui/button.tsx:19`, `src/components/ui/button.tsx:21`, `src/components/ui/button.tsx:26`, `src/components/ficha-360/GerarResumoIAButton.tsx:23` (9 variantes fora do padrão no kit; usos reais: 643 outline, 586 ghost, 448 default, 23 destructive, 12 secondary, 8 link e 3 gradient. NÃO VERIFICADO VISUALMENTE)
* Mudança: Ficam `default`, `outline`, `ghost`, `destructive` e `link` · nas telas: `gradient`, `gradient-success`, `gradient-warning`, `premium`, `success`, `warning` e `info` → `default`; `secondary` e `glass` → `outline` · botão de ligar e desligar que já alterna `secondary` e `outline` usa `default` quando ligado, senão perde a diferença: RelatoriosFixosBar.tsx:315 e :345, SentimentTrendChart.tsx:423, GruposEconomicos.tsx:207 e InteracoesContent.tsx:451 · depois apagar as 9 definições de button.tsx · trocar também as variantes escolhidas por condição (`variant={x ? … : …}`), que o typecheck acusa · src/components/lux/LuxButton.tsx continua existindo, porque o teste design-system-audit o cita
* Arquivos: src/components/ui/button.tsx e grep -rlE "(gradient|premium|secondary|success|warning|info|glass)['\"]" src --include=*.tsx, só onde o valor vai para um Button
* Aceite: `sed -n '10,27p' src/components/ui/button.tsx | grep -cE '^ +"?(secondary|gradient|gradient-success|gradient-warning|premium|success|warning|info|glass)"?:'` retorna 0 (hoje 9); `npm run typecheck` sem erro novo
* Impacto: M · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E069 — Igualar campo, seletor e área de texto em altura, foco e erro, e apagar as alturas das telas

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: Campo e seletor têm alturas e focos diferentes, nenhum dos três componentes muda de aparência quando está inválido, e um em cada quatro campos ainda define a própria altura.
* Usuário percebe: Campos e filtros da mesma linha alinham, e o que está errado fica com a borda vermelha.
* Evidência: `src/components/ui/input.tsx:11`, `src/components/ui/select.tsx:20`, `src/components/ui/textarea.tsx:11`, `src/components/ai/AIEmailComposer.tsx:213`, `src/components/automation/ActionConfigForm.tsx:24`, `src/pages/Nurturing.tsx:196` (3 de 3 componentes sem estilo de erro (771 Input, 369 SelectTrigger, 182 Textarea) e 306 campos com altura própria de h-5 a h-12. NÃO VERIFICADO VISUALMENTE)
* Mudança: Criar field.ts (arquivo novo em src/components/ui/) com a classe comum `w-full rounded-md border border-input bg-background px-3 text-base md:text-sm focus-visible:border-primary aria-[invalid=true]:border-destructive disabled:cursor-not-allowed disabled:opacity-50` e os tamanhos `default: h-11 md:h-9` e `sm: h-10 md:h-8` · cada componente mantém o próprio encaixe: no SelectTrigger, `flex items-center justify-between` e `[&>span]:line-clamp-1`; no Input, `flex` e as classes `file:*`; nos dois campos de texto, a cor do texto de exemplo · Input e SelectTrigger usam a classe comum e ganham a propriedade `size?: "default" | "sm"` (no Input, tipo `Omit<React.ComponentProps<"input">, "size">`) · Input mantém `touch-manipulation`, cobrado pelo teste design-system-audit · Select perde `focus:ring-*` e `focus:outline-none` · Textarea usa a classe comum com `min-h-20 py-2`, sem altura fixa · repetir `aria-[invalid=true]:border-destructive` por extenso nos três arquivos · nas telas: `h-5…h-8` → `size="sm"`; `h-9`, `h-10`, `h-11` e `h-12` → sem altura
* Arquivos: field.ts (arquivo novo em src/components/ui/) (novo), src/components/ui/input.tsx, src/components/ui/select.tsx, src/components/ui/textarea.tsx e src/**/*.tsx com `<Input … h-N>` ou `<SelectTrigger … h-N>`
* Aceite: `grep -L 'aria-\[invalid' src/components/ui/input.tsx src/components/ui/select.tsx src/components/ui/textarea.tsx | wc -l` retorna 0 (hoje 3) e `find src -name '*.tsx' -not -path '*__tests__*' -not -name '*.test.tsx' | sort | xargs cat | perl -0777 -ne '$n++ while /<(?:Input|SelectTrigger)\b(?:=>|[^>])*?(?<![\w-])h-(?:[5-9]|1\d)(?!\d)/g; END{print $n+0}'` retorna 0 (hoje 306)
* Impacto: A · Esforço: M · Risco: M
* Depende de: E050, E053
* Status: [ ]

#### E070 — Simplificar o selo: um tamanho, sem animação e com neutro de verdade

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: O selo tem 11 variantes, 3 tamanhos (um com letra de 10 px), animação de entrada e aumento ao passar o mouse, e `secondary`, a segunda mais usada, é azul saturado em vez de neutro.
* Usuário percebe: Selo informativo fica discreto; só estado (certo, atenção, erro) tem cor.
* Evidência: `src/components/ui/badge.tsx:9`, `src/components/ui/badge.tsx:14`, `src/components/ui/badge.tsx:21`, `src/components/ui/badge.tsx:27`, `src/components/ui/badge.tsx:88`, `src/components/ui/badge.tsx:107` (7 linhas do kit fora do padrão, em 1.509 selos, 336 deles em `secondary`. NÃO VERIFICADO VISUALMENTE)
* Mudança: badge.tsx, base → `inline-flex h-5 items-center gap-1 rounded-sm px-2 text-xs font-medium [&_svg]:size-3` · `secondary` e `muted` → `border-transparent bg-muted text-foreground` · `outline` igual · estados → `bg-success/15 text-success`, `bg-warning/15 text-warning`, `bg-destructive/15 text-destructive`, `bg-info/15 text-info` · `gradient`, `glass` e `premium` → `outline` onde houver uso, e a definição sai do kit · apagar os tamanhos `sm` e `lg`, a propriedade `animated`, a animação de entrada e o `whileHover`; tirar `size="sm"` e `animated` das telas que os passam e adaptar BadgeGroup e NotificationBadge, no mesmo arquivo · `aria-label="Remove"` → `aria-label="Remover"` · testes na mesma PR: apagar as asserções de `gradient` e `premium` do selo em design-system-audit.test.ts e trocar "Remove" por "Remover" no comentário de ActiveFiltersBar.onAfterRemove.test.tsx:76 (a busca da linha 86 já aceita os dois)
* Arquivos: src/components/ui/badge.tsx, src/__tests__/design-system-audit.test.ts, src/components/interactions/__tests__/ActiveFiltersBar.onAfterRemove.test.tsx e telas com `<Badge size=` ou `<Badge … animated`
* Aceite: `grep -cE '(gradient|glass|premium):|text-\[10px\]|whileHover|aria-label="Remove"|secondary: .*bg-secondary' src/components/ui/badge.tsx` retorna 0 (hoje 7)
* Impacto: A · Esforço: M · Risco: M
* Depende de: E046
* Status: [ ]

#### E071 — Reduzir a barra de abas a 36 px, sem sombra nem desfoque

* Onda: 4 Componentes base
* Tipo: Ajuste
* Problema: A barra de abas mede 48 px, com canto de 16 px, sombra de 44 px de alcance e desfoque; pesa mais que o título, e as telas já a encolhem à mão.
* Usuário percebe: As abas viram uma faixa discreta e sobra uma linha a mais de conteúdo.
* Evidência: `src/components/ui/tabs.tsx:15`, `src/components/ui/tabs.tsx:30`, `src/components/email-builder/EmailBuilder.tsx:82`, `src/components/carnegie/ProgressCelebrationPanel.tsx:136` (2 linhas do kit fora do padrão; 117 barras de abas, 29 com altura própria e 137 abas com letra própria. NÃO VERIFICADO VISUALMENTE)
* Mudança: tabs.tsx:15 (TabsList) → `relative inline-flex min-h-11 md:min-h-9 max-w-full items-center justify-start gap-1 overflow-x-auto rounded-md bg-muted p-1 text-muted-foreground [scrollbar-width:none]`, mantendo a classe `data-[mais-abas=true]:[mask-image:…]` e o código que rola até a aba ativa, criados na etapa que fez a barra rolar · tabs.tsx:30 (TabsTrigger) → `inline-flex h-9 md:h-7 shrink-0 items-center justify-center whitespace-nowrap rounded-sm px-3 text-sm font-medium transition-colors duration-150 data-[state=active]:bg-background data-[state=active]:text-foreground disabled:pointer-events-none disabled:opacity-50`, mantendo as classes de foco que estiverem na linha · nas telas, apagar `h-7`, `h-8` e `h-9` do TabsList e `text-*`, `h-*` e `py-*` do TabsTrigger · barras com `flex-wrap` ou em grade de mais de uma linha não mudam e crescem sozinhas, porque a altura do kit é mínima, não fixa
* Arquivos: src/components/ui/tabs.tsx e grep -rlE '<Tabs(List|Trigger)[^>]*className' src --include=*.tsx
* Aceite: `grep -cE 'min-h-1[02]|rounded-(xl|2xl)|backdrop-blur|shadow-\[' src/components/ui/tabs.tsx` retorna 0 (hoje 2); a barra mede 36 px a partir de 768 px de largura e continua rolando dentro dela em 375 px
* Impacto: A · Esforço: M · Risco: B
* Depende de: E005
* Status: [ ]

#### E072 — Fazer toda janela caber na tela, com rolagem interna e botão de salvar à vista

* Onda: 4 Componentes base
* Tipo: Correção
* Problema: A janela do kit não tem altura máxima nem rolagem e encosta nas laterais no celular; em tela baixa, 97 das 129 janelas perdem o título ou o botão Salvar.
* Usuário percebe: Em notebook e celular dá para rolar dentro da janela e alcançar sempre o botão de salvar.
* Evidência: `src/components/ui/dialog.tsx:39`, `src/components/ui/alert-dialog.tsx:37`, `src/components/abm/ABMAccountEditDialog.tsx:56`, `src/components/abm/BuyingCommitteeBoard.tsx:118`, `src/components/abm/CreateAccountDialog.tsx:44` (2 de 2 componentes sem altura máxima e 97 de 129 janelas sem limite próprio; visto na tela: Nova Interação com 1180 px de conteúdo em 689 px visíveis, botões em y=1155)
* Mudança: DialogContent e AlertDialogContent: `w-full` → `w-[calc(100%-2rem)]`; somar `max-h-[calc(100dvh-2rem)] overflow-y-auto`; `sm:rounded-lg` → `rounded-lg`; `shadow-md` → `shadow-lg`; `p-6` fica · DialogFooter e AlertDialogFooter: somar `sticky -bottom-6 z-10 -mx-6 -mb-6 bg-background px-6 py-4` (cola na borda de baixo da janela com 24 px de margem) · rodapé em janela `p-0` recebe `static m-0`: o único caso é CadenceRulesConfig.tsx:405 · apagar `max-h-[NNvh] overflow-y-auto` das telas que já resolviam à mão; as que usam `overflow-hidden` com lista rolável dentro ficam
* Arquivos: src/components/ui/dialog.tsx, src/components/ui/alert-dialog.tsx, src/components/crm/CadenceRulesConfig.tsx e grep -rlE 'DialogContent[^>]*max-h-\[[0-9]+vh\] [^"]*overflow-y-auto|DialogContent[^>]*max-h-\[[0-9]+vh\] overflow-y-auto' src --include=*.tsx
* Aceite: `grep -L 'max-h-\[calc(100dvh' src/components/ui/dialog.tsx src/components/ui/alert-dialog.tsx | wc -l` retorna 0 (hoje 2); em 1366×768 e em 375×667, Nova Interação cabe na altura da tela, rola por dentro até os botões e guarda 16 px de cada lado (deixar esses botões sempre à vista é a E106)
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E073 — Compactar a tabela para linha de 40 px com cabeçalho fixo

* Onda: 4 Componentes base
* Tipo: Ajuste
* Problema: A célula tem 16 px de respiro em cima e embaixo (linha de 52 px ou mais) e o cabeçalho mede 48 px e some ao rolar.
* Usuário percebe: Cabem cerca de três linhas a mais no notebook, e o nome da coluna continua visível ao descer a lista.
* Evidência: `src/components/ui/table.tsx:7`, `src/components/ui/table.tsx:15`, `src/components/ui/table.tsx:49`, `src/components/ui/table.tsx:60` (3 medidas fora do padrão no kit, em 96 tabelas de 58 arquivos. NÃO VERIFICADO VISUALMENTE)
* Mudança: table.tsx:49 (TableHead) `h-12 px-4` → `h-10 px-3 text-xs` · table.tsx:60 (TableCell) `p-4` → `h-10 px-3 py-2`, mais `[html.density-compact_&]:h-8 [html.density-compact_&]:py-1` para o modo compacto que já existe no cabeçalho · table.tsx:15 (TableHeader) → `sticky top-0 z-10 bg-card [&_tr]:border-b` · table.tsx:7 (contêiner) `overflow-auto` → `max-h-[70vh] overflow-auto`, para o cabeçalho ter onde fixar · apagar `.table-sticky-header` de src/index.css (começa na linha 576), sem uso
* Arquivos: src/components/ui/table.tsx, src/index.css
* Aceite: `grep -cE '"h-12 px-4|"p-4 align-middle|"\[&_tr\]:border-b"' src/components/ui/table.tsx` retorna 0 (hoje 3); linha de texto simples mede 40 px (41 com a borda) e 32 px no modo compacto
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E074 — Trocar o realce laranja e turquesa de menus e listas por cinza neutro

* Onda: 4 Componentes base
* Tipo: Ajuste
* Problema: O item sob o mouse ou o teclado fica pintado com a cor de destaque, laranja forte no claro e turquesa no escuro, com letra branca de contraste 1,87:1 no escuro.
* Usuário percebe: Percorrer um menu não acende uma faixa colorida; a cor fica para o que é ação ou estado.
* Evidência: `src/components/ui/dropdown-menu.tsx:28`, `src/components/ui/dropdown-menu.tsx:82`, `src/components/ui/select.tsx:108`, `src/components/ui/command.tsx:114`, `src/components/search/GlobalSearch.tsx:501`, `src/components/notifications/SmartNotificationsBell.tsx:20` (56 usos da cor de destaque como realce de item (mouse, foco, seleção, aberto); na tela, contraste medido de 1,87:1 no escuro e 2,84:1 no claro)
* Mudança: `focus:bg-accent focus:text-accent-foreground` → `focus:bg-muted focus:text-foreground` · `hover:bg-accent hover:text-accent-foreground` → `hover:bg-muted hover:text-foreground` · `data-[selected=true]:bg-accent`, `data-[state=open]:bg-accent` e demais condições → a mesma condição com `bg-muted` e `text-foreground` · calendar.tsx: `day_today` → `border border-primary`; `day_range_middle` → `aria-selected:bg-muted aria-selected:text-foreground`; `[&:has([aria-selected])]:bg-accent` da célula → `bg-muted`
* Arquivos: grep -rlE ':bg-accent' src --include=*.tsx
* Aceite: `grep -rhoP '[\w\[\]=\x27-]+:bg-accent(?![\w-])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` retorna 0 (hoje 56)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E075 — Usar cinza no lugar do azul em fundos neutros

* Onda: 4 Componentes base
* Tipo: Ajuste
* Problema: A cor secundária é um azul saturado, quase igual ao da ação principal, e pinta busca do topo, bolha de conversa, blocos e carregamento, que deveriam ser neutros.
* Usuário percebe: O azul passa a indicar só o que é ação; o fundo deixa de competir com o conteúdo.
* Evidência: `src/components/layout/AppLayout.tsx:199`, `src/components/ask-crm/AskCrmChat.tsx:27`, `src/components/skeletons/DashboardSkeleton.tsx:110`, `src/components/skeletons/EntitySkeletons.tsx:134`, `src/components/briefing/PreContactBriefing.tsx:94`, `src/components/ai/AIEmailComposerTrigger.tsx:52` (102 usos de `bg-secondary` fora do kit, 5 deles no cabeçalho geral. NÃO VERIFICADO VISUALMENTE)
* Mudança: `bg-secondary` e `bg-secondary/60…80` → `bg-muted` · `bg-secondary/20…50` → `bg-muted/50` · `hover:bg-secondary` e `hover:bg-secondary/*` → `hover:bg-muted` · `text-secondary` e `text-secondary-foreground` que acompanham → `text-foreground`; `border-secondary*` → `border-border` · o cabeçalho geral entra: AppLayout.tsx:188 (botão da lateral), :199 (busca) e :209 (microfone) · em src/components/ui, só view-mode-switcher.tsx:71, :83 e :111, toast.tsx:55 e sheet.tsx:60, com as mesmas trocas; botão, selo e barra de progresso têm etapa própria
* Arquivos: grep -rlE 'bg-secondary' src --include=*.tsx, menos button.tsx, badge.tsx, progress.tsx e slider.tsx
* Aceite: `grep -rhoP '(?<![\w-])bg-secondary(?![\w-])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude-dir=ui --exclude=DesignSystem.tsx | wc -l` retorna 0 (hoje 102)
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E076 — Fazer a barra de progresso mostrar a diferença entre o feito e o que falta

* Onda: 4 Componentes base
* Tipo: Correção
* Problema: O trilho da barra de progresso e do controle deslizante usa um azul quase igual ao preenchimento, e a barra mede 16 px, o que faz 135 dos 150 usos a afinarem à mão em 4 alturas.
* Usuário percebe: Bate o olho e se vê quanto falta.
* Evidência: `src/components/ui/progress.tsx:17`, `src/components/ui/progress.tsx:22`, `src/components/ui/slider.tsx:15`, `src/components/analytics/AdvancedAnalyticsTab.tsx:325`, `src/components/analytics/EmotionalIntelligencePanel.tsx:126` (2 trilhos em `bg-secondary`; 150 barras de progresso e 25 telas com controle deslizante. NÃO VERIFICADO VISUALMENTE)
* Mudança: progress.tsx:17 `h-4 … bg-secondary` → `h-2 … bg-muted` · progress.tsx:22 `bg-gradient-to-r from-primary to-accent` e `duration-500` → `bg-primary` e `duration-200` · slider.tsx:15 `bg-secondary` → `bg-muted` · nas telas, apagar `h-1`, `h-1.5`, `h-2` e `h-3` do `<Progress>`
* Arquivos: src/components/ui/progress.tsx, src/components/ui/slider.tsx e grep -rlE '<Progress[^>]*h-' src --include=*.tsx
* Aceite: `grep -hE 'bg-secondary' src/components/ui/progress.tsx src/components/ui/slider.tsx | wc -l` retorna 0 (hoje 2); `find src -name '*.tsx' -not -path '*__tests__*' -not -name '*.test.tsx' | sort | xargs cat | perl -0777 -ne '$n++ while /<Progress\b(?:=>|[^>])*?(?<![\w-])h-[\d.]+/g; END{print $n+0}'` retorna 0 (hoje 135)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E077 — Consertar a animação dos blocos de carregamento

* Onda: 4 Componentes base
* Tipo: Correção
* Problema: Há três animações com o nome `shimmer` e vence a que move o fundo, enquanto o bloco espera a que desloca a faixa; por isso ele fica parado, e a variante `wave` chama uma animação que não existe.
* Usuário percebe: O carregando volta a se mexer, e dá para distinguir tela carregando de tela travada.
* Evidência: `src/components/ui/skeleton.tsx:30`, `src/components/ui/skeleton.tsx:39`, `src/index.css:620`, `src/index.css:661`, `tailwind.config.ts:114` (4 definições de `shimmer` (3 em index.css e 1 no tailwind.config.ts) para 782 blocos em 306 arquivos. NÃO VERIFICADO VISUALMENTE)
* Mudança: tailwind.config.ts:114 → `"shimmer": { "100%": { transform: "translateX(100%)" } }` · src/index.css: apagar `@keyframes shimmer` da linha 620 com `.skeleton-shimmer` (linhas 610 a 619) e `@keyframes shimmer-slide` (linha 893), sem uso · src/index.css:661 `@keyframes shimmer` → `@keyframes skeleton-progressive`, e na linha 659 `animation: shimmer 1.8s` → `animation: skeleton-progressive 1.8s`, porque o DashboardSkeleton usa essa classe · skeleton.tsx:30 `before:animate-[shimmer_2s_infinite]` → `before:animate-shimmer`; `before:via-primary/10` e `dark:before:via-primary/20` → `before:via-foreground/5` · variante `wave` (linhas 36 a 41) → as mesmas classes de `shimmer` · nos esqueletos de card de skeleton.tsx, `p-6` → `p-4`
* Arquivos: src/components/ui/skeleton.tsx, src/index.css, tailwind.config.ts
* Aceite: `cat src/index.css tailwind.config.ts | grep -cE '@keyframes shimmer|"shimmer": \{'` retorna 1 (hoje 4); com a rede lenta, a faixa clara atravessa o bloco a cada 2 s
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E078 — Usar um só cartão de indicador, com o número pronto e o rótulo legível

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: O cartão de número do kit tem letra de 10 e 11 px, maiúsculas e contagem de zero até o valor, e só 2 telas o usam: os outros módulos desenharam o seu.
* Usuário percebe: Indicadores têm a mesma cara em todos os painéis (rótulo, número, variação) e o número aparece pronto.
* Evidência: `src/components/ui/stat-card.tsx:108`, `src/components/ui/stat-card.tsx:116`, `src/components/ui/stat-card.tsx:132`, `src/components/analytics/AnalyticsShared.tsx:73`, `src/pages/FunilVendas.tsx:66`, `src/pages/WinLoss.tsx:190` (7 linhas do kit fora do padrão e 31 definições locais do mesmo cartão. NÃO VERIFICADO VISUALMENTE)
* Mudança: Parte 1, stat-card.tsx (StatCard e HeroStat): contêiner → `rounded-lg border border-border bg-card p-4` · rótulo → `text-xs font-medium text-muted-foreground`, sem maiúsculas · número → `whitespace-nowrap text-h2 tabular-nums text-foreground` (18 px em qualquer largura, a mesma regra da E020), com a forma curta a partir de 1 milhão que a E020 já tiver posto · variação e legenda → `text-xs`; legenda `text-muted-foreground/70` → `text-muted-foreground` · apagar `AnimatedNumber`, `motion.div` (vira `div`), `delay` e a propriedade `animate`, também nas 6 chamadas de KPIComparisonGrid.tsx e na de DashboardStatsGrid.tsx:83, com as variáveis que sobrarem sem uso · ícone `h-4 w-4 text-muted-foreground`, sem caixa · aceitar `loading`, que troca o número por `<Skeleton className="h-8 w-20" />` · corrigir os acentos quebrados do comentário da linha 26 · Parte 2, telas: apagar a função local e usar `<StatCard title value subtitle icon change changeType />` do kit; `tone` e `accent` → `changeType` quando há variação, senão nada; ordem e textos ficam; um commit por módulo
* Arquivos: src/components/ui/stat-card.tsx, src/components/revops/KPIComparisonGrid.tsx, src/components/dashboard/DashboardStatsGrid.tsx e os arquivos do segundo comando do aceite (trocar -h por -l)
* Aceite: `grep -cE 'text-\[1[01]px\]|AnimatedNumber|rounded-card|tracking-wider|foreground/70' src/components/ui/stat-card.tsx` retorna 0 (hoje 7) e `grep -rhE '^(export )?(function|const) (StatCard|KpiCard|Kpi|KPI|MetricCard|StatBlock|Stat|MetricBox|Indicador)\b' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude-dir=ui | wc -l` retorna 0 (hoje 31)
* Impacto: A · Esforço: G · Risco: B
* Depende de: E020, E048
* Status: [ ]

#### E079 — Usar uma só paginação em todas as listas

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: A paginação completa existe só em Interações; outras listas repetem "Anterior" e "Próxima" à mão, com posição, contagem e texto diferentes.
* Usuário percebe: Passar de página funciona igual em toda lista, com o total sempre à vista.
* Evidência: `src/pages/Clientes.tsx:69`, `src/pages/QualidadeCadastral.tsx:36`, `src/pages/GruposEconomicos.tsx:297`, `src/pages/Parceiros.tsx:428`, `src/pages/Leads.tsx:142`, `src/components/carteira/MinhaCarteiraTabela.tsx:110` (11 arquivos com paginação própria. NÃO VERIFICADO VISUALMENTE)
* Mudança: Mover src/components/interactions/PaginationBar.tsx → pagination-bar.tsx (arquivo novo em src/components/ui/), com `onPerPageChange` opcional: sem ela, o seletor de itens por página não aparece; `disabled` opcional, que trava os botões durante a busca (BuscaParceiros, AvaliacaoParceiros e Leads já travam); e `mostrarTotal` opcional, que mantém só a contagem "1–N de N" quando tudo cabe em uma página, em vez de sumir; números com `toLocaleString("pt-BR")` · atualizar os dois importadores: InteracoesContent.tsx:30 e __tests__/PaginationBar.test.tsx:3 · `mostrarTotal` em MinhaCarteiraTabela, BuscaParceiros, InteligenciaRamos, QualidadeCadastral e Clientes, que hoje mostram o total sempre · Leads.test.tsx:92: "Próxima" → "Próxima página", o nome do botão no componente · nos 11 arquivos, trocar cada bloco feito à mão (Parceiros tem três) por `<PaginationBar page perPage total onPageChange />`; a página do componente começa em 1, então as telas que contam de 0 usam `page={pagina + 1}` e `onPageChange={(p) => setPagina(p - 1)}` · `total` é o número de registros que a tela já tem: o `total` da consulta ou, em lista filtrada na própria tela, o tamanho da lista (`filtrados.length` em InteligenciaRamos, `filtrado.length` em QualidadeCadastral)
* Arquivos: src/components/interactions/PaginationBar.tsx, src/components/interactions/__tests__/PaginationBar.test.tsx, src/pages/Leads.test.tsx, InteracoesContent.tsx, MinhaCarteiraTabela, BuscaParceiros, Workspaces, GruposEconomicos, EventosCliente, AvaliacaoParceiros, InteligenciaRamos, Leads, Parceiros, QualidadeCadastral e Clientes
* Aceite: `grep -rlE 'Página \{[^}]*\} de \{|>Anterior</Button>' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=PaginationBar.tsx --exclude=pagination-bar.tsx | wc -l` retorna 0 (hoje 11)
* Impacto: A · Esforço: M · Risco: M
* Depende de: —
* Status: [ ]

#### E080 — Garantir 44 px de área de toque também para os botões do kit

* Onda: 4 Componentes base
* Tipo: Correção
* Problema: A regra de 44 px para tela de toque exclui qualquer botão cuja classe contenha `h-` ou `w-`; como todo botão do kit tem altura, nenhum é atingido.
* Usuário percebe: No celular, os botões ficam fáceis de acertar com o dedo.
* Evidência: `src/index.css:538`, `src/components/ui/button.tsx:29`, `src/components/ui/button.tsx:33` (1 regra que se anula para os 1.852 botões do kit. NÃO VERIFICADO VISUALMENTE)
* Mudança: src/index.css, dentro do mesmo `@media (pointer: coarse)`: apagar a regra da linha 538 e criar duas · 1) `button:not([class*="absolute"]):not([class*="fixed"]):not([class*="sticky"]), [role="tab"], [role="button"]:not([class*="absolute"]):not([class*="fixed"]):not([class*="sticky"]), a[class*="btn"], .touch-target { position: relative; }` · 2) `button:not([role="switch"]):not([role="checkbox"]):not([role="radio"])::after, [role="button"]::after, a[class*="btn"]::after, .touch-target::after { content: ""; position: absolute; top: 50%; left: 50%; width: 100%; height: 100%; min-width: 44px; min-height: 44px; transform: translate(-50%, -50%); }` · isso aumenta a área de toque sem mudar o desenho · se o tamanho `icon` de button.tsx já tiver a área provisória `after:*`, apagá-la
* Arquivos: src/index.css, src/components/ui/button.tsx
* Aceite: `grep -cE 'button:not\(\[class\*="w-"\]\):not\(\[class\*="h-"\]\)' src/index.css` retorna 0 (hoje 1); em 375 px com toque simulado, tocar 5 px fora da borda de um botão de ícone de 32 px aciona o botão
* Impacto: A · Esforço: P · Risco: M
* Depende de: —
* Status: [ ]

#### E081 — Trocar verdes, vermelhos e amarelos soltos pelas cores de estado do tema

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: Certo, erro e atenção aparecem em dezenas de tons fixos que não acompanham o tema escuro, vários deles ilegíveis sobre fundo claro.
* Usuário percebe: "Deu certo", "erro" e "atenção" têm uma cor só cada, legível nos dois temas.
* Evidência: `src/components/csat/CSATPanel.tsx:11`, `src/components/contact-detail/UnifiedTimeline.tsx:20`, `src/components/contact-detail/commercial-tab/DealsCard.tsx:15`, `src/components/crm/copywriting/CopyAnalyzer.tsx:150`, `src/components/ui/relationship-stage.tsx:14`, `src/components/nlp/NeuroCommunicationHub.tsx:15` (658 usos: 277 verdes (green, emerald, lime, teal), 111 vermelhos (red, rose) e 270 amarelos (yellow, amber, orange). NÃO VERIFICADO VISUALMENTE)
* Mudança: Verdes → `success` · vermelhos → `destructive` · amarelos e laranjas → `warning` · para cada cor: `text-*-400…800` → `text-<cor>`; `bg-*-400…600` cheio → `bg-<cor>`; `bg-*-50`, `bg-*-100` e `bg-*/10` → `bg-<cor>/10`; `border-*` → `border-<cor>/30`; `from`, `to` e `via` → fundo liso `bg-<cor>/10` · apagar o par `dark:` que sobrar · nota de 5 cores (CSATPanel.tsx:11): 1 e 2 `destructive`, 3 `warning`, 4 e 5 `success` · um commit por cor
* Arquivos: grep -rlE '(green|emerald|lime|teal|red|rose|yellow|amber|orange)-[0-9]' src --include=*.tsx
* Aceite: Três comandos, cada um retorna 0: `grep -rhoP '(?<![\w-])(bg|text|border|ring|from|to|via|fill|stroke|shadow|divide)-(green|emerald|lime|teal)-[0-9]{2,3}(?![0-9])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` (hoje 277) · `grep -rhoP '(?<![\w-])(bg|text|border|ring|from|to|via|fill|stroke|shadow|divide)-(red|rose)-[0-9]{2,3}(?![0-9])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` (hoje 111) · `grep -rhoP '(?<![\w-])(bg|text|border|ring|from|to|via|fill|stroke|shadow|divide)-(yellow|amber|orange)-[0-9]{2,3}(?![0-9])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` (hoje 270)
* Impacto: M · Esforço: M · Risco: B
* Depende de: E046
* Status: [ ]

#### E082 — Trocar azuis, cinzas, brancos e roxos soltos pelas cores do tema

* Onda: 4 Componentes base
* Tipo: Correção
* Problema: Azul fixo se confunde com o da marca, cinza e branco fixos não invertem no tema escuro, que é o padrão, e roxo, rosa e índigo pintam painéis inteiros sem existir na identidade.
* Usuário percebe: No tema escuro acabam as caixas brancas e o texto apagado, e o azul da marca indica só o que se clica.
* Evidência: `RelatorioContato.tsx:582` (versão anterior à #1101), `src/components/crm/commercial/components/SocialMatchDetails.tsx:86`, `src/components/crm/copywriting/CopyAnalyzer.tsx:168`, `src/components/contact-detail/UnifiedTimeline.tsx:19`, `src/components/nlp/NeuroCommunicationHub.tsx:43`, `src/components/forms/InteractionForm.tsx:552` (518 usos: 165 azuis (blue, sky, cyan), 105 cinzas e brancos e 248 roxos, rosas e índigos. NÃO VERIFICADO VISUALMENTE)
* Mudança: Azuis: em botão, link e item ativo → `primary`; em ícone, selo e fundo → `text-info`, `bg-info/10`, `border-info/30` · neutros: `bg-white` → `bg-card`; `bg-*-50` e `bg-*-100` → `bg-muted`; `text-*-400…600` → `text-muted-foreground`; `text-*-700…900` → `text-foreground`; `border-*` → `border-border` · roxos, rosas e índigos: quando distinguem categoria (canal, perfil, etapa) → `text-chart-4`, `bg-chart-4/10`, `border-chart-4/30`, e a segunda categoria da mesma lista → `chart-5`; nos demais → `primary` · em SocialMatchDetails.tsx:72 e 194 e NeuroDominanceTab.tsx:172, ao trocar o fundo escuro fixo, tirar junto a classe `[--primary-foreground:0_0%_100%]` que a E045 pôs ali · apagar o par `dark:` que sobrar · RelatorioContato guarda o branco só com o prefixo `print:` · `bg-white/5…30` sobre faixa colorida fica · CopywritingPreviewTab fica fora da troca de brancos
* Arquivos: grep -rlE '(blue|sky|cyan|gray|slate|zinc|neutral|stone|purple|violet|pink|indigo|fuchsia)-[0-9]|bg-white' src --include=*.tsx
* Aceite: Três comandos, cada um retorna 0: `grep -rhoP '(?<![\w-])(bg|text|border|ring|from|to|via|fill|stroke|shadow|divide)-(blue|sky|cyan)-[0-9]{2,3}(?![0-9])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` (hoje 165) · `grep -rhoP '(?<![\w:-])((bg|text|border|ring|from|to|via|fill|stroke|shadow|divide)-(gray|slate|zinc|neutral|stone)-[0-9]{2,3}|bg-white(?!/(5|10|20|30)\b))(?![0-9])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx --exclude=CopywritingPreviewTab.tsx | wc -l` (hoje 105) · `grep -rhoP '(?<![\w-])(bg|text|border|ring|from|to|via|fill|stroke|shadow|divide)-(purple|violet|pink|indigo|fuchsia)-[0-9]{2,3}(?![0-9])' src --include=*.tsx --exclude-dir=__tests__ --exclude=*.test.tsx --exclude=DesignSystem.tsx | wc -l` (hoje 248)
* Impacto: A · Esforço: M · Risco: M
* Depende de: E046, E054
* Status: [ ]

#### E083 — Impedir o zoom automático do iPhone em todo campo, inclusive datas e campos sem tipo

* Onda: 4 Componentes base
* Tipo: Correção
* Problema: A regra que garante 16 px no iPhone lista só sete tipos de campo; os sem tipo e os de data, hora e mês ficam em 12 ou 14 px e o Safari aproxima a tela ao tocar.
* Usuário percebe: No iPhone a tela para de dar um salto de zoom toda vez que se toca em um campo.
* Evidência: `src/index.css:995`, `src/index.css:997`, `src/components/pipeline/CreateDealWidget.tsx:39`, `src/pages/Suporte.tsx:216` (122 campos sem tipo, com texto de 12 a 14 px, fora da regra. NÃO VERIFICADO VISUALMENTE)
* Mudança: src/index.css, linhas 995 a 997, dentro do mesmo `@supports (-webkit-touch-callout: none)`: a lista de `input[type="…"]` → `input:not([type="checkbox"]):not([type="radio"]):not([type="range"]):not([type="color"]):not([type="file"]), select, textarea { font-size: 16px !important; }` · manter o texto `font-size: 16px` e `-webkit-touch-callout`, cobrados pelo teste design-system-audit · no computador nada muda
* Arquivos: src/index.css
* Aceite: `grep -cE '^ +input\[type="(text|tel|number)"\]' src/index.css` retorna 0 (hoje 3); no iPhone, tocar no Título de /suporte ou em um campo de data não aproxima a tela
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E084 — Aplicar as máscaras de telefone, CEP, CNPJ e reais nos campos que usam texto livre

* Onda: 4 Componentes base
* Tipo: Padronização
* Problema: O kit já tem campos que formatam telefone, CEP, CNPJ e moeda, mas os cadastros gravam texto livre, os valores em R$ usam campo numérico cru e o telefone fixo sai formatado errado, como (11) 33334-444.
* Usuário percebe: O número se formata sozinho ao digitar, o celular abre o teclado numérico e R$ 150.000,00 não deixa dúvida sobre zeros e centavos.
* Evidência: `src/components/ui/masked-input.tsx:21`, `src/components/contact-detail/data-tab/PhonesCard.tsx:52`, `src/components/contact-detail/data-tab/AddressesCard.tsx:67`, `src/pages/cadastro/EmpresaForm.tsx:79`, `src/components/pipeline/DealDialog.tsx:184`, `src/pages/ForecastingSetup.tsx:41` (9 campos sem máscara em 8 arquivos (6 telefones, 2 CEPs, 1 CNPJ) e 13 campos de dinheiro numéricos em 11 arquivos; CEPInput e CurrencyInput com 0 usos. NÃO VERIFICADO VISUALMENTE)
* Mudança: masked-input.tsx, formatPhoneBR: 10 dígitos → (11) 3333-4444; 11 dígitos → (11) 99999-9999; valor que começa com +55, ou com 12 ou 13 dígitos iniciados em 55, aparece como +55 (11) 99999-9999 e mantém o +55 ao editar; outro código de país (+1, +351) fica como digitado, sem máscara · os 9 campos `<Input>` → `PhoneInput`, `CEPInput` ou `CNPJInput`, gravando o segundo argumento do `onChange` (texto formatado), no mesmo formato do exemplo que a tela já mostra, "(11) 3333-4444" · CurrencyInput: `value` indefinido mostra vazio com o exemplo "R$ 0,00", e apagar tudo devolve `undefined` · os 13 campos de dinheiro e o "ARR fechado" de RenewalEditDialog.tsx:76 → `<CurrencyInput value={v == null ? undefined : Math.round(v * 100)} onChange={(c) => set(c == null ? undefined : c / 100)} />`, porque ele trabalha em centavos; quando o estado da tela é texto, converter com `Number(v)` na entrada e `String(c / 100)` na saída, com vazio em branco; em ForecastingSetup, vazio grava 0, como hoje · apagar `type`, `min` e `step` desses campos · tirar o cifrão sobreposto e o `pl-9` desses campos · ficam fora: PhoneValidatorWidget (+55) e a página pública
* Arquivos: src/components/ui/masked-input.tsx, PhonesCard, RelativeDialog e AddressesCard (src/components/contact-detail/data-tab), CompanyPhonesForm e CompanyAddressesForm (src/components/forms/company), EmpresaForm e PessoaForm (src/pages/cadastro), src/components/vendas/ClientesAvulsosPanel.tsx, src/components/customer-success/RenewalEditDialog.tsx e os 11 arquivos do segundo comando do aceite
* Aceite: `grep -nE "<Input[^>]*(form\.phone|phone\.numero|values\.phone|values\.cnpj|form\.cep|addr\.cep|placeholder=\"Número \*\")" src/components/contact-detail/data-tab/PhonesCard.tsx src/components/contact-detail/data-tab/RelativeDialog.tsx src/components/contact-detail/data-tab/AddressesCard.tsx src/components/forms/company/CompanyPhonesForm.tsx src/components/forms/company/CompanyAddressesForm.tsx src/pages/cadastro/EmpresaForm.tsx src/pages/cadastro/PessoaForm.tsx src/components/vendas/ClientesAvulsosPanel.tsx | wc -l` retorna 0 (hoje 9) e `grep -rnE 'type="number"[^>]*(className="pl-9"|value=\{(value|dealValue|targetRevenue|valor|form\.(arr|deal_value|default_(monthly|quarterly)_quota|investment|revenue_generated))\})|placeholder="Valor R\$" type="number"' src --include=*.tsx | wc -l` retorna 0 (hoje 13); digitar 1133334444 mostra (11) 3333-4444, e salvar um negócio de R$ 1.234,56 grava 1234.56
* Impacto: M · Esforço: M · Risco: M
* Depende de: —
* Status: [ ]


### Onda 5: Telas das tarefas frequentes (22 etapas)

#### E085 — Enxugar o Painel: boas-vindas menor e fileiras sem card esticado

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: O primeiro cartão ocupa mais de um terço da tela para 2 sugestões e empurra os números para baixo; mais adiante, um card de 242 px é esticado até 442 px.
* Usuário percebe: Os números do dia aparecem mais cedo e a tela fica mais curta.
* Evidência: `src/components/dashboard/DailyBriefingCard.tsx:193`, `src/components/dashboard/DailyBriefingCard.tsx:210`, `src/components/dashboard/DailyBriefingCard.tsx:214`, `src/components/dashboard/tabs/OverviewTab.tsx:210` (1366 cheio: cartão de 281 px com 1/3 da fileira de sugestões vazio, primeiro número em y≈525 e fileira Saúde, Datas e Pendências com 200 px mortos)
* Mudança: DailyBriefingCard.tsx:193: só renderizar o bloco quando `summary.vsAverage !== 0 || summary.interactionsToday > 0`, e `mt-5` → `mt-3` · :210 `mt-6 space-y-3` → `mt-4 space-y-2` · :214 `grid-cols-1 gap-2.5 sm:grid-cols-2 lg:grid-cols-3` → `grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-flow-col lg:auto-cols-fr lg:grid-cols-none`, para a fileira se dividir pelo número de sugestões · OverviewTab.tsx:210 `grid gap-4 md:grid-cols-2 lg:grid-cols-3` → `grid grid-cols-1 items-start gap-4 md:grid-cols-2 lg:grid-cols-3`
* Arquivos: src/components/dashboard/DailyBriefingCard.tsx, src/components/dashboard/tabs/OverviewTab.tsx
* Aceite: Em 1366 cheio, o cartão de boas-vindas sem selos tem até 208 px (hoje 281), 2 sugestões ocupam a largura toda e o card de Saúde fica com a altura do próprio conteúdo, 242 px ou menos (hoje 442)
* Impacto: M · Esforço: P · Risco: B
* Depende de: E064
* Status: [ ]

#### E086 — Deixar um só cabeçalho em Contatos, recolher duplicados e alinhar o pé dos cards

* Onda: 5 Telas das tarefas frequentes
* Tipo: Correção
* Problema: Contatos monta dois cabeçalhos seguidos e um painel de duplicados aberto antes da busca, e nos cards de Contatos e Empresas o rodapé flutua no meio com uma faixa vazia embaixo.
* Usuário percebe: O nome da tela e o botão de criar aparecem uma vez só, a lista sobe, e etapa e data ficam alinhadas entre os cards.
* Evidência: `src/pages/contatos/ContatosContent.tsx:170`, `src/pages/Contatos.tsx:304`, `src/components/contacts/DuplicateContactsPanel.tsx:22`, `src/components/contact-card/ContactCardWithContext.tsx:283`, `src/components/contact-card/ContactCardWithContext.tsx:290`, `src/components/company-card/CompanyCardWithContext.tsx:225` (2 cabeçalhos na mesma tela; painel de duplicados com lista aberta de até 250 px; em 1366, card de contato de 335 px com 17 a 69 px de sobra e card de empresa de 296 px com 41 a 65 px)
* Mudança: Cabeçalho: em Contatos.tsx:304, somar `showSearch searchValue={searchTerm} onSearchChange={setSearchTerm}` e `addButtonLabel="Novo contato"`; apagar ContatosContent.tsx:169-182 e o import de Header; em Contatos.search.test.tsx:50, tirar o `<Header>` do dublê de ContatosContent e o import que sobrar, para não haver duas buscas com o mesmo nome · Duplicados (DuplicateContactsPanel.tsx): `<Card>` → `<details className="group rounded-lg border border-warning/30 bg-card">` com `<summary className="flex h-10 cursor-pointer list-none items-center gap-2 px-4 text-sm font-medium">` contendo ícone de 16 px, "Contatos duplicados (N)" e, à direita, `<span className="ml-auto text-xs text-primary group-open:hidden">Ver</span>` e `<span className="ml-auto hidden text-xs text-primary group-open:inline">Recolher</span>`; a lista e o botão Mesclar atuais ficam dentro, com `px-4 pb-4`; o MergeContactsDialog continua fora do `<details>`; carregando → `<Skeleton className="h-10 w-full" />` · Cards em grade: `<Link>` do contato e `<div role="link">` da empresa ganham `block h-full`; CardContent → `flex h-full flex-col`; rodapés (contato :283, empresa :225 e o do modo compacto) `mt-3` → `mt-auto`; etiquetas do contato (:259) `flex-wrap` → `flex-nowrap overflow-hidden`; atalhos (:290) entram no rodapé, que vira `relative`, como `absolute inset-y-0 right-0 flex items-center gap-1 bg-card pl-2 opacity-0 pointer-events-none group-hover:opacity-100 group-hover:pointer-events-auto group-focus-within:opacity-100 group-focus-within:pointer-events-auto [@media(hover:none)]:static [@media(hover:none)]:opacity-100 [@media(hover:none)]:pointer-events-auto`, sem linha própria no computador; em tela de toque os atalhos ficam sempre à vista e o rodapé ganha `[@media(hover:none)]:flex-wrap`, para não cobrirem a data; manter framer-motion e AnimatePresence, cobrados por teste
* Arquivos: src/pages/Contatos.tsx, src/pages/Contatos.search.test.tsx, src/pages/contatos/ContatosContent.tsx, src/components/contacts/DuplicateContactsPanel.tsx, src/components/contact-card/ContactCardWithContext.tsx, src/components/company-card/CompanyCardWithContext.tsx
* Aceite: `grep -c '<Header$' src/pages/contatos/ContatosContent.tsx` retorna 0 (hoje 1) e `grep -c '<Card ' src/components/contacts/DuplicateContactsPanel.tsx` retorna 0 (hoje 2); em 1366 cheio, a distância do rodapé à borda do card é igual nos 3 cards da fileira (até 17 px), o card de contato tem até 240 px e a faixa de duplicados fechada mede 40 a 42 px
* Impacto: A · Esforço: M · Risco: B
* Depende de: E064
* Status: [ ]

#### E087 — Compactar o topo de Empresas e Contatos e pôr a orientação de primeiro cadastro à vista

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Resumos em 7 caixinhas, botões espalhados, um "Mapa" sozinho na linha e um card alto de aniversários vêm antes da lista; sem nenhum cadastro, a mensagem que ensina a começar fica no fim.
* Usuário percebe: A busca e os primeiros cadastros aparecem com menos rolagem, e quem entra pela primeira vez vê logo o botão de cadastrar.
* Evidência: `src/components/companies/SocialMediaCoverageCard.tsx:35`, `src/components/companies/PipelineSummaryCard.tsx:26`, `src/pages/Empresas.tsx:238`, `src/pages/empresas/EmpresasContent.tsx:128`, `src/components/contacts/BirthdayWidget.tsx:32`, `src/pages/contatos/ContatosContent.tsx:188` (7 caixas com borda antes da busca; em 1366 cheio, primeira empresa em y=920, primeiro contato em y=1145 e aniversários com 213 px para uma fila de 70; vazio, orientação em y=955 (Empresas) e y=720 (Contatos))
* Mudança: Resumos: cada caixa `rounded border p-1.5 text-center` e `rounded-lg border p-2 text-center` → `<span>` numa linha `flex flex-wrap items-baseline gap-x-4`, número `text-sm font-semibold tabular-nums` e rótulo `text-xs text-muted-foreground`; em SocialMediaCoverageCard, nome, percentual e as 4 redes de cada entidade na mesma linha; em PipelineSummaryCard, os 3 totais vão para a direita do título (CardHeader `flex-row flex-wrap items-baseline justify-between gap-x-4 space-y-0 pb-2`), e status e segmentos viram duas linhas de texto `truncate text-xs text-muted-foreground`, com o texto inteiro em `title`: "ativo 412 (+38) · inativo 30" e "Segmentos: Indústria 120 · Varejo 80"; nada sai da tela; no CardContent dos dois cards, `space-y-3` → `space-y-1`; a fileira (Empresas.tsx:255) fica com os dois cards da mesma altura, até 100 px · Empresas.tsx:238 `items-start justify-between gap-3` → `flex-wrap items-center gap-2` · Mapa: CompaniesInlineMap passa a receber `open` e `onOpenChange` e, fechado, não desenha nada; o botão "Mapa (N)" vai para a linha de Listas e Layout (EmpresasContent.tsx:136), só quando N > 0 (N = empresas da lista com latitude e longitude); o estado aberto ou fechado fica em EmpresasContent; aberto, o mapa continua na posição de hoje · BirthdayWidget: Card → `flex items-center gap-4 border-primary/20 bg-primary/5 px-4 py-2`, com "Próximos aniversários (N)" à esquerda e a fila rolando à direita; cada pessoa em `px-2 py-1` com ícone `h-10 w-10` → `h-8 w-8` e duas linhas: nome, e "data · hoje" ou "data · em N dias" seguida da empresa · Vazio: em EmpresasContent.tsx:127 e :149 e ContatosContent.tsx:188 e :207, não renderizar os indicadores nem AdvancedFilters quando não está carregando, o total é 0, não há busca e não há filtro ativo; com 1 cadastro ou com filtro, nada muda
* Arquivos: src/components/companies/SocialMediaCoverageCard.tsx, src/components/companies/PipelineSummaryCard.tsx, src/components/companies/CompaniesInlineMap.tsx, src/components/contacts/BirthdayWidget.tsx, src/pages/Empresas.tsx, src/pages/empresas/EmpresasContent.tsx, src/pages/contatos/ContatosContent.tsx
* Aceite: `cat src/components/companies/SocialMediaCoverageCard.tsx src/components/companies/PipelineSummaryCard.tsx | grep -cE 'border p-(1.5|2) text-center'` retorna 0 (hoje 7); em 1366 cheio, cada card de resumo tem até 100 px, o de aniversários até 64 px, o Mapa divide a linha com Listas, a primeira empresa começa antes de y=690 (hoje 920) e o primeiro contato antes de y=600 (hoje 1145); em 1366 vazio, título e botão da orientação ficam acima de y=768 nas duas telas; com filtro sem resultado, os filtros continuam visíveis
* Impacto: A · Esforço: M · Risco: B
* Depende de: E064, E086
* Status: [ ]

#### E088 — Tirar do cabeçalho os selos fixos "Sync Ativo", "IA Neural" e "Hardened"

* Onda: 5 Telas das tarefas frequentes
* Tipo: Correção
* Problema: Três selos de texto fixo, com jargão e promessas que o sistema não mede ("100% de capacidade"), ocupam o cabeçalho das telas ao lado dos botões de trabalho, e um deles pisca o tempo todo.
* Usuário percebe: Some um enfeite que não diz nada para quem vende, e sobra espaço para o título e as ações.
* Evidência: `src/components/layout/Header.tsx:99`, `src/components/ui/SystemStatusBadge.tsx:27`, `src/components/ui/SystemStatusBadge.tsx:30`, `src/components/ui/SystemStatusBadge.tsx:47`, `src/components/ui/SystemStatusBadge.tsx:64`, `src/components/ui/SystemStatusBadge.tsx:68` (3 selos fixos e 4 linhas com jargão ou promessa, em 15 telas que usam esse cabeçalho)
* Mudança: Header.tsx: apagar `<SystemStatusBadge />` (linha 99) e o import (linha 10) · apagar src/components/ui/SystemStatusBadge.tsx, que fica sem uso; com isso os textos de jargão somem e não precisam ser reescritos · apagar os dublês do componente em Header.search.test.tsx:10 e Contatos.search.test.tsx:46 · o estado real do sistema continua no SystemHealthWidget, ao lado (Header.tsx:102)
* Arquivos: src/components/layout/Header.tsx, src/components/ui/SystemStatusBadge.tsx, src/components/layout/Header.search.test.tsx, src/pages/Contatos.search.test.tsx
* Aceite: `grep -rl 'SystemStatusBadge' src | wc -l` retorna 0 (hoje 4)
* Impacto: M · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E089 — Levar telefone e WhatsApp para o topo da ficha do contato e limitar a lista de alertas

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Na ficha do contato, os canais vêm depois de 4 blocos, com o valor cortado em 120 px, e todos os alertas ficam abertos ao lado de um card de redes sociais esticado e quase vazio.
* Usuário percebe: Ligar ou chamar no WhatsApp fica logo abaixo do nome, e o resumo do contato cabe em poucas telas, em vez de quase vinte.
* Evidência: `src/components/contact-detail/ContactDetailHeader.tsx:302`, `src/components/contact-detail/ContactDetailHeader.tsx:316`, `src/pages/ContatoDetalhe.tsx:325`, `src/components/contact-detail/CRMAlertsWidget.tsx:33`, `src/components/contact-detail/ContactOverviewTab.tsx:78`, `src/components/contact-detail/SocialMediaIntelligenceCard.tsx:61` (4 blocos entre o nome e os canais; em 1366 cheio, fileira de 14.672 px com 48 alertas abertos somando 9.870 px, em uma página de 18.863 px)
* Mudança: ContactDetailHeader.tsx: mover o bloco dos canais (linhas 302 a 337) para antes de `{/* Metrics row */}` (linha 255); :316 `max-w-[120px]` → `max-w-[220px]`; :160 `p-6` → `p-4` · CRMAlertsWidget.tsx:33: ordenar por gravidade (`high`, `medium`, `low`), mostrar 3 e, havendo mais, o botão `variant="outline" size="sm"` "Ver todos (N)", que abre a lista no próprio card e vira "Ver menos" · ContatoDetalhe.tsx:325 `grid-cols-1 lg:grid-cols-2 gap-4` → `grid-cols-1 items-start gap-4 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]` · ContactOverviewTab.tsx:78: somar `items-start`
* Arquivos: src/components/contact-detail/ContactDetailHeader.tsx, src/components/contact-detail/CRMAlertsWidget.tsx, src/pages/ContatoDetalhe.tsx, src/components/contact-detail/ContactOverviewTab.tsx
* Aceite: `grep -c 'max-w-\[120px\] truncate' src/components/contact-detail/ContactDetailHeader.tsx` retorna 0 (hoje 1); em 1366 cheio, os canais ficam acima da linha de métricas, o card de alertas mostra 3 alertas e tem até 720 px, o de redes sociais tem a altura do conteúdo e a página fica abaixo de 10.000 px (hoje 18.863)
* Impacto: A · Esforço: P · Risco: B
* Depende de: E064
* Status: [ ]

#### E090 — Reduzir a faixa colorida da ficha da empresa e mostrar 10 contatos por vez

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Uma faixa de 224 px só com fundo e botões abre a ficha da empresa, e a aba Contatos lista todos em cards altos, deixando metade da página vazia.
* Usuário percebe: Os dados da empresa aparecem antes na tela, e acha-se um contato sem rolar oito telas.
* Evidência: `src/pages/EmpresaDetalhe.tsx:240`, `src/pages/EmpresaDetalhe.tsx:249`, `src/pages/EmpresaDetalhe.tsx:265`, `src/pages/empresa-detalhe/ContactsTabContent.tsx:23`, `src/pages/empresa-detalhe/ContactsTabContent.tsx:24`, `src/pages/empresa-detalhe/ContactsTabContent.tsx:30` (1 faixa de 224 px, da qual o conteúdo cobre só 64; em 1366 cheio, 48 cards de 132 px e 3.459 px vazios na coluna esquerda)
* Mudança: EmpresaDetalhe.tsx:240 `h-56 … relative` → `relative flex flex-col gap-3 p-4 pb-20 lg:block lg:h-28 lg:p-0`, com o fundo, o canto e as margens de hoje · selo do lead `absolute top-4 left-4` → `lg:absolute lg:left-4 lg:top-4` · :249 `absolute top-4 right-4 flex items-center gap-2` → `flex flex-wrap items-center gap-2 lg:absolute lg:right-4 lg:top-4`; abaixo de 1024 px os botões quebram de linha e a faixa cresce · :265 `-mt-12 md:-mt-16` → `-mt-8` · as classes `bg-primary-foreground/10` e `text-primary-foreground` ficam, cobradas por teste · ContactsTabContent.tsx:23 `space-y-3` → `space-y-2`; :30, o CardContent recebe `py-3`; :24 mostrar os 10 primeiros e, havendo mais, o botão `variant="outline"` "Ver mais 10" no fim da lista, que soma 10 a cada clique
* Arquivos: src/pages/EmpresaDetalhe.tsx, src/pages/empresa-detalhe/ContactsTabContent.tsx
* Aceite: `grep -c 'h-56 bg-gradient-primary' src/pages/EmpresaDetalhe.tsx` retorna 0 (hoje 1); em 1366 cheio, a faixa mede 112 px (hoje 224) e nenhum botão fica coberto pelo conteúdo; a aba abre com 10 contatos, cada card com até 104 px (hoje 132), e "Ver mais 10" revela os demais
* Impacto: A · Esforço: P · Risco: B
* Depende de: E064
* Status: [ ]

#### E091 — Mostrar o nome do contato antes na Ficha 360 e limitar as listas de sugestões a 5 itens

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: O painel "Modo de testes" ocupa 146 px antes do nome da pessoa mesmo desligado, as sugestões aparecem todas de uma vez só na coluna esquerda e o card de próxima ação estica vazio.
* Usuário percebe: O nome e a prontidão do contato aparecem primeiro, e as duas colunas terminam perto uma da outra.
* Evidência: `src/components/ficha-360/SimulationModePanel.tsx:121`, `src/pages/Ficha360.tsx:447`, `src/pages/Ficha360.tsx:518`, `src/components/ficha-360/TagsInteresseCard.tsx:81`, `src/components/ficha-360/DadosPessoaisCard.tsx:325`, `src/components/ficha-360/ScoreProntidaoCard.tsx:165` (Em 1366 com dados: nome em y=331, depois de 146 px do teste desligado; colunas de 7.608 e 2.656 px, com 48 sugestões em cada uma das 2 listas. Sem dados: "Próxima ação" com 145 px de conteúdo em 507 px. "Canal preferido" cortado (82 de 87 px).)
* Mudança: SimulationModePanel, linha 121: `pb-3` → `px-4 py-2` quando `enabled` é falso (uma linha de até 48 px) e `pb-3` quando ligado · Ficha360, linhas 447 e 518: `grid gap-4 lg:grid-cols-2` → `grid grid-cols-1 items-start gap-4 lg:grid-cols-2` · TagsInteresseCard (81) e DadosPessoaisCard (325): `suggestions.map(` → `(verTodas ? suggestions : suggestions.slice(0, 5)).map(`, com `useState(false)` e, quando houver mais de 5, `<Button variant="ghost" size="sm">` "Ver mais (N)", que vira "Ver menos" · ScoreProntidaoCard, linhas 165 e 181 (a segunda só aparece no modo comparação e precisa da mesma largura): `w-32` → `w-40` · A ordem dos blocos não muda
* Arquivos: src/components/ficha-360/SimulationModePanel.tsx, src/components/ficha-360/TagsInteresseCard.tsx, src/components/ficha-360/DadosPessoaisCard.tsx, src/components/ficha-360/ScoreProntidaoCard.tsx, src/pages/Ficha360.tsx
* Aceite: `grep -hF 'suggestions.map((s) => (' src/components/ficha-360/TagsInteresseCard.tsx src/components/ficha-360/DadosPessoaisCard.tsx | wc -l` deve retornar 0 (hoje 2). Em 1366 com dados, o nome começa antes de y=240 (hoje 331) e a coluna esquerda tem até 3.000 px (hoje 7.608); sem dados, o card de próxima ação tem até 180 px (hoje 507)
* Impacto: M · Esforço: M · Risco: B
* Depende de: E064
* Status: [ ]

#### E092 — Subir o quadro do Pipeline e mostrar o nome do negócio em até duas linhas

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Quatro cards de número e o painel de previsão empurram o quadro para cerca de 456 px em 1366x768, e nele o nome de cada negócio é cortado em cerca de 14 letras, sem dica ao passar o mouse.
* Usuário percebe: Ao abrir o Pipeline a pessoa já vê os negócios, reconhece cada um pelo nome e consegue arrastar sem rolar a página.
* Evidência: `src/pages/Pipeline.tsx:187`, `src/pages/Pipeline.tsx:205`, `src/pages/Pipeline.tsx:442`, `src/components/pipeline/ForecastConfidencePanel.tsx:220`, `src/pages/Pipeline.tsx:64`, `src/pages/Pipeline.tsx:79` (4 cards de duas linhas e 1 painel com barras acima do quadro, que começa em cerca de 456 px. Nomes cortados: 44 de 44 em 1366 e em 1920, nenhum com dica; coluna de 220 px.)
* Mudança: SummaryCards (linhas 182 a 222): conteúdo de cada card em `flex flex-wrap items-baseline justify-between gap-x-2`, sem ícone, rótulo em `text-small text-muted-foreground` e valor em `text-h3 tabular-nums` na mesma linha, sem `mt-1`; padding de 16 px do kit; grade `gap-3` → `gap-4`; cerca de 58 px de altura · ForecastConfidencePanel: CardHeader `pb-3` → `pb-2`; as faixas de confiança (hoje empilhadas em `space-y-3`) passam para `grid grid-cols-1 gap-x-4 gap-y-2 md:grid-cols-3`, mantendo nome, contagem, valor e barra; a frase sobre negócios sem duração continua acima delas · Linha 64: `font-medium text-sm truncate flex-1` → `font-medium text-sm line-clamp-2 flex-1` com `title={deal.titulo}` · Linha 79: acrescentar `title={deal.company_name}` · Espaço entre os blocos da página (raiz da tela): `space-y-6` → `space-y-4`. A ordem dos blocos não muda
* Arquivos: src/pages/Pipeline.tsx (SummaryCards, cartão do negócio e raiz da tela), src/components/pipeline/ForecastConfidencePanel.tsx
* Aceite: `grep -c 'truncate flex-1' src/pages/Pipeline.tsx` deve retornar 0 (hoje 1) e `sed -n '/^function SummaryCards/,/^}/p' src/pages/Pipeline.tsx | grep -cE '<p className="text-[^"]* mt-1'` deve retornar 0 (hoje 4). Em 1366x768 o quadro começa até y=360 (hoje cerca de 456) e todo cartão tem dica com o nome inteiro (hoje 0 de 44)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E047, E048, E064
* Status: [ ]

#### E093 — Mostrar o texto inteiro e a prioridade em palavras na Inbox, com linhas de 64 px

* Onda: 5 Telas das tarefas frequentes
* Tipo: Correção
* Problema: O detalhe repete só os 90 primeiros caracteres da conversa e mostra a prioridade como número solto (95, 75, 55) ao lado de um triângulo, enquanto cada linha da lista ocupa cerca de 82 px.
* Usuário percebe: Dá para ler a mensagem e entender a urgência ali mesmo, e cabem mais pendências na tela sem rolar.
* Evidência: `src/pages/Inbox.tsx:111`, `src/pages/Inbox.tsx:123`, `src/pages/Inbox.tsx:285`, `src/pages/Inbox.tsx:291`, `src/pages/Inbox.tsx:211`, `src/pages/Inbox.tsx:224` (2 cortes em 90 caracteres, 1 selo com número sem rótulo e 1 molde de linha com cerca de 82 px (três linhas de texto e 24 px de respiro), contra a faixa de 56 a 64 px do padrão.)
* Mudança: InboxPreview, linha 285: quando `item.kind` começa com "interaction", mostrar `(item.raw as { content?: string }).content` inteiro em `whitespace-pre-wrap text-body max-w-prose`; quando começa com "task", mostrar o subtítulo e, abaixo, `(item.raw as { description?: string }).description` com as mesmas classes, só quando houver. O corte em 90 letras fica só na lista · Selo da linha 291: o número vira palavra: 80 ou mais "Urgente" (`variant="destructive"`), de 70 a 79 "Alta" (`variant="warning"`), abaixo de 70 "Normal" (`variant="outline"`, sem o triângulo) · Linha da lista (211 a 225): `p-3` → `flex h-16 flex-col justify-center gap-1 px-3 py-2`, em duas linhas: título em `text-body font-medium truncate` e tempo em `text-small shrink-0` na primeira; ícone do canal, tipo e resumo em `text-small truncate` na segunda; o `mb-1` da linha 215 sai · O Skeleton já tem 64 px (`h-16`) e fica
* Arquivos: src/pages/Inbox.tsx
* Aceite: `grep -c '{item.priorityScore}' src/pages/Inbox.tsx` deve retornar 0 (hoje 1) e `grep -c 'w-full text-left p-3 border-b' src/pages/Inbox.tsx` deve retornar 0 (hoje 1). Em 1366x768 cada linha da lista mede 64 px (hoje cerca de 82) e uma conversa de 500 letras aparece inteira no detalhe
* Impacto: A · Esforço: P · Risco: B
* Depende de: E014, E047, E048
* Status: [ ]

#### E094 — Fazer as conversas aparecerem logo depois da busca em Conversas, no computador e no celular

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Três cards presos em `max-w-lg`, o mapa de atividade aberto e 9 faixas de controles com o total repetido em 6 lugares vêm antes da primeira conversa, e no celular o card dela usa pouco mais da metade da tela.
* Usuário percebe: A busca e as conversas aparecem assim que a tela abre, o mapa continua a um clique e o texto da conversa se lê em linhas normais no celular.
* Evidência: `src/pages/interacoes/InteracoesContent.tsx:436`, `src/pages/interacoes/InteracoesContent.tsx:444`, `src/pages/interacoes/InteracoesContent.tsx:595`, `src/components/interactions/AdvancedSearchBar.tsx:172`, `src/components/interactions/ActiveFiltersBar.tsx:105`, `src/pages/interacoes/InteracoesContent.tsx:651` (1366 com dados: busca em y=1034 e primeira conversa em y=1588 (554 px entre elas; 994 px em 375). Total "48" repetido 6 vezes. Mapa com 192 px só de carregamento. 375: card de 215 px (57% da tela), 511 px de altura, e em 2 conversas a data passa da borda.)
* Mudança: Linhas 436 a 440: os 3 cards viram uma faixa `flex flex-wrap items-center gap-x-6 gap-y-1` de cerca de 40 px, cada item com o número em `text-body font-semibold tabular-nums` (texto simples no lugar de MorphingNumber) e o rótulo em `text-small`; mesma ordem: Total, Follow-ups, Esta semana · Linhas 442 a 446: ActivityHeatmapChart dentro de `<details>` fechado, com `<summary className="cursor-pointer text-small">` "Mapa de atividade" · AdvancedSearchBar: apagar o uso (172) e a função ChannelsTotalBadge (261 em diante) com os imports que sobrarem; a linha inteira 244 a 249 ("N de M interações" e "N filtros ativos") sai dali com as props `resultsCount` e `totalCount`, que ficam sem uso; "N de M interações" vai para a faixa da linha 549 de InteracoesContent, ao lado de ViewPrefsSummary, em `text-small`; ViewPrefsSummary deixa de receber `total` · ActiveFiltersBar: depois dos hooks, `if (activeCount === 0 && !groupedMode) return null` · Linha 595: `showWhenComplete={false}` no IncrementalLoadStickyBar · SentimentQuickFilter (584) e AdvancedFilters (590) dentro de `flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between`; espaço entre as faixas de controle 24 → 12 px, agrupando-as em um `div` com `space-y-3` · Linha 417: `p-6` → `p-4 md:p-6` (se a raiz já usar `page-container`, nada a fazer) · Só no modo confortável: trilha (633) `left-[27px]` → `left-[15px] md:left-[27px]`; linha 651 `pl-16` → `pl-10 md:pl-16`; ícone (654) `left-2 top-4 w-10 h-10` → `left-0 top-4 h-8 w-8 md:left-2 md:h-10 md:w-10`; cabeçalho do card (665) `flex items-start justify-between` → `flex flex-col gap-1 sm:flex-row sm:items-start sm:justify-between` · Nenhum filtro sai
* Arquivos: src/pages/interacoes/InteracoesContent.tsx, src/components/interactions/AdvancedSearchBar.tsx, src/components/interactions/ActiveFiltersBar.tsx
* Aceite: `grep -c 'max-w-lg' src/pages/interacoes/InteracoesContent.tsx` deve retornar 0 (hoje 1) e `grep -c 'ChannelsTotalBadge' src/components/interactions/AdvancedSearchBar.tsx` deve retornar 0 (hoje 2). Em 1366 com dados, sem filtro ativo, a distância entre a busca e a primeira conversa é de até 340 px (hoje 554) e o total aparece em 3 lugares: cabeçalho, faixa de números e "N de M interações" (hoje 6); em 375 o card tem pelo menos 295 px (hoje 215) e nenhuma data passa da borda (hoje 2)
* Impacto: A · Esforço: M · Risco: M
* Depende de: E047, E048
* Status: [ ]

#### E095 — Compactar o card de lead para caberem pelo menos 6 por tela

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: O card tem cerca de 157 px, com quatro faixas, e a última só repete o link da empresa que já está logo abaixo do nome.
* Usuário percebe: Quem faz a triagem vê o dobro de leads de uma vez e percorre a fila mais rápido.
* Evidência: `src/components/leads/LeadCard.tsx:43`, `src/components/leads/LeadCard.tsx:63`, `src/components/leads/LeadCard.tsx:120`, `src/components/leads/LeadCard.tsx:123`, `src/pages/Leads.tsx:116`, `src/pages/Leads.tsx:94` (Cerca de 157 px por card, 3 leads visíveis em 1366x768 e 2 links iguais para a empresa no mesmo card.)
* Mudança: LeadCard, linha 43: `p-4 space-y-3` → `px-4 py-2 space-y-1` (é linha de lista, não card de conteúdo) · Nome e empresa na mesma linha a partir de 768 px: o bloco da linha 45 passa de `min-w-0 space-y-1` para `flex min-w-0 flex-1 flex-col gap-1 md:flex-row md:items-center md:gap-3`, com `truncate` nos dois; a faixa de fora ganha `md:flex-nowrap md:items-center` · Contatos, origem, etapa e data ficam na segunda linha em `text-small` · O bloco da empresa passa a aparecer com `(lead.empresaNome || lead.companyId)` e texto `lead.empresaNome ?? 'Ver empresa'`, para o lead sem nome de empresa não perder o acesso à ficha · Apagar o link repetido (linhas 118 a 126) e o import `ExternalLink` · O motivo do desqualificado continua, como terceira linha · Leads.tsx: lista `space-y-3` → `space-y-2` (116) e Skeleton `h-28` → `h-20` (94)
* Arquivos: src/components/leads/LeadCard.tsx, src/pages/Leads.tsx
* Aceite: `grep -c 'Abrir ficha da empresa' src/components/leads/LeadCard.tsx` deve retornar 0 (hoje 1). Em 1366x768 o card de lead ativo mede até 76 px (hoje cerca de 157) e pelo menos 6 leads aparecem inteiros sem rolar (hoje 3)
* Impacto: A · Esforço: P · Risco: B
* Depende de: E047, E048, E064
* Status: [ ]

#### E096 — Compactar os contadores e a linha de tarefa para mostrar 8 tarefas de uma vez

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Quatro cards grandes repetem números que já estão nas abas, e cada tarefa ocupa cerca de 128 px, então só 3 aparecem em 1366x768.
* Usuário percebe: A pessoa enxerga o dia inteiro de uma vez em vez de rolar tarefa por tarefa.
* Evidência: `src/pages/Tarefas.tsx:80`, `src/pages/Tarefas.tsx:91`, `src/pages/Tarefas.tsx:115`, `src/pages/tarefas/TaskCard.tsx:53`, `src/pages/tarefas/TaskCard.tsx:71`, `src/pages/tarefas/TaskCard.tsx:72` (4 cards e 2 contadores repetidos nas abas; cerca de 128 px por tarefa; 3 tarefas visíveis em 1366x768.)
* Mudança: Tarefas.tsx, linhas 80 a 96: cada card vira uma linha de cerca de 58 px: rótulo em `text-small` e número em `text-h3 tabular-nums` lado a lado (`flex items-baseline justify-between`), com o padding de 16 px do kit; o ícone apagado de 32 px (linha 91) sai, e a borda colorida da esquerda fica · TaskCard, linha 53: `p-4` → `px-4 py-2` (é linha de lista, não card de conteúdo) · Descrição (71): `line-clamp-2` → `line-clamp-1`, sem `mt-1` · Vencimento, tipo, contato e empresa (72): a partir de 768 px sobem para a linha do título, à direita, antes do selo de prioridade (`flex flex-wrap items-center gap-x-3`, sem `mt-2`); abaixo de 768 px continuam embaixo da descrição; título com `truncate` e `title` · Raiz: `space-y-6` → `space-y-4` · Busca e ordenação (98 a 111) entram em `<Tabs>`, na mesma linha da TabsList: `<div className="flex flex-wrap items-center gap-3">`, com as abas à esquerda; campos, opções e abas não mudam · Lista: `space-y-3` → `space-y-1`; Skeleton `h-20` → `h-14`
* Arquivos: src/pages/Tarefas.tsx, src/pages/tarefas/TaskCard.tsx
* Aceite: `grep -c '<s.icon' src/pages/Tarefas.tsx` deve retornar 0 (hoje 1). Em 1366x768 cada tarefa mede até 56 px (hoje cerca de 128) e pelo menos 8 aparecem sem rolar (hoje 3)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E047, E048, E064, E071
* Status: [ ]

#### E097 — Subir a tabela de Minha carteira e mostrar as vagas de proteção uma vez só

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Orientação repetida e duas listas de alerta sem limite, uma embaixo da outra, empurram a carteira para a segunda tela, onde o botão repete "Proteger (x/20)" em cada linha e continua clicável com as vagas cheias.
* Usuário percebe: O vendedor chega à própria carteira com bem menos rolagem, vê quantas vagas restam e entende por que não pode proteger mais, sem levar erro.
* Evidência: `src/components/carteira/AlertasCarteiraCard.tsx:61`, `src/components/carteira/AlertasCarteiraCard.tsx:75`, `src/components/carteira/AlertasCarteiraCard.tsx:81`, `src/pages/MinhaCarteira.tsx:21`, `src/components/carteira/ProtegerEmpresaButton.tsx:59`, `src/components/carteira/ProtegerEmpresaButton.tsx:55` (1366: primeira empresa em y=1363 com dados, y=925 com um item e y=4327 no extremo, 0 linhas visíveis sem rolar. 2 listas sem limite de altura. 1 contagem repetida por linha da tabela e 1 bloqueio explicado só na dica do mouse.)
* Mudança: MinhaCarteira.tsx, linhas 21 e 22: subtítulo → "Acompanhe quem está para sair da sua carteira e proteja as que você está negociando." (a orientação de pesquisar antes de cadastrar fica só no card de pesquisa) · AlertasCarteiraCard, linha 61: `space-y-4` → `grid grid-cols-1 items-start gap-4 lg:grid-cols-2`, com carregando, erro e vazio em `lg:col-span-2`; cada `<section>` ganha `lg:only:col-span-2`, para ocupar a largura toda quando só existe um tipo de alerta · As duas listas (75 e 81): `<ul>` → `<ul className="max-h-60 overflow-y-auto">` · ProtegerEmpresaButton, linha 59: "Proteger (x/20)" → "Proteger"; linha 55: `disabled={proteger.isPending}` → `disabled={proteger.isPending || cheio}`; a constante `contagem` sai · MinhaCarteiraTabela, linhas 40 a 48: contagem "x de 20 protegidas" em `text-small tabular-nums` ao lado do título do card, saindo da descrição; com as vagas cheias, ao lado dela, "Vagas cheias: retire a proteção de outra empresa" em `text-small text-warning` · PainelCarteiraEmpresa (ficha da empresa): só quando o botão Proteger aparece e as vagas estão cheias, a mesma frase em `text-small` à esquerda do botão, lida de `useMinhasVagas`; o limite vem sempre de `vagas.max`, nunca do número 20 escrito à mão
* Arquivos: src/pages/MinhaCarteira.tsx, src/components/carteira/AlertasCarteiraCard.tsx, src/components/carteira/ProtegerEmpresaButton.tsx, src/components/carteira/MinhaCarteiraTabela.tsx, src/components/carteira/PainelCarteiraEmpresa.tsx
* Aceite: `grep -c '<ul>{' src/components/carteira/AlertasCarteiraCard.tsx` deve retornar 0 (hoje 2) e `grep -c 'Proteger{contagem}' src/components/carteira/ProtegerEmpresaButton.tsx` deve retornar 0 (hoje 1). Em 1366 com dados, a primeira linha da tabela começa antes de y=960 (hoje 1363) e as duas listas ficam lado a lado; com 20 de 20 vagas usadas, todo botão Proteger está desabilitado e o motivo aparece escrito
* Impacto: M · Esforço: P · Risco: B
* Depende de: E047, E048, E064
* Status: [ ]

#### E098 — Pôr a lista do dia ao lado do formulário nas abas Lembretes e Reuniões de Meu dia

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Nas abas Lembretes e Reuniões o formulário de criar ocupa a largura toda e a lista do que está pendente só começa por volta de 744 px, fora da primeira tela.
* Usuário percebe: Quem abre "Meu dia" vê o que tem para fazer hoje sem rolar.
* Evidência: `src/components/meu-dia/LembretesPanel.tsx:40`, `src/components/meu-dia/LembretesPanel.tsx:42`, `src/components/meu-dia/LembretesPanel.tsx:62`, `src/components/meu-dia/ReunioesPanel.tsx:35`, `src/components/meu-dia/ReunioesPanel.tsx:58` (2 abas com o formulário inteiro antes da lista; lista em cerca de 744 px na captura de 1366x768.)
* Mudança: Raiz dos dois painéis: `space-y-4` → `grid grid-cols-1 items-start gap-4 lg:grid-cols-5` · Card da lista: `lg:order-first lg:col-span-3`; card do formulário: `lg:col-span-2` · Grades do formulário: `sm:grid-cols-3` e `sm:grid-cols-2` ganham `lg:grid-cols-1`, e o `sm:col-span-2` do título ganha `lg:col-span-1` · Linha do lembrete (`li`): `flex items-center justify-between gap-2` → `flex flex-wrap items-center justify-between gap-2`, com `min-w-0` no texto e `flex-wrap` no grupo de botões · Abaixo de 1024 px a ordem e a pilha atuais ficam
* Arquivos: src/components/meu-dia/LembretesPanel.tsx, src/components/meu-dia/ReunioesPanel.tsx
* Aceite: `cat src/components/meu-dia/LembretesPanel.tsx src/components/meu-dia/ReunioesPanel.tsx | grep -c '^    <div className="space-y-4">'` deve retornar 0 (hoje 2). Em 1366x768 o título da lista e pelo menos 3 itens aparecem sem rolar (hoje a lista começa em cerca de 744 px); em 375 o formulário continua em cima
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E099 — Mostrar a equipe na primeira tela do Rodízio, sem termos de programador e com abas legíveis no celular

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Aviso, simulação e contagem repetida ocupam a tela antes do primeiro vendedor, os textos mostram "Kill switches (config_regras_negocio)" e "DRY_RUN", e no celular as 4 abas são só desenhos e o card de cada vendedor passa da tela.
* Usuário percebe: Quem coordena o rodízio vê a equipe sem rolar, entende o que está ligado e o que é simulação, e usa a tela também no celular.
* Evidência: `src/components/lead-routing/tabs/SalesTeamTab.tsx:239`, `src/components/lead-routing/tabs/SalesTeamTab.tsx:252`, `src/components/lead-routing/QuickDistributeWidget.tsx:65`, `src/components/lead-routing/tabs/RoutingRulesTab.tsx:154`, `src/components/lead-routing/LeadRoutingModule.tsx:72`, `src/components/lead-routing/tabs/SalesTeamTab.tsx:115` (9 textos visíveis com termo técnico em 4 arquivos. 1366x768: aviso de 74 px, simulação de 236 px com campo de 757 px para o número "10", primeiro vendedor em y=627 e só 1 inteiro visível. 375: a página rola 13 px de lado com nomes comuns e 359 px com nomes longos; 4 abas sem nome.)
* Mudança: Textos: "Kill switches (config_regras_negocio):" → "Rodízio automático:"; "RODIZIO_CLOSER_ATIVO: true/false" → "Closers: ligado/desligado"; "RODIZIO_SDR_ATIVO: true/false" → "SDRs: ligado/desligado"; os dois "Simular (DRY_RUN)" → "Simular"; "Aplicar de Verdade (REAL)" → "Aplicar de verdade"; "Rode primeiro em simulação (DRY_RUN)… (REAL)." → "Rode primeiro a simulação para conferir o impacto antes de aplicar de verdade."; "Nenhuma linha de staging nesta onda" → "Nenhuma empresa nesta onda"; dica do selo → "Situação do rodízio automático". Os valores `DRY_RUN` e `REAL` enviados ao servidor não mudam · Aviso (237 a 243): Card → `<div className="flex flex-wrap gap-x-4 gap-y-1 rounded-md border border-warning/30 bg-warning/10 px-3 py-2 text-small">` · Simulação: rótulo, campo e botão na mesma linha (`flex items-center gap-3`), sem `flex-1`; campo com `w-24`; ajuda em uma linha: "Simula o rodízio sem mudar nada. O resultado aparece na aba Ondas." · Contagem repetida (linhas 251 a 257) sai, com as variáveis `activeClosers` e `activeSdrs`, que ficam sem uso; os títulos viram "Closers (N)" e "SDRs (N)" · Cards da equipe (93 e 160): `p-4` → `px-4 py-2` (linha de lista) · Nome (99 e 166): acrescentar `title`; bloco da direita (115 e 178): `flex items-center gap-4 shrink-0` → `flex w-full items-center justify-between gap-4 sm:w-auto sm:shrink-0`; carteira (116 e 179): `w-36` → `flex-1 sm:w-36 sm:flex-none` · Listas (262 e 277): `grid gap-3` → `grid grid-cols-1 gap-2` · LeadRoutingModule: TabsList `flex w-full overflow-x-auto` → `justify-start overflow-x-auto`; nome das 4 abas sempre visível (sai `hidden sm:inline`) e ícone `hidden sm:block`; os 4 TabsContent com `mt-4`
* Arquivos: src/components/lead-routing/LeadRoutingModule.tsx, src/components/lead-routing/QuickDistributeWidget.tsx, src/components/lead-routing/tabs/SalesTeamTab.tsx, src/components/lead-routing/tabs/RoutingRulesTab.tsx
* Aceite: `grep -rhE '^\s*(<span>|<p |Simular|Aplicar de|Rode primeiro|<Badge ).*(Kill switches|DRY_RUN|\(REAL\)|_ATIVO|de staging)' src/components/lead-routing | wc -l` deve retornar 0 (hoje 9) e `grep -c 'hidden sm:inline' src/components/lead-routing/LeadRoutingModule.tsx` deve retornar 0 (hoje 4). Em 1366x768 pelo menos 4 vendedores aparecem inteiros sem rolar (hoje 1); em 375, com nome de 60 letras, a página não rola de lado e as 4 abas têm nome
* Impacto: A · Esforço: M · Risco: B
* Depende de: E005, E047, E048, E064
* Status: [ ]

#### E100 — Alinhar os indicadores de Clientes 360 e manter cada cliente em duas linhas

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Rótulos que quebram em duas linhas descem o número de 2 dos 5 cartões, e a tabela quebra cidade e nome do vendedor, engordando cada linha.
* Usuário percebe: Os cinco números ficam na mesma altura e mais clientes cabem na tela.
* Evidência: `src/pages/Clientes.tsx:182`, `src/pages/Clientes.tsx:185`, `src/pages/Clientes.tsx:144`, `src/pages/Clientes.tsx:257`, `src/pages/Clientes.tsx:264` (1366: números em y=257, 237, 257, 237 e 237 (degrau de 20 px); linha de 85 px (197 no extremo), primeira em y=609 e só 1 inteira visível. 375: 5 cartões empilhados e primeiro cliente em y=1273.)
* Mudança: Linha 182: `grid gap-3 sm:grid-cols-2 lg:grid-cols-5` → `grid grid-cols-2 gap-4 lg:grid-cols-5`; cada Card com `last:col-span-2 lg:last:col-span-1`, para o quinto não ficar sozinho em meia linha no celular · Linhas 185 a 188: CardTitle em `min-w-0 truncate text-small font-medium` e `title={titulo}`; ícone com `shrink-0`; CardHeader com `gap-2` · Linha 144 (botão de ordenar): acrescentar `whitespace-nowrap` · Linha 257 (CNPJ, cidade e estado) e linha 264 (vendedor): `max-w-[220px] truncate` com `title` do texto inteiro; o nome da empresa (256) e "Ativado por" (265) recebem o mesmo tratamento
* Arquivos: src/pages/Clientes.tsx
* Aceite: `grep -c 'sm:grid-cols-2 lg:grid-cols-5' src/pages/Clientes.tsx` deve retornar 0 (hoje 1). Em 1366 os 5 números têm o mesmo topo (hoje degrau de 20 px) e nenhuma linha da tabela passa de 60 px, com dados comuns ou extremos (hoje 85 e 197); em 375 o primeiro cliente começa antes de y=900 (hoje 1273)
* Impacto: M · Esforço: P · Risco: B
* Depende de: E047, E048, E064, E073
* Status: [ ]

#### E101 — Fazer a semana de hoje caber na primeira tela do Calendário e mostrar só a contagem no celular

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: Contadores altos e células de 96 px empurram a semana atual para fora da tela e cortam o "+1 mais" ao meio, e no celular cada dia tenta mostrar um título do qual sobram 2 ou 3 letras.
* Usuário percebe: Ao abrir o Calendário já se vê a semana de hoje com quantos compromissos há em cada dia; no celular, o mês vira um mapa claro de dias cheios e vazios.
* Evidência: `src/pages/Calendario.tsx:111`, `src/pages/calendario/CalendarioContent.tsx:63`, `src/pages/calendario/CalendarioContent.tsx:74`, `src/pages/calendario/CalendarioContent.tsx:81`, `src/pages/calendario/CalendarioContent.tsx:86`, `src/pages/calendario/CalendarioContent.tsx:117` (1366x768: contadores de 110 px; linha do dia 23 em y=780, fora da tela; "+1 mais" cortado nos 8 dias com 3 itens; 28 títulos cortados sem dica. 375: 28 títulos ilegíveis, "+1 mais" 8 px fora da célula e "Dezembro 2026" em 2 linhas.)
* Mudança: Contadores (Calendario.tsx, linha 111): ícone sem caixa (`h-4 w-4`), número em `text-h3 tabular-nums` (texto simples no lugar de MorphingNumber, cujo import sai) e rótulo em `text-small` na mesma linha, `flex items-center gap-2` com `min-w-0` no texto; padding de 16 px do kit; cerca de 58 px de altura · Mês (63): `text-xl capitalize` → `text-h3 capitalize whitespace-nowrap` · Célula (81) e espaço vazio (74): `h-24` → `h-12 sm:h-20` · Topo da célula: `flex flex-col items-center sm:flex-row sm:justify-between`; número do dia `w-7 h-7 text-sm` → `h-5 w-5 text-xs sm:h-6 sm:w-6` · Na mesma linha do número: abaixo de 640 px, a contagem do dia em `sm:hidden rounded-sm px-1 text-xs tabular-nums`, com `bg-destructive/15` se houver atrasado e `bg-primary/15` se não; a partir de 640 px, "+N" em `hidden sm:inline text-xs tabular-nums` quando houver mais de 2; a linha "+N mais" do fim da célula (86) sai · Títulos dos compromissos: contêiner `flex-1 mt-1 space-y-1 overflow-hidden` → `hidden flex-1 space-y-1 overflow-hidden sm:block`, cada um com `title={followUp.title}` · Painel do dia: `shrink-0` na caixa do ícone (117) e nos ícones de pessoa e empresa (122 e 123); `min-w-0` nos textos ao lado
* Arquivos: src/pages/Calendario.tsx, src/pages/calendario/CalendarioContent.tsx
* Aceite: `grep -cE '"h-24"|h-24 p-1' src/pages/calendario/CalendarioContent.tsx` deve retornar 0 (hoje 2). Em 1366x768 a linha da semana do dia 23/12/2026 começa antes de y=688 (hoje 780) e nenhum "+N" sai cortado (hoje 8); em 375 nada passa da célula, o nome do mês fica em uma linha e a grade de dezembro de 2026 mede até 330 px
* Impacto: A · Esforço: M · Risco: B
* Depende de: E047, E048, E064
* Status: [ ]

#### E102 — Pôr a lista ao lado do formulário em Tarefas de vendas

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: O formulário "Nova tarefa" ocupa a primeira tela inteira e a lista, que é o que se consulta todo dia, só começa depois dele.
* Usuário percebe: Ao abrir, o vendedor vê logo o que tem para fazer; criar tarefa continua à mão, ao lado.
* Evidência: `src/components/vendas/SalesTasksPanel.tsx:51`, `src/components/vendas/SalesTasksPanel.tsx:52`, `src/components/vendas/SalesTasksPanel.tsx:59`, `src/components/vendas/SalesTasksPanel.tsx:69`, `src/components/vendas/SalesTasksPanel.tsx:83` (1366x768: formulário de cerca de 495 px, lista em cerca de y=711 e nenhuma tarefa visível; em 1920 o campo Título passa de 1.400 px.)
* Mudança: Linha 51: `space-y-4` → `grid grid-cols-1 gap-4 lg:grid-cols-5` · Card da lista (83): `lg:order-first lg:col-span-3`; card do formulário (52): `lg:col-span-2 lg:self-start` · Grades do formulário: linha 59 `grid gap-3 sm:grid-cols-3` → `grid gap-4 sm:grid-cols-3 lg:grid-cols-1 xl:grid-cols-2`; linha 69 `grid gap-3 sm:grid-cols-2` → `grid gap-4 sm:grid-cols-2 lg:grid-cols-1 xl:grid-cols-2` · Linha da tarefa (95): `rounded-md border p-3` → `rounded-md border px-3 py-2`; bloco do título com `min-w-0 flex-1`; botão de excluir `size="icon"` → `size="icon-sm"`; descrição com `line-clamp-1` e `title={t.description}`; lista `space-y-2` → `space-y-1` · Abaixo de 1024 px a ordem atual fica
* Arquivos: src/components/vendas/SalesTasksPanel.tsx
* Aceite: `grep -c '^    <div className="space-y-4">' src/components/vendas/SalesTasksPanel.tsx` deve retornar 0 (hoje 1). Em 1366x768 pelo menos 4 tarefas com descrição aparecem inteiras sem rolar (hoje 0); em 375 o formulário continua em cima
* Impacto: A · Esforço: P · Risco: B
* Depende de: E064
* Status: [ ]

#### E103 — Dar largura ao nome do vendedor e às datas nas tabelas da Carteira

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: A coluna Vendedor fica com cerca de 70 px e quebra a mensagem do dia em 5 linhas, e nas tabelas lado a lado a coluna Data aparece cortada.
* Usuário percebe: Cabem mais vendedores na tela para comparar uns com os outros, e a data aparece inteira.
* Evidência: `src/pages/Carteira.tsx:176`, `src/pages/Carteira.tsx:193`, `src/pages/Carteira.tsx:196`, `src/pages/Carteira.tsx:242`, `src/pages/Carteira.tsx:245`, `src/pages/Carteira.tsx:278` (1366: linha de 133 a 153 px (241 no extremo) e 1 vendedor inteiro visível em 768 px de altura; "Novos 30d" e "Compraram 30d" fora da área; "22/12/" sem o ano em "Quem ativou" e "Quem inativou".)
* Mudança: Coluna Vendedor: cabeçalho (176) → `<TableHead className="sticky left-0 z-10 min-w-44 bg-card">`; célula (193) `font-medium` → `sticky left-0 z-0 min-w-44 bg-card font-medium` (z-0, abaixo do cabeçalho fixo z-10 da E073); o nome do vendedor em `block max-w-44 truncate` com `title` · Mensagem do dia (196): `text-xs font-normal text-muted-foreground` → `max-w-44 truncate text-small font-normal text-muted-foreground`, com `title` do texto inteiro · Datas (245 e 279): `tabular-nums` → `whitespace-nowrap tabular-nums` · Cliente (242 e 276): `max-w-40 truncate font-medium` com `title={linha.empresa ?? undefined}` · Motivo (278): texto dentro de `<span className="line-clamp-2" title={…}>`
* Arquivos: src/pages/Carteira.tsx
* Aceite: `grep -cE 'TableCell className="tabular-nums">\{formatData\(linha.data_(in)?ativacao\)|text-xs font-normal text-muted-foreground">\{resumoPorVendedor' src/pages/Carteira.tsx` deve retornar 0 (hoje 3). Em 1366x768 a linha de vendedor mede até 56 px (hoje 133 a 153), o nome continua à vista ao rolar a tabela de lado e as datas mostram o ano
* Impacto: A · Esforço: P · Risco: B
* Depende de: E047, E048, E073
* Status: [ ]

#### E104 — Destacar o valor, limitar a nota e fixar o botão "Mudar etapa" no card de oportunidade

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: O valor em reais aparece no mesmo cinza dos detalhes, a nota não tem limite de linhas e, com texto longo, o seletor de etapa encolhe até virar "Mud…".
* Usuário percebe: Dá para correr o olho pelos valores, ver mais oportunidades por tela e achar o botão de etapa sempre no mesmo lugar.
* Evidência: `src/components/oportunidades/ListaOportunidades.tsx:91`, `src/components/oportunidades/ListaOportunidades.tsx:93`, `src/components/oportunidades/ListaOportunidades.tsx:98`, `src/components/oportunidades/ListaOportunidades.tsx:102`, `src/components/oportunidades/ListaOportunidades.tsx:105`, `src/components/oportunidades/ListaOportunidades.tsx:107` (1366: card de cerca de 155 a 166 px, 3 por tela, 8.291 px para 48 itens; no extremo a nota ocupa 7 linhas, a página chega a 64.003 px e o seletor cai de cerca de 207 para 84 px. 375: 48 títulos cortados sem dica.)
* Mudança: Linha 91: `min-w-0 space-y-1` → `min-w-0 flex-1 space-y-1` · Título (93): acrescentar `title={opp.title}` · As linhas 98 e 102 viram uma só, `flex flex-wrap items-baseline gap-x-3 text-sm text-muted-foreground md:flex-nowrap`: primeiro o valor em `font-semibold tabular-nums text-foreground whitespace-nowrap`, depois o prazo (`whitespace-nowrap`), depois empresa, tipo e prioridade em `min-w-0 truncate` · Nota (105): `text-sm italic text-muted-foreground` → `line-clamp-1 text-sm text-muted-foreground` com `title={opp.notes}` · Seletor (107): `w-full md:w-52` → `w-full shrink-0 md:w-44` · Lista: `space-y-3` → `space-y-2`; CardContent `py-4` → `px-4 py-2` (é linha de lista, não card de conteúdo)
* Arquivos: src/components/oportunidades/ListaOportunidades.tsx
* Aceite: `grep -cE 'text-sm italic text-muted-foreground|w-full md:w-52' src/components/oportunidades/ListaOportunidades.tsx` deve retornar 0 (hoje 2). Em 1366x768 pelo menos 5 oportunidades aparecem inteiras (hoje 3), nenhum card passa de 96 px mesmo com nota longa e, com título de 100 letras, "Mudar etapa" aparece inteiro
* Impacto: A · Esforço: P · Risco: B
* Depende de: E064
* Status: [ ]

#### E105 — Limitar o texto e a quantidade de cards em Aprovações de follow-up

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: O texto gerado aparece inteiro, sem limite, e todos os pedidos são listados de uma vez, então um texto longo esconde os outros.
* Usuário percebe: A fila fica curta de percorrer; o texto completo abre com um clique antes de aprovar.
* Evidência: `src/pages/AprovacoesFollowUp.tsx:89`, `src/pages/AprovacoesFollowUp.tsx:93`, `src/pages/AprovacoesFollowUp.tsx:115`, `src/pages/AprovacoesFollowUp.tsx:119`, `src/pages/AprovacoesFollowUp.tsx:120` (1366: 9.625 px para 48 itens, 3 por tela; no extremo, 100.765 px (221.550 px em 375). 375: "Gerado em" e "Agendado para" viram 2 colunas de 2 linhas.)
* Mudança: Texto (115): `text-sm whitespace-pre-wrap rounded-md bg-muted/40 p-3` → `text-sm whitespace-pre-wrap rounded-md bg-muted/40 px-3 py-2`, com `line-clamp-3` enquanto o card não estiver aberto; para isso cada item vira o componente `CartaoAprovacao`, no mesmo arquivo, com `useState(false)` para aberto e `ref` no texto · Botão `<Button variant="link" size="sm">` "Ver texto completo" / "Mostrar menos" no rodapé do card, junto das datas, só quando o texto passar de 3 linhas (`scrollHeight > clientHeight`, medido com o texto fechado e refeito por `ResizeObserver` quando a largura muda) · Card (93): `p-4 space-y-3` → `space-y-2` (padding de 16 px do kit) · Lista: 20 itens por página, `linhas.slice((pagina - 1) * 20, pagina * 20)` com `useState(1)`, e no fim `<PaginationBar page={pagina} perPage={20} total={linhas.length} onPageChange={setPagina} />`, de `pagination-bar.tsx` (arquivo novo em `src/components/ui/`); se aprovar ou rejeitar esvaziar a página atual, voltar para a última que tem itens; o total do topo não muda · Datas (120): `flex items-center gap-3` → `flex flex-col gap-1 sm:flex-row sm:gap-3` · Grupo de botões (129): `w-full sm:w-auto`, com Rejeitar e Aprovar em `flex-1 sm:flex-none`
* Arquivos: src/pages/AprovacoesFollowUp.tsx
* Aceite: `grep -c 'whitespace-pre-wrap rounded-md bg-muted/40 p-3' src/pages/AprovacoesFollowUp.tsx` deve retornar 0 (hoje 1). Com 300 pedidos de texto longo, a página abre com 20 itens (hoje todos), nenhum card fechado passa de 190 px em 1366, e em 375 Rejeitar e Aprovar ocupam a linha toda
* Impacto: A · Esforço: M · Risco: B
* Depende de: E064, E079
* Status: [ ]

#### E106 — Manter Cancelar e Registrar à vista na janela Nova Interação

* Onda: 5 Telas das tarefas frequentes
* Tipo: Ajuste
* Problema: O formulário tem quase duas alturas de janela e os botões ficam no fim da rolagem; o rótulo "Tempo Resposta (min)" quebra em duas linhas e desalinha o campo ao lado.
* Usuário percebe: Dá para registrar uma conversa rápida sem rolar até o fim para achar o botão.
* Evidência: `src/components/forms/InteractionForm.tsx:625`, `src/components/forms/InteractionForm.tsx:434`, `src/components/forms/InteractionForm.tsx:459`, `src/pages/Interacoes.tsx:238`, `src/pages/Interacoes.tsx:239` (1366x768: 1.180 px de conteúdo em 689 px visíveis, botões em y=1155, fora da tela. Rótulo "Tempo Resposta (min)" com 41 px contra 17 px de "Duração (min)", e os campos ficam 24 px desencontrados.)
* Mudança: InteractionForm, linha 625: `flex justify-end gap-3 pt-4 border-t border-border` → `sticky -bottom-6 z-10 -mx-6 -mb-6 flex justify-end gap-3 border-t border-border bg-background px-6 py-4` (`-bottom-6` e não `bottom-0`: a janela tem 24 px de margem interna e, com `bottom-0`, sobra uma faixa de 24 px abaixo dos botões) · Linha 459: "Tempo Resposta (min)" → "Resposta (min)" · Linha 434: `grid grid-cols-2 gap-4` → `grid grid-cols-2 items-end gap-4` · As janelas que usam o formulário já rolam por dentro e não mudam. Mesmos campos, mesma ordem
* Arquivos: src/components/forms/InteractionForm.tsx
* Aceite: `grep -c 'Tempo Resposta (min)' src/components/forms/InteractionForm.tsx` deve retornar 0 (hoje 1). Em 1366x768, ao abrir Nova Interação, o botão de registrar aparece sem rolar, encostado na borda de baixo da janela (hoje em y=1155) e os campos Duração e Resposta têm o mesmo y (hoje 24 px de diferença); o mesmo vale para a janela aberta na ficha do contato e na da empresa
* Impacto: A · Esforço: P · Risco: B
* Depende de: E072
* Status: [ ]


### Onda 6: Demais telas (9 etapas)

#### E107 — Trazer período, indicadores e abas legíveis para o topo de Relatórios e análises

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: O filtro de período e os quatro números vêm depois de quatro blocos de apoio que nem obedecem ao filtro, e no celular as 11 abas têm 28 px cada, com os nomes escritos uns sobre os outros.
* Usuário percebe: Ao abrir a tela já se vê o resultado do período e onde trocá-lo, e no celular dá para ler e tocar na aba certa.
* Evidência: `src/pages/Analytics.tsx:135`, `src/pages/Analytics.tsx:150`, `src/pages/Analytics.tsx:157`, `src/pages/Analytics.tsx:210`, `src/pages/Analytics.tsx:219`, `src/pages/Analytics.tsx:330` (1366x768: filtro em y=1078 e abas em y=1336 (medida aproximada: 2 dos 4 blocos deram erro com o dado fictício); sem os blocos de apoio o filtro fica em y=192. 375: 11 abas de 28 px, todas com texto passando da borda em 2 a 30 px, vistas com a consulta da tela consertada só no navegador.)
* Mudança: Mesma lista de blocos em nova ordem: 1) período com Exportar e Atualizar; 2) quatro indicadores; 3) abas; 4) os quatro blocos das linhas 135 a 154 vão para o fim da página, depois do `</Tabs>`, visíveis em todas as abas como hoje, em `grid grid-cols-1 items-start gap-4 lg:grid-cols-2` · Grades da aba Visão Geral (330, 396 e 409): `gap-6` → `gap-4`; a de 3 colunas (396) ganha `items-start` · Linha 219: `grid w-full max-w-7xl grid-cols-11` → `flex h-auto w-full flex-nowrap justify-start overflow-x-auto md:flex-wrap`, com `shrink-0` nos 11 TabsTrigger. Ordem e nomes das abas não mudam, e a tela continua abrindo em Visão Geral
* Arquivos: src/pages/Analytics.tsx
* Aceite: `grep -c 'grid-cols-11' src/pages/Analytics.tsx` deve retornar 0 (hoje 1). Em 1366x768 o seletor de período e os 4 indicadores aparecem sem rolar, com o topo dos indicadores até y=300 (hoje o filtro está em y=1078); em 375 nenhum rótulo de aba fica sobreposto (hoje 11)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E108 — Mostrar mais conversas por tela no Histórico, com uma só rolagem

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: O cartão de filtros ocupa mais de um terço da tela, com campos em alturas diferentes, e a lista rola dentro de uma caixa que está dentro da página, que também rola.
* Usuário percebe: As conversas aparecem logo e a rolagem é uma só.
* Evidência: `src/pages/Historico.tsx:114`, `src/pages/Historico.tsx:118`, `src/pages/Historico.tsx:176`, `src/pages/Historico.tsx:179`, `src/pages/Historico.tsx:197`, `src/components/cadastro/EntityPicker.tsx:54` (1366: 2 a 3 registros visíveis; filtros com cerca de 280 px; campos de 70, 70, 70 e 40 px na mesma fileira, porque só Pessoa e Empresa têm rótulo. 375: a lista só começa depois de cerca de 1.000 px.)
* Mudança: Apagar o CardHeader "Filtros" (113 a 115) · Grade (118): `grid gap-3 md:grid-cols-2 lg:grid-cols-4` → `grid items-end gap-4 md:grid-cols-2 lg:grid-cols-4`; a busca ganha `<Label htmlFor="historico-busca">Buscar</Label>` e o par de datas `<Label>Período</Label>`, no mesmo `space-y-1.5` do EntityPicker · Contagem de registros (179) sai da linha dos canais e vai para a direita do título da página, em `text-small tabular-nums` · "Limpar" (176) só aparece com algum filtro ativo; o separador vertical some junto · Contador de cada canal: Badge → `<span className="text-xs tabular-nums">` · Canais: `flex flex-wrap` → `flex overflow-x-auto md:flex-wrap`, botões com `shrink-0` · Lista (197): ScrollArea com `h-[calc(100vh-380px)] min-h-[400px]` → `<div>` comum, e a página rola; `space-y-2 pr-2` → `space-y-1` · HistoryRow (41): `p-3` → `px-3 py-2` · Apagar os imports que ficarem sem uso (CardHeader, CardTitle, ScrollArea, Separator)
* Arquivos: src/pages/Historico.tsx
* Aceite: `grep -c '100vh-380px' src/pages/Historico.tsx` deve retornar 0 (hoje 1). Em 1366x768 pelo menos 4 registros aparecem inteiros sem rolar (hoje 2), os 4 campos de filtro têm a mesma base e há uma única barra de rolagem vertical
* Impacto: A · Esforço: M · Risco: B
* Depende de: E047, E048, E064
* Status: [ ]

#### E109 — Tirar o cartão vazio de 2.800 px e mostrar 10 leads com "Ver todos" em Lead Scoring

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: O gráfico de 256 px estica até a altura da tabela de 48 leads ao lado, e a lista de empresas por score só aparece depois de tudo isso.
* Usuário percebe: A coluna do gráfico deixa de ser um retângulo vazio e o ranking de empresas fica perto.
* Evidência: `src/pages/LeadScoring.tsx:52`, `src/pages/LeadScoring.tsx:63`, `src/pages/LeadScoring.tsx:86`, `src/pages/LeadScoring.tsx:89`, `src/components/lead-scoring/TopLeadsTable.tsx:35`, `src/components/lead-scoring/LeadGradeBadge.tsx:28` (1366: cartão do gráfico com 2.844 px para 256 px de gráfico (91% vazio); 4 leads visíveis, o primeiro em y=496; página com 4.742 px.)
* Mudança: Linha 63: `grid grid-cols-1 lg:grid-cols-3 gap-4` → `grid grid-cols-1 items-start gap-4 lg:grid-cols-3`; ScoreDistributionChart (89) dentro de `<div className="lg:sticky lg:top-20">` · Linha 86: `rows={rows}` → `rows={verTodos ? rows : rows.slice(0, 10)}`; abaixo da tabela, quando houver mais de 10, `<Button variant="ghost" size="sm">` "Ver todos (N)", que vira "Ver menos" · Indicadores (52): `gap-3` → `gap-4` · Coluna (TopLeadsTable, 35): "Δ" → "Variação" · Selo da nota (LeadGradeBadge, 28): acrescentar `whitespace-nowrap`
* Arquivos: src/pages/LeadScoring.tsx, src/components/lead-scoring/TopLeadsTable.tsx, src/components/lead-scoring/LeadGradeBadge.tsx
* Aceite: `grep -c '>Δ<' src/components/lead-scoring/TopLeadsTable.tsx` deve retornar 0 (hoje 1). Em 1366 o cartão "Distribuição por Grade" mede até 380 px (hoje 2.844), a tabela abre com 10 leads (hoje 48) e a lista de empresas por score começa antes de y=1.200
* Impacto: A · Esforço: P · Risco: B
* Depende de: E004
* Status: [ ]

#### E110 — Trazer os negócios para a primeira tela em Previsão de vendas

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: Indicadores, gráfico e um cartão de meta quase vazio ocupam a primeira tela inteira, e os negócios, que são o que se ajusta aqui, começam depois dela.
* Usuário percebe: Abriu a tela, já vê e muda a categoria dos negócios.
* Evidência: `src/pages/Forecasting.tsx:67`, `src/pages/Forecasting.tsx:88`, `src/pages/Forecasting.tsx:93`, `src/components/forecasting/ForecastWaterfall.tsx:14`, `src/components/forecasting/QuotaProgressBar.tsx:8`, `src/components/forecasting/CategoryColumn.tsx:49` (1366: primeiro negócio em y=932, nenhum visível; cartão de meta com 394 px para cerca de 100 px de conteúdo (75% vazio); coluna "Omitido" vazia ocupa 25% da largura por mais de 1.200 px.)
* Mudança: Nova ordem depois dos indicadores: primeiro as abas com o conteúdo, depois a fileira do gráfico (88 a 91) · O texto "N deals no período" e os dois botões (93 a 111) entram na linha da TabsList: `flex flex-wrap items-center justify-between gap-3`, abas à esquerda, contagem em `text-small` e botões `size="sm"` à direita · Fileira do gráfico (88): `grid lg:grid-cols-3 gap-4` → `grid grid-cols-1 items-start gap-4 lg:grid-cols-3`; ForecastWaterfall (14): `h-72` → `h-48` · Coluna vazia (CategoryColumn, 49): `text-xs text-muted-foreground italic px-1` "Vazio" → `text-small text-muted-foreground px-1` "Nenhum negócio aqui" · Sem período (67 a 69): abaixo da frase, botão "Criar período deste mês" com `onClick={() => createPeriod.mutate("month")}` · Indicadores: `gap-3` → `gap-4`
* Arquivos: src/pages/Forecasting.tsx, src/components/forecasting/ForecastWaterfall.tsx, src/components/forecasting/CategoryColumn.tsx
* Aceite: `grep -c 'h-72' src/components/forecasting/ForecastWaterfall.tsx` deve retornar 0 (hoje 1) e `grep -c '>Vazio<' src/components/forecasting/CategoryColumn.tsx` deve retornar 0 (hoje 1). Em 1366x768 pelo menos uma fileira de negócios aparece sem rolar (hoje a primeira está em y=932) e o cartão de meta mede até 150 px (hoje 394)
* Impacto: A · Esforço: M · Risco: M
* Depende de: E047, E048, E064
* Status: [ ]

#### E111 — Mostrar o nome do cliente inteiro nos cartões e na ficha de Customer Success

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: O anel de saúde ocupa quase metade do cartão da conta e o nome do cliente fica cortado; na ficha, no celular, o anel de 128 px empurra o nome para fora da borda.
* Usuário percebe: Mais clientes por tela e nome legível, na lista e no topo da conta.
* Evidência: `src/components/customer-success/AccountPortfolioCard.tsx:35`, `src/components/customer-success/AccountPortfolioCard.tsx:38`, `src/components/customer-success/AccountPortfolioCard.tsx:45`, `src/pages/CustomerSuccess.tsx:75`, `src/pages/CustomerSuccessAccount.tsx:40`, `src/components/customer-success/HealthSignalTimeline.tsx:35` (1366: anel de 96 px; 22 de 24 nomes cortados em cerca de 12 letras, sem dica; 6 a 7 contas na primeira tela; no extremo, cartões da mesma fileira com 154 e 176 px. 375, na ficha: "Metalúrgica" passa 40 px do cartão, nome extremo em 11 linhas e 12 descrições de sinal cortadas.)
* Mudança: AccountPortfolioCard: anel (35) `size="md"` → `size="sm"` (56 px); nome (38) `font-semibold truncate` → `text-h4 line-clamp-2` com `title={account.account_name}`; Card e Link com `h-full`; linha de receita e renovação (45) com `flex-wrap` e ícones `shrink-0` · CustomerSuccess: grades de cartões e de indicadores `gap-3` → `gap-4`; vazio (75 a 78) → `<EmptyState icon={Heart} title="Nenhuma conta cadastrada ainda" description="Adicione clientes para acompanhar a saúde de cada conta.">` com `<CreateAccountDialog />` dentro · CustomerSuccessAccount, linha 40: `flex items-center gap-6 flex-wrap` → `flex flex-col items-start gap-4 sm:flex-row sm:items-center sm:gap-6`; bloco do nome com `w-full min-w-0`; h1 (43) com `break-words` · HealthSignalTimeline, linha do sinal (35): acrescentar `flex-wrap sm:flex-nowrap`; "peso N" com `whitespace-nowrap`; descrição (38) `truncate` → `w-full sm:w-auto sm:min-w-0 sm:truncate` com `title={s.source}`
* Arquivos: src/components/customer-success/AccountPortfolioCard.tsx, src/pages/CustomerSuccess.tsx, src/pages/CustomerSuccessAccount.tsx, src/components/customer-success/HealthSignalTimeline.tsx
* Aceite: `grep -c 'size="md" showLabel={false}' src/components/customer-success/AccountPortfolioCard.tsx` deve retornar 0 (hoje 1) e `grep -c 'flex items-center gap-6 flex-wrap' src/pages/CustomerSuccessAccount.tsx` deve retornar 0 (hoje 1). Em 1366x768 pelo menos 9 contas aparecem inteiras (hoje 6) e nenhum nome comum é cortado; em 375, na ficha, o scrollWidth do título é igual ao clientWidth (hoje 40 px a mais)
* Impacto: A · Esforço: P · Risco: B
* Depende de: E047, E048, E064
* Status: [ ]

#### E112 — Mostrar as comissões na primeira tela do celular e aproximar as da equipe

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: No celular os quatro cartões empilhados ocupam a tela toda, e no computador aprovar a comissão da equipe exige rolar a lista pessoal inteira.
* Usuário percebe: O vendedor vê as últimas comissões sem rolar e o gestor chega logo ao botão Aprovar.
* Evidência: `src/pages/Comissoes.tsx:30`, `src/pages/Comissoes.tsx:52`, `src/pages/Comissoes.tsx:108`, `src/pages/Comissoes.tsx:119`, `src/pages/Comissoes.tsx:166`, `src/components/comissoes/ComissoesGestaoTable.tsx:76` (375 com dados: 0 linhas visíveis, a primeira em y=970, depois de 4 cartões de cerca de 145 px. 1366: 5 linhas visíveis e página de 5.196 px (27.276 no extremo); "Comissões da equipe" só começa depois da última linha pessoal.)
* Mudança: Cartões (52) e esqueleto (30): `grid gap-4 sm:grid-cols-2 lg:grid-cols-4` → `grid grid-cols-2 gap-4 lg:grid-cols-4`; rótulo e contagem do cartão em `text-small` · Minhas comissões: mostrar 10 linhas por página, `data.slice((pagina - 1) * 10, pagina * 10)` com `useState(1)` antes dos retornos antecipados, e abaixo da tabela `<PaginationBar page={pagina} perPage={10} total={data.length} onPageChange={setPagina} />`, de `pagination-bar.tsx` (arquivo novo em `src/components/ui/`), que some sozinha com 10 linhas ou menos · Título (108): "Minhas comissões" → "Minhas comissões (N)", com o total · A ordem dos blocos e das colunas não muda
* Arquivos: src/pages/Comissoes.tsx
* Aceite: `grep -c 'sm:grid-cols-2 lg:grid-cols-4' src/pages/Comissoes.tsx` deve retornar 0 (hoje 2). Em 375x812 a primeira linha da tabela começa até y=560 (hoje 970); em 1366x768 o título "Comissões da equipe" começa até y=1000 (hoje acima de 3000)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E020, E047, E048, E064, E073, E079
* Status: [ ]

#### E113 — Pôr os próximos compromissos ao lado do formulário na Agenda

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: O formulário vazio ocupa a primeira tela inteira, a agenda em si fica abaixo da dobra e "Empresa" aparece em dois rótulos seguidos.
* Usuário percebe: Ao abrir a tela já se vê o que está marcado, e criar continua à mão.
* Evidência: `src/components/agenda-documentos/AgendaPanel.tsx:39`, `src/components/agenda-documentos/AgendaPanel.tsx:40`, `src/components/agenda-documentos/AgendaPanel.tsx:54`, `src/components/agenda-documentos/AgendaPanel.tsx:62`, `src/components/agenda-documentos/AgendaPanel.tsx:70` (1366: 0 compromissos na primeira tela. 1920: 4 visíveis. 375: lista depois do formulário inteiro. 2 rótulos seguidos para o mesmo campo.)
* Mudança: AgendaPanel, linha 39: `space-y-4` → `grid grid-cols-1 items-start gap-4 lg:grid-cols-5`; card da lista (62) `lg:order-first lg:col-span-3`; card do formulário (40) `lg:col-span-2` · Grade de campos: `grid gap-3 sm:grid-cols-3` → `grid gap-4 sm:grid-cols-3 lg:grid-cols-1`; o `sm:col-span-2` do título ganha `lg:col-span-1` · Linha 54: apagar o `<Label>` duplicado; linha 55: `rotulo: 'Empresa do compromisso'` → `rotulo: 'Empresa (opcional, apenas da sua carteira)'` · Item da lista (70): texto com `min-w-0` e título com `break-words`; selo com `shrink-0` · A largura de 1400 px da página já vem da etapa da largura única e não muda aqui · Abaixo de 1024 px a ordem atual fica
* Arquivos: src/components/agenda-documentos/AgendaPanel.tsx
* Aceite: `grep -c 'Empresa (opcional, apenas da sua carteira)</Label>' src/components/agenda-documentos/AgendaPanel.tsx` deve retornar 0 (hoje 1). Em 1366x768 pelo menos 7 compromissos aparecem na primeira tela (hoje 0); em 375 o formulário continua em cima
* Impacto: A · Esforço: P · Risco: B
* Depende de: E061, E064
* Status: [ ]

#### E114 — Mostrar primeiro o resultado na visão geral do Marketing, com cartões alinhados e as 8 abas à vista

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: O topo mostra o perfil comportamental, os indicadores vêm depois com alturas diferentes e a aba de retorno por canal fica escondida, sem sinal de que existe.
* Usuário percebe: O retorno e as conversões aparecem primeiro e nenhuma aba precisa ser descoberta.
* Evidência: `src/pages/MarketingHub.tsx:116`, `src/pages/MarketingHub.tsx:130`, `src/pages/MarketingHub.tsx:222`, `src/pages/MarketingHub.tsx:268`, `src/pages/MarketingHub.tsx:319`, `src/components/crm/marketing/components/MarketingStats.tsx:46` (1366: indicadores em y=555 com alturas 146, 146, 131 e 161 px; 8ª aba "ROI por canal" cortada; cerca de 220 px vazios sob o Funil, ao lado de "Investimento & ROI" (633 px); quadro de atribuição de 200 px só com uma frase. No extremo, o número fica sob o ícone.)
* Mudança: MarketingHub: subir `<MarketingStats>` (222) para antes da grade DISC, VAK e Motivações (130) · Abas (116 e 117): tirar o contêiner `flex overflow-x-auto pb-1 -mx-2 px-2 scrollbar-none`; TabsList `flex-nowrap bg-muted/50 p-1` → `h-auto flex-wrap justify-start` · MarketingStats: `motion.div` e Card com `h-full`; bloco de texto com `min-w-0`; caixa do ícone com `shrink-0`; apagar o quarto de círculo decorativo da linha 46 · Investimento & ROI (268): `space-y-6` → `space-y-4`, com os 4 blocos de número dentro de `grid grid-cols-2 gap-3 lg:grid-cols-1`, para a altura chegar perto da do Funil · Grades de cards da visão geral: `gap-6` → `gap-4` · Atribuição vazia (319): `h-[200px]` → `h-[120px] flex-col gap-2`, com botão `<Button size="sm" variant="outline" onClick={() => setAbaAtiva('attribution')}>` "Escolher negócio"
* Arquivos: src/pages/MarketingHub.tsx, src/components/crm/marketing/components/MarketingStats.tsx
* Aceite: `grep -c 'scrollbar-none' src/pages/MarketingHub.tsx` deve retornar 0 (hoje 1). Em 1366x768 os 4 indicadores têm a mesma altura (hoje de 131 a 161 px) e começam até y=320 (hoje 555), e as 8 abas aparecem inteiras (hoje 7)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E020, E064, E071
* Status: [ ]

#### E115 — Deixar parceiros, ganhos e perdas e grupos econômicos em linhas de até 64 px

* Onda: 6 Demais telas
* Tipo: Ajuste
* Problema: Nas três tabelas o texto quebra em várias linhas (ações empilhadas, "R$" separado do valor, nome do grupo na coluna mais estreita) e só 1 a 3 registros aparecem por tela.
* Usuário percebe: Cabem vários registros na tela e dá para comparar um com o outro sem rolar.
* Evidência: `src/components/avaliacao-parceiros/ParceirosTabela.tsx:77`, `src/components/avaliacao-parceiros/ParceirosTabela.tsx:73`, `src/components/win-loss/WinLossRecordsTable.tsx:64`, `src/components/win-loss/WinLossRecordsTable.tsx:66`, `src/pages/GruposEconomicos.tsx:244`, `src/pages/GruposEconomicos.tsx:259` (1366: parceiros com linha de 153 px e 1 visível; ganhos e perdas com 77 px e 3 visíveis (193 px no extremo); grupos com 121 px e 1 visível (277 px no extremo). 375: a tabela de grupos começa em y=1230 e nenhum parceiro ou negócio aparece na primeira tela.)
* Mudança: ParceirosTabela: ações (77) `flex flex-wrap` → `hidden flex-nowrap md:flex`; "Avaliar" continua com texto; Homologar e Suspender viram `size="icon-sm"` com Tooltip e `aria-label`; abaixo de 768 px, um DropdownMenu "…" (`aria-label="Ações de {nome}"`) com as 3 ações; CNPJ (73) com `whitespace-nowrap tabular-nums`; SituacaoBadge (37) com `whitespace-nowrap` · AvaliacaoParceiros: abas Fornecedores e Transportadoras na mesma linha da busca (`flex flex-wrap items-center gap-3`); "Atualizar" (85) só com ícone abaixo de 640 px, com `aria-label`, ao lado do título · WinLossRecordsTable: código (62), Valor (66), Ciclo e Data com `whitespace-nowrap tabular-nums`; Motivo e Concorrente (64 e 65) em `<span className="block max-w-[14rem] truncate" title={…}>`; "Ciclo (d)" → "Ciclo", com valor "N dias"; Concorrente e Ciclo com `hidden md:table-cell` no cabeçalho e na célula; vazio (41) → "Nenhum registro no período" com botão "Ver 1 ano", que chama a nova prop `onVerUmAno` · WinLoss: os 2 filtros vão para a mesma linha das abas e só aparecem com a aba Registros aberta (Tabs passa de `defaultValue` a `value` com estado); passar `onVerUmAno={period < 365 ? () => setPeriod(365) : undefined}`, e sem ela o botão não aparece · GruposEconomicos: SortableHead do Grupo (244) com `className="w-[34%] min-w-60"`; nome (258) em `line-clamp-2` com `title`; linha de filiais (259) com `whitespace-nowrap`; Penetração (249) `w-40` → `w-32`; "Ver empresas" (283) com `px-2`; indicadores (156) `grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4` → `grid-cols-2 gap-4 lg:grid-cols-4`
* Arquivos: src/components/avaliacao-parceiros/ParceirosTabela.tsx, src/pages/AvaliacaoParceiros.tsx, src/components/win-loss/WinLossRecordsTable.tsx, src/pages/WinLoss.tsx, src/pages/GruposEconomicos.tsx
* Aceite: `cat src/components/avaliacao-parceiros/ParceirosTabela.tsx src/components/win-loss/WinLossRecordsTable.tsx src/pages/GruposEconomicos.tsx | grep -cE 'flex flex-wrap justify-end|Ciclo \(d\)|grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4'` deve retornar 0 (hoje 3). Em 1366x768: parceiros e negócios em linhas de até 56 px, com pelo menos 5 visíveis (hoje 153 px e 1; 77 px e 3); grupos em linhas de até 64 px, com pelo menos 4 visíveis (hoje 121 px e 1); em 375x812 a tabela de grupos começa até y=900 (hoje 1230)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E064, E073
* Status: [ ]


### Onda 7: Estados e retorno (10 etapas)

#### E116 — Trocar as janelas cinza do navegador por confirmação do sistema, com o nome do item e botão vermelho

* Onda: 7 Estados e retorno
* Tipo: Padronização
* Problema: Exclusões e ações sem volta abrem a janela cinza do navegador, parte sem dizer qual item; reverter rodízio e revogar papel nem perguntam; e 14 confirmações de exclusão já no padrão mostram o botão em azul.
* Usuário percebe: A pergunta passa a ter a cara do sistema, diz o nome do que será apagado e avisa pela cor, então ninguém apaga o registro errado nem tira o acesso de alguém sem querer.
* Evidência: `src/components/pipeline/DealDetailDrawer.tsx:164`, `src/pages/tarefas/TaskDetailDrawer.tsx:137`, `src/components/lead-routing/tabs/RoutingRulesTab.tsx:215`, `src/pages/RolesPage.tsx:238`, `src/components/vendas/SalesTasksPanel.tsx:46`, `src/components/ui/alert-dialog.tsx:76` (21 confirmações nativas, 5 janelas nativas de texto ou alerta (4 prompt e 1 alert), 2 ações sem nenhuma confirmação e 14 confirmações de exclusão sem vermelho. NÃO VERIFICADO VISUALMENTE)
* Mudança: alert-dialog.tsx, linha 76: AlertDialogAction ganha a prop `variant` (padrão "default") e usa `buttonVariants({ variant })`; `variant="destructive"` nas 14 confirmações achadas pelo terceiro comando do aceite; tirar o `bg-destructive…` escrito à mão nas 6 que já têm · Criar `confirm-dialog.tsx` (arquivo novo em `src/components/ui/`) (ConfirmDialog sobre o AlertDialog, `sm:max-w-[400px]`), com as props `open`, `onOpenChange`, `title`, `description`, `confirmLabel`, `variant` (padrão "destructive"), `isPending` e `onConfirm`; botões "Cancelar" e o verbo da ação; durante o envio o botão fica desabilitado com o indicador de carregamento · Trocar as 21 chamadas de `confirm()` por ConfirmDialog controlado por estado, com as mesmas regras de hoje. Título com o verbo e o nome: "Excluir o negócio {titulo}?", "Excluir a tarefa {title}?", "Remover o modelo {nome}?", "Cancelar o envio de {documento}?"; onde não há item (limpar fila, apagar logs, rotacionar token), o texto atual vira título curto e descrição. `variant="default"` só no que não apaga nem desfaz: ajustar estoque, disparar alerta de teste, registrar nota, substituir meta, inscrever de novo na cadência, reprocessar e mudar teto · RoutingRulesTab (215) e RolesPage (238), que hoje agem no primeiro clique: "Reverter a execução de {data}?" com o botão "Reverter" e "Revogar {papel} de {pessoa}?" com o botão "Revogar" · Os 4 `window.prompt` (SalesTasksPanel 46, ClientesAvulsosPanel 35, AskTab 171, AdvancedFilters 96) → Dialog `sm:max-w-[400px]` com Label e Input, botão principal desabilitado enquanto vazio; o motivo de exclusão continua obrigatório · RelativeDialog (66): `alert` → mensagem "Informe um e-mail válido" em `text-xs text-destructive` abaixo do campo E-mail, com `aria-invalid`
* Arquivos: confirm-dialog.tsx (arquivo novo em src/components/ui/) (novo), src/components/ui/alert-dialog.tsx, src/components/lead-routing/tabs/RoutingRulesTab.tsx, src/pages/RolesPage.tsx, os 5 arquivos com prompt ou alert e os listados por `grep -rlE "(^|[^.[:alnum:]_])(window\.)?confirm\(" src --include=*.tsx`
* Aceite: 1) `grep -rnE '(^|[^.[:alnum:]_])(window\.)?confirm\(' src --include=*.tsx --include=*.ts | grep -vE 'test|//|await confirm|um .confirm' | wc -l` deve retornar 0 (hoje 21). 2) `grep -rnE 'window\.prompt\(|(^|[^.[:alnum:]_])alert\(' src --include=*.tsx --include=*.ts | grep -vE 'test|//' | wc -l` deve retornar 0 (hoje 5). 3) `find src -name '*.tsx' -not -path '*__tests__*' -not -name '*.test.tsx' | sort | xargs cat | perl -0777 -ne '$n++ while /<AlertDialogAction\b(?:(?!destructive)(?:=>|[^>]))*>\s*(?:Excluir|Remover|Apagar|Descartar|Limpar tudo|Cancelar evento|Desativar|Recusar proposta)/g; END{print $n+0}'` deve retornar 0 (hoje 14). 4) `cat src/components/lead-routing/tabs/RoutingRulesTab.tsx src/pages/RolesPage.tsx | grep -cE 'onClick=\{\(\) => (reverter.mutate|atribuicao && revogar.mutate)'` deve retornar 0 (hoje 2)
* Impacto: A · Esforço: G · Risco: M
* Depende de: E072
* Status: [ ]

#### E117 — Pedir confirmação antes de excluir dados nas fichas do contato e da empresa

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: Nas fichas do contato e da empresa, um clique na lixeira apaga na hora telefone, e-mail, endereço, parente, nota, tarefa, compra ou documento, sem perguntar e sem desfazer.
* Usuário percebe: Um toque sem querer não apaga mais o telefone ou a nota do cliente: o sistema pergunta antes, citando o que será apagado.
* Evidência: `src/components/contact-detail/ContactDataTab.tsx:107`, `src/components/contact-detail/ContactNotesPanel.tsx:106`, `src/components/contact-detail/ContactTasksPanel.tsx:213`, `src/components/documents/DocumentsPanel.tsx:103`, `src/components/forms/company/CompanyEmailsForm.tsx:99`, `src/components/company-detail/regime/RegimeTributarioCard.tsx:213` (16 arquivos com exclusão direta e nenhuma confirmação: 10 na ficha do contato e 6 na da empresa. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em cada arquivo, o clique da lixeira guarda o item em estado (`useState` com o item ou nulo) e abre o ConfirmDialog; só o botão do diálogo chama a exclusão que hoje está no `onClick` ou no `onDelete` · Título com o valor: "Excluir o telefone {número}?", "Excluir o e-mail {endereço}?", "Excluir a nota de {data}?", "Excluir a tarefa {título}?", "Excluir o parente {nome}?", "Excluir o regime de {ano}?"; descrição: "Esta ação não pode ser desfeita."; botão "Excluir" · ContactDataTab tem 7 exclusões (linhas 107, 118, 123, 130, 137, 152 e 158) e usa um só ConfirmDialog para todas · Nos 4 formulários da empresa, linha que ainda não foi gravada sai sem pergunta, como hoje · Nenhuma tabela de interações é tocada
* Arquivos: src/components/contact-detail/{ContactDataTab,ContactTasksPanel,ContactNotesPanel,InteractionSummariesPanel,EmotionalAnchorsPanel,LifeEventsTab}.tsx, src/components/contact-detail/contact-overview/RelativesSection.tsx, src/components/contact-detail/relacionamento/ValoresDoContatoCard.tsx, src/components/crm/commercial/PurchaseHistoryElite.tsx, src/components/documents/DocumentsPanel.tsx, src/components/forms/company/{CompanyEmailsForm,CompanyPhonesForm,CompanyAddressesForm,CompanySocialMediaForm}.tsx, src/components/company-detail/regime/RegimeTributarioCard.tsx, src/components/company-detail/pracas/CarrierPracasCard.tsx
* Aceite: `bash -c 'grep -LE "AlertDialog|ConfirmDialog" src/components/contact-detail/{ContactDataTab,ContactTasksPanel,ContactNotesPanel,InteractionSummariesPanel,EmotionalAnchorsPanel,LifeEventsTab}.tsx src/components/contact-detail/contact-overview/RelativesSection.tsx src/components/contact-detail/relacionamento/ValoresDoContatoCard.tsx src/components/crm/commercial/PurchaseHistoryElite.tsx src/components/documents/DocumentsPanel.tsx src/components/forms/company/{CompanyEmailsForm,CompanyPhonesForm,CompanyAddressesForm,CompanySocialMediaForm}.tsx src/components/company-detail/regime/RegimeTributarioCard.tsx src/components/company-detail/pracas/CarrierPracasCard.tsx | wc -l'` deve retornar 0 (hoje 16). Clicar em cada lixeira abre a pergunta com o valor do item, e Cancelar não apaga nada
* Impacto: A · Esforço: M · Risco: B
* Depende de: E116
* Status: [ ]

#### E118 — Pedir confirmação antes de excluir em marketing, atendimento, configurações e segurança

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: Campanha, pesquisa NPS, página de captura, artigo, concorrente, campo personalizado, relatório salvo, chave de acesso e regra de bloqueio são apagados no primeiro clique da lixeira.
* Usuário percebe: Uma campanha inteira ou uma configuração de todo o time não some por engano: o sistema mostra o nome e pergunta.
* Evidência: `src/pages/Campanhas.tsx:193`, `src/pages/NPS.tsx:159`, `src/pages/MarketingHub.tsx:405`, `src/components/deal-rooms/DocumentsList.tsx:45`, `src/components/custom-fields/CustomFieldsManager.tsx:124`, `src/components/security/PasskeyManager.tsx:62` (26 arquivos com exclusão direta e nenhuma confirmação: 13 de marketing, atendimento e salas de negociação e 13 de configurações, relatórios e segurança. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em cada arquivo, a chamada direta de exclusão no clique passa a abrir o ConfirmDialog com o item guardado em estado; só o botão do diálogo exclui · Título com o nome: "Excluir a campanha {nome}?", "Excluir a pesquisa {nome}?", "Remover o campo {nome}?", "Remover o concorrente {nome}?"; em segurança, "Remover o acesso de {dispositivo}?" e "Remover a regra {valor}?" · Descrição: "Esta ação não pode ser desfeita."; botão com o verbo do título ("Excluir" ou "Remover") · Mesmas permissões e mesmas ações de hoje
* Arquivos: src/pages/{Campanhas,NPS,LandingPages,Nurturing,KnowledgeBase,ABMCampaigns,SmsMarketing,MarketingHub,CustomReports,ReportBuilder}.tsx, src/components/support/CannedResponsesPanel.tsx, src/components/win-loss/{WinLossInsightCard,CompetitorEditor,ReasonsEditor}.tsx, src/components/deal-rooms/{StakeholderList,DocumentsList}.tsx, src/components/abm/BuyingCommitteeBoard.tsx, src/components/crm/CadenceRulesConfig.tsx, src/components/conversation-intel/TopicsEditor.tsx, src/components/intent/PixelSetupCard.tsx, src/components/custom-fields/CustomFieldsManager.tsx, src/components/security/{ActiveSessionsDialog,PasskeyManager,IPRestrictionManager,GeoBlockingManager,CityWhitelistManager}.tsx
* Aceite: `bash -c 'grep -LE "AlertDialog|ConfirmDialog" src/pages/{Campanhas,NPS,LandingPages,Nurturing,KnowledgeBase,ABMCampaigns,SmsMarketing,MarketingHub,CustomReports,ReportBuilder}.tsx src/components/support/CannedResponsesPanel.tsx src/components/win-loss/{WinLossInsightCard,CompetitorEditor,ReasonsEditor}.tsx src/components/deal-rooms/{StakeholderList,DocumentsList}.tsx src/components/abm/BuyingCommitteeBoard.tsx src/components/crm/CadenceRulesConfig.tsx src/components/conversation-intel/TopicsEditor.tsx src/components/intent/PixelSetupCard.tsx src/components/custom-fields/CustomFieldsManager.tsx src/components/security/{ActiveSessionsDialog,PasskeyManager,IPRestrictionManager,GeoBlockingManager,CityWhitelistManager}.tsx | wc -l'` deve retornar 0 (hoje 26). Clicar em cada lixeira abre a pergunta com o nome do item, e Cancelar não apaga nada
* Impacto: M · Esforço: G · Risco: B
* Depende de: E116
* Status: [ ]

#### E119 — Mostrar erro em Tarefas e Inbox em vez de "Inbox Zero" quando a busca falha

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: O código que busca tarefas devolve lista vazia quando o servidor falha, e a tela diz que não há nada pendente, com as tarefas atrasadas escondidas.
* Usuário percebe: Se as tarefas não carregarem, a tela avisa e oferece "Tentar de novo", em vez de dizer que está tudo em dia.
* Evidência: `src/hooks/useTasks.ts:61`, `src/hooks/useTasks.ts:78`, `src/hooks/useTasks.ts:129`, `src/pages/Inbox.tsx:158`, `src/pages/Inbox.tsx:331`, `src/pages/Tarefas.tsx:23` (5 retornos de lista vazia no lugar do erro em useTasks.ts. Confirmado na tela: com erro 500, Tarefas mostra 0/0/0/0 e "Nenhuma tarefa pendente"; na Inbox, 7,5 s depois do erro, o topo ainda dizia "Carregando…".)
* Mudança: useTasks.ts, linhas 61, 92, 129 e 201: `return [] as Task[]` → `throw e`; linha 78: `return [] as Task[]` → `throw error`; os avisos de log e a segunda tentativa pela tabela ficam · Tarefas.tsx: ler `isError` e `refetch` de `useAllTasks` e `useOverdueTasks`; com erro, mostrar ErrorState (`@/components/feedback`) com `title="Não foi possível carregar as tarefas"`, `retryLabel="Tentar de novo"` e `onRetry` no lugar da lista, e os contadores mostram "-" · Inbox.tsx: ler o erro de `useOverdueTasks`, `usePendingTasks` e o `error` de `useInteractions`; sem nenhum item e com erro, ErrorState no lugar de InboxZero; com itens e erro, a lista continua e ganha acima a linha "Parte das pendências não carregou." com o botão "Tentar de novo"; `isInboxZero` passa a exigir que não haja erro, e o topo mostra "Não foi possível carregar" em vez de "Carregando…" · ContactTasksPanel (ficha do contato): mesmo ErrorState quando `useContactTasks` falhar; o contador do menu lateral já trata a falta de dado e não muda · src/hooks/__tests__/useTasks.test.tsx, linha 72: o caso que espera lista vazia passa a esperar `isError` verdadeiro
* Arquivos: src/hooks/useTasks.ts, src/pages/Tarefas.tsx, src/pages/Inbox.tsx, src/components/contact-detail/ContactTasksPanel.tsx, src/hooks/__tests__/useTasks.test.tsx
* Aceite: `grep -c 'return \[\] as Task\[\]' src/hooks/useTasks.ts` deve retornar 0 (hoje 5). Com o servidor respondendo erro 500, Tarefas e Inbox mostram a mensagem de erro com "Tentar de novo" depois das tentativas automáticas, e em nenhum momento aparecem "Nenhuma tarefa pendente" ou "Inbox Zero"
* Impacto: A · Esforço: M · Risco: M
* Depende de: —
* Status: [x] PR 1001

#### E120 — Avisar "Tarefa concluída" só depois que a gravação der certo

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: Em Tarefas e na Inbox o aviso de sucesso com Desfazer sai na hora do clique, antes da resposta do servidor; se falhar, a pessoa vê "concluída" e em seguida "Erro ao concluir tarefa".
* Usuário percebe: O aviso passa a dizer a verdade: concluída só quando ficou gravada.
* Evidência: `src/pages/Tarefas.tsx:30`, `src/pages/Tarefas.tsx:31`, `src/pages/Tarefas.tsx:32`, `src/pages/Inbox.tsx:150`, `src/pages/Inbox.tsx:153`, `src/hooks/useTasks.ts:297` (2 telas com o aviso disparado antes da resposta do servidor. NÃO VERIFICADO VISUALMENTE)
* Mudança: Tarefas.tsx (30 a 35): `completeTask.mutate(id); destructive({…})` → `completeTask.mutateAsync(id).then(() => destructive({ message: 'Tarefa concluída', description: title, onUndo: () => reopenTask.mutate(id) })).catch(() => undefined)` (com `mutate(id, { onSuccess })` o aviso da primeira se perderia ao concluir duas tarefas seguidas; o erro já é avisado pelo próprio gancho) · Inbox.tsx (150 a 155): o mesmo com `taskId`; `setSelectedId(null)` continua na hora do clique · Texto "Tarefa concluída" nas duas telas, sem emoji · O momento em que o item sai da lista não muda, e o aviso de erro que já existe em useTasks.ts (297) não muda
* Arquivos: src/pages/Tarefas.tsx, src/pages/Inbox.tsx
* Aceite: `cat src/pages/Tarefas.tsx src/pages/Inbox.tsx | grep -cE 'completeTask\.mutate\([a-zA-Z]+\);'` deve retornar 0 (hoje 2). Com o servidor recusando a gravação, concluir uma tarefa mostra só "Erro ao concluir tarefa" e o item volta para a lista
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [x] PR 1001

#### E121 — Mostrar falha, e não zero, no Painel e em 9 telas de gestão quando a busca não responde

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: Quando a busca falha, o Painel mostra números zerados e volta a marcar os primeiros passos como não feitos, e as telas de gestão exibem 0%, R$ 0 ou 0 leads como se fossem resultado.
* Usuário percebe: Zero volta a significar zero. Se o servidor falhar, a tela diz que não conseguiu carregar e oferece um botão para tentar de novo.
* Evidência: `src/pages/Index.tsx:55`, `src/pages/Index.tsx:128`, `src/pages/WinLoss.tsx:83`, `src/pages/LeadScoring.tsx:54`, `src/pages/Forecasting.tsx:33`, `src/pages/ABM.tsx:18` (10 telas (Painel e 9 de gestão) sem nenhum tratamento de erro de busca. NÃO VERIFICADO VISUALMENTE)
* Mudança: Painel (Index.tsx): ler `error` de useContacts, useCompanies e useInteractions (recarregar com fetchContacts, fetchCompanies e fetchInteractions) e `isError` e `refetch` de useDealsPipeline · o erro só substitui o conteúdo quando não há dado já carregado (`isError && data === undefined`; nos três primeiros ganchos, `error` com a lista vazia) · se contatos, empresas ou interações falharem, em OverviewTab.tsx os blocos alimentados por eles (DashboardStatsGrid, StrategicNextStepsCard, TopContactsCard, TopCompaniesCard, SmartRemindersPanel, PortfolioHealthDashboard e ImportantDatesCalendar) → `<WidgetErrorCard title="{nome do bloco}" onRetry={…} />` no mesmo lugar da grade; os que buscam sozinhos não mudam · `<OnboardingChecklist>` só aparece quando nenhuma das buscas deu erro · em WidgetErrorCard.tsx, "Tentar novamente" → "Tentar de novo" · em src/components/feedback/ErrorState.tsx, no InlineError, o rótulo fixo "Tentar" → "Tentar de novo" · 9 telas de gestão: `?? 0` ou lista vazia sem checar erro → com isError, valor "—" no cartão e um `<InlineError message="Não foi possível carregar os indicadores." onRetry={refetch} />` no topo do bloco de indicadores · enquanto carrega, `<Skeleton>` no lugar do número · a ordem dos blocos não muda · useForecasting.ts, useForecastSummary: a busca do período engole o erro; acrescentar `if (error) throw error` e devolver `isError` e `refetch` das duas buscas; em Forecasting.tsx, falha na lista de períodos mostra o erro, e não o convite para criar um período · useForms, useLeadMagnets, useNurturingWorkflows, useMQLCriteria, useSmsCampaigns e useSmsTemplates passam a devolver também `isError` e `refetch` · Widgets.erro.test.tsx: trocar o rótulo esperado para "Tentar de novo"
* Arquivos: src/pages/Index.tsx src/pages/LeadScoring.tsx src/pages/WinLoss.tsx src/pages/Forecasting.tsx src/pages/CustomerSuccess.tsx src/pages/ConversationIntelligence.tsx src/pages/Intent.tsx src/pages/ABM.tsx src/pages/MarketingHub.tsx src/pages/SmsMarketing.tsx src/components/dashboard/widgets/WidgetErrorCard.tsx src/components/feedback/ErrorState.tsx src/components/dashboard/tabs/OverviewTab.tsx src/components/dashboard/widgets/__tests__/Widgets.erro.test.tsx src/hooks/useForecasting.ts src/hooks/useForms.ts src/hooks/useLeadMagnets.ts src/hooks/useNurturingWorkflows.ts src/hooks/useMQL.ts src/hooks/useSmsCampaigns.ts
* Aceite: Na raiz do repositório, em bash: grep -LE "isError|ErrorState|InlineError|WidgetErrorCard" src/pages/Index.tsx src/pages/LeadScoring.tsx src/pages/WinLoss.tsx src/pages/Forecasting.tsx src/pages/CustomerSuccess.tsx src/pages/ConversationIntelligence.tsx src/pages/Intent.tsx src/pages/ABM.tsx src/pages/MarketingHub.tsx src/pages/SmsMarketing.tsx | wc -l → 0 (hoje 10). Com o servidor respondendo erro 500 às buscas (simulado nas ferramentas do navegador), depois das tentativas automáticas (cerca de 7 s), nenhuma das 10 telas mostra "0", "0%" ou "R$ 0" nos indicadores e todas têm o botão "Tentar de novo".
* Impacto: A · Esforço: G · Risco: M
* Depende de: —
* Status: [ ]

#### E122 — Separar "não encontrado" de "falha ao carregar" nas telas de detalhe e de edição

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: Quando a busca falha, a tela de detalhe diz "não encontrado" e a de edição abre o formulário em branco, que pode ser salvo por cima do original.
* Usuário percebe: A pessoa entende que é uma falha passageira e não acha que o registro foi apagado. O formulário vazio deixa de aparecer no lugar do original.
* Evidência: `src/pages/DealRoomDetail.tsx:34`, `src/pages/PlaybookDetail.tsx:55`, `src/pages/BattleCardDetail.tsx:32`, `src/pages/CustomerSuccessAccount.tsx:27`, `src/pages/PlaybookForm.tsx:34`, `src/pages/BattleCardForm.tsx:39` (7 telas de detalhe ou edição que não leem o erro da busca. NÃO VERIFICADO VISUALMENTE)
* Mudança: Ler `isError`, `isPaused` e `refetch` da busca do registro (`isPaused` é a busca parada por falta de internet, que não conta como erro) · dentro do `if (!registro)`, antes do texto de "não encontrado", acrescentar `if (isError || isPaused) return <ErrorState title="Não foi possível carregar" retryLabel="Tentar de novo" onRetry={() => void refetch()} />`, mantendo acima dele o botão de voltar que a tela já usa · "não encontrado" fica só para resposta vazia sem erro · em PlaybookForm e BattleCardForm, o ErrorState ocupa o lugar dos campos e do botão Salvar, só quando há `id` no endereço (edição) e o registro não foi carregado
* Arquivos: src/pages/DealRoomDetail.tsx src/pages/PlaybookDetail.tsx src/pages/BattleCardDetail.tsx src/pages/ABMAccountDetail.tsx src/pages/CustomerSuccessAccount.tsx src/pages/PlaybookForm.tsx src/pages/BattleCardForm.tsx
* Aceite: Na raiz do repositório, em bash: grep -LE "isError|ErrorState|InlineError|WidgetErrorCard" src/pages/DealRoomDetail.tsx src/pages/PlaybookDetail.tsx src/pages/BattleCardDetail.tsx src/pages/ABMAccountDetail.tsx src/pages/CustomerSuccessAccount.tsx src/pages/PlaybookForm.tsx src/pages/BattleCardForm.tsx | wc -l → 0 (hoje 7). Com o servidor respondendo erro 500 às buscas (simulado nas ferramentas do navegador), depois das tentativas automáticas (cerca de 7 s), abrir a edição de um playbook mostra o erro com "Tentar de novo" e nenhum campo em branco. Sem internet, o resultado é o mesmo.
* Impacto: M · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E123 — Tratar carregamento e falha no Calendário e em 11 listas de vendas, marketing e atendimento

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: Estas telas usam lista vazia como padrão e afirmam "Nenhum… encontrado", ou "Nenhum follow-up para esta data", também quando a busca falhou.
* Usuário percebe: O vendedor não perde retorno marcado achando que o dia está livre. Lista que não carregou deixa de parecer lista vazia e ganha botão para tentar de novo.
* Evidência: `src/pages/Calendario.tsx:35`, `src/pages/calendario/CalendarioContent.tsx:105`, `src/pages/Suporte.tsx:160`, `src/pages/Campanhas.tsx:147`, `src/pages/KnowledgeBase.tsx:122`, `src/pages/DealRooms.tsx:85` (12 telas de lista sem tratamento de erro; no Calendário também falta o estado de carregando. NÃO VERIFICADO VISUALMENTE)
* Mudança: Ordem fixa nas 12 telas: carregando → erro → vazio → lista · ler `isError` e `refetch` da busca; useSupportTickets, useKnowledgeBase, useLandingPages, useNurturingWorkflows e useDocumentTemplates (modelos e assinaturas) passam a devolver `isError` e `refetch`; useEmailCampaigns já lê `error` e passa a devolver também `refetch`; useNpsSurveys já devolve `error` e `refetch` · o erro só aparece quando não há lista já carregada · erro → `<ErrorState className="py-6" title="Não foi possível carregar {o quê}" retryLabel="Tentar de novo" onRetry={() => void refetch()} />` no lugar do texto de vazio · Calendário: `const { data: followUps = [] }` → incluir `isLoading`, `isError` e `refetch` e repassar a CalendarioContent, que mostra 4 `<Skeleton className="h-16" />` ao carregar, o ErrorState na falha e, no vazio, `<InlineEmptyState>` com "Nenhum follow-up neste dia", sem botão, porque a tela não cria follow-up
* Arquivos: src/pages/DealRooms.tsx src/pages/Playbooks.tsx src/pages/Campanhas.tsx src/pages/NPS.tsx src/pages/Suporte.tsx src/pages/KnowledgeBase.tsx src/pages/LandingPages.tsx src/pages/Nurturing.tsx src/pages/Documentos.tsx src/pages/ABMCampaigns.tsx src/pages/Insights.tsx src/pages/Calendario.tsx src/pages/calendario/CalendarioContent.tsx src/hooks/useEmailCampaigns.ts src/hooks/useSupportTickets.ts src/hooks/useKnowledgeBase.ts src/hooks/useLandingPages.ts src/hooks/useNurturingWorkflows.ts src/hooks/useDocumentTemplates.ts
* Aceite: Na raiz do repositório, em bash: grep -LE "isError|ErrorState|InlineError|WidgetErrorCard" src/pages/DealRooms.tsx src/pages/Playbooks.tsx src/pages/Campanhas.tsx src/pages/NPS.tsx src/pages/Suporte.tsx src/pages/KnowledgeBase.tsx src/pages/LandingPages.tsx src/pages/Nurturing.tsx src/pages/Documentos.tsx src/pages/ABMCampaigns.tsx src/pages/Insights.tsx src/pages/Calendario.tsx | wc -l → 0 (hoje 12). Com o servidor respondendo erro 500 às buscas (simulado nas ferramentas do navegador), depois das tentativas automáticas (cerca de 7 s), o painel do dia no Calendário mostra "Tentar de novo" e não "Nenhum follow-up".
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E124 — Usar um só bloco de erro, enxuto, em português e com o botão "Tentar de novo"

* Onda: 7 Estados e retorno
* Tipo: Padronização
* Problema: O bloco de erro do sistema é grande demais e tem rótulos diferentes para o mesmo botão, enquanto Pipeline, Funil, Carteira e outras telas mostram a mensagem crua do servidor, algumas sem botão nenhum.
* Usuário percebe: O vendedor lê em português o que houve e resolve com um clique, sem recarregar a página. O aviso ocupa pouco espaço e o botão tem sempre o mesmo nome.
* Evidência: `src/components/feedback/ErrorState.tsx:55`, `src/components/feedback/ErrorState.tsx:86`, `src/pages/Pipeline.tsx:408`, `src/pages/AprovacoesFollowUp.tsx:74`, `src/pages/FunilVendas.tsx:170`, `src/pages/Carteira.tsx:144` (13 linhas fora do padrão no ErrorState, 2 telas com erro montado à mão e sem botão, e 19 linhas em 14 telas com a mensagem crua. Medido na tela: com erro 500, /pipeline mostra "Circuit breaker [external-db] is OPEN. Retry after 23s.", sem botão, e perde o cabeçalho.)
* Mudança: ErrorState.tsx: círculo `w-20 h-20` com ícone `w-10 h-10` → só o ícone `h-8 w-8` (32 px) · título `text-xl font-semibold` → `text-h3` · `py-12` → `py-8` · animações com `delay` → uma entrada única de 200 ms · tirar o emoji · `retryLabel` padrão "Tentar novamente" e o "Tentar" do InlineError → "Tentar de novo" · botão `h-7` → `size="sm"` (32 px) · nas 14 telas e em AprovacoesFollowUp, `<p className="text-destructive">Erro…: {error.message}</p>` → `<ErrorState>` quando a tela inteira depende da busca, ou `<InlineError>` quando é só um bloco, com título "Não foi possível carregar {o quê}", descrição `parseApiError(error)` e `onRetry` ligado ao refetch · em Pipeline e AprovacoesFollowUp, o título e o cabeçalho da tela continuam visíveis acima do erro; no Pipeline, pegar o refetch de useDealsPipeline · src/lib/errorMessages.ts: hoje parseApiError deixa passar qualquer frase que comece com maiúscula, inclusive em inglês; acrescentar a TECHNICAL_PATTERNS `/circuit breaker/i`, `/non-2xx status code/i`, `/load failed/i`, `/failed to /i` e `/json object requested/i`, que viram a mensagem padrão em português · testes que procuram o rótulo antigo do ErrorState (ContatoDetalhe.errors.test.tsx e Empresas.errors.test.tsx) passam a esperar "Tentar de novo"
* Arquivos: src/components/feedback/ErrorState.tsx src/pages/AprovacoesFollowUp.tsx src/pages/Pipeline.tsx src/pages/FunilVendas.tsx src/pages/GruposEconomicos.tsx src/pages/Analytics.tsx src/pages/Carteira.tsx src/pages/Parceiros.tsx src/pages/InteligenciaRamos.tsx src/pages/CompanyProfileAnalytics.tsx src/pages/QualidadeCadastral.tsx src/pages/Historico.tsx src/pages/EventosCliente.tsx src/pages/PerfisComportamentais.tsx src/pages/BibliotecaRelatorios.tsx src/pages/Workspaces.tsx src/lib/errorMessages.ts src/pages/ContatoDetalhe.errors.test.tsx src/pages/Empresas.errors.test.tsx
* Aceite: Na raiz do repositório, em bash: (1) grep -cE "w-20 h-20|w-10 h-10|text-xl|py-12|delay: 0\.|💡|h-7 |Tentar novamente|>Tentar<" src/components/feedback/ErrorState.tsx → 0 (hoje 13); (2) grep -L "ErrorState" src/pages/Pipeline.tsx src/pages/AprovacoesFollowUp.tsx | wc -l → 0 (hoje 2); (3) grep -nE "\{[^}]*(error|erro|dealsError)( as Error)?\)?\??\.message" src/pages/Pipeline.tsx src/pages/FunilVendas.tsx src/pages/GruposEconomicos.tsx src/pages/Analytics.tsx src/pages/Carteira.tsx src/pages/Parceiros.tsx src/pages/InteligenciaRamos.tsx src/pages/CompanyProfileAnalytics.tsx src/pages/QualidadeCadastral.tsx src/pages/Historico.tsx src/pages/EventosCliente.tsx src/pages/PerfisComportamentais.tsx src/pages/BibliotecaRelatorios.tsx src/pages/Workspaces.tsx | grep -vE "toast|logger|throw|const " | wc -l → 0 (hoje 19); (4) grep -L "circuit breaker" src/lib/errorMessages.ts | wc -l → 0 (hoje 1). Com o servidor em erro 500, /pipeline mantém o cabeçalho e mostra a mensagem em português com o botão "Tentar de novo".
* Impacto: A · Esforço: M · Risco: B
* Depende de: E047, E048
* Status: [ ]

#### E125 — Dizer em português, no aviso de falha, qual ação não deu certo

* Onda: 7 Estados e retorno
* Tipo: Correção
* Problema: Avisos de falha mostram a mensagem do servidor como veio, muitas vezes em inglês, ou só "Erro: …", sem dizer qual ação falhou.
* Usuário percebe: O aviso diz, por exemplo, "Não foi possível criar a proposta. Verifique sua internet", e a pessoa sabe o que repetir.
* Evidência: `src/hooks/useProposalActions.ts:67`, `src/hooks/useCompanyCommercialActions.ts:55`, `src/hooks/useCompanyAgenda.ts:95`, `src/hooks/useMinhaCarteira.ts:110`, `src/hooks/useLeadScoring.ts:163`, `src/components/interactions/InteractionBatchActions.tsx:86` (41 avisos em 32 arquivos com mensagem crua ou só "Erro:", já descontados os que só mostram mensagem de regra escrita por nós. NÃO VERIFICADO VISUALMENTE)
* Mudança: `toast.error(e.message)`, `toast.error(e instanceof Error ? e.message : "X")` e ``toast.error(`Erro: ${…}`)`` → `toast.error("Não foi possível {ação}.", { description: parseApiError(e) })`, com a ação escrita por extenso ("criar a proposta", "recalcular a pontuação") · onde o texto "X" já existe, ele vira o título, começando por "Não foi possível" · em useMinhaCarteira.ts e useFilaIc.ts, que usam o aviso de useActionToast, manter o título e trocar o segundo argumento por `parseApiError(e)` · parseApiError (src/lib/errorMessages.ts:77) deixa passar as mensagens de regra em português e, com os padrões acrescentados na E124, troca as técnicas em inglês; não precisa de outra mudança · avisos que só exibem ErroDeRegra ficam como estão
* Arquivos: Linhas do comando de aceite (para listar os arquivos, trocar `wc -l` por `cut -d: -f1 | sort -u`)
* Aceite: Na raiz do repositório, em bash: grep -rnE "toast\.error\((\(?(e|err|erro|error)( as Error)?\)?\.message|(e|err|erro|error) instanceof Error \?)|toast\.error\(.Erro: |toast\.error\([^;]*(\be|err|error)\.message" src --include=*.ts --include=*.tsx | grep -vE "test|ErroDeRegra|useCityWhitelist|useTerritoryAssignments|useVisitCheckins|useEnderecoPrincipal|useEmailEngajamento|relatoriosAgendadosErro|useCarteiraLote" | wc -l → 0 (hoje 41)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E124
* Status: [ ]


### Onda 8: Navegação e acessibilidade (12 etapas)

#### E126 — Ao voltar, devolver a lista na altura em que a pessoa estava

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: Toda troca de endereço rola a página para o topo, inclusive quando a pessoa usa Voltar, e quem abriu um registro no meio da lista recomeça do início.
* Usuário percebe: Abrir um contato, voltar e continuar do mesmo ponto da lista.
* Evidência: `src/components/ScrollToTop.tsx:16`, `src/components/ScrollToTop.tsx:19` (1 componente global, que vale para todas as rotas, e nenhuma verificação de navegação do tipo voltar. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em ScrollToTop.tsx: quem rola é a janela (o `<main>` cresce com o conteúdo); a cada rolagem, e também quando o `location.key` muda sem mudar o `pathname` (aba, filtro ou página no endereço), guardar `window.scrollY` em sessionStorage com a chave do `location.key` atual, para não perder a posição quando a tela troca · agir só quando o caminho (`pathname`) muda: trocar aba ou filtro no endereço não mexe na rolagem · quando `useNavigationType() === "POP"`, restaurar a posição guardada assim que a altura do conteúdo permitir, tentando a cada quadro por no máximo 1 s · nos demais casos, topo com `behavior: "instant"` (hoje "smooth" quando não sobe de nível)
* Arquivos: src/components/ScrollToTop.tsx
* Aceite: Na raiz do repositório, em bash: grep -L 'useNavigationType' src/components/ScrollToTop.tsx | wc -l → 0 (hoje 1). Em /contatos, rolar 1.500 px, abrir um contato e voltar: a página para a no máximo 50 px de onde estava. Abrir uma tela pelo menu continua começando no topo.
* Impacto: A · Esforço: M · Risco: M
* Depende de: —
* Status: [ ]

#### E127 — Guardar a aba aberta no endereço em 10 telas de uso diário

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: A aba escolhida vive só na memória: ao abrir um registro e voltar, atualizar a página ou mandar o link, a tela reabre na primeira aba.
* Usuário percebe: Voltar ou atualizar mantém a aba, e o link enviado a um colega abre no mesmo ponto.
* Evidência: `src/pages/ContatoDetalhe.tsx:297`, `src/pages/EmpresaDetalhe.tsx:312`, `src/pages/Tarefas.tsx:18`, `src/pages/MeuDia.tsx:15`, `src/pages/Oportunidades.tsx:24`, `src/pages/Clientes.tsx:95` (10 telas nesta etapa; no sistema, 112 dos 118 grupos de abas não têm ligação com o endereço. NÃO VERIFICADO VISUALMENTE)
* Mudança: Criar useAbaNaUrl.ts (arquivo novo em src/hooks/) com `useAbaNaUrl(abas, padrao)`, extraído do que src/pages/Insights.tsx:49-58 já faz: parâmetro `?tab=`, valor padrão omitido do endereço, valor desconhecido cai no padrão, `replace: true` e demais parâmetros preservados · nas 10 telas, `defaultValue="x"` ou useState da aba → `value` e `onValueChange` vindos do gancho, com o mesmo padrão de hoje · EmpresaDetalhe: os valores não mudam, porque já existem links para `?tab=interactions` e `?tab=contacts`, que hoje não funcionam; as abas de fornecedor só valem quando a empresa é fornecedora · Index: handleTabChange continua animando e rolando até a barra · as abas do editor de campanha (Campanhas.tsx:224) ficam de fora, porque são modo de edição dentro de um formulário, e não aba da tela
* Arquivos: useAbaNaUrl.ts (arquivo novo em src/hooks/) (novo) src/pages/ContatoDetalhe.tsx src/pages/EmpresaDetalhe.tsx src/pages/Tarefas.tsx src/pages/TarefasVendas.tsx src/pages/MeuDia.tsx src/pages/Oportunidades.tsx src/pages/Clientes.tsx src/pages/Cadastro.tsx src/pages/Index.tsx src/pages/Configuracoes.tsx
* Aceite: Na raiz do repositório, em bash: grep -L 'useAbaNaUrl' src/pages/ContatoDetalhe.tsx src/pages/EmpresaDetalhe.tsx src/pages/Tarefas.tsx src/pages/TarefasVendas.tsx src/pages/MeuDia.tsx src/pages/Oportunidades.tsx src/pages/Clientes.tsx src/pages/Cadastro.tsx src/pages/Index.tsx src/pages/Configuracoes.tsx | wc -l → 0 (hoje 10). Em /tarefas, abrir a segunda aba e atualizar a página: a mesma aba continua aberta. Abrir /empresas/:id?tab=interactions já mostra a aba de conversas.
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E128 — Guardar busca, filtro e página no endereço em Clientes, Leads, Pipeline, Tarefas e Inbox

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: Nessas cinco telas a busca e os filtros vivem só na memória e se perdem ao abrir um registro e voltar, enquanto Contatos e Empresas já guardam tudo no endereço.
* Usuário percebe: Filtrar, abrir um cliente e voltar para a mesma lista filtrada, na mesma página.
* Evidência: `src/pages/Clientes.tsx:96`, `src/pages/Clientes.tsx:99`, `src/pages/Leads.tsx:21`, `src/pages/Pipeline.tsx:324`, `src/pages/Tarefas.tsx:19`, `src/pages/Inbox.tsx:70` (5 telas de lista sem filtro no endereço, contra 2 que já fazem (Contatos e Empresas). NÃO VERIFICADO VISUALMENTE)
* Mudança: useState de busca, filtro, ordem e página → `useSearchParams`, seguindo src/pages/Contatos.tsx: `q` (busca), `filters` (demais filtros), `sort` e `order` (ordem) e `page` (página), com `replace: true`, valor padrão omitido e parâmetro `tab` preservado · Clientes: linhas 96 a 104; `page` é a página da aba aberta e volta à primeira ao trocar de aba · Leads: 21 a 23 · Pipeline: 323 e 324 · Tarefas: 19 e 20 · Inbox: 70 · a espera de digitação que já existe continua; mudar busca ou filtro volta para a primeira página · janelas abertas e item selecionado ficam na memória, como hoje · `filters` no mesmo formato JSON de Contatos (`{"status":["novo"]}`) e `page` contada a partir de 1 · em Clientes, os três useEffect das linhas 106 a 108 zeram a página também ao abrir a tela: ignorar a primeira execução, senão a página do endereço se perde
* Arquivos: src/pages/{Clientes,Leads,Pipeline,Tarefas,Inbox}.tsx
* Aceite: Na raiz do repositório, em bash: grep -L 'useSearchParams' src/pages/{Clientes,Leads,Pipeline,Tarefas,Inbox}.tsx | wc -l → 0 (hoje 5). Em /clientes, buscar um nome, ir à página 2, abrir um cliente e voltar: a busca e a página continuam.
* Impacto: A · Esforço: M · Risco: M
* Depende de: E127
* Status: [ ]

#### E129 — Dar um nome só a cada tela no menu, no título, na busca rápida e no celular

* Onda: 8 Navegação e acessibilidade
* Tipo: Padronização
* Problema: O nome de cada tela é digitado à mão em 9 listas e nas próprias páginas, e eles divergem: "Nutrição" no menu abre "Nurturing Workflows", e 34 telas do menu nem aparecem na busca rápida.
* Usuário percebe: A tela tem o mesmo nome no menu, no topo, na busca e no celular. O título confirma que a pessoa chegou aonde queria, e a busca rápida acha tudo o que está no menu.
* Evidência: `src/components/layout/navegacao.ts:54`, `src/components/layout/pageTitles.ts:58`, `src/components/command/commandRegistry.ts:35`, `src/components/layout/MobileHeader.tsx:17`, `src/components/navigation/RouteAnnouncer.tsx:8`, `src/pages/Nurturing.tsx:65` (46 nomes diferentes do menu em 7 listas, 34 das 100 telas do menu ausentes da busca rápida, 33 linhas de título diferentes do menu em 24 telas e lista própria de 10 nomes no cabeçalho do celular. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em navegacao.ts, exportar um mapa de rota para título montado de navSections e adminSection; pageTitles.ts, commandRegistry.ts, MobileHeader.tsx, MobileBottomNav.tsx, RouteAnnouncer.tsx, SmartBreadcrumbs.tsx, GlobalSearch.tsx e navigationLabels.ts passam a ler dele e guardam à mão só rotas fora do menu e palavras-chave (a palavra antiga vira palavra-chave) · a busca rápida lista todas as telas do menu; as de administração só para administrador, com o mesmo filtro itemVisivelPorPapel do menu · MobileHeader: apagar ROUTE_TITLES, NESTED_ROUTE_PATTERNS e a sequência de startsWith → `getPageTitle(pathname)`, com o nome em `<span>` (o `h1` é da página) e o logotipo só em "/" · nomes do menu: "Network" → "Rede de relacionamento"; "Analytics" → "Relatórios e análises"; "Intent Data" → "Intenção de compra"; "Customer Success" → "Sucesso do cliente"; "Lead Scoring" → "Pontuação de leads"; só a primeira letra maiúscula em "BI avançado", "Grupos econômicos", "Histórico unificado", "Perfis comportamentais", "Aprovações de follow-up", "Marketing e campanhas", "Landing pages", "SMS marketing" e "NPS e satisfação"; ordem, grupos e rotas não mudam · título da página = nome do menu, sem complemento: "Interações" → "Conversas"; "Network Visualization" → "Rede de relacionamento"; "Analytics" → "Relatórios e análises"; "Forecasting & Revenue Intelligence" → "Previsão de vendas"; "Setup Forecasting" → "Configurar previsão de vendas"; "Win/Loss Intelligence" → "Ganhos e perdas"; "Configuração Win/Loss" → "Configurar ganhos e perdas"; "Deal Rooms" → "Salas de negociação"; "Revenue Operations" → "RevOps"; "Account-Based Selling" → "ABM"; "Knowledge Base" → "Base de conhecimento"; "Nurturing Workflows" → "Nutrição"; "Report Builder" → "Construtor de relatórios"; "Playbooks & Battle Cards" → "Playbooks"; "Copywriting & Sales Tools" → "Copywriting"; "Tarefas & Lembretes" → "Tarefas"; "Automações & Workflows" → "Automações"; "Email Marketing & Campanhas" → "Campanhas"; "Otimização de Territórios AI" → "Otimização de territórios"; "Intent Data" → "Intenção de compra"; "Customer Success" → "Sucesso do cliente"; "Conversation Intelligence" → "Conversation Intel" e o título da tela de configuração dela, "Setup" mais o nome antigo → "Configurar Conversation Intel"; "INTELLIGENCE_HUB" → "Intelligence"; nos PageHeader, "Suporte & Chamados" → "Suporte", "Documentos & Assinaturas" → "Documentos", "NPS & Satisfação" → "NPS e satisfação", "Relatórios Customizáveis" → "Relatórios customizáveis" e "Relatórios agendados e campanhas" → "Relatórios agendados" · testes que procuram o nome antigo (MobileBottomNav, MobileSidebarDrawer, GlobalCommandBar.rbac e os de e2e) mudam junto
* Arquivos: src/components/layout/{navegacao.ts,pageTitles.ts,MobileHeader.tsx,MobileBottomNav.tsx} src/components/navigation/{RouteAnnouncer,SmartBreadcrumbs}.tsx src/components/command/{commandRegistry.ts,GlobalCommandBar.tsx} src/components/search/GlobalSearch.tsx src/lib/navigationLabels.ts src/components/network/NetworkVisualization.tsx src/pages/{Suporte,Documentos,NPS,CustomReports,RelatoriosAgendados}.tsx e as páginas listadas pelo comando (2)
* Aceite: Na raiz do repositório, em bash: (1) node -e "const f=require('fs'),r=p=>f.readFileSync('src/components/'+p,'utf8'),m={};for(const x of r('layout/navegacao.ts').matchAll(/title: \"([^\"]+)\", url: \"([^\"]+)\"/g))m[x[2]]=x[1];let n=0;const c=(u,t)=>{if(m[u]&&m[u]!==t)n++};for(const x of r('command/commandRegistry.ts').matchAll(/label: '([^']+)', url: '([^']+)'/g))c(x[2],x[1]);for(const x of (r('layout/pageTitles.ts')+r('layout/MobileHeader.tsx')+r('navigation/RouteAnnouncer.tsx')).matchAll(/'(\/[^']*)': '([^']+)'/g))c(x[1],x[2]);for(const x of r('navigation/SmartBreadcrumbs.tsx').matchAll(/'(\/[^']*)': \{ label: '([^']+)'/g))c(x[1],x[2]);for(const x of r('layout/MobileBottomNav.tsx').matchAll(/label: '([^']+)', path: '([^']+)'/g))c(x[2],x[1]);for(const x of r('search/GlobalSearch.tsx').matchAll(/path: '([^']+)', label: '([^']+)'/g))c(x[1],x[2]);console.log(n)" → 0 (hoje 46); (2) LC_ALL=C.UTF-8 grep -nE 'Network Visualization|title="Analytics"|Forecasting & Revenue|Setup Forecasting|Win/Loss Intelligence|Configuração Win/Loss|>Deal Rooms|>Revenue Operations|INTELLIGENCE_HUB|Account-Based Selling|Conversation Intelligence$|Conversation Intelligence<|"Knowledge Base"|Nurturing Workflows|"Report Builder"|Playbooks & Battle Cards|Copywriting & Sales Tools$|Territórios AI|>Customer Success<|Intent Data$|title="Interações"|Email Marketing & Campanhas|Automações & Workflows|Tarefas & Lembretes' src/pages/*.tsx src/pages/crm/*.tsx src/components/network/NetworkVisualization.tsx | wc -l → 0 (hoje 33); (3) grep -cE 'ROUTE_TITLES|NESTED_ROUTE_PATTERNS' src/components/layout/MobileHeader.tsx → 0 (hoje 5); (4) na busca rápida, um administrador encontra as 100 telas do menu (hoje 66)
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E130 — Dar um título principal às 18 rotas da área logada que não têm nenhum

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: O cabeçalho de página recebe o título mas só o desenha quando há trilha, e nenhum dos 14 usos passa trilha; outras 5 páginas usam só título de cartão ou nenhum.
* Usuário percebe: Suporte, NPS, Base de conhecimento e BI passam a dizer o próprio nome no alto do conteúdo, e o leitor de tela acha o título.
* Evidência: `src/components/navigation/PageHeader.tsx:68`, `src/components/navigation/PageHeader.tsx:87`, `src/pages/Suporte.tsx:106`, `src/pages/BIAvancado.tsx:81`, `src/pages/PlaybookForm.tsx:96`, `src/pages/BattleCardForm.tsx:117` (18 rotas logadas sem título principal: 11 com PageHeader sem título visível e 7 em outras 5 páginas. NÃO VERIFICADO VISUALMENTE)
* Mudança: PageHeader.tsx: desenhar `<h1 className="text-h1 min-w-0">{title}</h1>` por padrão, fora do `<nav>` da trilha (que fica escondido no celular), com a opção `ocultarTitulo` usada em EmpresaDetalhe, ContatoDetalhe e Ficha360, que já têm h1 no cartão · PlaybookForm e BattleCardForm: o CardTitle do primeiro cartão → `<h1 className="text-h1">` acima do cartão · MarketingFormDetail: h1 com `draft.name`; MarketingMagnetDetail: h1 com `draft.title` · Index: `<h1 className="sr-only">` com o nome da tela no menu ("Dashboard"), porque a trilha já o mostra · BIAvancado:81: título final "BI avançado" · CompanyProfileAnalytics:61: "Analytics de Perfil" → "Análises da empresa"
* Arquivos: src/components/navigation/PageHeader.tsx src/pages/{Index,PlaybookForm,BattleCardForm,MarketingFormDetail,MarketingMagnetDetail,BIAvancado,EmpresaDetalhe,ContatoDetalhe,Ficha360,CompanyProfileAnalytics}.tsx
* Aceite: Na raiz do repositório, em bash: grep -L '<h1' src/components/navigation/PageHeader.tsx src/pages/{Index,PlaybookForm,BattleCardForm,MarketingFormDetail,MarketingMagnetDetail}.tsx | wc -l → 0 (hoje 6). Em 375 e 1366 px, /suporte, /nps, /knowledge-base, /bi e a ficha de uma empresa têm exatamente 1 h1 cada.
* Impacto: M · Esforço: M · Risco: B
* Depende de: E048, E129
* Status: [ ]

#### E131 — Levar para a aba do erro ao salvar empresa ou contato incompleto

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: Os formulários de empresa e de contato são divididos em abas e, quando o erro está em outra aba, o botão Salvar parece não fazer nada.
* Usuário percebe: Ao salvar com algo faltando, a tela abre a aba certa, põe o cursor no campo e mostra o que corrigir.
* Evidência: `src/components/forms/CompanyForm.tsx:155`, `src/components/forms/CompanyForm.tsx:173`, `src/components/forms/CompanyForm.tsx:179`, `src/components/forms/ContactForm.tsx:105`, `src/components/forms/contact-form/ContactFormTabs.tsx:41` (2 formulários com abas (7 na edição de empresa e 4 no contato) sem tratamento de erro. NÃO VERIFICADO VISUALMENTE)
* Mudança: `form.handleSubmit(handleSubmit)` → `form.handleSubmit(handleSubmit, aoFalhar)` nos dois formulários · `<Tabs defaultValue="…">` → `<Tabs value={aba} onValueChange={setAba}>` · aoFalhar: por um mapa de campo para aba, achar a aba do primeiro campo com erro, ativá-la e chamar `form.setFocus(campo)` num useEffect que roda depois da troca de aba, porque o campo de uma aba fechada não existe na página; o mapa sai dos `name` dos FormField de cada TabsContent · aba com erro ganha o ícone `AlertCircle` `h-4 w-4 text-destructive` e o texto `<span className="sr-only">com erro</span>` · abas da empresa, que no celular mostram só o ícone, ganham `aria-label={tab.label}`
* Arquivos: src/components/forms/CompanyForm.tsx src/components/forms/ContactForm.tsx src/components/forms/contact-form/ContactFormTabs.tsx
* Aceite: Na raiz do repositório, em bash: grep -nE 'handleSubmit\(handleSubmit\)' src/components/forms/CompanyForm.tsx src/components/forms/ContactForm.tsx | wc -l → 0 (hoje 2). Salvar um contato sem nome estando na aba Detalhes abre a aba Pessoal com o cursor no campo Nome.
* Impacto: A · Esforço: M · Risco: M
* Depende de: E023
* Status: [ ]

#### E132 — Mostrar o nome de cada campo nas janelas de telefone, e-mail, endereço, rede e parente do contato

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: As cinco janelas de inclusão da ficha do contato usam só o texto de exemplo como nome do campo: ele some ao digitar, e os seletores de tipo não têm nome algum.
* Usuário percebe: O nome de cada campo continua visível depois de preenchido, sem precisar apagar para lembrar o que era.
* Evidência: `src/components/contact-detail/data-tab/AddressesCard.tsx:57`, `src/components/contact-detail/data-tab/AddressesCard.tsx:65`, `src/components/contact-detail/data-tab/PhonesCard.tsx:52`, `src/components/contact-detail/data-tab/RelativeDialog.tsx:105`, `src/components/contact-detail/data-tab/SocialsCard.tsx:59`, `src/components/contact-detail/data-tab/EmailsCard.tsx:52` (29 campos e seletores sem nome ligado, em 5 janelas. NÃO VERIFICADO VISUALMENTE)
* Mudança: `<Input placeholder="Logradouro *">` → bloco `space-y-2` com `<Label htmlFor={id} className="text-small">Logradouro <span className="text-destructive">*</span></Label>` acima de `<Input id={id} placeholder="Av. Paulista">` · o asterisco só nos obrigatórios de hoje, e o placeholder passa a ser só exemplo · seletores: `<SelectTrigger id={id}>` com Label "Tipo" ou "Plataforma" · campos separados por `gap-4`, em grade de até 2 colunas (`grid grid-cols-1 gap-4 sm:grid-cols-2`) · usar o Label e o Input do kit, com `id` gerado por useId
* Arquivos: src/components/contact-detail/data-tab/AddressesCard.tsx src/components/contact-detail/data-tab/PhonesCard.tsx src/components/contact-detail/data-tab/SocialsCard.tsx src/components/contact-detail/data-tab/EmailsCard.tsx src/components/contact-detail/data-tab/RelativeDialog.tsx
* Aceite: Na raiz do repositório, em bash: grep -Pzoh '<(Input|SelectTrigger)(?!(?:[^>]|=>)*\bid=)' src/components/contact-detail/data-tab/AddressesCard.tsx src/components/contact-detail/data-tab/PhonesCard.tsx src/components/contact-detail/data-tab/SocialsCard.tsx src/components/contact-detail/data-tab/EmailsCard.tsx src/components/contact-detail/data-tab/RelativeDialog.tsx | tr -cd '\0' | wc -c → 0 (hoje 29), com um Label ligado a cada id
* Impacto: A · Esforço: M · Risco: B
* Depende de: E047, E048
* Status: [ ]

#### E133 — Dar nome a todo botão que só tem ícone

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: Botões de editar, excluir, copiar, enviar e paginar mostram só o ícone, sem nome; outros têm apenas a dica do mouse, que não aparece no toque.
* Usuário percebe: Passar o mouse ou usar leitor de tela informa o que cada botão faz, antes de clicar em uma lixeira por engano.
* Evidência: `src/pages/Documentos.tsx:239`, `src/pages/CustomReports.tsx:156`, `src/components/support/CannedResponsesPanel.tsx:74`, `src/pages/Assistente.tsx:171`, `src/components/documents/DocumentsPanel.tsx:103`, `src/components/admin/conexoes/IncomingWebhookCard.tsx:62` (73 botões só com ícone sem aria-label (53 sem nome algum e 20 só com title) em 40 arquivos. NÃO VERIFICADO VISUALMENTE)
* Mudança: `<Button><Trash2/></Button>` → acrescentar `aria-label` e `title` iguais, com verbo, objeto e o nome do item ("Excluir relatório Vendas do mês", "Enviar mensagem", "Página anterior") · botão com `asChild` recebe o `aria-label` no Link interno · o ícone ganha `aria-hidden="true"` · ação, cor e tamanho não mudam
* Arquivos: src/components/admin/conexoes/AnomaliesWidget.tsx src/components/admin/conexoes/ConnectionCard.tsx src/components/admin/conexoes/IncomingWebhookCard.tsx src/components/admin/conexoes/McpInstructionsCard.tsx src/components/admin/conexoes/WebhookDlqPanel.tsx src/components/analytics/ClosingScoreAlertsList.tsx src/components/analytics/PurchasePatternsPanel.tsx src/components/analytics/rfm/RFMSubComponents.tsx src/components/company-detail/CompanyDuplicatesPanel.tsx src/components/contact-detail/EmotionalAnchorsPanel.tsx src/components/contact-detail/MeetingMode.tsx src/components/contact-detail/SocialIntelligencePanel.tsx src/components/contact-detail/data-tab/CadencePreferencesCard.tsx src/components/crm/CRMAutomationAuditLog.tsx src/components/crm/commercial/OfferSuggestionsElite.tsx src/components/custom-fields/CustomFieldsManager.tsx src/components/documents/DocumentsPanel.tsx src/components/interactions/InteracoesPresetsMenu.tsx src/components/neuromarketing/PainClaimGainBuilder.tsx src/components/nlp/AnchorTrackingSystem.tsx src/components/nlp/HierarchyOfCriteria.tsx src/components/notifications/SmartNotificationItem.tsx src/components/notifications/SmartNotificationsBell.tsx src/components/reports/ReportConfigPanel.tsx src/components/search/SearchPresetsMenu.tsx src/components/security/AccessBlockedLogPanel.tsx src/components/security/IPRestrictionManager.tsx src/components/security/PasskeyManager.tsx src/components/segmentation/SegmentBuilderPanel.tsx src/components/smart-reminders/smart-reminders-parts/ReminderCard.tsx src/components/stakeholders/StakeholderAlertsList.tsx src/components/stakeholders/StakeholderSimulator.tsx src/components/support/CannedResponsesPanel.tsx src/pages/Assistente.tsx src/pages/CustomReports.tsx src/pages/Documentos.tsx src/pages/GruposEconomicos.tsx src/pages/LandingPages.tsx src/pages/Nurturing.tsx src/pages/ReportBuilder.tsx
* Aceite: Na raiz do repositório, em bash: grep -rPzoh '<(Button|button)(?!(?:[^>]|=>)*(aria-label|asChild))(?:[^>]|=>)*>\s*<[A-Z][A-Za-z0-9]* className="[^"]*" */>\s*</(Button|button)>' src --include=*.tsx | tr -cd '\0' | wc -c → 0 (hoje 73)
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E134 — Permitir abrir cartões e linhas clicáveis pelo teclado

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: O cartão do negócio, a tarefa, o chamado, a campanha e a linha do tempo do contato abrem só com o mouse: não recebem foco nem respondem a Enter.
* Usuário percebe: Dá para percorrer negócios, tarefas e chamados com Tab e abrir com Enter, sem pegar o mouse.
* Evidência: `src/pages/Pipeline.tsx:60`, `src/pages/tarefas/TaskCard.tsx:44`, `src/pages/Suporte.tsx:170`, `src/pages/Campanhas.tsx:159`, `src/components/contact-detail/ContactInteractionsTab.tsx:426`, `src/components/intel/DataGrid.tsx:59` (12 cartões ou linhas clicáveis sem função nem tecla, em 11 arquivos. NÃO VERIFICADO VISUALMENTE)
* Mudança: `<div onClick>` ou `<Card onClick>` → acrescentar `role="button"`, `tabIndex={0}`, `aria-label` com o título do item e `onKeyDown` que abre com Enter e Espaço só quando `e.target === e.currentTarget` · onde o cartão já tem outro botão ou seletor dentro (Pipeline, TaskCard, Suporte, Campanhas e Assistente), o cartão recebe só `role="group"` e `aria-label` com o título, sem `tabIndex`, e o título do item vira `<button type="button">` que abre o item, porque botão dentro de botão confunde o leitor de tela · na linha do tempo do contato, também `aria-expanded` · em linha de tabela (`tr`), sem role: o título da primeira célula vira `<button>` que abre o item (DataGrid, ConversationAnalysesTable e TemplatePerformanceComparison) · o contorno de foco é o da regra única do sistema, sem classe nova · clique e arraste não mudam
* Arquivos: src/pages/Pipeline.tsx src/pages/tarefas/TaskCard.tsx src/pages/Suporte.tsx src/pages/Campanhas.tsx src/pages/SmsMarketing.tsx src/pages/Assistente.tsx src/components/contact-detail/ContactInteractionsTab.tsx src/components/contact-detail/UnifiedTimeline.tsx src/components/intel/DataGrid.tsx src/components/conversation-intel/ConversationAnalysesTable.tsx src/components/triggers/TemplatePerformanceComparison.tsx
* Aceite: Na raiz do repositório, em bash: grep -Pzoh '<(div|Card|tr|TableRow)(?=[ \n](?:[^>]|=>)*onClick)(?!(?:[^>]|=>)*(role=|onKeyDown|stopPropagation))' src/pages/Pipeline.tsx src/pages/tarefas/TaskCard.tsx src/pages/Suporte.tsx src/pages/Campanhas.tsx src/pages/SmsMarketing.tsx src/pages/Assistente.tsx src/components/contact-detail/ContactInteractionsTab.tsx src/components/contact-detail/UnifiedTimeline.tsx | tr -cd '\0' | wc -c → 0 (hoje 9). Em /pipeline e /tarefas, Tab chega ao item e Enter abre; nas 3 tabelas, Tab chega ao título da primeira célula e Enter abre o item.
* Impacto: A · Esforço: M · Risco: M
* Depende de: E050
* Status: [ ]

#### E135 — Mostrar no toque e no foco as ações que só aparecem com o mouse em cima

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: Menus e botões de editar, compartilhar e excluir ficam invisíveis até o mouse passar: no tablet e no celular não aparecem e, no teclado, o foco some.
* Usuário percebe: No celular e no teclado as ações de cada item ficam visíveis, em vez de escondidas.
* Evidência: `src/components/contact-card/ContactCardWithContext.tsx:64`, `src/components/company-card/CompanyCardWithContext.tsx:101`, `src/components/views/SavedViewsBar.tsx:123`, `src/components/notifications/SmartNotificationItem.tsx:71`, `src/components/contact-detail/data-tab/RelativesCard.tsx:53`, `src/components/ficha-360/FavoritosFiltrosMenu.tsx:214` (36 grupos de ação escondidos em 32 arquivos (ícones decorativos fora da conta). NÃO VERIFICADO VISUALMENTE)
* Mudança: `opacity-0 group-hover:opacity-100` → `opacity-0 transition-opacity duration-150 group-hover:opacity-100 focus-visible:opacity-100 focus-within:opacity-100 [@media(hover:none)]:opacity-100`, na mesma linha · onde o grupo tem nome (`group-hover/x`), manter o nome · posição, ícones e ações não mudam
* Arquivos: src/components/notifications/SmartNotificationItem.tsx src/components/docs/CodeExample.tsx src/components/feedback/NotificationGroup.tsx src/components/crm/CadenceRulesConfig.tsx src/components/automation/AutomationTemplates.tsx src/components/nlp/copywriting/CopywritingAnalyzerTab.tsx src/components/nlp/copywriting/CopywritingObjectionTab.tsx src/components/nlp/SleightOfMouthPanel.tsx src/components/crm/marketing/components/BehavioralSegmentation.tsx src/components/carnegie/AppreciationPanel.tsx src/components/carnegie/IdentityLabelingPanel.tsx src/pages/interacoes/InteracoesContent.tsx src/components/interactions/InteracoesPresetsMenu.tsx src/components/views/SavedViewsBar.tsx src/components/search/SearchPresetsMenu.tsx src/components/contact-card/ContactCardWithContext.tsx src/components/company-card/CompanyCardWithContext.tsx src/pages/Assistente.tsx src/pages/ReportBuilder.tsx src/components/ficha-360/ProximosPassosPresets.tsx src/components/ficha-360/FavoritosFiltrosMenu.tsx src/components/contact-detail/LifeEventsTab.tsx src/components/contact-detail/data-tab/ProfessionalHistoryCard.tsx src/components/contact-detail/data-tab/EducationCard.tsx src/components/contact-detail/data-tab/RelativesCard.tsx src/components/crm/commercial/PurchaseHistoryElite.tsx src/components/contact-detail/EmotionalAnchorsPanel.tsx src/components/contact-detail/contact-overview/RelativesSection.tsx src/components/proactive-intelligence/ProactiveIntelligencePanel.tsx src/components/company-detail/regime/RegimeTributarioCard.tsx src/components/company-detail/pracas/CarrierPracasCard.tsx src/components/dashboard/StrategicNextStepsCard.tsx
* Aceite: Na raiz do repositório, em bash: grep -nE 'opacity-0[^"]*group-hover[^" ]*opacity-100' src/components/notifications/SmartNotificationItem.tsx src/components/docs/CodeExample.tsx src/components/feedback/NotificationGroup.tsx src/components/crm/CadenceRulesConfig.tsx src/components/automation/AutomationTemplates.tsx src/components/nlp/copywriting/CopywritingAnalyzerTab.tsx src/components/nlp/copywriting/CopywritingObjectionTab.tsx src/components/nlp/SleightOfMouthPanel.tsx src/components/crm/marketing/components/BehavioralSegmentation.tsx src/components/carnegie/AppreciationPanel.tsx src/components/carnegie/IdentityLabelingPanel.tsx src/pages/interacoes/InteracoesContent.tsx src/components/interactions/InteracoesPresetsMenu.tsx src/components/views/SavedViewsBar.tsx src/components/search/SearchPresetsMenu.tsx src/components/contact-card/ContactCardWithContext.tsx src/components/company-card/CompanyCardWithContext.tsx src/pages/Assistente.tsx src/pages/ReportBuilder.tsx src/components/ficha-360/ProximosPassosPresets.tsx src/components/ficha-360/FavoritosFiltrosMenu.tsx src/components/contact-detail/LifeEventsTab.tsx src/components/contact-detail/data-tab/ProfessionalHistoryCard.tsx src/components/contact-detail/data-tab/EducationCard.tsx src/components/contact-detail/data-tab/RelativesCard.tsx src/components/crm/commercial/PurchaseHistoryElite.tsx src/components/contact-detail/EmotionalAnchorsPanel.tsx src/components/contact-detail/contact-overview/RelativesSection.tsx src/components/proactive-intelligence/ProactiveIntelligencePanel.tsx src/components/company-detail/regime/RegimeTributarioCard.tsx src/components/company-detail/pracas/CarrierPracasCard.tsx src/components/dashboard/StrategicNextStepsCard.tsx | grep -vE 'focus-within|focus-visible|group-focus' | wc -l → 0 (hoje 36). Em 375 px com toque, o menu do cartão de contato aparece sem passar o mouse.
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E136 — Mostrar o erro de preenchimento embaixo do campo, e não só no aviso que some

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: Oito formulários curtos avisam campo faltando apenas em uma mensagem no canto que desaparece, sem marcar qual campo corrigir.
* Usuário percebe: O campo que falta fica marcado, com a explicação logo abaixo, até ser corrigido.
* Evidência: `src/components/ficha-360/AgendarReuniaoForm.tsx:100`, `src/components/ficha-360/AgendarReuniaoForm.tsx:104`, `src/components/ficha-360/ProximaAcaoCTA.tsx:111`, `src/pages/Documentos.tsx:123`, `src/pages/cadastro/VinculoForm.tsx:36`, `src/components/company-detail/QuickActionsWidget.tsx:16` (11 validações só em aviso flutuante, em 8 formulários. NÃO VERIFICADO VISUALMENTE)
* Mudança: `toast.error("Preencha nome e conteúdo")` e semelhantes → estado de erro por campo: `aria-invalid` e `border-destructive` no campo, e abaixo `<p id={idErro} role="alert" className="text-small text-destructive">` ligado por `aria-describedby` · textos que dizem como corrigir: "Informe o nome do modelo", "Informe o conteúdo do modelo", "Informe o nome do signatário", "Informe o e-mail do signatário", "Informe a data e a hora", "Escolha um horário a partir de agora", "Informe um resumo", "Informe o título do negócio", "Informe o domínio", "Selecione as duas entidades", "Escolha duas entidades diferentes" · ao enviar, o foco vai para o primeiro campo com erro; o erro some quando o campo é corrigido · o aviso flutuante fica só para falha do servidor
* Arquivos: src/components/ficha-360/ProximoPassoQuickForm.tsx src/components/ficha-360/ProximaAcaoCTA.tsx src/components/ficha-360/AgendarReuniaoForm.tsx src/components/pipeline/CreateDealWidget.tsx src/components/company-detail/QuickActionsWidget.tsx src/components/intent/PixelSetupCard.tsx src/pages/Documentos.tsx src/pages/cadastro/VinculoForm.tsx
* Aceite: Na raiz do repositório, em bash: grep -nE "toast\.(error|warning)\(['\"](Informe|Preencha|Selecione|A data/hora deve|Não é possível vincular)" src/components/ficha-360/ProximoPassoQuickForm.tsx src/components/ficha-360/ProximaAcaoCTA.tsx src/components/ficha-360/AgendarReuniaoForm.tsx src/components/pipeline/CreateDealWidget.tsx src/components/company-detail/QuickActionsWidget.tsx src/components/intent/PixelSetupCard.tsx src/pages/Documentos.tsx src/pages/cadastro/VinculoForm.tsx | wc -l → 0 (hoje 11). Em Documentos, salvar um modelo vazio marca os dois campos e põe o cursor no nome.
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E137 — Fechar com Esc e devolver o foco ao botão que abriu a janela

* Onda: 8 Navegação e acessibilidade
* Tipo: Correção
* Problema: Ao fechar uma janela, o foco cai no início da página, e o modo reunião e os botões "+" flutuantes cobrem a tela sem responder ao Esc.
* Usuário percebe: Esc fecha qualquer coisa que cubra a tela, e a pessoa continua exatamente de onde estava.
* Evidência: `src/components/ui/dialog.tsx:36`, `src/components/ui/sheet.tsx:58`, `src/components/ui/alert-dialog.tsx:34`, `src/pages/Empresas.tsx:290`, `src/components/contact-detail/MeetingMode.tsx:96`, `src/components/quick-add/QuickAddButton.tsx:177` (Medido na tela com Esc, em 1366 e 375 px: 13 janelas deixam o foco no corpo da página; só tarefa, oportunidade e sala de negociação devolvem. No código, 3 camadas de tela cheia sem Esc e nenhum uso de onCloseAutoFocus.)
* Mudança: No kit, uma vez: DialogContent, SheetContent e AlertDialogContent guardam `document.activeElement` em `onOpenAutoFocus` e, em `onCloseAutoFocus`, fazem `event.preventDefault()` e `elemento.focus()` se ele ainda estiver na página; as funções recebidas de quem usa continuam sendo chamadas; nenhuma tela muda · MeetingMode: `useFocusTrap({ active, onEscape })` no contêiner e `role="dialog" aria-modal="true" aria-label="Modo reunião"`; a camada `z-modal` já vem de E052 · QuickAddButton: `useFocusTrap({ active, onEscape })` no contêiner aberto; Esc fecha e o foco volta ao botão "+" · FloatingQuickActions sai das telas em E006; se o arquivo ainda existir, recebe o mesmo tratamento do QuickAddButton
* Arquivos: src/components/ui/{dialog,sheet,alert-dialog}.tsx src/components/contact-detail/MeetingMode.tsx src/components/quick-add/QuickAddButton.tsx src/components/quick-actions/FloatingQuickActions.tsx
* Aceite: Na raiz do repositório, em bash: (1) grep -sL 'onCloseAutoFocus' src/components/ui/{dialog,sheet,alert-dialog}.tsx | wc -l → 0 (hoje 3); (2) grep -sL 'useFocusTrap' src/components/contact-detail/MeetingMode.tsx src/components/quick-add/QuickAddButton.tsx src/components/quick-actions/FloatingQuickActions.tsx | wc -l → 0 (hoje 3); (3) em /empresas, 1366 e 375 px, abrir "Nova Empresa" pelo botão e apertar Esc: document.activeElement é o próprio botão; repetir em contato, interação, negócio e Ctrl+K.
* Impacto: M · Esforço: P · Risco: M
* Depende de: E006, E052
* Status: [ ]


### Onda 9: Responsivo, textos e formatos (10 etapas)

#### E138 — Impedir que grades e gráficos alarguem a tela do celular

* Onda: 9 Responsivo, textos e formatos
* Tipo: Correção
* Problema: A grade só define colunas para telas maiores e, no celular, a coluna única cresce até o maior texto; uma tabela invisível dos gráficos faz o mesmo, e o conteúdo sai da tela.
* Usuário percebe: No celular, valores, selos e botões de aprovar, editar e excluir ficam na largura da tela, sem arrastar a página para o lado.
* Evidência: `src/components/dashboard/tabs/OverviewTab.tsx:94`, `src/pages/Ficha360.tsx:447`, `src/pages/Pipeline.tsx:462`, `src/pages/ABMCampaigns.tsx:61`, `src/components/ui/accessible-chart.tsx:35`, `src/components/enrichment/ValidationQueueCard.tsx:39` (235 linhas com o mesmo padrão. Rolagem lateral medida em 375 px, com a casca corrigida: Painel 312 px, Ficha 360 308, Pipeline 200, /abm/:id 148 (511 com textos longos), configuração de Conversation Intel 43, Assistente 41, Modelos 37, Enriquecimento 33 e RevOps 21. Simulado com a correção: 0 no Painel, no Pipeline e na Ficha 360.)
* Mudança: `grid gap-4 md:grid-cols-2` → `grid grid-cols-1 gap-4 md:grid-cols-2`, e o equivalente com `sm:`, `lg:` e `xl:`, em todas as linhas do comando (1), por troca mecânica; acima do primeiro corte nada muda · ABMCampaigns:51: o esqueleto usa a mesma grade da lista, `grid-cols-1 md:grid-cols-2 lg:grid-cols-3` · Assistente:69: `lg:grid-cols-[280px_1fr]` → `lg:grid-cols-[280px_minmax(0,1fr)]` · accessible-chart:35: `<table className="sr-only">…</table>` → `<div className="sr-only"><table>…</table></div>`, e linha 30 ganha `className="relative"` · ModelosInteracaoPanel:38: `gap-3` → `gap-4`; linha 58: `flex gap-2` → `flex flex-wrap gap-2` · Enrichment:38 e ValidationQueueCard:14: acrescentar `flex-wrap gap-2` · ValidationQueueCard:39: `grid-cols-4` → `grid-cols-2 sm:grid-cols-4` · RevOps:40: `flex items-center gap-2` → `flex flex-wrap items-center gap-2`
* Arquivos: Linhas do comando (1) em src, mais src/components/ui/accessible-chart.tsx src/components/modelos-webhooks/ModelosInteracaoPanel.tsx src/pages/Enrichment.tsx src/components/enrichment/ValidationQueueCard.tsx src/pages/RevOps.tsx
* Aceite: Na raiz do repositório, em bash: (1) grep -rnE 'className="[^"]*\bgrid\b[^"]*"' src --include=*.tsx | grep -E '(sm|md|lg|xl):grid-cols-' | grep -vE '["` ]grid-cols-[0-9]' | wc -l → 0 (hoje 235); (2) grep -c 'table className="sr-only"' src/components/ui/accessible-chart.tsx → 0 (hoje 1); (3) em 375 px, main.scrollWidth - main.clientWidth = 0 no Painel, no Pipeline, na Ficha 360, em /modelos-webhooks, /enrichment e /revops (hoje 312, 200, 308, 37, 33 e 21).
* Impacto: A · Esforço: M · Risco: B
* Depende de: E001
* Status: [ ]

#### E139 — Deixar cabeçalhos e fileiras de botões quebrarem linha no celular

* Onda: 9 Responsivo, textos e formatos
* Tipo: Correção
* Problema: Título e botões ficam presos em uma linha só e, no celular, o último botão sai pela direita da tela; em landing pages, o nome da página fica com largura zero.
* Usuário percebe: No celular dá para ver e tocar Editar, Mesclar, Salvar, Nova conta e os demais botões sem arrastar a página, e o nome da página volta a aparecer.
* Evidência: `src/components/contact-detail/ContactDetailHeader.tsx:183`, `src/pages/ContatoDetalhe.tsx:195`, `src/pages/Intent.tsx:59`, `src/pages/ABM.tsx:52`, `src/pages/MarketingFormDetail.tsx:93`, `src/pages/LandingPages.tsx:131` (Rolagem lateral medida em 375 px, com a casca corrigida: contato 573 px, Empresas 299, Intenção de compra 164, ABM 120, formulário de marketing 111, Intelligence 101, Contatos 91, Marketing 91, Conversation Intel 60 e ERP 44. Busca do Pipeline com 95 px e nome invisível nas 48 linhas de landing pages.)
* Mudança: PageHeader:56 e 133, ContatoDetalhe:195, ContactDetailHeader:234, NextBestActionCard:244, EmpresasContent:136 e Empresas:238 (nesta última, só se a E087 ainda não o tiver posto): acrescentar `flex-wrap` e trocar `shrink-0` por `min-w-0 sm:shrink-0` · ContatosContent:192: `h-11 md:h-9` → `min-h-11 md:min-h-9` com `flex-wrap` · ContactDetailHeader:183 → `flex flex-col gap-3 sm:flex-row sm:justify-between` · relationship-stage:77: `min-w-0` · Pipeline:423: a busca ocupa uma linha própria abaixo de 640 px (`w-full sm:w-auto`) e os botões quebram linha · FeatureSpotlight, usado em ContatoDetalhe:273: no celular a dica alinha com `right-0` no lugar de `left-1/2 -translate-x-1/2` · ABM:52 e Intent:59: `flex gap-2` → `flex flex-wrap gap-2` · ABMAccountDetail:70: `flex items-center gap-2` → `flex flex-wrap items-center gap-2` · ABMCampaigns:36 e ConversationIntelligence:23: `flex items-center justify-between` → `flex flex-col gap-3 md:flex-row md:items-center md:justify-between` · MarketingFormDetail:93, MarketingMagnetDetail:66, SmsMarketing:56, DealRooms:27, ErpViewer:47 e os cabeçalhos de MarketingHub e DealRoomDetail: `flex flex-wrap items-start justify-between gap-3`, bloco do título com `min-w-0` e grupo de botões (MarketingHub:96, DealRoomDetail:58, MarketingFormDetail:97, MarketingMagnetDetail:68) com `flex flex-wrap gap-2` · formulário e material de marketing: abaixo de 640 px, "Copiar URL" e "Abrir público" mostram só o ícone, com `aria-label`, e Salvar mantém o texto; as colunas da grade em MarketingFormDetail:112 ganham `min-w-0` · SectionFrame:31 e as ações de GraphTab:189: `flex-wrap` · LandingPages:131: `flex items-center justify-between px-4 py-3` → `flex flex-col gap-2 px-4 py-3 md:flex-row md:items-center md:justify-between`; linha 143: `flex gap-1` → `flex flex-wrap items-center gap-1 md:shrink-0`
* Arquivos: src/components/navigation/PageHeader.tsx src/pages/{ContatoDetalhe,Empresas,Pipeline,ABM,ABMCampaigns,ABMAccountDetail,Intent,ConversationIntelligence,MarketingFormDetail,MarketingMagnetDetail,SmsMarketing,MarketingHub,DealRoomDetail,DealRooms,ErpViewer,LandingPages}.tsx src/pages/contatos/ContatosContent.tsx src/pages/empresas/EmpresasContent.tsx src/components/contact-detail/{ContactDetailHeader,NextBestActionCard}.tsx src/components/ui/relationship-stage.tsx src/components/feedback/FeatureSpotlight.tsx src/components/intel/SectionFrame.tsx src/components/intelligence/GraphTab.tsx
* Aceite: Na raiz do repositório, em bash: (1) { grep -hA1 -E '<div className="flex( items-center)? gap-2">' src/pages/ABM.tsx src/pages/ABMAccountDetail.tsx src/pages/Intent.tsx; grep -hE '^        <div className="flex items-center justify-between">' src/pages/ABMCampaigns.tsx src/pages/ConversationIntelligence.tsx; } | grep -cE 'rescore|setManualOpen|justify-between' → 0 (hoje 5); (2) grep -hF -e "<div className=\"flex items-center justify-between\">" src/pages/MarketingFormDetail.tsx src/pages/MarketingMagnetDetail.tsx src/pages/SmsMarketing.tsx src/pages/DealRooms.tsx | wc -l → 0 (hoje 4); (3) grep -c 'flex items-center justify-between px-4 py-3' src/pages/LandingPages.tsx → 0 (hoje 1); (4) em 375 px, main.scrollWidth = main.clientWidth em /contatos, /contatos/:id, /empresas, /intent, /abm, /conversation-intelligence, /marketing, /intelligence, /erp e no formulário de marketing; todo botão de cabeçalho termina antes de 359 px; a busca do Pipeline tem ao menos 240 px.
* Impacto: A · Esforço: M · Risco: B
* Depende de: E001
* Status: [ ]

#### E140 — Mostrar os dois nomes do par de duplicados no celular

* Onda: 9 Responsivo, textos e formatos
* Tipo: Correção
* Problema: Nomes, porcentagem e botão disputam uma linha só no celular, e os nomes ficam com largura quase zero ao lado do botão Mesclar.
* Usuário percebe: Dá para saber quem está sendo mesclado antes de uma ação que não tem volta.
* Evidência: `src/pages/Deduplicacao.tsx:25`, `src/pages/Deduplicacao.tsx:26`, `src/pages/Deduplicacao.tsx:28`, `src/pages/Deduplicacao.tsx:36`, `src/pages/Deduplicacao.tsx:43`, `src/pages/Deduplicacao.tsx:49` (Medido em 375 px: os nomes têm de 0 a 15 px e mostram no máximo "M…", ao lado de "100%" e "Mesclar".)
* Mudança: Linha 25: `flex items-center gap-3` → `flex flex-col gap-3 sm:flex-row sm:items-center` · linha 26: `grid-cols-2` → `grid-cols-1 sm:grid-cols-2` · seta da linha 34: `hidden sm:block` · porcentagem, motivo e Mesclar: abaixo de 640 px, uma faixa `flex w-full items-center justify-between gap-2` sob os nomes; a partir de 640 px, como hoje · os dois nomes ganham `title` com o texto inteiro
* Arquivos: src/pages/Deduplicacao.tsx
* Aceite: Na raiz do repositório, em bash: grep -hF -e "flex-1 min-w-0 grid grid-cols-2 gap-3 items-center" src/pages/Deduplicacao.tsx | wc -l → 0 (hoje 1). Em 375 px, inclusive com nomes longos, cada nome tem ao menos 200 px de largura.
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E141 — Trocar "Interação" por "Conversa" nos textos da tela

* Onda: 9 Responsivo, textos e formatos
* Tipo: Padronização
* Problema: O menu diz "Conversas", mas botões, abas, avisos e cartões continuam dizendo "Interação": o mesmo registro tem dois nomes.
* Usuário percebe: Um nome só para a mesma coisa: quem clica em "Nova conversa" recebe o aviso "Conversa registrada".
* Evidência: `src/components/search/GlobalSearch.tsx:64`, `src/components/quick-add/QuickAddButton.tsx:32`, `src/components/company-detail/CompanyInteractionsTab.tsx:349`, `src/hooks/useInteractions.ts:112`, `src/hooks/useInteractionsRpc.ts:113` (514 linhas com o termo em texto (título, rótulo, botão, aviso, vazio, relatório), fora de comentário, teste e administração. NÃO VERIFICADO VISUALMENTE)
* Mudança: "Interação" → "Conversa" e "Interações" → "Conversas", com a concordância ajustada ("Nova conversa", "Conversa registrada", "Sem conversa há 14 dias", "Total de conversas") · plural montado em pedaços (`interação{n === 1 ? "" : "ões"}`) → "conversa" mais "s" · só texto: nomes de tabela, a rota /interacoes, chaves e variáveis ficam, e os atalhos de busca `@interação` e `@interacao` continuam valendo; em src/lib/searchPrefixes.ts muda só o `label` · fazer por pasta, em commits separados na mesma PR; testes que procuram o texto antigo mudam junto · nenhum registro é apagado ou alterado
* Arquivos: src/components, src/pages, src/hooks, src/domain e src/lib: linhas listadas pelo comando de aceite, mais src/lib/searchPrefixes.ts
* Aceite: Na raiz do repositório, em bash: LC_ALL=C.UTF-8 grep -rnP '^(?!\s*(//|/?\*|\{/\*))(?:(?!//|/\*).)*[Ii]ntera(ção|ções)' src/components src/pages src/hooks src/domain src/lib --include=*.ts --include=*.tsx --exclude=*.test.ts --exclude=*.test.tsx | grep -viE '/admin|searchPrefixes|uxSignals' | wc -l → 0 (hoje 514)
* Impacto: A · Esforço: G · Risco: B
* Depende de: E129
* Status: [ ]

#### E142 — Trocar "Deal" por "Negócio" no Pipeline, no painel e nas fichas

* Onda: 9 Responsivo, textos e formatos
* Tipo: Padronização
* Problema: A tela mistura "Negócio" e "Deal": o Pipeline tem "Novo Deal" e "Deals Parados", enquanto Vendas e Gestão dizem "negócio".
* Usuário percebe: O vendedor lê português e o mesmo nome em todo lugar.
* Evidência: `src/pages/Pipeline.tsx:432`, `src/pages/Pipeline.tsx:287`, `src/components/pipeline/DealDialog.tsx:152`, `src/components/pipeline/DealDetailDrawer.tsx:203`, `src/components/dashboard/widgets/WeeklySummaryWidget.tsx:37`, `src/components/contact-detail/commercial-tab/DealsLeadsPipelineCard.tsx:39` (64 linhas com "Deal" ou "Deals" em texto fixo e mais 39 em aviso, texto montado ou condição (há linhas nos dois grupos), fora de Salas de negociação, Previsão de vendas, Ganhos e perdas e administração. NÃO VERIFICADO VISUALMENTE)
* Mudança: "Novo Deal" → "Novo negócio" · "Deals Parados" → "Negócios parados" · "Deals Ganhos" → "Negócios ganhos" · "Deal criado com sucesso!" → "Negócio criado" · "won/deals" → "ganhos/negócios" · "Kanban de Deals" → "Quadro de negócios" · "Deals em negotiation" → "Negócios em negociação" · "DEAL" → "NEGÓCIO" · "Parabéns! Deal Ganho!" → "Parabéns! Negócio ganho" · "Deal movido para" → "Negócio movido para" · usePipeline.ts:234, "Failed to move deal" → "Não foi possível mover o negócio" · nas demais linhas, "deal" → "negócio" e "deals" → "negócios", com só a primeira letra da frase maiúscula · nomes de código e de coluna ficam; testes que procuram o texto antigo mudam junto · Salas de negociação, Previsão de vendas, Ganhos e perdas e administração não entram nesta etapa
* Arquivos: src/pages/{Pipeline,ReportBuilder,MarketingHub,Playbooks}.tsx src/components/{pipeline,dashboard,analytics,contact-detail,company-detail,reports,team,intel,intelligence}/** src/components/{ask-crm,bi,custom-fields,gamification,playbooks,territory-optimization}/** src/hooks/{usePipeline,useDealForecastConfidence,useDealSlipRisk,useEntity360,useLeadScore,useContextualSuggestions}.ts src/lib/crossRefInsights.ts (linhas exatas nos comandos de aceite)
* Aceite: Na raiz do repositório, em bash: (1) LC_ALL=C.UTF-8 grep -rnP '^(?!\s*(//|/?\*|\{/\*)).*?((?<!=)>[^<>{}=;]*|\}[ :·(—-][^<>{}=;\x22\x27\x60]*(?=[^<>{}=;\x22\x27\x60]*<)|(title|label|placeholder|description|subtitle|sectionName|emptyMessage|addButtonLabel|aria-label|name|content|hint|titulo|rotulo|apoio|summary|sub)(=|: ?)[\x22\x27\x60][^<>\x22\x27\x60]*|toast(\.\w+)?\([\x22\x27\x60][^\x22\x27\x60]*|(Error|ErroDeRegra)\([\x22\x27\x60][^\x22\x27\x60]*|(?<=^)\s+[A-ZÀ-Ý][^<>\x22\x27\x60=;(){}]*)\b[Dd]eals?\b(?! ?[Rr]oom)' src --include=*.tsx --exclude=*.test.tsx --exclude-dir=forecasting --exclude-dir=win-loss --exclude-dir=deal-rooms --exclude-dir=admin | grep -vE 'pages/(Forecasting|WinLoss|DealRoom|PublicDealRoom|Admin)|=> ' | wc -l → 0 (hoje 64); (2) LC_ALL=C.UTF-8 grep -rnE "Velocidade de Deals|\} deals|Título do deal|Deal Ganho|Criar Deal|label: 'DEAL'|'Deal sem|deal precisa|: 'Deal';|Saúde do deal|Mover deal|deals quentes|Deal saudável|\|\| 'Deal'\)|Deals Ativos|Estágio do Deal|têm deals|5 deals|Deals abertos d|(do|ao|no) deal[ \"]|· deal|Deal movido|mover deal|move deal|\} deal.\{shared" src --include=*.ts --include=*.tsx --exclude=*.test.ts --exclude=*.test.tsx --exclude-dir=forecasting --exclude-dir=deal-rooms --exclude-dir=win-loss --exclude-dir=admin | grep -vE 'pages/(Forecasting|DealRooms|WinLoss)|useForecasting|useDealRooms|useWinLoss|: *//' | wc -l → 0 (hoje 39)
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E143 — Traduzir a tela Previsão de vendas (Commit, Best Case, Quota, Attainment)

* Onda: 9 Responsivo, textos e formatos
* Tipo: Padronização
* Problema: Dentro de "Previsão de vendas" quase tudo está em inglês: indicadores "Commit" e "Gap to Quota", abas "Trending" e "Risk", gráfico "Waterfall".
* Usuário percebe: O gestor lê quanto está comprometido, quanto é provável e quanto falta para a meta, sem precisar de glossário.
* Evidência: `src/pages/Forecasting.tsx:36`, `src/pages/Forecasting.tsx:115`, `src/components/forecasting/QuotaProgressBar.tsx:10`, `src/components/forecasting/ForecastWaterfall.tsx:13`, `src/components/forecasting/CategoryBadge.tsx:7`, `src/components/forecasting/RiskDealsTable.tsx:25` (37 linhas com termo em inglês nas 2 telas e nos componentes de previsão. NÃO VERIFICADO VISUALMENTE)
* Mudança: Commit → "Comprometido" · Best Case → "Provável" · Won → "Ganho" · Quota → "Meta" · Attainment e Quota Attainment → "Meta atingida" · Gap to Quota → "Falta para a meta" · Trending → "Evolução" · Risk → "Em risco" · Health → "Saúde" · Setup → "Configurar" · Waterfall → "Composição da previsão x meta" · "Pesos do Health Score" → "Pesos da saúde do negócio" · forecast → "previsão" · snapshots → "registros" · deals → "negócios" · avisos de useForecasting.ts ("Forecast atualizado", "Forecast analisado pela IA") → "Previsão atualizada" e "Previsão analisada pela IA" · os valores internos (commit, best_case) não mudam; no AccuracyChart, renomear as chaves do objeto do gráfico para nomes sem os termos do comando e usar `name="Comprometido"` na série
* Arquivos: src/pages/{Forecasting,ForecastingSetup}.tsx src/components/forecasting/*.tsx src/hooks/useForecasting.ts
* Aceite: Na raiz do repositório, em bash: LC_ALL=C.UTF-8 grep -nE '(>|"|`)[^<>"]*\b(Commit|Best Case|Attainment|Gap to Quota|Quota|Won|Trending|Risk|Setup|Waterfall|Forecasting|Forecast|Health|[Dd]eals?|snapshots)\b[^<>"=]*(<|"|`)' src/pages/Forecasting*.tsx src/components/forecasting/*.tsx | wc -l → 0 (hoje 37)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E129
* Status: [ ]

#### E144 — Trocar "Inativo" por "Ex-cliente" onde a tela fala de quem parou de comprar

* Onda: 9 Responsivo, textos e formatos
* Tipo: Correção
* Problema: O dono aposentou a palavra "Inativo" em 06/12/2026 (docs/contexto/regras/manual/regras.md:32), mas filtros de clientes, carteira, eventos e roteamento ainda a usam para quem já comprou e parou.
* Usuário percebe: O time vê um nome só, com o significado combinado: já comprou e parou há mais de 6 meses.
* Evidência: `src/pages/Clientes.tsx:214`, `src/pages/Carteira.tsx:256`, `src/pages/Carteira.tsx:292`, `src/hooks/useEventosCliente.ts:12`, `src/components/lead-routing/tabs/SalesTeamTab.tsx:109`, `src/components/lead-routing/tabs/RoutingMetricsTab.tsx:188` (14 linhas de texto sobre o segmento em 8 arquivos, mais 1 opção de filtro em Contatos. NÃO VERIFICADO VISUALMENTE)
* Mudança: "Inativos" → "Ex-clientes" · "Risco de inativação" → "Risco de virar ex-cliente" · "Quem inativou" → "Quem deixou virar ex-cliente" · "Em risco de inativação" → "Em risco de virar ex-cliente" · "quem inativou" e "ativou ou inativou cada conta" → "quem deixou virar ex-cliente" e "ativou ou deixou virar ex-cliente cada conta" · "Nenhuma inativação registrada." → "Nenhum cliente virou ex-cliente." · em EventosCliente, "ativação, inativação" → "ativação, virada para ex-cliente" · "clientes perdidos ou inativos" → "clientes perdidos ou ex-clientes" · evento "Inativação" → "Virou ex-cliente" · "Reativação de clientes inativos" → "Reconquista de ex-clientes" · Contatos.tsx:48: a opção de valor "churned", rótulo "Inativo" → "Ex-cliente" · valores internos (INATIVO, INATIVACAO, total_inativo) não mudam; redação de referência em src/lib/carteiraTextos.ts:38
* Arquivos: src/pages/{Clientes,Carteira,EventosCliente,Contatos}.tsx src/hooks/useEventosCliente.ts src/components/lead-routing/tabs/{RoutingMetricsTab,SalesTeamTab}.tsx src/components/cadencias-automacoes/CadenciaFormDialog.tsx src/data/triggerBundles.ts
* Aceite: Na raiz do repositório, em bash: (1) LC_ALL=C.UTF-8 grep -nE '>Inativos<|Inativos: |,Inativos,|inativação|Inativação|inativou|clientes inativos|perdidos ou inativos' src/pages/Clientes.tsx src/pages/Carteira.tsx src/pages/EventosCliente.tsx src/hooks/useEventosCliente.ts src/components/lead-routing/tabs/RoutingMetricsTab.tsx src/components/lead-routing/tabs/SalesTeamTab.tsx src/components/cadencias-automacoes/CadenciaFormDialog.tsx src/data/triggerBundles.ts | wc -l → 0 (hoje 14); (2) grep -c "value: 'churned', label: 'Inativo'" src/pages/Contatos.tsx → 0 (hoje 1)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E145 — Corrigir os textos sem acento (Observacoes, Praca, Nao foi possivel)

* Onda: 9 Responsivo, textos e formatos
* Tipo: Correção
* Problema: Formulários e avisos aparecem sem acento: "Observacoes", "Praca cadastrada", "Nao foi possivel exportar este grafico".
* Usuário percebe: O sistema para de parecer mal escrito, inclusive nas mensagens de erro.
* Evidência: `src/components/company-detail/pracas/CarrierPracasCard.tsx:97`, `src/components/contact-detail/data-tab/ProfessionalHistoryCard.tsx:173`, `src/components/company-detail/cooperativa/CooperativaIndicadoresCard.tsx:176`, `src/components/analytics/ReportsTab.tsx:90`, `src/hooks/useCarrierPracas.ts:94`, `src/pages/QualidadeCadastral.tsx:281` (74 linhas pegas pelo comando; a leitura do código aponta 103 textos suspeitos, incluindo alguns códigos internos que ficam como estão. NÃO VERIFICADO VISUALMENTE)
* Mudança: Escrever com acento todo o texto da mesma linha: "Praca" → "Praça", "Observacoes" → "Observações", "Situacao" → "Situação", "Nao foi possivel exportar este grafico" → "Não foi possível exportar este gráfico" · DealRooms.tsx:68: "Deal Rooms esta desativado pelo administrador." → "A tela Salas de negociação está desativada pelo administrador." · testes que procuram o texto sem acento mudam junto · reler o arquivo inteiro, porque há textos fora do comando, como CarrierPracasCard.tsx:56 ("Nova praca atendida") · só texto exibido: chaves, colunas e valores internos ficam
* Arquivos: src/components/company-detail/{pracas,cooperativa,regime}/*, src/components/contact-detail/{MeetingMode.tsx,data-tab/*}, src/components/{analytics,carnegie,automation,network,admin}/*, src/components/crm/marketing/components/BehavioralSegmentation.tsx, src/hooks/{useCarrierPracas,useContactPersonalData,useCompanyRegimeTributario,useCooperativaIndicadores,useDashboardStats}.ts, src/pages/{QualidadeCadastral,DealRooms}.tsx, src/pages/analytics/useAnalyticsActions.ts
* Aceite: Na raiz do repositório, em bash: LC_ALL=C.UTF-8 grep -rnP '^(?!\s*(//|/?\*|\{/\*)).*?((?<!=)>[^<>{}=;]*|\}[ :·(—-][^<>{}=;\x22\x27\x60]*(?=[^<>{}=;\x22\x27\x60]*<)|(title|label|placeholder|description|subtitle|sectionName|emptyMessage|addButtonLabel|aria-label|name|content|hint|titulo|rotulo|apoio|summary|sub)(=|: ?)[\x22\x27\x60][^<>\x22\x27\x60]*|toast(\.\w+)?\([\x22\x27\x60][^\x22\x27\x60]*|(Error|ErroDeRegra)\([\x22\x27\x60][^\x22\x27\x60]*|(?<=^)\s+[A-ZÀ-Ý][^<>\x22\x27\x60=;(){}]*)(?<![{(.\$])\b([Nn]ao|[Pp]racas?|[Oo]bservacoes|[Hh]istorico|[Ee]xportacao|[Nn]umeros|[Ii]ndice|credito|[Ss]ituacao|[Dd]escricao|[Ee]xperiencia|[Ii]nicio|[Dd]iagnostico|possivel|preco|confianca|conexao|publico|[Ii]nvalid[ao]|validacao|acao|Nivel|esta desativado)\b' src --include=*.ts --include=*.tsx --exclude=*.test.ts --exclude=*.test.tsx | wc -l → 0 (hoje 74)
* Impacto: A · Esforço: P · Risco: B
* Depende de: —
* Status: [ ]

#### E146 — Criar formatarMoeda e trocar os valores em R$ montados à mão

* Onda: 9 Responsivo, textos e formatos
* Tipo: Padronização
* Problema: Valores são montados com "R$ " mais o número e saem sem centavos fixos ("R$ 1.234,5"), com ponto decimal ("R$ 12.50") ou com abreviação em inglês ("R$ 12.5k").
* Usuário percebe: Todo valor aparece igual e correto: "R$ 1.234,50" e, nos indicadores, "R$ 12,5 mil".
* Evidência: `src/pages/SmsMarketing.tsx:218`, `src/components/revops/KPIComparisonGrid.tsx:68`, `src/components/team/TeamDashboardPanel.tsx:44`, `src/components/crm/commercial/PurchaseHistoryElite.tsx:101`, `src/components/contact-detail/ContactCommercialTab.tsx:183`, `src/components/customer-success/RenewalPipelineList.tsx:59` (65 linhas com "R$" colado ao número em componentes, páginas e ganchos. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em src/lib/formatters.ts, criar `formatarMoeda(v)` (Intl pt-BR, BRL, 2 casas, "—" para vazio) · completar a `formatarMoedaCurta(v)` que a E020 criou no mesmo arquivo com `minimumFractionDigits: 0` e "—" para vazio ("R$ 12,5 mil", "R$ 850") · valor em lista, ficha e tabela → formatarMoeda · indicador, eixo de gráfico e onde hoje há divisão por 1000 com "k" → formatarMoedaCurta · formatadores locais com o mesmo "R$" (ComprasOrcamentosCard:14, ProposalsCard:22, CompanyCommercialTab:17, ComprasFornecedorCard:9, SellerCoachingPanel:22 e useManagementPanel:126) saem e usam o novo · textos fixos de modelo de mensagem em src/data não entram
* Arquivos: src/lib/formatters.ts e as linhas do comando de aceite em src/components, src/pages e src/hooks
* Aceite: Na raiz do repositório, em bash: LC_ALL=C.UTF-8 grep -rnP 'R\$ ?(\{|\$\{)' src/components src/pages src/hooks --include=*.ts --include=*.tsx --exclude=*.test.ts --exclude=*.test.tsx | wc -l → 0 (hoje 65)
* Impacto: A · Esforço: M · Risco: B
* Depende de: E020
* Status: [ ]

#### E147 — Traduzir os selos que mostram o código do banco (medium, high, draft, sent)

* Onda: 9 Responsivo, textos e formatos
* Tipo: Correção
* Problema: Selos de prioridade, risco, situação e sentimento imprimem o código do banco: "medium", "critical", "draft", "active", "positive".
* Usuário percebe: O selo fala português: "Média", "Crítica", "Rascunho".
* Evidência: `src/components/contact-detail/data-tab/CadencePreferencesCard.tsx:189`, `src/components/contact-detail/ContactOverviewTab.tsx:312`, `src/components/customer-success/RenewalPipelineList.tsx:60`, `src/components/contact-detail/ChurnRiskWidget.tsx:85`, `src/pages/SmsMarketing.tsx:140`, `src/pages/PublicDealRoom.tsx:70` (33 selos que imprimem o valor cru, fora da administração. NÃO VERIFICADO VISUALMENTE)
* Mudança: Criar rotulos.ts (arquivo novo em src/lib/) com rotuloPrioridade, rotuloRisco, rotuloSituacao, rotuloSentimento, rotuloDirecao, rotuloSeveridade, rotuloPorte e rotuloVerificacao · low, medium, high, critical, urgent → Baixa, Média, Alta, Crítica, Urgente (em rotuloRisco, no masculino: Baixo, Médio, Alto, Crítico) · draft, scheduled, sending, sent, failed, paused, cancelled, active, won, lost → Rascunho, Agendada, Enviando, Enviada, Falhou, Pausada, Cancelada, Ativa, Ganha, Perdida · positive, neutral, negative, mixed → Positivo, Neutro, Negativo, Misto · info, warning → Informação, Atenção (as demais severidades usam rotuloRisco) · porte da conta (`tier`): strategic, enterprise, mid, smb → Estratégica, Grande, Média, Pequena · verificação de e-mail e telefone: valid, risky, invalid, unreachable, catchall, unknown → Válido, Arriscado, Inválido, Fora de alcance, Aceita qualquer endereço, Desconhecido · completed, pending, open → Concluída, Pendente, Aberta · rotuloSituacao recebe o gênero (`"f"` por padrão; `"m"` em negócio e lead: Ativo, Ganho, Perdido, Aberto) · inbound, outbound → Recebida, Enviada · valor desconhecido devolve o próprio texto · `{x.status}` dentro do selo → `{rotuloSituacao(x.status)}`, e o equivalente nos demais · mapas que já existem, como o de DealRoomCard.tsx:17, são reaproveitados · tirar `capitalize` e `uppercase` desses selos, porque o rótulo já vem escrito certo · cor e variante do selo não mudam
* Arquivos: rotulos.ts (arquivo novo em src/lib/) (novo) e as linhas do comando de aceite
* Aceite: Na raiz do repositório, em bash: LC_ALL=C.UTF-8 grep -rnP '>\{[\w.?]+\.(status|priority|risk_level|tier|sentiment|severity|direction)( \|\| \x27\w+\x27)?\}</(Badge|span)>' src --include=*.tsx --exclude=*.test.tsx | grep -viE '/admin' | wc -l → 0 (hoje 33)
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]


### Onda 10: Blindagem (3 etapas)

#### E148 — Barrar na checagem automática cor, tamanho de letra e camada fora do padrão

* Onda: 10 Blindagem
* Tipo: Padronização
* Problema: A checagem de código roda a cada entrega sem aceitar avisos, mas nenhuma regra olha classe de estilo, e por isso os valores soltos voltam a cada tela nova.
* Usuário percebe: Nada muda na tela hoje. O visual para de se desarrumar com o tempo.
* Evidência: `eslint.config.js:167`, `package.json:17`, `src/components/contact-detail/SocialIntelligencePanel.tsx:47` (1 configuração de checagem sem nenhuma regra de design. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em eslint.config.js, para src/**/*.tsx, `no-restricted-syntax` com os seletores `Literal[value=/…/]` e `TemplateElement[value.raw=/…/]` (testes fora) e três expressões: cor crua (`(bg|text|border|from|via|to|ring|fill|stroke)-(gray|slate|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|pink|rose)-\d`), letra solta (`text-\[\d+(px|rem)\]`) e camada solta (`\bz-(\[\d|[2-5]0\b)`), cada uma com mensagem que aponta o PADRAO-ALVO · nos arquivos que importam recharts, também cor em hexadecimal, pelo seletor `Program:has(ImportDeclaration[source.value="recharts"]) Literal[value=/#[0-9a-fA-F]{6}/]` · criar design-lint-baseline.json (arquivo novo em scripts/) com a lista de arquivos que ainda violam, lida por eslint.config.js para desligar a regra só neles, no mesmo modelo já usado para `max-lines` · arquivo fora da lista falha; a lista só diminui
* Arquivos: eslint.config.js design-lint-baseline.json (arquivo novo em scripts/) (novo)
* Aceite: Na raiz do repositório, em bash: grep -L 'design-lint-baseline' eslint.config.js | wc -l → 0 (hoje 1). `npm run lint` passa e, com `text-red-500` acrescentado a uma tela fora da lista, falha.
* Impacto: A · Esforço: M · Risco: B
* Depende de: —
* Status: [ ]

#### E149 — Transformar /design-system na página de referência do padrão e absorver a galeria da administração

* Onda: 10 Blindagem
* Tipo: Padronização
* Problema: Há duas vitrines internas que se contradizem: /design-system mostra brilho, vidro e gradiente já aposentados, com textos em inglês, e a galeria da administração mostra só parte do kit.
* Usuário percebe: Quem pede ou faz uma tela nova consulta uma página só, com o que vale de verdade.
* Evidência: `src/pages/DesignSystem.tsx:147`, `src/pages/DesignSystem.tsx:129`, `src/pages/admin/ComponentGallery.tsx:36`, `src/app/AppRoutes.tsx:96`, `src/app/AppRoutes.tsx:271` (28 linhas de estilo aposentado ou texto em inglês em DesignSystem.tsx e 2 páginas de vitrine. NÃO VERIFICADO VISUALMENTE)
* Mudança: Reescrever DesignSystem.tsx em seções, em português: 9 papéis de texto, cores com o contraste de cada par, espaço (4 a 64 px), 4 cantos, 3 sombras, camadas nomeadas e cada componente de src/components/ui com todas as variantes, tamanhos e estados (normal, desabilitado, carregando, erro), nos dois temas · mover para lá os exemplos de ComponentGallery · /admin/component-gallery passa a redirecionar para /design-system; as duas rotas continuam registradas, como pedem shell-de-rotas.test.ts e rotas-protegidas.test.ts
* Arquivos: src/pages/DesignSystem.tsx src/pages/admin/ComponentGallery.tsx src/app/AppRoutes.tsx
* Aceite: Na raiz do repositório, em bash: grep -cE 'glow|glass|gradient|rounded-\[2rem\]|(Primary|Secondary) action' src/pages/DesignSystem.tsx → 0 (hoje 28). Abrir /admin/component-gallery leva a /design-system.
* Impacto: M · Esforço: M · Risco: B
* Depende de: E045, E046, E048, E051, E052, E053, E066, E068, E070
* Status: [ ]

#### E150 — Criar teste que reprova classe de estilo inexistente e contraste abaixo do mínimo

* Onda: 10 Blindagem
* Tipo: Padronização
* Problema: O menu do celular sem fundo e os cartões de alerta sem cor passaram porque nada verifica se a classe escrita gera estilo; o teste de design atual só procura palavras proibidas.
* Usuário percebe: Quebras como menu transparente e texto ilegível são barradas antes de chegar a quem usa.
* Evidência: `src/__tests__/design-system-audit.test.ts:66`, `src/components/layout/MobileSidebarDrawer.tsx:81`, `src/components/ui/card.tsx:17`, `src/components/contact-detail/LifeEventsTab.tsx:517`, `src/index.css:73` (1 arquivo de teste de design sem verificação de classe gerada nem de contraste; 31 usos de classe que não gera estilo, além dos corrigidos em E010 e E044. NÃO VERIFICADO VISUALMENTE)
* Mudança: Em design-system-audit.test.ts, caso 1: rodar o Tailwind em memória sobre src/**/*.tsx (`postcss` e `tailwindcss`, já instalados) e falhar se uma classe com prefixo bg-, text-, border-, shadow-, grid-cols-, z- ou rounded- não gerar regra nem existir em src/index.css; ao comparar, desfazer o escape do CSS, inclusive o da vírgula, e ignorar CSS escrito dentro de texto (EmbeddableDashboards.tsx) · caso 2: calcular o contraste dos pares `--x` e `--x-foreground` (mínimo 4,5) e `--input` contra `--background` (mínimo 3) nos dois temas · para o teste nascer aprovado, corrigir o que ele acusa: `/6` → `/5`; `/8` e `/12` → `/10`; `/76` → `/80`; `shadow-xs` → sem sombra; `text-md` → `text-h4`; em typography.tsx:51, a troca por `text-gradient-heading` sai e fica sempre a classe do papel de texto; `border-current/10` e `/20` → `border-border`; `bg-current/10` (NPS.tsx:129) → `bg-muted`; `border-secondary/30/30` → `border-secondary/30`; `--sidebar-primary-foreground` "0 0% 100%" → "232 38% 12%" nos blocos de tema
* Arquivos: src/__tests__/design-system-audit.test.ts src/index.css e os arquivos listados pelo comando (2)
* Aceite: Na raiz do repositório, em bash: (1) grep -LiE 'contraste|contrast' src/__tests__/design-system-audit.test.ts | wc -l → 0 (hoje 1); (2) grep -rnoE '(bg|text|border)-[a-z-]+/(6|8|12|76)\b|(bg|border)-current/[0-9]+|border-secondary/30/30|\bshadow-xs\b|\btext-md\b|text-gradient-heading' src --include=*.tsx --exclude=*.test.tsx | wc -l → 0 (hoje 31); (3) npx vitest run src/__tests__/design-system-audit.test.ts passa e, com `bg-nao-existe` acrescentado a uma tela, falha.
* Impacto: M · Esforço: M · Risco: B
* Depende de: E010, E044, E045, E046, E048, E053
* Status: [ ]


## Backlog além das 150

217 itens que ficaram fora por impacto menor ou por atingirem uma tela só. Já têm causa e lugar; viram etapa quando houver espaço. Dois estão marcados porque outra linha já os resolve (B030 e B145). Impacto e esforço entre parênteses.

* **B001** Devolver a largura do botão "+" e alinhar o formulário de motivos em Ganhos e perdas (A/P) · `src/components/win-loss/ReasonsEditor.tsx:55`
* **B002** Alargar os seletores de status do Suporte (A/P) · `src/pages/Suporte.tsx:192`
* **B003** Fazer abas e lista do NPS caberem no celular (A/P) · `src/pages/NPS.tsx:101`
* **B004** Deixar indicadores, chamados e respostas rápidas do Suporte ao alcance (A/P) · `src/pages/Suporte.tsx:109`
* **B005** Dar forma de documento ao contrato na página de assinatura (A/P) · `tailwind.config.ts:152`
* **B006** Deixar o botão Salvar sempre à vista nos formulários de playbook e de concorrente (A/P) · `src/pages/PlaybookForm.tsx:199`
* **B007** Compactar as rotas do Barramento para a fila com falhas não ficar no fim (A/M) · `src/components/admin/barramento/RotasBarramento.tsx:54`
* **B008** Manter o e-mail e o nome dentro do card de perfil no celular (M/P) · `src/pages/Configuracoes.tsx:179`
* **B009** Separar a chave "Ativa" dos campos nas regras de pontuação do celular (M/P) · `src/components/lead-scoring/ScoreRulesEditor.tsx:58`
* **B010** Cortar com dica o e-mail longo na lista de downloads para a data não sumir (M/P) · `src/pages/MarketingMagnetDetail.tsx:119`
* **B011** Impedir que ícones e avatares amassem ao lado de texto longo (M/P) · `src/pages/BattleCardDetail.tsx:58`
* **B012** Reorganizar o formulário de tópicos em duas colunas (M/P) · `src/components/conversation-intel/TopicsEditor.tsx:44`
* **B013** Fazer os três indicadores da nutrição caberem no celular (M/P) · `src/pages/Nurturing.tsx:68`
* **B014** Dar largura de leitura aos cartões de Ferramentas da administração (M/P) · `src/pages/AdminDashboard.tsx:285`
* **B015** Mostrar o nome inteiro dos filtros de Rotinas de parceiros (M/P) · `src/components/parceiros-rotinas/BuscaParceiros.tsx:42`
* **B016** Separar as abas e alinhar os filtros de Logs de Conexões (M/P) · `src/pages/AdminConexoesLogs.tsx:178`
* **B017** Impedir que tabela escondida de gráfico e linhas de consulta empurrem o Error Budget no celular (M/P) · `src/components/ui/accessible-chart.tsx:35`
* **B018** Apontar as cores do módulo Intelligence para os tokens gerais (M/P) · `src/index.css:1050`
* **B019** Deixar um único efeito de clique em botão (M/P) · `src/index.css:11`
* **B020** Ligar as sombras do Tailwind aos tokens e tirar sombras avulsas (M/M) · `tailwind.config.ts:103`
* **B021** Trocar classes que não geram estilo por equivalentes válidos (M/P) · `src/components/ui/card.tsx:17`
* **B022** Trocar negrito pesado por semibold nas telas de trabalho (M/M) · `src/components/contact-detail/behavioral-tab/PersonalityExecutiveSummary.tsx:35`
* **B023** Limitar as animações a 150, 200 e 250 ms e tirar o zoom ao passar o mouse (M/M) · `src/components/ui/sheet.tsx:32`
* **B024** Apagar altura e letra escritas em cada selo (M/G) · `src/components/abm/BuyingCommitteeBoard.tsx:78`
* **B025** Dar ao Dialog e ao Sheet quatro larguras pelo nome (M/M) · `src/components/abm/ABMCampaignDialog.tsx:59`
* **B026** Aumentar e traduzir o botão de fechar de janelas e gavetas (M/P) · `src/components/ui/dialog.tsx:47`
* **B027** Trocar as tabelas escritas à mão pela Table do kit (M/M) · `src/components/admin/AiGatewayHealthCard.tsx:106`
* **B028** Impedir que a dica (Tooltip) seja cortada pelo card ou pela tabela (M/P) · `src/components/ui/tooltip.tsx:16`
* **B029** Unificar os selos de situação no StatusBadge do kit (M/M) · `src/components/lux/LuxSharedComponents.tsx:12`
* **B030** Diminuir o estado vazio do kit e tirar a entrada em movimento (M/P) · `src/components/ui/empty-state.tsx:228` · incluído no B137, executar só aquele
* **B031** Criar um Field único no kit e usá-lo no cadastro de empresa e de pessoa (M/P) · `src/pages/cadastro/EmpresaForm.tsx:107`
* **B032** Fazer o seletor com busca e o campo de etiquetas aceitarem o rótulo do formulário (M/P) · `src/components/ui/searchable-select.tsx:52`
* **B033** Marcar com asterisco os campos obrigatórios de negócio e de tarefa (M/P) · `src/components/pipeline/DealDialog.tsx:165`
* **B034** Pôr "Marcar todas como lidas" na mesma linha dos filtros na Central de notificações (M/P) · `src/components/notificacoes-eventos/NotificacoesListaCard.tsx:47`
* **B035** Alinhar Probabilidade e Previsão e trocar o exemplo do Novo Negócio (M/P) · `src/components/pipeline/DealDialog.tsx:167`
* **B036** Dar nome às abas e alinhar Nicho e Website no formulário de empresa (M/P) · `src/components/forms/CompanyForm.tsx:175`
* **B037** Pôr a lista na frente da configuração em Notificações (M/M) · `src/pages/Notificacoes.tsx:145`
* **B038** Acabar com o vazio do card de cotas em Metas (M/M) · `src/pages/Metas.tsx:38`
* **B039** Separar estado e botão na chave geral do rodízio (M/P) · `src/components/rodizio-acoes/ChaveGeralRodizioCard.tsx:21`
* **B040** Deixar a "Ação em lote" à vista ao marcar empresas (M/P) · `src/components/carteira-lote/LoteEmpresasCard.tsx:48`
* **B041** Alinhar o cabeçalho e os campos do Cadastro (M/P) · `src/pages/Cadastro.tsx:18`
* **B042** Organizar o registro de conformidade e as saídas do relatório do contato (M/M) · `src/pages/RelatorioContato.tsx:237`
* **B043** Oferecer "Nova Tarefa" quando a lista de Tarefas está vazia (M/P) · `src/pages/Tarefas.tsx:72`
* **B044** Aproveitar a largura do formulário de importar do WhatsApp e subir o botão (M/P) · `src/pages/WhatsAppImport.tsx:101`
* **B045** Encurtar os cards de Insights e deixar uma só ação em destaque (M/M) · `src/pages/insights/InsightsContent.tsx:85`
* **B046** Equilibrar a tela de Análise de PNL e tirar o quadro sem dados do topo (M/M) · `src/pages/NLPAnalytics.tsx:137`
* **B047** Fazer o mapa de relacionamento caber na tela, com aviso quando estiver vazio (M/M) · `src/pages/Network.tsx:53`
* **B048** Preencher os vazios do Funil de vendas reorganizando os quadros (M/M) · `src/pages/FunilVendas.tsx:231`
* **B049** Abrir o ranking de ramos na primeira tela e explicar o vazio (M/P) · `src/pages/InteligenciaRamos.tsx:169`
* **B050** Mostrar de qual empresa é a análise e dar o destaque ao canal recomendado (M/M) · `src/pages/CompanyProfileAnalytics.tsx:58`
* **B051** Orientar a lixeira vazia e destacar o prazo que está acabando (M/P) · `src/pages/EmpresasLixeira.tsx:34`
* **B052** Alinhar as abas de Configurações, a foto e o formulário de perfil (M/P) · `src/pages/Configuracoes.tsx:158`
* **B053** Colocar o botão de começar na primeira tela das boas-vindas (M/P) · `src/components/onboarding/steps/WelcomeStep.tsx:34`
* **B054** Diferenciar o serviço degradado e arrumar as linhas da página de status (M/P) · `src/pages/StatusPage.tsx:28`
* **B055** Pôr a caixa de aceite antes do texto no formulário público (M/P) · `src/components/marketing/PublicFormRenderer.tsx:35`
* **B056** Trocar a frase solta por um aviso completo quando o link público não abre (M/P) · `src/pages/PublicForm.tsx:61`
* **B057** Mostrar o plano da sala de negociação logo no início (M/P) · `src/pages/PublicDealRoom.tsx:80`
* **B058** Alinhar oferta e formulário da página de captação e subir o botão (M/P) · `src/pages/PublicLandingPage.tsx:158`
* **B059** Tirar a faixa técnica do fim das telas e do painel incorporado (M/P) · `src/app/AppChrome.tsx:61`
* **B060** Ajustar o painel incorporado: indicadores em par, números em português e aviso de vazio (M/P) · `src/pages/EmbedDashboard.tsx:54`
* **B061** Mostrar mais perfis por tela e o nome da empresa inteiro em Perfis comportamentais (M/P) · `src/pages/PerfisComportamentais.tsx:61`
* **B062** Encurtar as Preferências de notificação agrupando o que hoje está em duas pontas da tela (M/M) · `src/pages/NotificacoesConfig.tsx:71`
* **B063** Tirar a coluna vazia e dizer quantos contatos divergem na Auditoria de relacionamento (M/P) · `src/pages/CRMRelationshipAuditPage.tsx:88`
* **B064** Pôr as categorias da Biblioteca de relatórios em uma linha e igualar os cartões (M/P) · `src/pages/BibliotecaRelatorios.tsx:68`
* **B065** Dar o espaço de cima aos produtos em Novidades de produtos (M/P) · `src/pages/NovidadesProdutos.tsx:43`
* **B066** Alinhar os cartões de cadência e pôr "Minhas inscrições" antes deles (M/P) · `src/components/cadencias-automacoes/CadenciasTab.tsx:53`
* **B067** Deixar só "Novo modelo" em azul e alinhar os cartões em Modelos (M/P) · `src/components/modelos-webhooks/ModelosInteracaoPanel.tsx:22`
* **B068** Mostrar os agendamentos existentes ao lado do formulário em Relatórios agendados (M/P) · `src/pages/RelatoriosAgendados.tsx:18`
* **B069** Aproximar o campo de apelido do nome em Qualidade do cadastro (M/P) · `src/components/qualidade-cadastro/ApelidosCard.tsx:66`
* **B070** Alinhar os números do cartão de território e orientar a lista vazia (M/M) · `src/components/territories/TerritoryCard.tsx:57`
* **B071** Levar a tabela de territórios para perto do topo em Otimização de territórios (M/M) · `src/pages/TerritoryOptimization.tsx:75`
* **B072** Tirar a coluna vazia ao lado das regras na Configuração de Lead Scoring (M/P) · `src/pages/LeadScoringConfig.tsx:18`
* **B073** Fechar os buracos entre os cartões do Enriquecimento de dados (M/M) · `src/pages/Enrichment.tsx:60`
* **B074** Ajustar os dois cartões da configuração de Ganhos e perdas ao conteúdo (M/P) · `src/pages/WinLossSetup.tsx:26`
* **B075** Fazer a Configuração da previsão caber quase em uma tela, com Salvar à vista (M/P) · `src/pages/ForecastingSetup.tsx:31`
* **B076** Pôr os indicadores à frente dos avisos em RevOps e acertar o X de fechar (M/P) · `src/pages/RevOps.tsx:49`
* **B077** Mostrar o nome inteiro ao parar o mouse nos cartões cortados (M/P) · `src/components/forecasting/CategoryColumn.tsx:33`
* **B078** Dar saída às telas de "não encontrado" de conta, sala e material (M/P) · `src/pages/CustomerSuccessAccount.tsx:27`
* **B079** Mostrar o nome do cliente no cartão de sala de negociação (M/P) · `src/components/deal-rooms/DealRoomCard.tsx:39`
* **B080** Subir o plano da sala de negociação para a primeira tela (M/P) · `src/components/deal-rooms/MilestoneKanban.tsx:40`
* **B081** Alinhar o rodapé dos cartões de playbook e limitar o título a duas linhas (M/P) · `src/components/playbooks/PlaybookCard.tsx:16`
* **B082** Alinhar os números dos cartões de campanha de SMS e limitar o título (M/P) · `src/pages/SmsMarketing.tsx:134`
* **B083** Equilibrar as colunas do formulário de marketing e deixar só Salvar como botão principal (M/M) · `src/pages/MarketingFormDetail.tsx:170`
* **B084** Tirar a nota "Melhoria Necessária" antes de escrever e encurtar o editor de textos (M/P) · `src/components/crm/copywriting/CopyAnalyzer.tsx:110`
* **B085** Subir a lista de duplicados e juntar os controles em uma linha (M/M) · `src/pages/Deduplicacao.tsx:90`
* **B086** Mostrar mais produtos por tela no ERP (M/P) · `src/pages/ErpViewer.tsx:46`
* **B087** Compactar cada registro da Auditoria de IA para ver quatro por tela (M/P) · `src/pages/RecommendationAudit.tsx:67`
* **B088** Compactar as regras de automação e levar a lista para a primeira tela do celular (M/M) · `src/pages/Automacoes.tsx:52`
* **B089** Proteger o ícone e pôr separador de milhar nos indicadores de 6 telas (M/P) · `src/pages/Sequencias.tsx:74`
* **B090** Fechar os buracos e destacar o que está ativo em Sequências (M/M) · `src/pages/Sequencias.tsx:114`
* **B091** Dar ao mapa a altura que sobra e deixar a legenda sempre visível (M/M) · `src/pages/MapaEmpresas.tsx:239`
* **B092** Equilibrar as colunas e os cards de Performance (M/P) · `src/pages/Performance.tsx:90`
* **B093** Subir a carteira de contas na tela ABM (M/P) · `src/pages/ABM.tsx:66`
* **B094** Soltar o card de nota da altura da hierarquia na conta ABM (M/P) · `src/pages/ABMAccountDetail.tsx:117`
* **B095** Pôr os botões de Intent ao lado do título e mostrar mais contas (M/P) · `src/pages/Intent.tsx:50`
* **B096** Reduzir a linha da tabela de conversas analisadas (M/P) · `src/components/conversation-intel/ConversationAnalysesTable.tsx:47`
* **B097** Limitar a altura da lista de scorecards no Setup de conversas (M/P) · `src/components/conversation-intel/ScorecardEditor.tsx:49`
* **B098** Fechar a fileira dos quatro blocos do Report Builder (M/P) · `src/pages/ReportBuilder.tsx:162`
* **B099** Aproximar o resultado dos passos em Relatórios customizáveis (M/P) · `src/pages/CustomReports.tsx:124`
* **B100** Subir a distribuição e limitar o comentário na lista do NPS (M/P) · `src/pages/NPS.tsx:174`
* **B101** Levar o botão de criar para o cabeçalho em Campanhas, Landing pages e Nutrição (M/P) · `src/pages/Campanhas.tsx:95`
* **B102** Deixar a segmentação de contatos ao alcance em Campanhas (M/P) · `src/pages/Campanhas.tsx:149`
* **B103** Pôr os fluxos de nutrição em duas colunas e encurtar a página (M/P) · `src/pages/Nurturing.tsx:81`
* **B104** Alinhar o botão Enviar e reduzir o azul nos cards de Documentos (M/P) · `src/pages/Documentos.tsx:202`
* **B105** Mostrar mais eventos por tela em Eventos de cliente (M/P) · `src/pages/EventosCliente.tsx:135`
* **B106** Mostrar os nomes inteiros no menu lateral da administração (M/P) · `src/components/admin/AdminSidebar.tsx:35`
* **B107** Mostrar cada aviso uma vez só na Central de Administração (M/P) · `src/pages/AdminDashboard.tsx:218`
* **B108** Reduzir o resumo de Segurança para a configuração aparecer na primeira dobra (M/P) · `src/components/security/SecurityDashboard.tsx:50`
* **B109** Trazer a lista de usuários para a primeira dobra em Papéis (M/M) · `src/pages/RolesPage.tsx:153`
* **B110** Alinhar as colunas de papéis entre os módulos em Papéis × Permissões (M/P) · `src/pages/RolePermissionsPage.tsx:157`
* **B111** Separar pedidos pendentes de resolvidos e acalmar os botões em Administração de Segurança (M/P) · `src/pages/admin/AdminSegurancaPage.tsx:39`
* **B112** Mostrar mais alertas e funções por tela em Schema Drift e no Catálogo de funções (M/P) · `src/pages/AdminSchemaDrift.tsx:67`
* **B113** Limitar a altura da lista de vínculos na Carteira (M/P) · `src/pages/AdminCarteira.tsx:97`
* **B114** Organizar as rotinas do sistema em duas colunas, sem um botão azul por cartão (M/M) · `src/pages/AdminSistema.tsx:13`
* **B115** Encurtar a aba Scores e RFM e deixar um só botão principal (M/P) · `src/components/recalculos/PainelScores.tsx:34`
* **B116** Aproveitar a largura dos cartões de Exportações e tirar o erro antes da hora (M/M) · `src/components/exportacoes/CartaoExportacao.tsx:98`
* **B117** Manter CNPJ e situação em uma linha na tabela de parceiros (M/P) · `src/components/parceiros-rotinas/BuscaParceiros.tsx:80`
* **B118** Pôr os alertas antes do gráfico e tornar o gráfico legível no diagnóstico de e-mail (M/M) · `src/pages/AdminEmailDiagnostics.tsx:67`
* **B119** Alinhar os dois cartões e a lista de execuções na configuração do Lux (M/P) · `src/pages/AdminLuxConfig.tsx:36`
* **B120** Destacar o que está vencido na Gestão de Secrets e alinhar os botões (M/P) · `src/pages/AdminSecretsManagement.tsx:28`
* **B121** Encurtar o histórico de testes para comparar as conexões na mesma tela (M/P) · `src/components/admin/conexoes/ConnectionTestHistory.tsx:26`
* **B122** Trazer a lista de eventos para perto do topo em Logs de Conexões (M/P) · `src/pages/AdminConexoesLogs.tsx:170`
* **B123** Juntar os registros da Trilha de auditoria em uma lista só e subir a lista (M/M) · `src/pages/AdminAuditTrail.tsx:171`
* **B124** Aproveitar a coluna lateral da Exportação de conhecimento (M/P) · `src/pages/AdminKnowledgeExport.tsx:327`
* **B125** Compactar os cartões de erro e tirar o destaque de "Limpar Banco" (M/P) · `src/pages/admin/ErrorLogs.tsx:77`
* **B126** Encolher o formulário e listar as flags em linhas em Feature Flags (M/P) · `src/pages/admin/FeatureFlagsPage.tsx:75`
* **B127** Dizer o estado do Error Budget uma vez e pôr os blocos curtos lado a lado (M/P) · `src/pages/admin/ErrorBudget.tsx:45`
* **B128** Começar a Auditoria de reanálises pelo título e separar os dois botões de simulação (M/P) · `src/pages/admin/BehavioralRegenAudit.tsx:436`
* **B129** Pôr os três gráficos da Telemetria em uma fileira e fazer a tabela caber (M/P) · `src/components/admin/telemetry/TelemetryCharts.tsx:123`
* **B130** Encurtar as linhas do ranking e preencher o cartão vazio em Fornecedores e transportadoras (M/M) · `src/pages/Parceiros.tsx:257`
* **B131** Fazer a tabela de regras caber e igualar os cartões de Saúde das automações (M/P) · `src/pages/AdminAutomacoes.tsx:174`
* **B132** Baixar a altura das linhas do diretório de contas do Workspace (M/P) · `src/pages/Workspaces.tsx:46`
* **B133** Usar "Tentar de novo" em todo botão e aviso de erro (M/P) · `src/components/carteira/PainelCarteiraEmpresa.tsx:20`
* **B134** Trocar "Carregando…" por esqueleto na ficha do contato (M/M) · `src/components/contact-detail/behavioral-tab/PersonalitySubTab.tsx:28`
* **B135** Trocar "Carregando…" por esqueleto nas listas de página e formulários da empresa (M/M) · `src/pages/Suporte.tsx:158`
* **B136** Reservar o lugar dos blocos que somem ao carregar ou falhar (M/M) · `src/components/contact-detail/BestContactTimeWidget.tsx:26`
* **B137** Enxugar o componente EmptyState para o tamanho do padrão (M/P) · `src/components/ui/empty-state.tsx:25`
* **B138** Trazer os estados do módulo Intelligence para português e para o padrão (M/P) · `src/components/intel/IntelErrorState.tsx:20`
* **B139** Trocar erro escrito à mão sem saída por InlineError com "Tentar de novo" (M/M) · `src/components/dashboard/YourDaySection.tsx:104`
* **B140** Usar um só sistema de avisos (sonner) e aposentar o antigo (M/G) · `src/app/AppProviders.tsx:61`
* **B141** Mostrar que está gravando nos botões de salvar e criar (M/M) · `src/components/meu-dia/MetasPanel.tsx:90`
* **B142** Dar próxima ação às listas vazias de vendas e marketing (M/M) · `src/pages/DealRooms.tsx:85`
* **B143** Mostrar o nome da etapa em português ao mudar o estágio do contato (M/P) · `src/components/contact-detail/ContactDetailHeader.tsx:80`
* **B144** Trocar o "0" por esqueleto nos indicadores enquanto a lista carrega (M/P) · `src/pages/contatos/ContatosContent.tsx:188`
* **B145** Não mostrar "Circuit breaker is OPEN" quando o sistema está fora do ar (M/P) · `src/lib/errorMessages.ts:109` · já resolvido pela E124, não executar
* **B146** Acender só o item certo do menu: endereço igual ou subendereço, vencendo o mais específico (M/P) · `src/components/layout/AppSidebar.tsx:52`
* **B147** Ligar cada rota interna à sua seção, na trilha do topo e no Voltar (M/M) · `src/components/layout/AppLayout.tsx:49`
* **B148** Ligar o ponto vermelho do sino do celular à contagem real de não lidas (M/P) · `src/components/layout/MobileHeader.tsx:138`
* **B149** Pôr o nome da tela na aba do navegador nas 41 páginas que ficam só com "SINGU" (M/M) · `index.html:12`
* **B150** Fazer o Voltar de 8 telas ir para a tela anterior, não sempre para o Dashboard (M/P) · `src/pages/Assistente.tsx:67`
* **B151** Trocar o SmartBackButton pelo BackButton para o texto do Voltar dizer aonde ele leva (M/P) · `src/components/navigation/SmartBackButton.tsx:22`
* **B152** Remover a segunda trilha repetida em 5 telas (M/P) · `src/pages/Insights.tsx:171`
* **B153** Manter um só "Pular para o conteúdo" e um só aviso de troca de tela (M/P) · `src/app/AppProviders.tsx:64`
* **B154** Transformar o menu lateral do celular em gaveta acessível (M/M) · `src/components/layout/MobileSidebarDrawer.tsx:71`
* **B155** Transformar o painel "Mais" da barra inferior em folha acessível (M/M) · `src/components/layout/MobileBottomNav.tsx:88`
* **B156** Trocar os ícones repetidos dentro da mesma seção do menu (M/P) · `src/components/layout/navegacao.ts:41`
* **B157** Mostrar "Ctrl K" no Windows e tirar o atalho do celular (M/P) · `src/components/layout/AppLayout.tsx:200`
* **B158** Ligar os rótulos aos campos de endereços, telefones, e-mails e redes na edição da empresa (M/P) · `src/components/forms/company/CompanyAddressesForm.tsx:121`
* **B159** Ligar os rótulos aos campos na edição de dados e comportamento do contato (M/M) · `src/components/contact-detail/data-tab/EducationCard.tsx:141`
* **B160** Ligar os rótulos aos campos nos formulários de automação e de sequência (M/M) · `src/components/lead-scoring/AutomationWizard.tsx:93`
* **B161** Ligar os rótulos aos campos em contas-alvo, pós-venda e salas de negociação (M/M) · `src/components/abm/AccountPlanEditor.tsx:71`
* **B162** Dar nome aos seletores de filtro, ordenação e período das telas (M/M) · `src/pages/Tarefas.tsx:104`
* **B163** Aumentar para o mínimo de 24 px os botõezinhos de ação da ficha do contato e do assistente (M/M) · `src/components/contact-detail/data-tab/PhonesCard.tsx:177`
* **B164** Dar nome às chaves de liga e desliga e às caixas de seleção das listas (M/M) · `src/pages/configuracoes/ConfigNotificationsTab.tsx:47`
* **B165** Tirar a transparência dos textos secundários que somem no fundo (M/M) · `src/components/search/VoiceSearchOverlay.tsx:225`
* **B166** Completar rótulos e preenchimento automático nas páginas que o cliente vê (M/P) · `src/pages/ResetPassword.tsx:109`
* **B167** Trocar o pontinho verde ou vermelho da Receita Federal por ícone com nome (M/P) · `src/components/companies/CompaniesTableView.tsx:170`
* **B168** Traduzir a tela Salas de negociação e a página que o comprador abre (M/P) · `src/pages/DealRooms.tsx:33`
* **B169** Traduzir a tela Ganhos e perdas (Won, Lost, Both, Win Rate, Label) (M/P) · `src/components/win-loss/ReasonsEditor.tsx:73`
* **B170** Traduzir os indicadores de RevOps e o "Win Rate" do Pipeline (M/P) · `src/components/revops/KPIComparisonGrid.tsx:21`
* **B171** Traduzir os rótulos em estilo de código da tela Intelligence (M/M) · `src/components/intelligence/AskTab.tsx:201`
* **B172** Trocar "Health Score" e "Account Score" por "Índice de saúde" e "Nota da conta" (M/P) · `src/components/company-detail/CompanyHealthScoreWidget.tsx:31`
* **B173** Trocar "Timeline" por "Linha do tempo" e "Heatmap" por "Mapa de calor" nos títulos de bloco (M/P) · `src/pages/Interacoes.tsx:202`
* **B174** Trocar "inativo/inatividade" por "sem contato" nos alertas de quem não é procurado há dias (M/P) · `src/components/contact-detail/commercial-tab/InactivityAlertsCard.tsx:21`
* **B175** Trocar "(s)" pelo plural certo usando o pluralize que já existe (M/M) · `src/components/layout/SidebarPendingBadge.tsx:70`
* **B176** Criar formatarPercentual e tirar o ponto decimal das porcentagens (M/P) · `src/pages/Carteira.tsx:30`
* **B177** Usar só dd/MM/yyyy e dd/MM/yyyy HH:mm nas datas (M/M) · `src/pages/tarefas/TaskCard.tsx:25`
* **B178** Escrever "dias" no lugar da letra "d" colada no número (M/P) · `src/pages/Pipeline.tsx:302`
* **B179** Tirar emoji de títulos, selos, opções e avisos e usar o ícone do kit (M/G) · `src/pages/tarefas/CreateTaskDialog.tsx:352`
* **B180** Trocar jargão técnico por linguagem simples nas telas de venda (M/M) · `src/components/crm/commercial/OfferSuggestionsElite.tsx:124`
* **B181** Mostrar o nome inteiro da empresa na seleção em lote do celular (M/P) · `src/components/carteira-lote/LoteEmpresasCard.tsx:87`
* **B182** Caber os contadores de lembretes no celular (M/P) · `src/components/smart-reminders/SmartRemindersPanel.tsx:96`
* **B183** Pôr o botão Restaurar ao alcance no celular (M/P) · `src/pages/EmpresasLixeira.tsx:38`
* **B184** Alinhar o olho da senha à borda do campo no celular (M/P) · `src/pages/Auth.tsx:186`
* **B185** Deixar os selos do artigo quebrarem linha no celular (M/P) · `src/pages/KnowledgeBase.tsx:137`
* **B186** Fazer as abas caberem no celular em Recálculos e Conexões (M/P) · `src/pages/Recalculos.tsx:20`
* **B187** Mostrar a mensagem do alerta inteira no celular em Schema Drift (M/P) · `src/pages/AdminSchemaDrift.tsx:31`
* **B188** Organizar o cartão de cada conexão no celular (M/P) · `src/components/admin/conexoes/ConnectionCard.tsx:29`
* **B189** Manter o nome da permissão visível ao rolar a matriz no celular (M/P) · `src/pages/RolePermissionsPage.tsx:156`
* **B190** Fazer a janela Nova Sequência caber no celular (M/P) · `src/components/sequences/SequenceFormDialog.tsx:119`
* **B191** Separar os botões do rodapé das janelas no celular (M/P) · `src/components/ui/dialog.tsx:60`
* **B192** Impedir que o nome da permissão empurre o selo para fora do cartão (B/P) · `src/pages/PermissionsPage.tsx:69`
* **B193** Quebrar os caminhos de arquivo longos na Documentação técnica no celular (B/P) · `src/pages/DocsPage.tsx:314`
* **B194** Mostrar os números inteiros no eixo do gráfico de alertas de reanálise (B/P) · `src/components/admin/BehavioralRegenAlertsTrend.tsx:98`
* **B195** Remover tokens, classes e animações de estilo que ninguém usa (B/M) · `src/index.css:35`
* **B196** Usar letra de código só em código e identificador (B/P) · `src/components/disc/DISCCompatibilityAlertSettings.tsx:47`
* **B197** Dar ao título de card o nível certo na ordem de títulos da página (B/P) · `src/components/ui/card.tsx:59`
* **B198** Identificar as colunas das tabelas e dar nome às que têm cabeçalho vazio (B/P) · `src/components/ui/table.tsx:46`
* **B199** Encostar a capa na borda do card e dar respiro ao botão de baixar (B/P) · `src/pages/PublicLeadMagnet.tsx:78`
* **B200** Equilibrar o painel da marca no login em telas grandes (B/P) · `src/pages/auth/AuthBranding.tsx:47`
* **B201** Dar ao título de Redefinir senha o mesmo peso da tela de entrada (B/P) · `src/pages/ResetPassword.tsx:86`
* **B202** Juntar o botão de layout ao cabeçalho do BI (B/P) · `src/pages/BIAvancado.tsx:78`
* **B203** Alinhar os ícones de ação da lista de landing pages (B/P) · `src/pages/LandingPages.tsx:143`
* **B204** Centralizar a lupa nos campos de busca de 3 telas (B/P) · `src/pages/Suporte.tsx:132`
* **B205** Usar duas colunas no Catálogo de Permissões e indicar o próximo passo quando vazio (B/P) · `src/pages/PermissionsPage.tsx:55`
* **B206** Orientar o resultado vazio e encurtar o seletor de sentido no Console de dados (B/P) · `src/components/console-dados/ResultadoTabela.tsx:26`
* **B207** Evitar a quebra no meio da palavra no erro do diagnóstico de voz (B/P) · `src/pages/AdminVoiceDiagnostics.tsx:53`
* **B208** Subir o ranking em Feedback de insights (B/P) · `src/pages/admin/InsightFeedbackAnalytics.tsx:351`
* **B209** Tirar o cartão repetido de cobertura em Prontidão dos dados (B/P) · `src/pages/AdminReadiness.tsx:82`
* **B210** Compactar cabeçalho e linhas da lista de CNPJ inválido em Qualidade cadastral (B/P) · `src/pages/QualidadeCadastral.tsx:91`
* **B211** Mostrar todas as consultas lentas de uma vez em Observabilidade (B/P) · `src/pages/admin/Observability.tsx:187`
* **B212** Mostrar o contorno de foco inteiro na janela Criar Nova Tarefa (B/P) · `src/pages/tarefas/CreateTaskDialog.tsx:302`
* **B213** Usar um só final no título da aba do navegador: "| SINGU" (B/P) · `src/pages/MarketingHub.tsx:79`
* **B214** Escrever "e-mail" do mesmo jeito em toda a tela (B/M) · `src/pages/Auth.tsx:173`
* **B215** Deixar títulos de tela e de janela só com a primeira letra maiúscula (B/M) · `src/components/stakeholders/StakeholderSimulator.tsx:71`
* **B216** Impedir que o ícone do título encolha quando o título quebra linha no celular (B/P) · `src/pages/CadenciasAutomacoes.tsx:17`
* **B217** Unificar as funções locais de moeda no formatador único (B/M) · `src/components/vendas/ClientesAvulsosPanel.tsx:12`

## Propostas além do refinamento

Só títulos. Mexem em estrutura, fluxo ou função nova e dependem de decisão do dono.

* Reorganizar o menu lateral de 100 itens; só a seção Operacional tem 42
* Juntar as duas buscas (rápida e avançada) em uma só
* Juntar em um só os três sinos de aviso (alertas, central e inteligentes), que hoje leem fontes diferentes
* Pôr Minha carteira, Leads, Inbox e Tarefas na barra inferior do celular
* Tornar o telefone do lead clicável para ligar ou chamar no WhatsApp
* Fazer o item de "negócio parado" abrir o negócio
* Pôr o registro de conversa no topo da ficha do contato, fora da terceira aba
* Levar o CNPJ pesquisado para o formulário de nova empresa
* Mostrar nome do cliente e do vendedor na aprovação de onda do rodízio
* Unificar ordenação em Conversas, que hoje tem dois controles
* Unificar horário silencioso e canais de aviso, que hoje ficam em dois lugares
* Dividir as listas de Papéis, Schema Drift e Catálogo de funções em páginas, com busca
* Abrir Rodízio e Carteira para o gestor comercial
* Trocar os campos que pedem código interno por busca pelo nome
* Dar o mesmo menu lateral a todas as páginas da administração
