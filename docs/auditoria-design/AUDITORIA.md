# Auditoria de design do Singu

Auditado em 23/12/2026 no commit `1669325`, o mesmo que está em produção (https://singu-v2.vercel.app). As 159 telas foram abertas uma a uma. As telas internas foram vistas em uma cópia local desse commit, com dados fictícios, porque não havia usuário de teste para entrar em produção; as telas públicas também foram abertas no endereço real.

`E000` = etapa em [PLANO-150.md](PLANO-150.md). `B000` = item do backlog, no mesmo arquivo. Padrão escolhido: [PADRAO-ALVO.md](PADRAO-ALVO.md).

## 1. Resumo para o dono

O Singu tem base boa: um só conjunto de componentes, cores quase sempre vindas do tema, linguagem visual própria. O que faz parecer inacabado é repetição de poucos defeitos em muitas telas. No celular o sistema hoje não dá para usar. No computador, a informação procurada costuma vir depois de resumo, enfeite ou formulário, em letra pequena e com pouco contraste. Nota média das telas: **4,9 de 10**.

### Notas por dimensão

As notas são julgamento meu, apoiado no número ao lado.

| Dimensão | Nota | Número que sustenta |
|---|---:|---|
| Uso no celular (375 px) | 1 | 144 de 159 telas com o conteúdo espremido: largura útil mediana de 42 px, de 375 |
| Quebras no computador | 6 | 23 telas com quebra medida em 1366 px e 13 em 1920 px; com dado extremo, 37 em 1366 |
| Espaços vazios e densidade | 4 | só 2 de 37 tabelas mostram 8 linhas ou mais na primeira tela; card com 40 px de borda interna em vez de 16 em 1.487 de 1.520 usos |
| Fontes e proporções | 5 | 79,9% das letras vistas estão na escala; 19,9% têm menos de 12 px; título de página em 24 px em 101 de 159 telas |
| Cor e contraste | 4 | 92,6% das cores vêm do tema, mas 157 de 159 telas têm texto abaixo do contraste mínimo |
| Componentes base | 6 | um kit só (1.852 botões, 1.521 cards), porém 586 botões com altura própria e 14 variantes onde 5 bastam |
| Espaçamento, cantos, sombra e camadas | 7 | dentro do padrão: espaço 87,6%, cantos 73,8%, sombra 76,8%, camadas 39,7% |
| Estados e retorno | 4 | 42 arquivos apagam no primeiro clique sem confirmar; o Painel, 9 telas de gestão, o Calendário, Tarefas, Inbox e 11 listas mostram vazio ou zero quando a busca falha |
| Navegação | 5 | em 13 de 39 passos das tarefas frequentes não se enxerga onde clicar; 6 de 118 conjuntos de abas guardam a aba aberta |
| Acessibilidade | 4 | 73 botões só com ícone sem nome; contorno de foco com 1,20:1 no tema claro (mínimo 3:1) |
| Textos e formatos | 5 | 16,9% das datas no formato padrão, 42 formatos diferentes; 36 das 100 telas do menu com mais de um nome |

### Os 10 piores problemas

1. **No celular quase nada é legível.** O cabeçalho fica ao lado do conteúdo, e não em cima, em 144 telas. A correção é uma linha (E001).
2. **Listas cortadas que não rolam.** Em 33 listas com altura limitada, o que passa da altura some sem barra de rolagem; no Painel são 10 de 10 (E003).
3. **Falta contraste.** Texto branco sobre o azul da marca (2,85:1, mínimo 4,5:1) nos botões principais e cores apagadas no tema claro (E045, E046).
4. **O sistema diz que está tudo certo quando deu erro.** Se a busca falha, a Inbox mostra "Inbox Zero! Você está em dia", e o aviso "tarefa concluída" aparece antes de gravar (E119, E120).
5. **Apagar sem confirmar.** 42 arquivos excluem no primeiro clique (E117, E118).
6. **O Painel inicial não se lê em notebook.** Sete cartões espremidos em 5 colunas de 191 px, com 85 textos estourados (E013).
7. **Valores em reais saem do cartão.** Comissões, ERP, Marketing, Funil, Previsão e outras (E020).
8. **O dado procurado vem tarde.** Primeiro contato em y=1.145, quadro do Pipeline em 456 px, tabela de Minha carteira em y=1.363, numa tela de 768 (E086, E092, E097).
9. **Teclado e busca atrapalham.** Ctrl+K abre sem o cursor no campo e perde o que se digita; Enter em um botão não aciona o botão (E009, E007).
10. **Tema claro quebrado em pontos centrais.** Menu lateral, painel do login e aba aberta do cadastro de empresa ilegíveis (E011, E027, E023).

### O que o usuário vai perceber depois

- O celular passa a servir para consultar e registrar na rua.
- Mais linhas por tela, com menos rolagem: a meta é 8 linhas de tabela em notebook, contra 0 a 4 na maioria hoje.
- Letra mínima de 12 px e texto legível nos dois temas.
- Telas parecidas entre si: mesmo título, mesmo botão, mesmo card, mesma aba.
- Cada tela com um só nome, em português, com data e dinheiro no mesmo formato.
- Pedido de confirmação antes de apagar, aviso só depois de gravar e botão de tentar de novo quando algo falha.

## 2. O que importa neste sistema (Fase 0)

Fonte: código no commit 1669325, capturas em 1366×768 e as regras do dono (docs/contexto/regras/manual/regras.md, §1, 2 e 6.1). A frequência das tarefas foi **inferida** do menu, das regras e do tamanho das telas; não há medição de uso. Onde está escrito "inferido", vale confirmar com quem usa.

### Para que serve e quem usa

O Singu é o cadastro mestre de empresas e contatos da Promo Brindes e o lugar onde a venda anda: quem é o cliente, de quem ele é, o que já foi conversado e o que vem depois.

| Perfil | O que precisa resolver | Como o código o reconhece |
|---|---|---|
| Vendedor (closer) | cuidar da própria carteira e fechar negócio | papel `salesperson` |
| SDR | triar leads, prospectar e entregar ao closer | sem papel próprio no front; entra no rodízio como SDR (src/components/lead-routing/LeadRoutingModule.tsx:27) |
| Gestor comercial | distribuir carteira, aprovar, acompanhar | papel `manager` |
| Inteligência Comercial | validar empresa nova em até 7 dias | papel `inteligencia_comercial` (src/app/AppRoutes.tsx:61) |
| Admin | acesso, integração e saúde do sistema | papel `admin` |
| Compras e Financeiro | consulta de fornecedor, PIX e documentos | papéis em src/lib/roleAssignment.ts:9; nenhuma tela exclusiva no front |

### Onde é usado (inferido)

- Vendedor e SDR: notebook, uso contínuo o dia todo; celular na rua para achar telefone, registrar conversa e ver tarefa. A barra do celular tem Início, Contatos, Empresas e Conversas (src/components/layout/MobileBottomNav.tsx:26).
- Gestor e Inteligência Comercial: notebook ou monitor grande, algumas vezes por dia.
- Admin: monitor, uso eventual.

### Tarefas frequentes

#### Vendedor (closer)

1. **Ver se a empresa já existe antes de cadastrar.** Minha carteira → digita CNPJ ou nome (src/components/carteira/PesquisaExistenciaCard.tsx:48) → "Pesquisar" (src/components/carteira/PesquisaExistenciaCard.tsx:55) → "Abrir ficha" (:91) ou "Cadastrar na minha carteira" (:96) → formulário em Empresas (src/pages/Empresas.tsx:290).
2. **Ver quem está saindo da carteira e proteger.** Minha carteira → Alertas (src/pages/MinhaCarteira.tsx:27) → tabela, filtro "Saindo em 90 dias" (src/components/carteira/MinhaCarteiraTabela.tsx:60) → "Proteger" (src/components/carteira/ProtegerEmpresaButton.tsx:59).
3. **Achar um contato e falar com ele.** Contatos → busca (src/pages/contatos/ContatosContent.tsx:177) → ficha → telefone, WhatsApp ou e-mail (src/components/contact-detail/ContactDetailHeader.tsx:309).
4. **Registrar uma conversa.** Ficha do contato → aba Atividades (src/pages/ContatoDetalhe.tsx:301) → botão de novo registro (src/components/contact-detail/ContactInteractionsTab.tsx:214) → salvar. Atalho: Conversas → "Nova Interação" (src/pages/Interacoes.tsx:197).
5. **Mover e fechar negócio.** Pipeline → arrasta o card (src/pages/Pipeline.tsx:128) ou abre a gaveta → "Ganho" ou "Perdido" (src/components/pipeline/DealDetailDrawer.tsx:285) → motivo.
6. **Criar negócio.** Pipeline → "Novo Deal" (src/pages/Pipeline.tsx:430) → formulário → salvar.
7. **Resolver o que está pendente hoje.** Inbox → escolhe o item (src/pages/Inbox.tsx:203) → "Concluir tarefa" (src/pages/Inbox.tsx:305) ou "Abrir" (src/pages/Inbox.tsx:311).

#### SDR

1. **Triar leads novos.** Leads → filtro de status (src/pages/Leads.tsx:78) → "Mudar status" (src/components/leads/LeadCard.tsx:80).
2. **Completar o cadastro da empresa e da pessoa.** Cadastro → aba Empresa (src/pages/Cadastro.tsx:32) → salvar (src/pages/cadastro/EmpresaForm.tsx:98) → a tela pula sozinha para Vínculo (src/pages/Cadastro.tsx:45).
3. **Ligar ou chamar o lead.** Leads → nome do contato (src/components/leads/LeadCard.tsx:49) → ficha → canal (src/components/contact-detail/ContactDetailHeader.tsx:309).
4. **Criar e concluir tarefas de retorno.** Tarefas → "Nova tarefa" (src/pages/Tarefas.tsx:77) → círculo de concluir (src/pages/tarefas/TaskCard.tsx:55).
5. **Ver os lembretes do dia.** Meu dia → Lembretes (src/pages/MeuDia.tsx:22) → "Concluir" (src/components/meu-dia/LembretesPanel.tsx:88).
6. **Ver retornos na agenda.** Calendário → dia (src/pages/calendario/CalendarioContent.tsx:81) → item (:114) → concluir (src/pages/calendario/FollowUpDetailDialog.tsx:70).

#### Gestor comercial

1. **Ver a carteira de cada vendedor.** Carteira e ativação → tabela por vendedor (src/pages/Carteira.tsx:173).
2. **Distribuir e trocar carteira por onda.** Rodízio → Ondas → "Sugerir Distribuição" (src/components/lead-routing/tabs/RoutingRulesTab.tsx:254) → "Aprovar" linha a linha (:102) → "Aplicar Onda" (:128) → simular (:154) → aplicar (:161).
3. **Redistribuir clientes de um vendedor.** Carteira em lote → Redistribuição (src/pages/CarteiraLote.tsx:30) → botão final com confirmação digitada (src/components/carteira-lote/RedistribuicaoCard.tsx:129).
4. **Ver e retirar proteções.** Rodízio → Proteções (src/components/lead-routing/LeadRoutingModule.tsx:80) → "Retirar proteção" (src/components/lead-routing/tabs/HandoffQueueTab.tsx:113).
5. **Aprovar mensagens de follow-up.** Aprovações → "Aprovar" ou "Rejeitar" (src/pages/AprovacoesFollowUp.tsx:142).
6. **Achar negócio parado.** Pipeline → painel de parados no fim da página (src/pages/Pipeline.tsx:467).
7. **Acompanhar meta.** Metas (src/pages/Metas.tsx:24).

Atenção: as tarefas 1, 2 e 4 passam por rotas que hoje só o papel admin abre (src/app/AppRoutes.tsx:196 e src/app/AppRoutes.tsx:262).

#### Inteligência Comercial

1. **Validar empresa nova.** Fila da IC → confere nome, CNPJ, vendedor e prazo (src/components/carteira/ValidacaoIcLinha.tsx:36) → "Aprovar" (:50).
2. **Reprovar com motivo.** Fila da IC → "Reprovar" (src/components/carteira/ValidacaoIcLinha.tsx:53) → motivo → confirmar (:80).
3. **Conferir a ficha antes de decidir.** Fila da IC → nome da empresa (src/components/carteira/ValidacaoIcLinha.tsx:36) → ficha da empresa → voltar.
4. **Rever decisões.** Fila da IC → "Mostrar decididas" (src/pages/FilaInteligenciaComercial.tsx:53).
5. **Corrigir cadastro da empresa.** Ficha da empresa → "Editar" (src/pages/EmpresaDetalhe.tsx:261) → salvar (src/components/forms/CompanyForm.tsx:236).

#### Admin

1. **Dar ou tirar acesso.** Papéis → escolhe o papel → "Atribuir" (src/pages/RolesPage.tsx:274) ou "×" para revogar (:240).
2. **Ajustar o que cada papel vê.** Permissões por papel → chave (src/pages/RolePermissionsPage.tsx:185).
3. **Ver erro do sistema.** Logs de erro → "Atualizar" (src/pages/admin/ErrorLogs.tsx:74) → filtro por gravidade (:98).
4. **Ligar ou desligar o rodízio.** Ações do rodízio → chave geral (src/components/rodizio-acoes/ChaveGeralRodizioCard.tsx:33).
5. **Chegar a uma ferramenta.** Painel administrativo → cartão da ferramenta (src/pages/AdminDashboard.tsx:287).

### O que se procura primeiro e a ação principal

| Tela | Informação procurada primeiro | Ação principal | Isso salta aos olhos hoje? |
|---|---|---|---|
| `/` Dashboard | o que exige ação hoje | abrir a prioridade (src/components/dashboard/DailyBriefingCard.tsx:220) | não: cartão de boas-vindas de 281 px e nomes ilegíveis na fileira de 5 colunas (E013, E085) |
| `/minha-carteira` | quem está saindo | proteger | sim no topo; a tabela pode ir para longe (E097) |
| `/empresas` | a empresa buscada | abrir a ficha | não: resumo antes da busca (E087) |
| `/empresas/:id` | de quem é e última compra | editar ou abrir contato | não: faixa de 224 px (E090) |
| `/contatos` | o contato buscado | abrir a ficha | não: dois cabeçalhos e duplicados antes (E086) |
| `/contatos/:id` | telefone e WhatsApp | ligar ou chamar | não: canais no fim do bloco (E089) |
| `/interacoes` | última conversa | registrar conversa | não: indicadores e mapa antes (E094) |
| `/inbox` | o mais urgente | concluir ou abrir | em parte: prioridade é um número (E093) |
| `/pipeline` | negócio e etapa | mover o negócio | não: quadro na metade da tela (E092) |
| `/leads` | lead novo | mudar status | em parte: 3 por tela (E095) |
| `/tarefas` | o que vence hoje | concluir | em parte: 3 por tela (E096) |
| `/meu-dia` | lembrete pendente | concluir | não: formulário antes (E098) |
| `/calendario` | retornos do dia | concluir retorno | não: a semana de hoje começa em y=780, fora da tela (E101) |
| `/fila-ic` | prazo e empresa | aprovar | sim |
| `/rodizio` | se está ligado e a onda | aprovar e aplicar | não: termo técnico (E099) |
| `/carteira` | carteira por vendedor | comparar | em parte: cards altos antes (ver E064) |
| `/admin/roles` | a pessoa | atribuir papel | em parte: dois blocos de contagem antes |
| `/cadastro` | os dados da empresa | cadastrar empresa (src/pages/cadastro/EmpresaForm.tsx:98) | em parte: o botão fica ~135 px abaixo da tela em 1366 (B041) |
| `/carteira-lote` | as empresas marcadas | ação em lote | não: "Ação em lote" fica abaixo da tela (B040) |
| `/aprovacoes-follow-up` | texto e destinatário | aprovar (src/pages/AprovacoesFollowUp.tsx:142) | sim; cabem 3 por tela (E105) |
| `/metas` | a meta do mês | acompanhar | não: quatro zeros disputam com a meta (B038) |
| `/admin` | saúde do sistema | abrir a ferramenta (src/pages/AdminDashboard.tsx:287) | não: 5 botões azuis de senha chamam mais atenção (E042, E043, B014) |
| `/admin/role-permissions` | qual papel e qual permissão | ligar a chave (src/pages/RolePermissionsPage.tsx:185) | em parte: a coluna do mesmo papel muda 31 px entre módulos (B110) |
| `/admin/error-logs` | o erro mais recente | filtrar por gravidade (src/pages/admin/ErrorLogs.tsx:98) | não: 2 de 48 erros visíveis e "Limpar Banco" em vermelho (B125) |
| `/rodizio-acoes` | se está ligado | ligar ou desligar (src/components/rodizio-acoes/ChaveGeralRodizioCard.tsx:33) | em parte: situação e botão são dois azuis iguais (B039) |

### Tipo das 159 rotas

painel: 40 · lista/tabela: 40 · configuração: 26 · formulário: 20 · detalhe: 11 · vitrine: 10 · catálogo: 9 · conversa: 3. Frequentes: 27. A lista completa está na seção 6 (Cobertura). "Frequente" é inferido das tarefas acima; `/clientes` e `/contatos/:id/ficha-360` entraram por julgamento, porque são consulta de carteira e de contato, embora não apareçam no passo a passo.

### Reconhecimento técnico

- **Stack.** Vite 6.4.6, React 18.3, TypeScript 5.9 e Tailwind 3.4.19 (`package.json`).
- **Biblioteca de UI.** shadcn/ui sobre Radix (`components.json`, `src/components/ui`), variantes com `class-variance-authority`, movimento com `framer-motion` 12, gráfico com `recharts` 2, ícone com `lucide-react` 0.577 e aviso com `sonner` 1.7.
- **Tokens.** Variáveis CSS em `src/index.css` (170 nomes, claro em `:root` e escuro em `.dark`) e classes em `tailwind.config.ts`.
- **Fontes.** Google Fonts, pedidas em `index.html:24` e de novo em `src/index.css:1`.
- **Rotas.** 159, listadas na seção 6; o registro fica em `src/app/AppRoutes.tsx`.
- **Componentes.** Os compartilhados estão na tabela "Componentes compartilhados" da seção 6. Feitos à mão: 335 controles em HTML cru fora do kit (286 `button`, 24 `table`, 19 `input`, 5 `select`, 1 `textarea`).

### Como produtos maduros resolvem o mesmo problema

Referência de proporção, não de cópia.

| Produto | O que foi lido | O que serve aqui |
|---|---|---|
| Salesforce ([densidade](https://developer.salesforce.com/blogs/2018/08/new-density-settings-for-the-lightning-experience-ui-in-winter-19); medidas do CSS do SLDS 2.264.3) | corpo 13 px, título de página 18 px, controle 32 px, linha de tabela perto de 29 px (cálculo meu) | CRM de uso contínuo pede linha baixa e título discreto |
| IBM Carbon ([tabela](https://carbondesignsystem.com/components/data-table/style/), [escala de texto](https://carbondesignsystem.com/elements/typography/type-sets/)) | linhas de 24, 32, 40, 48 e 64 px, texto 14 px | linha de 40 px como padrão, 32 no modo compacto |
| Zendesk Garden 9.16.1 ([tabela](https://garden.zendesk.com/components/table)) | linhas de 32, 40 e 64 px, texto 14 px, botão 32 e 40 px | mesmas alturas de controle do PADRAO-ALVO |
| Customer.io Pluma ([densidade](https://pluma.customer.io/patterns/density), [texto](https://pluma.customer.io/foundations/tokens/typography)) | corpo 14/20, título 24 px | corpo 14 e título 24, o par escolhido aqui |
| ServiceNow Horizon ([texto](https://horizon.servicenow.com/workspace/foundations/typography/body-copy-and-sizes)) | corpo 16, apoio 12, título 32 px | contraponto: letra maior, menos linhas; não serve para lista densa |


## 3. Inventário e linha de base

Contagem feita por script em `src/`, sem testes. "Usos" = ocorrências no código. "Dentro do padrão" é a linha de base que mede o progresso.

| Dimensão | Dentro do padrão hoje | Fora |
|---|---:|---|
| Tamanho de texto, no código | 79,0% (8.292 de 10.493) | 2.091 usos de 7 a 11 px, 95 de 20 px, 12 de 36 px ou mais e outros avulsos |
| Tamanho de texto, no que se vê | 79,9% dos caracteres das 159 telas | 19,9% com menos de 12 px |
| Peso da letra (400 a 600) | 71,0% (2.542 de 3.579) | 1.020 `font-bold` e 17 `font-black` |
| Título de página em 24 px | 63,5% (101 de 159 telas) | 24 telas sem título visível, 10 com 30 px, 14 com 16 px, 6 com 20, 2 com 18, 1 com 36 e 1 com 72 |
| Cor por token, em classes | 92,6% (16.711 de 18.040) | 1.145 cores cruas, 64 branco/preto, 120 arbitrárias; mais 254 hex e 158 hsl soltos |
| Espaçamento na escala | 87,6% (17.526 de 20.013) | 98,0% se contar 2 e 6 px, que valem dentro de controles pequenos |
| Cantos | 73,8% (2.062 de 2.793) | 33 valores diferentes |
| Sombra | 76,8% (195 de 254) | 36 valores diferentes |
| Camadas (z-index) | 39,7% (46 de 116) | 11 valores numéricos, de 0 a 9999 |
| Ícones em 16 ou 20 px | 55,7% (2.810 de 5.048 entre 10 e 24 px) | 1.446 de 12 px, 559 de 14 px |
| Duração de animação | 46,3% (38 de 82) | 6 durações em classe e 22 em código |
| Largura máxima de página | uma só no alvo | 47 larguras diferentes |
| Data em pt-BR no formato padrão | 16,9% (33 de 195) | 42 formatos |
| Tabela com 8 linhas ou mais em 1366×768 | 5,4% (2 de 37) | nenhuma com cabeçalho fixo |
| Tela sem falha de contraste | 1,3% (2 de 159) | 4.301 textos no escuro e 9.074 no claro |


### Valores distintos e onde se concentram

| Item | Usos | Distintos | Mais usados | Arquivos que mais concentram |
|---|---:|---:|---|---|
| Tamanho de texto | 10.493 | 17 | `text-xs` 4256, `text-sm` 2967, `text-[10px]` 1531, `text-base` 362, `text-[11px]` 346, `text-2xl` 338 | `components/contact-detail/data-tab/CadencePreferencesCard.tsx` (76); `pages/RelatorioContato.tsx` (69); `pages/MarketingHub.tsx` (47) |
| Tamanho de texto em `style` | 152 | 15 | `11` 60, `10` 41, `12` 34, `9` 3, `14` 3, `0.75rem` 2 | `components/analytics/ReportsTab.tsx` (11); `components/nlp/nlp-evolution/NLPEvolutionCharts.tsx` (9); `components/admin/telemetry/TelemetryCharts.tsx` (7) |
| Altura de linha | 171 | 7 | `leading-relaxed` 102, `leading-tight` 35, `leading-none` 17, `leading-snug` 12, `leading-4` 2, `leading-normal` 2 | `components/contact-detail/behavioral-tab/PersonalityFrameworkInsights.tsx` (5); `components/crm/RelationshipKPIsDashboard.tsx` (4); `components/interactions/insights/ThemeExamplesDrawer.tsx` (4) |
| Peso | 3.579 | 5 | `font-medium` 1891, `font-bold` 1020, `font-semibold` 575, `font-normal` 76, `font-black` 17 | `pages/RelatorioContato.tsx` (57); `components/nlp/copywriting/CopywritingAnalyzerTab.tsx` (25); `components/contact-detail/behavioral-tab/PersonalitySubTab.tsx` (23) |
| Espaço entre letras | 278 | 7 | `tracking-wider` 84, `tracking-wide` 67, `tracking-tight` 63, `tracking-widest` 38, `tracking-tighter` 22, `tracking-normal` 3 | `components/contact-detail/SocialIntelligencePanel.tsx` (10); `components/nlp/copywriting/CopywritingAiGeneratorTab.tsx` (6); `components/interactions/insights/SentimentChartTooltip.tsx` (6) |
| Cor crua | 1.145 | 302 | `border-gray-300` 32, `text-green-500` 31, `text-emerald-600` 29, `text-blue-500` 28, `text-indigo-600` 27, `text-emerald-500` 24 | `components/nlp/NeuroCommunicationHub.tsx` (50); `components/contact-detail/UnifiedTimeline.tsx` (49); `components/crm/commercial/components/SocialMatchDetails.tsx` (43) |
| Hex solto | 254 | 112 | `#22c55e` 16, `#3b82f6` 14, `#f59e0b` 14, `#ef4444` 12, `#3B82F6` 6, `#f97316` 6 | `components/celebrations/CelebrationProvider.tsx` (35); `components/celebrations/MiniCelebration.tsx` (27); `hooks/useEasterEggs.ts` (16) |
| hsl/rgba solto | 158 | 74 | `hsl(142, 76%, 36%)` 16, `hsl(0, 84%, 60%)` 12, `hsl(221, 83%, 53%)` 9, `hsl(215, 16%, 47%)` 6, `hsl(45, 93%, 47%)` 6, `hsl(142, 71%, 45%)` 4 | `data/nlpAnalyticsConstants.ts` (20); `components/analytics/RfmExternalDashboard.tsx` (10); `components/admin/telemetry/TelemetryCharts.tsx` (9) |
| Espaçamento | 20.013 | 218 | `gap-2` 2947, `gap-1` 1120, `gap-3` 896, `space-y-2` 847, `p-3` 685, `space-y-4` 675 | `pages/RelatorioContato.tsx` (160); `pages/MarketingHub.tsx` (115); `components/nlp/CopywritingSalesTools.tsx` (107) |
| Canto | 2.793 | 33 | `rounded-lg` 1026, `rounded-full` 493, `rounded` 450, `rounded-md` 422, `rounded-xl` 160, `rounded-sm` 110 | `components/skeletons/EntitySkeletons.tsx` (40); `components/skeletons/PageSpecificSkeletons.tsx` (30); `pages/DesignSystem.tsx` (30) |
| Sombra | 254 | 36 | `shadow-sm` 99, `shadow-md` 62, `shadow-none` 24, `shadow-lg` 10, `shadow-glow` 8, `shadow-soft` 7 | `components/ui/card.tsx` (10); `components/feedback/PageLoadingFallback.tsx` (8); `pages/RelatorioContato.tsx` (6) |
| Borda com largura própria | 219 | 14 | `border-2` 73, `border-0` 41, `border-l-2` 33, `border-l-4` 21, `border-b-2` 19, `border-4` 13 | `pages/RelatorioContato.tsx` (11); `components/automation/ActionConfigForm.tsx` (8); `components/analytics/ApproachRecommendationPanel.tsx` (5) |
| Opacidade | 393 | 15 | `opacity-50` 104, `opacity-100` 75, `opacity-0` 64, `opacity-60` 36, `opacity-70` 31, `opacity-80` 16 | `components/ui/sidebar/sidebar-menu.tsx` (8); `components/ui/calendar.tsx` (6); `components/views/SavedViewsBar.tsx` (6) |
| z-index | 116 | 11 | `z-10` 43, `z-50` 41, `z-20` 7, `z-40` 7, `z-[100]` 5, `z-30` 4 | `components/layout/MobileBottomNav.tsx` (5); `components/pwa/NotificationAndMisc.tsx` (4); `components/layout/AppLayout.tsx` (4) |
| Duração em classe | 82 | 6 | `duration-200` 30, `duration-300` 21, `duration-500` 18, `duration-150` 8, `duration-700` 4, `duration-1000` 1 | `components/layout/AppSidebar.tsx` (4); `components/dashboard/YourDaySection.tsx` (4); `pages/crm/CopywritingEnterprise.tsx` (4) |
| Duração de animação em código (sem os 37 tempos de aviso na tela) | 160 | 22 | `0.4` 26, `0.5` 24, `0.3` 24, `0.2` 24, `2` 13, `0.6` 10 | `components/lux/LuxButton.tsx` (11); `components/interactions/CanaisQuickFilter.tsx` (10); `pages/Ficha360.tsx` (7) |
| Ponto de quebra | 1.622 | 4 | `md` 704, `sm` 523, `lg` 346, `xl` 49 | `pages/Parceiros.tsx` (27); `components/contact-card/ContactCardWithContext.tsx` (25); `pages/EmpresaDetalhe.tsx` (25) |
| Largura máxima | 450 | 47 | `max-w-md` 67, `max-w-xs` 47, `max-w-2xl` 46, `max-w-lg` 42, `max-w-7xl` 24, `max-w-[200px]` 23 | `components/neuromarketing/NeuroEnrichedTriggers.tsx` (9); `pages/MarketingHub.tsx` (7); `components/interactions/InfiniteScrollSentinel.tsx` (6) |
| Altura escrita na tela | 1.454 | 7 | `h-8` 582, `h-7` 341, `h-10` 192, `h-12` 148, `h-9` 139, `h-11` 31 | `components/skeletons/PageSpecificSkeletons.tsx` (31); `components/contact-detail/data-tab/CadencePreferencesCard.tsx` (18); `components/ficha-360/DadosPessoaisCard.tsx` (16) |
| Botão com altura própria | 225 | 6 | `7` 88, `8` 58, `6` 45, `9` 22, `5` 7, `11` 5 | `components/ficha-360/DadosPessoaisCard.tsx` (7); `components/dashboard/StrategicNextStepsCard.tsx` (7); `pages/LandingPages.tsx` (7) |
| Card com padding próprio | 251 | 9 | `p-4` 111, `p-3` 51, `p-6` 41, `p-0` 17, `p-8` 14, `p-5` 12 | `components/skeletons/PageSpecificSkeletons.tsx` (7); `pages/NPS.tsx` (7); `pages/CustomerSuccess.tsx` (6) |
| Largura de janela | 105 | 16 | `max-w-lg` 24, `max-w-2xl` 20, `w-full` 15, `max-w-md` 12, `sm:max-w-md` 10, `max-w-3xl` 7 | `pages/Interacoes.tsx` (3); `pages/LandingPages.tsx` (3); `pages/Documentos.tsx` (2) |
| Tamanho de ícone | 6.008 | 29 | `4` 2333, `3` 1446, `3.5` 559, `5` 477, `6` 154, `8` 144 | `components/skeletons/PageSpecificSkeletons.tsx` (81); `components/skeletons/EntitySkeletons.tsx` (72); `components/ficha-360/DadosPessoaisCard.tsx` (40) |
| Espessura de ícone | 122 | 12 | `2` 67, `1.5` 20, `3` 13, `0.5` 5, `2.5` 4, `1` 4 | `components/ui/empty-state.tsx` (40); `components/interactions/insights/SentimentTrendChart.tsx` (13); `components/analytics/ReportsTab.tsx` (5) |
| `style` inline | 199 | 1 | não se aplica | `components/interactions/insights/SentimentDistributionChart.tsx` (6); `components/ui/swipeable-list-item.tsx` (5); `components/interactions/insights/SentimentTrendChart.tsx` (5) |
| `!important` | 11 | 1 | não se aplica | `index.css` (7); `pages/DocsPage.tsx` (2); `pages/RelatorioContato.tsx` (2) |
| HTML cru no lugar do kit | 335 | 5 | `button` 286, `table` 24, `input` 19, `select` 5, `textarea` 1 | `components/interactions/insights/ObjectionsSpotlight.tsx` (10); `components/search/GlobalSearch.tsx` (9); `components/intelligence/AskTab.tsx` (6) |
| Maiúsculas forçadas | 481 | 1 | `uppercase` 481 | `components/contact-detail/behavioral-tab/PersonalitySubTab.tsx` (16); `components/crm/CadenceRulesConfig.tsx` (13); `components/crm/RelationshipKPIsDashboard.tsx` (12) |
| Formato de data | 195 | 42 | `dd/MM/yyyy` 22, `dd/MM/yy` 20, `dd/MM HH:mm` 18, `yyyy-MM-dd` 18, `dd/MM` 15, `dd/MM/yyyy 'às' HH:mm` 11 | `components/dashboard/ImportantDatesCalendar.tsx` (6); `pages/calendario/CalendarioContent.tsx` (5); `components/interactions/UnifiedCommunicationHistory.tsx` (4) |
| R$ montado à mão | 63 | 3 | `R$ {` 35, `R$ $` 26, `R$$` 2 | `components/team/TeamDashboardPanel.tsx` (4); `components/crm/commercial/PurchaseHistoryElite.tsx` (3); `components/forecasting/QuotaProgressBar.tsx` (3) |
| Emoji como ícone | 424 | 102 | `💡` 27, `🎉` 22, `⚠` 21, `✓` 20, `✅` 18, `🎯` 17 | `components/neuromarketing/PainClaimGainBuilder.tsx` (18); `pages/tarefas/CreateTaskDialog.tsx` (12); `pages/AdminKnowledgeExport.tsx` (10) |

Correção de leitura: a linha "Botão com altura própria" lê uma linha por vez. A contagem por árvore de código, que enxerga etiquetas quebradas em várias linhas, dá 586 botões.

### Fontes, ícones, layout e acessibilidade

- **Fontes.** Três famílias, todas usadas: Inter (texto), Space Grotesk (títulos), JetBrains Mono (código). O Google Fonts é pedido duas vezes, em `index.html:24` e `src/index.css:1`; a segunda ainda traz o peso 300, que ninguém usa (E056). `font-display: swap` presente. Reserva: `system-ui, sans-serif` (`tailwind.config.ts:16`).
- **Ícones.** Uma só biblioteca, `lucide-react` (1.142 imports). O problema é tamanho, não mistura (E062).
- **Alturas vistas em 1366 px.** Botão: 36 px (3.108), 24 (1.070), 28 (844), 40 (559), 32 (480), 44 (440), 23 (436) e mais 28 medidas. Campo: 40 px (604), 28 (79), 32 (36), 36 (3) e 24 (1).
- **Menu lateral** com 256 px. **Janelas** com 16 classes de largura (B025).
- **Componentes repetidos.** Dois `AccessibleChart` com o mesmo nome (`src/components/charts/AccessibleChart.tsx:55` e `src/components/ui/accessible-chart.tsx:35`); dois sistemas de aviso na tela (33 arquivos no antigo, 401 no novo); 9 usos de `LoadingButton` contra 220 botões com giro feito à mão; 11 paginações próprias (E079).
- **Imagens.** 11 `<img>`, todas com texto alternativo.
- **Logo e avatar.** O logo do menu é um quadro de 32 px com ícone de 16 px (`src/components/layout/AppSidebar.tsx:107`). Os avatares do kit têm altura própria em 8 medidas, de 20 a 64 px; 40 e 32 px são as mais usadas.
- **Ícone maior que 1,5 vez o texto ao lado, em 1366 px.** 27 pontos em 4 telas: `/` (11), `/contatos/:id/ficha-360` (7), `/intelligence` (6) e `/contatos/:id` (3).
- **Padding e largura de página.** `container` aparece 96 vezes em 65 arquivos, e 86 contêineres de página têm largura própria (E061).
- **Famílias em classe.** `font-mono` 181, `font-heading` 4, `font-sans` 2, `font-serif` 1. **`tabular-nums`:** 351 usos em 128 arquivos.
- **Curvas de animação.** Em classe: `ease-linear` 4, `ease-out` 4, `ease-in-out` 1. Em `cubic-bezier`: 8 curvas diferentes em 16 trechos. A padrão do Tailwind, `cubic-bezier(0.4, 0, 0.2, 1)`, é a do PADRAO-ALVO.
- **Tokens órfãos.** 39 das 170 variáveis de `src/index.css` não são lidas por nada: famílias `--text-*`, `--tracking-*`, `--z-*`, `--radius-*` e outras (B195). O inverso também existe: `--chart-1` em diante é usada no código e não está definida.
- **Botão só com ícone:** 73 sem nome para leitor de tela (E133).
- **Campos:** 166 sem rótulo ligado e 374 só com texto de exemplo; em boa parte o rótulo existe na tela, só não está ligado ao campo (E132).
- **Cartão ou linha clicável sem teclado:** 12 (E134). **`outline` removido:** 87 usos; parte tem outro contorno no lugar (E050).
- **Título fora de ordem:** 109 telas. **Alvo menor que 24 px:** 172 pontos em 7 telas pelo axe, que desconta os que têm espaço em volta.
- **Movimento reduzido:** respeitado em regra global (`prefers-reduced-motion` em 18 trechos).


### O que o verificador axe encontrou (1366 px, escuro)

| Regra | Pontos | Telas |
|---|---:|---:|
| contraste de texto | 4.301 | 157 |
| botão sem nome | 621 | 66 |
| conteúdo fora de região | 429 | 159 |
| barra de progresso sem nome | 216 | 18 |
| campo sem rótulo | 180 | 15 |
| alvo pequeno | 172 | 7 |
| título fora de ordem | 110 | 109 |
| link sem nome | 70 | 4 |
| tela sem título principal | 24 | 24 |
| atributo ARIA proibido no elemento | 169 | 2 |
| atributo ARIA não permitido no papel | 50 | 2 |
| área de rolagem sem acesso pelo teclado | 31 | 19 |
| cabeçalho de tabela vazio | 21 | 5 |
| link de pular sem destino | 14 | 14 |
| tela sem região principal | 13 | 13 |
| svg com papel de imagem sem nome | 13 | 3 |
| campo ARIA sem nome | 10 | 6 |
| valor de atributo ARIA inválido | 9 | 8 |
| regiões repetidas sem nome próprio | 6 | 6 |
| região principal dentro de outra | 3 | 3 |
| duas regiões principais | 3 | 3 |
| seletor sem nome | 2 | 1 |
| controle dentro de controle | 1 | 1 |


### Contraste dos pares de cor (WCAG)

Calculado por script a partir dos tokens de `src/index.css`. Mínimo 4,5:1 para texto e 3:1 para borda e controle. **Reprovado** em negrito. No tema claro reprovam 61 de 75 pares; no escuro, 19 de 75.

| par | claro | escuro | mínimo |
|---|---:|---:|---:|
| foreground sobre background | 16,99 | 16,85 | 4,50 |
| muted-foreground sobre background | 7,27 | 9,31 | 4,50 |
| primary sobre background | **2,71** | 6,86 | 4,50 |
| secondary sobre background | **2,80** | 6,64 | 4,50 |
| accent sobre background | **2,70** | 10,45 | 4,50 |
| success sobre background | **2,20** | 8,51 | 4,50 |
| warning sobre background | **1,44** | 9,15 | 4,50 |
| destructive sobre background | **2,62** | 5,17 | 4,50 |
| info sobre background | **2,71** | 5,39 | 4,50 |
| celebration sobre background | **1,44** | 12,79 | 4,50 |
| foreground sobre card | 17,85 | 15,17 | 4,50 |
| muted-foreground sobre card | 7,63 | 8,38 | 4,50 |
| primary sobre card | **2,85** | 6,18 | 4,50 |
| secondary sobre card | **2,94** | 5,98 | 4,50 |
| accent sobre card | **2,84** | 9,41 | 4,50 |
| success sobre card | **2,32** | 7,66 | 4,50 |
| warning sobre card | **1,52** | 8,24 | 4,50 |
| destructive sobre card | **2,75** | 4,65 | 4,50 |
| info sobre card | **2,85** | 4,85 | 4,50 |
| celebration sobre card | **1,52** | 11,52 | 4,50 |
| foreground sobre muted | 15,79 | 14,00 | 4,50 |
| muted-foreground sobre muted | 6,75 | 7,74 | 4,50 |
| primary sobre muted | **2,52** | 5,70 | 4,50 |
| secondary sobre muted | **2,60** | 5,52 | 4,50 |
| accent sobre muted | **2,51** | 8,69 | 4,50 |
| success sobre muted | **2,05** | 7,07 | 4,50 |
| warning sobre muted | **1,34** | 7,60 | 4,50 |
| destructive sobre muted | **2,44** | **4,30** | 4,50 |
| info sobre muted | **2,52** | **4,48** | 4,50 |
| celebration sobre muted | **1,34** | 10,63 | 4,50 |
| foreground sobre popover | 17,85 | 15,82 | 4,50 |
| muted-foreground sobre popover | 7,63 | 8,74 | 4,50 |
| primary sobre popover | **2,85** | 6,44 | 4,50 |
| secondary sobre popover | **2,94** | 6,24 | 4,50 |
| accent sobre popover | **2,84** | 9,81 | 4,50 |
| success sobre popover | **2,32** | 7,99 | 4,50 |
| warning sobre popover | **1,52** | 8,59 | 4,50 |
| destructive sobre popover | **2,75** | 4,85 | 4,50 |
| info sobre popover | **2,85** | 5,06 | 4,50 |
| celebration sobre popover | **1,52** | 12,01 | 4,50 |
| primary-foreground sobre primary | **2,85** | **2,85** | 4,50 |
| secondary-foreground sobre secondary | **2,94** | **2,94** | 4,50 |
| accent-foreground sobre accent | **2,84** | **1,87** | 4,50 |
| success-foreground sobre success | **2,32** | **2,30** | 4,50 |
| warning-foreground sobre warning | 10,43 | 8,59 | 4,50 |
| destructive-foreground sobre destructive | **2,75** | **3,78** | 4,50 |
| info-foreground sobre info | **2,85** | **3,63** | 4,50 |
| celebration-foreground sobre celebration | 10,43 | 12,01 | 4,50 |
| primary sobre card + primary/10 | **2,59** | 5,35 | 4,50 |
| primary sobre card + primary/15 | **2,47** | 4,92 | 4,50 |
| success sobre card + success/10 | **2,13** | 6,57 | 4,50 |
| success sobre card + success/15 | **2,04** | 5,97 | 4,50 |
| warning sobre card + warning/10 | **1,45** | 7,01 | 4,50 |
| warning sobre card + warning/15 | **1,42** | 6,34 | 4,50 |
| destructive sobre card + destructive/10 | **2,51** | **4,25** | 4,50 |
| destructive sobre card + destructive/15 | **2,39** | **4,01** | 4,50 |
| info sobre card + info/10 | **2,59** | **4,31** | 4,50 |
| info sobre card + info/15 | **2,47** | **4,02** | 4,50 |
| accent sobre card + accent/10 | **2,58** | 7,83 | 4,50 |
| accent sobre card + accent/15 | **2,45** | 7,00 | 4,50 |
| muted-foreground/70 sobre card | **3,60** | 4,75 | 4,50 |
| muted-foreground/60 sobre card | **2,89** | **3,83** | 4,50 |
| muted-foreground/50 sobre card | **2,35** | **3,06** | 4,50 |
| muted-foreground/40 sobre card | **1,93** | **2,41** | 4,50 |
| sidebar-foreground sobre sidebar-background | 10,34 | 7,40 | 4,50 |
| sidebar-primary sobre sidebar-background | 6,47 | 6,95 | 4,50 |
| sidebar-accent-foreground sobre sidebar-background | 16,65 | 17,07 | 4,50 |
| border sobre background | **1,25** | **1,30** | 3,00 |
| border sobre card | **1,31** | **1,17** | 3,00 |
| input sobre background | **1,25** | **1,17** | 3,00 |
| input sobre card | **1,31** | **1,05** | 3,00 |
| role-owner sobre card + role-owner/10 | **2,29** | 8,01 | 4,50 |
| role-manager sobre card + role-manager/10 | 5,21 | 5,11 | 4,50 |
| role-buyer sobre card + role-buyer/10 | **3,08** | 7,09 | 4,50 |
| role-contact sobre card + role-contact/10 | **3,78** | 4,61 | 4,50 |


### Os 30 maiores textos do sistema

Classe do Tailwind e onde está. `text-7xl` = 72 px, `text-5xl` = 48, `text-4xl` = 36, `text-3xl` = 30. São 50 usos de 30 px ou mais; os 20 que faltam aqui têm todos 30 px. Dezenove são de tela de trabalho e entram na E058: `src/components/contact-detail/MeetingMode.tsx:171`, `src/components/company-detail/CompanyProfileCard.tsx:82`, `src/components/company-detail/CompanyInsightsTab.tsx:126`, `src/components/company-detail/CompanyHealthScoreWidget.tsx:37`, `src/components/lead-scoring/LeadScoreCard.tsx:40`, `src/components/analytics/DISCAnalyticsPanel.tsx:115`, `src/components/analytics/rfm/RFMSubComponents.tsx:212` e `:260`, `src/components/analytics/DataHealthWidget.tsx:93`, `src/pages/admin/ComponentGallery.tsx:36`, `src/pages/admin/ErrorBudget.tsx:45`, `:59` e `:95`, `src/pages/crm/CopywritingEnterprise.tsx:19`, `src/pages/AdminConexoes.tsx:40`, `src/pages/SmsMarketing.tsx:58`, `src/pages/AdminConexoesLogs.tsx:158`, `src/pages/RelatorioContato.tsx:283` e `src/pages/NPS.tsx:63`. O vigésimo, `src/pages/auth/AuthBranding.tsx:62`, é do login (vitrine) e fica.

| # | px | arquivo:linha | onde aparece |
|---|---:|---|---|
| 1 | 72 | `src/pages/NotFound.tsx:22` | `/rota-inexistente` |
| 2 | 48 | `src/components/neuromarketing/NeuroScore.tsx:275` | `/analytics` |
| 3 | 48 | `src/pages/auth/AuthBranding.tsx:73` | `/auth` |
| 4 | 36 | `src/components/crm/copywriting/CopyAnalyzer.tsx:207` | `/crm/copywriting` |
| 5 | 36 | `src/components/neuromarketing/NeuroTrainingMode.tsx:229` | `/analytics` |
| 6 | 36 | `src/components/abm/AccountScoreCard.tsx:28` | `/abm/:id` |
| 7 | 36 | `src/components/customer-success/NPSDistributionChart.tsx:32` | `/customer-success`, `/customer-success/account/:id` |
| 8 | 36 | `src/components/onboarding/steps/WelcomeStep.tsx:44` | `/onboarding` |
| 9 | 36 | `src/components/deal-rooms/RoomHealthCard.tsx:24` | `/deal-rooms/:id` |
| 10 | 36 | `src/components/contact-detail/behavioral-tab/PersonalityExecutiveSummary.tsx:35` | `/contatos/:id` |
| 11 | 36 | `src/components/contact-detail/behavioral-tab/PersonalityExecutiveSummary.tsx:54` | `/contatos/:id` |
| 12 | 36 | `src/components/carnegie/CarnegieScorePanel.tsx:99` | `/insights` |
| 13 | 36 | `src/components/analytics/churn/ChurnSingleAccountView.tsx:31` | `/analytics` |
| 14 | 30 | `src/components/celebrations/CelebrationProvider.tsx:221` | `/calendario` |
| 15 | 30 | `src/components/celebrations/CelebrationProvider.tsx:234` | `/calendario` |
| 16 | 30 | `src/components/ficha-360/ScoreProntidaoCard.tsx:54` | `/contatos/:id/ficha-360` |
| 17 | 30 | `src/components/ui/company-health-score.tsx:204` | `/empresas/:id` |
| 18 | 30 | `src/components/crm/marketing/components/MarketingStats.tsx:49` | `/marketing` |
| 19 | 30 | `src/components/ask-crm/AskCrmChat.tsx:34` | `/design-system`, `/empresas`, `/empresas/lixeira` e mais 14 |
| 20 | 30 | `src/components/disc/DISCTrainingMode.tsx:58` | `/analytics` |
| 21 | 30 | `src/components/disc/DISCTrainingMode.tsx:59` | `/analytics` |
| 22 | 30 | `src/components/territory-optimization/TerritoryHealthBanner.tsx:54` | `/territory-optimization` |
| 23 | 30 | `src/components/pwa/NotificationAndMisc.tsx:206` | `/design-system`, `/empresas`, `/empresas/lixeira` e mais 14 |
| 24 | 30 | `src/components/pipeline/DealRiskDrawer.tsx:53` | `/pipeline` |
| 25 | 30 | `src/components/intelligence/WhyScoreDrawer.tsx:270` | `/contatos/:id/ficha-360`, `/pipeline` |
| 26 | 30 | `src/components/neuromarketing/NeuroDecisionPath.tsx:103` | `/analytics` |
| 27 | 30 | `src/components/nlp/copywriting/CopywritingAnalyzerTab.tsx:305` | `/nlp-analytics`, `/analytics` |
| 28 | 30 | `src/components/customer-success/HealthScoreGauge.tsx:7` | `/customer-success/account/:id` |
| 29 | 30 | `src/components/onboarding/steps/CompletionStep.tsx:82` | `/onboarding` |
| 30 | 30 | `src/components/reports/widgets/WidgetShell.tsx:55` | `/report-builder` |

### Título, corpo e primeira dobra por rota (1366×768, cenário cheio)

Título = maior `h1` visível. Corpo = tamanho com mais caracteres na tela. "—" em tabela = a tela não tem tabela. Meta: título 24 px, corpo 14 px, razão até 1,75, 8 linhas visíveis.

| rota | título px | corpo px | razão | 1ª linha da tabela (y) | altura da linha | linhas visíveis | altura da página |
|---|---:|---:|---:|---:|---:|---:|---:|
| `/auth` | 30 | 14 | 2,14 | — | — | — | 768 |
| `/survey/:token` | sem título | 14 | — | — | — | — | 768 |
| `/lp/:slug` | sem título | 12 | — | — | — | — | 944 |
| `/f/:slug` | sem título | 14 | — | — | — | — | 883 |
| `/lm/:slug` | sem título | 14 | — | — | — | — | 768 |
| `/dr/:token` | 24 | 14 | 1,71 | — | — | — | 1827 |
| `/signature/:token` | sem título | 16 | — | 359 | 26 | 3 | 916 |
| `/status` | 24 | 12 | 2,00 | — | — | — | 810 |
| `/design-system` | 30 | 12 | 2,50 | — | — | — | 2636 |
| `/reset-password` | sem título | 14 | — | — | — | — | 768 |
| `/sso/callback` | 30 | 14 | 2,14 | — | — | — | 768 |
| `/onboarding` | 36 | 14 | 2,57 | — | — | — | 821 |
| `/empresas` | 16 | 10 | 1,60 | — | — | — | 5865 |
| `/empresas/lixeira` | 24 | 14 | 1,71 | 233 | 69 | 7 | 1187 |
| `/empresas/:id` | 24 | 12 | 2,00 | — | — | — | 8095 |
| `/empresas/:companyId/analytics` | sem título | 12 | — | — | — | — | 2611 |
| `/contatos` | 16 | 12 | 1,33 | — | — | — | 6947 |
| `/contatos/:id` | 24 | 12 | 2,00 | — | — | — | 18863 |
| `/contatos/:id/ficha-360` | 24 | 12 | 2,00 | — | — | — | 9544 |
| `/interacoes` | 16 | 12 | 1,33 | — | — | — | 10588 |
| `/insights` | 16 | 14 | 1,14 | — | — | — | 8253 |
| `/nlp-analytics` | 16 | 14 | 1,14 | — | — | — | 1817 |
| `/analytics` | 16 | 11 | 1,45 | — | — | — | 1073 |
| `/inteligencia-ramos` | 24 | 14 | 1,71 | 495 | 69 | 3 | 969 |
| `/funil-vendas` | 24 | 14 | 1,71 | 1009 | 73 | 0 | 3332 |
| `/configuracoes` | 16 | 14 | 1,14 | — | — | — | 896 |
| `/calendario` | 16 | 12 | 1,33 | — | — | — | 1125 |
| `/network` | 16 | 12 | 1,33 | — | — | — | 1258 |
| `/relatorio/:id` | 30 | 11 | 2,73 | 7739 | 41 | 0 | 11482 |
| `/embed/dashboard/:id` | 18 | 12 | 1,50 | — | — | — | 821 |
| `/cadastro` | 24 | 14 | 1,71 | — | — | — | 1073 |
| `/whatsapp/importar` | 24 | 14 | 1,71 | — | — | — | 997 |
| `/historico` | 24 | 14 | 1,71 | — | — | — | 1015 |
| `/perfis-comportamentais` | 24 | 12 | 2,00 | — | — | — | 921 |
| `/notificacoes/configuracoes` | 24 | 11 | 2,18 | — | — | — | 3514 |
| `/intelligence/relacionamento/auditoria` | 24 | 10 | 2,40 | 1893 | 47 | 0 | 2183 |
| `/biblioteca-relatorios` | 24 | 12 | 2,00 | — | — | — | 2561 |
| `/novidades-produtos` | 24 | 14 | 1,71 | 374 | 55 | 7 | 2408 |
| `/tarefas-vendas` | 24 | 14 | 1,71 | — | — | — | 3887 |
| `/meu-dia` | 24 | 14 | 1,71 | — | — | — | 3791 |
| `/oportunidades` | 24 | 14 | 1,71 | — | — | — | 8291 |
| `/cadencias-automacoes` | 24 | 12 | 2,00 | — | — | — | 9568 |
| `/modelos-webhooks` | 24 | 14 | 1,71 | — | — | — | 7625 |
| `/relatorios-agendados` | sem título | 12 | — | — | — | — | 5291 |
| `/central-notificacoes` | 24 | 14 | 1,71 | — | — | — | 5323 |
| `/carteira-lote` | 24 | 14 | 1,71 | — | — | — | 1281 |
| `/qualidade-cadastro` | 24 | 14 | 1,71 | — | — | — | 3277 |
| `/avaliacao-parceiros` | 24 | 14 | 1,71 | 525 | 153 | 1 | 3787 |
| `/territorios` | 20 | 12 | 1,67 | — | — | — | 1157 |
| `/aprovacoes-follow-up` | 20 | 14 | 1,43 | — | — | — | 9625 |
| `/territory-optimization` | 24 | 14 | 1,71 | 1613 | 59 | 0 | 2479 |
| `/leads` | 20 | 11 | 1,82 | — | — | — | 4752 |
| `/lead-scoring` | 24 | 14 | 1,71 | 496 | 55 | 4 | 4742 |
| `/lead-scoring/config` | 24 | 10 | 2,40 | — | — | — | 4881 |
| `/lead-scoring/automations` | 24 | 12 | 2,00 | — | — | — | 4527 |
| `/enrichment` | 24 | 10 | 2,40 | — | — | — | 5149 |
| `/win-loss` | 24 | 14 | 1,71 | 479 | 77 | 3 | 4325 |
| `/win-loss/setup` | 20 | 12 | 1,67 | — | — | — | 1051 |
| `/forecasting` | 24 | 14 | 1,71 | — | — | — | 2265 |
| `/forecasting/setup` | 24 | 14 | 1,71 | — | — | — | 1259 |
| `/revops` | 24 | 14 | 1,71 | — | — | — | 821 |
| `/customer-success` | 24 | 16 | 1,50 | — | — | — | 1817 |
| `/customer-success/account/:id` | 24 | 12 | 2,00 | — | — | — | 1031 |
| `/deal-rooms` | 24 | 12 | 2,00 | — | — | — | 1627 |
| `/deal-rooms/:id` | 24 | 14 | 1,71 | — | — | — | 955 |
| `/playbooks` | 24 | 14 | 1,71 | — | — | — | 2233 |
| `/playbooks/new` | sem título | 14 | — | — | — | — | 1449 |
| `/playbooks/battle-cards/new` | sem título | 14 | — | — | — | — | 1983 |
| `/playbooks/battle-cards/:id/edit` | sem título | 14 | — | — | — | — | 2147 |
| `/playbooks/battle-cards/:id` | 24 | 12 | 2,00 | — | — | — | 1461 |
| `/playbooks/:id/edit` | sem título | 14 | — | — | — | — | 2905 |
| `/playbooks/:id` | 24 | 14 | 1,71 | — | — | — | 1828 |
| `/tarefas` | 24 | 12 | 2,00 | — | — | — | 1784 |
| `/minha-carteira` | 24 | 14 | 1,71 | 1363 | 69 | 0 | 4713 |
| `/fila-ic` | 24 | 12 | 2,00 | — | — | — | 1331 |
| `/comissoes` | 24 | 14 | 1,71 | 489 | 55 | 5 | 5196 |
| `/sms-marketing` | 30 | 12 | 2,50 | — | — | — | 4359 |
| `/marketing` | 24 | 14 | 1,71 | — | — | — | 1837 |
| `/marketing/forms/:id` | sem título | 10 | — | — | — | — | 2056 |
| `/marketing/lead-magnets/:id` | sem título | 12 | — | — | — | — | 852 |
| `/crm/copywriting` | 30 | 14 | 2,14 | — | — | — | 1430 |
| `/deduplicacao` | 24 | 12 | 2,00 | — | — | — | 955 |
| `/erp` | 24 | 14 | 1,71 | 547 | 59 | 3 | 3530 |
| `/seguranca` | 24 | 14 | 1,71 | — | — | — | 1262 |
| `/rodizio` | 24 | 12 | 2,00 | — | — | — | 2807 |
| `/admin` | 24 | 12 | 2,00 | — | — | — | 3140 |
| `/admin/roles` | 24 | 12 | 2,00 | — | — | — | 4431 |
| `/admin/permissions` | 24 | 12 | 2,00 | — | — | — | 3185 |
| `/admin/role-permissions` | 24 | 12 | 2,00 | 258 | 43 | 8 | 2785 |
| `/admin/seguranca` | 24 | 14 | 1,71 | — | — | — | 1975 |
| `/admin/schema-drift` | 24 | 14 | 1,71 | — | — | — | 1193 |
| `/admin/carteira` | 24 | 14 | 1,71 | — | — | — | 5317 |
| `/admin/sistema` | 24 | 14 | 1,71 | — | — | — | 5588 |
| `/admin/console-dados` | 24 | 14 | 1,71 | — | — | — | 821 |
| `/recalculos` | 24 | 14 | 1,71 | — | — | — | 1507 |
| `/exportacoes` | 24 | 14 | 1,71 | — | — | — | 3993 |
| `/agenda-documentos` | 24 | 12 | 2,00 | — | — | — | 3811 |
| `/parceiros-rotinas` | 24 | 14 | 1,71 | 322 | 69 | 6 | 2446 |
| `/rodizio-acoes` | 24 | 12 | 2,00 | — | — | — | 1343 |
| `/admin/catalogo-rpc` | 24 | 12 | 2,00 | — | — | — | 2659 |
| `/admin/barramento` | 24 | 12 | 2,00 | 2867 | 93 | 0 | 5234 |
| `/admin/email-diagnostics` | 24 | 14 | 1,71 | 882 | 37 | 0 | 1478 |
| `/admin/voice-diagnostics` | 24 | 12 | 2,00 | — | — | — | 949 |
| `/admin/lux-config` | 24 | 14 | 1,71 | — | — | — | 1306 |
| `/admin/secrets-management` | 24 | 12 | 2,00 | — | — | — | 936 |
| `/admin/conexoes` | 30 | 12 | 2,50 | — | — | — | 3600 |
| `/admin/conexoes/logs` | 30 | 12 | 2,50 | — | — | — | 2142 |
| `/admin/audit-trail` | 24 | 12 | 2,00 | — | — | — | 31316 |
| `/admin/knowledge-export` | 24 | 12 | 2,00 | — | — | — | 4656 |
| `/admin/error-logs` | 24 | 10 | 2,40 | — | — | — | 825 |
| `/admin/docs` | 24 | 14 | 1,71 | — | — | — | 3779 |
| `/admin/feature-flags` | 24 | 14 | 1,71 | — | — | — | 1365 |
| `/admin/error-budget` | 30 | 12 | 2,50 | 2305 | 39 | 0 | 6112 |
| `/admin/insight-feedback` | 24 | 14 | 1,71 | 923 | 59 | 0 | 1878 |
| `/admin/behavioral-regen-audit` | 24 | 12 | 2,00 | 2164 | 73 | 0 | 5870 |
| `/` | sem título | 12 | — | — | — | — | 9057 |
| `/grupos-economicos` | 24 | 12 | 2,00 | 531 | 121 | 1 | 3758 |
| `/inbox` | 16 | 12 | 1,33 | — | — | — | 867 |
| `/pipeline` | 24 | 14 | 1,71 | — | — | — | 1898 |
| `/notificacoes` | 16 | 14 | 1,14 | — | — | — | 11058 |
| `/intelligence` | 18 | 10 | 1,80 | — | — | — | 1533 |
| `/intelligence/auditoria` | 16 | 10 | 1,60 | — | — | — | 16897 |
| `/automacoes` | 16 | 14 | 1,14 | — | — | — | 8697 |
| `/sequencias` | 24 | 12 | 2,00 | — | — | — | 6133 |
| `/mapa-empresas` | 16 | 10 | 1,60 | — | — | — | 911 |
| `/metas` | 24 | 14 | 1,71 | — | — | — | 1324 |
| `/performance` | 24 | 12 | 2,00 | — | — | — | 3007 |
| `/abm` | 24 | 14 | 1,71 | 496 | 69 | 3 | 2303 |
| `/abm/campanhas` | 24 | 12 | 2,00 | — | — | — | 1144 |
| `/abm/:id` | 20 | 14 | 1,43 | — | — | — | 1407 |
| `/intent` | 24 | 12 | 2,00 | 551 | 55 | 3 | 3341 |
| `/intent/setup` | 24 | 12 | 2,00 | — | — | — | 6813 |
| `/conversation-intelligence` | 24 | 10 | 2,40 | 498 | 89 | 2 | 5881 |
| `/conversation-intelligence/setup` | 24 | 14 | 1,71 | — | — | — | 3671 |
| `/bi` | sem título | 14 | — | — | — | — | 909 |
| `/suporte` | sem título | 10 | — | — | — | — | 4170 |
| `/report-builder` | sem título | 12 | — | — | — | — | 909 |
| `/relatorios-customizaveis` | sem título | 12 | — | — | — | — | 1319 |
| `/assistente` | sem título | 12 | — | — | — | — | 2679 |
| `/nps` | sem título | 11 | — | — | — | — | 4831 |
| `/campanhas` | 24 | 10 | 2,40 | — | — | — | 3829 |
| `/knowledge-base` | sem título | 14 | — | — | — | — | 5403 |
| `/nurturing` | sem título | 10 | — | 8415 | 77 | 0 | 11843 |
| `/landing-pages` | 24 | 10 | 2,40 | — | — | — | 3585 |
| `/documentos` | sem título | 12 | — | — | — | — | 5391 |
| `/admin/telemetria` | 24 | 12 | 2,00 | 1512 | 51 | 0 | 4255 |
| `/admin/readiness` | 24 | 14 | 1,71 | 717 | 55 | 0 | 3067 |
| `/parceiros` | 24 | 14 | 1,71 | 593 | 53 | 3 | 10435 |
| `/carteira` | 24 | 14 | 1,71 | 551 | 133 | 1 | 13416 |
| `/admin/automacoes` | 24 | 14 | 1,71 | 551 | 113 | 2 | 9130 |
| `/admin/ia` | 24 | 14 | 1,71 | 565 | 73 | 2 | 1965 |
| `/admin/workspaces` | 24 | 14 | 1,71 | 513 | 139 | 1 | 4166 |
| `/admin/qualidade-cadastral` | 24 | 14 | 1,71 | 641 | 69 | 1 | 1643 |
| `/eventos` | 24 | 14 | 1,71 | 531 | 93 | 2 | 3034 |
| `/clientes` | 24 | 14 | 1,71 | 609 | 85 | 1 | 3048 |
| `/admin/field-mapping` | 20 | 12 | 1,67 | 296 | 39 | 12 | 1341 |
| `/admin/observabilidade` | 24 | 12 | 2,00 | — | — | — | 1333 |
| `/admin/component-gallery` | 30 | 14 | 2,14 | — | — | — | 821 |
| `/rota-inexistente` | 72 | 16 | 4,50 | — | — | — | 768 |

## 4. Espaços vazios e quebras por tela e largura

Resumo por largura, medido por script nas 159 telas. "Quebra" = rolagem lateral acima de 4 px, texto saindo da caixa, botão quebrado ou cartões de altura desigual na mesma fileira.

| Largura e dado | Telas com quebra | Rolagem lateral | Texto fora da caixa | Fileira desigual | Texto cortado sem dica |
|---|---:|---:|---:|---:|---:|
| 375 px, como está hoje | 146 | 146 | 88 | 0 | 29 |
| 375 px, só com a E001 feita | 56 | 52 | 13 | 0 | 43 |
| 375 px, idem, dado extremo | 63 | 58 | 18 | 0 | 53 |
| 1366 px, dado normal | 23 | 2 | 11 | 13 | 25 |
| 1366 px, dado extremo | 37 | 5 | 23 | 15 | 42 |
| 1920 px, dado normal | 13 | 1 | 2 | 13 | 17 |

O script conta só o que dá para medir; sobreposição, vazio e hierarquia vieram da leitura das imagens e estão na tabela abaixo.

Defeitos que valem para todas as telas internas e não se repetem linha a linha: cabeçalho ao lado do conteúdo no celular (E001); faixa morta de 44 px à direita e número do sino cortado (E002); 40 px de borda interna nos cards (E064); até 8 flutuantes empilhados no canto (E006); contraste (E045, E046); letra abaixo de 12 px (E055).

"Dado extremo" = nome de 80 letras, valor de 9 dígitos e listas com centenas de itens. "Vazio" = nenhuma linha. Notas de 0 a 10 dadas por tela; a média é 4,9.


| rota | 375 px (casca corrigida) | 1366 px | 1920 px | conteúdo extremo / vazio | o que salta primeiro × o que importa | nota |
|---|---|---|---|---|---|---:|
| `/auth` | olho da senha a 40 px da borda (src/pages/Auth.tsx:186) (B184) | claro: 683 px de painel com letra branca em fundo claro (src/pages/auth/AuthBranding.tsx:20) (E027) | texto encostado à esquerda, ~430 px vazios até o formulário (B200) | não se aplica | slogan de 48 px × formulário de entrada | 5 |
| `/survey/:token` | 0 a 10: botões de 44 px a cada 25 px, 19 px sobrepostos (src/pages/PublicSurvey.tsx:135) (E028) | botões de 94 px com número de 14 px | igual a 1366 | link inválido: card completo, ok | quadrados vazios × o número da nota | 5 |
| `/lp/:slug` | 257 px do conteúdo cortados à direita (src/lib/emailBuilderRenderer.ts:28) (E029) | quadro fixo de 500 px corta conteúdo de 863 px; botão em y=855; oferta 640 × formulário 448 px (B058) | igual a 1366 | inexistente: card, ok; falha: frase solta | título repetido × botão "Quero saber mais" | 3 |
| `/f/:slug` | caixa de aceite abaixo do texto (src/components/marketing/PublicFormRenderer.tsx:55) (B055) | idem; botão abaixo da dobra (página de 883 px) | ok | inexistente: frase de 14 px sozinha na tela (B056) | título × preencher, ok | 6 |
| `/lm/:slug` | botão a 12 px do último campo | capa recuada 16 px dentro do card (src/pages/PublicLeadMagnet.tsx:83) (B199) | ok | inexistente: frase solta (B056) | capa × botão de baixar | 6 |
| `/dr/:token` | pergunta em 3 linhas ao lado de campo de 145 px (src/pages/PublicDealRoom.tsx:80) (B057); plano em y=564 | primeiro item do plano em y=530; texto com linhas de 1.150 px | linhas ainda mais longas | extremo: página de 16.653 px, nomes de arquivo cortados sem dica; expirado: frase solta | "Como prefere ser identificado" × plano de ação | 5 |
| `/signature/:token` | extremo: página com 746 px de largura (src/pages/PublicSignaturePage.tsx:138) (E030) | contrato sem forma: títulos de 16 px, células sem recuo (tailwind.config.ts:152) (B005); "Aceitar" em y=803 | idem | inválido: card, ok | massa de texto × valores e botão de aceite | 4 |
| `/status` | ícones de 7 a 8 px, nomes em 3 linhas, linhas de 126 px (src/pages/StatusPage.tsx:116) (B054) | linhas de ~79 px para um texto; "Degradado" azul como "Operacional" | idem | não se aplica | tudo azul × serviço com problema | 6 |
| `/design-system` | coberto por E149 | coberto por E149 | coberto por E149 | não se aplica | sem defeito próprio adicional | 5 |
| `/reset-password` | olho a 46 px da borda e por cima do texto (src/pages/ResetPassword.tsx:112) (B184) | título de 16 px sob cadeado de 40 px (src/pages/ResetPassword.tsx:87) (B201) | idem | não se aplica | cadeado × título | 6 |
| `/sso/callback` | ok | ok | ok | só carregamento e redirecionamento; capturada já na tela de entrada (src/pages/SSOCallbackPage.tsx:19) | não se aplica | 8 |
| `/onboarding` | botão "Começar" em y=1.133 (src/components/onboarding/steps/WelcomeStep.tsx:57) (B053) | textos dos 3 cards em y=476, 500 e 452; passos inativos com contraste 2,09 a 2,64 | conteúdo de 672 px centrado, ok | não se aplica | ícone e título × botão de começar | 5 |
| `/empresas` | rola 299 px (`src/pages/empresas/EmpresasContent.tsx:136`); primeiro card em y=1345 | rola 35 px, "Fornecedores" cortado (`src/components/companies/CompaniesStatsBar.tsx:37`); botões 8 px sob o cabeçalho; primeiro card em y=920 | indicadores cabem; botões cobertos; 3 botões espalhados pela largura | extremo: números cabem, mesma rolagem / vazio: orientação em y=955, fora da primeira dobra | dois resumos (E087) × a lista de empresas | 4 |
| `/empresas/lixeira` | tabela de 632 px em 309; "Restaurar" em x=515 (src/pages/EmpresasLixeira.tsx:50) (B183) | prazo sem destaque; CNPJ em 2 linhas com nome longo (B051) | ok | vazio: card de 80 px e ~565 px sem nada (src/pages/EmpresasLixeira.tsx:34) | nome × prazo que está acabando | 5 |
| `/empresas/:id` | não rola; 358 px da faixa de botões ficam cortados à esquerda, "Lux" e "Analytics" inacessíveis (E090, `src/pages/EmpresaDetalhe.tsx:249`) | 3 abas fora à esquerda (`src/components/ui/tabs.tsx:15`); filtros sobrepostos, +63 px (`src/components/company-detail/timeline/UnifiedTimelineSection.tsx:88`); "Tornar principal" +7 px | 1 aba fora 74 px; data +16 px; colunas 3346 × 7612 px | extremo: página de 52043 px, nome em 6 linhas / vazio: "não encontrada" com botão, ok | faixa azul de 224 px (E090) × nome, contatos e última compra | 3 |
| `/empresas/:companyId/analytics` | título do canal em 2 linhas | sem nome da empresa (src/pages/CompanyProfileAnalytics.tsx:58) (B050); contagem 1,39:1; página de 2.611 px | ~160 px vazios no card de interesses | vazio: ok | etiquetas azuis × canal recomendado | 4 |
| `/contatos` | rola 91 px (`src/pages/contatos/ContatosContent.tsx:192`); primeiro card em y=1150 | "Views" 8 px sob o cabeçalho (`src/pages/Contatos.tsx:306`); primeiro card em y=1145; card de 335 px com 17 a 69 px de sobra | mesmo botão coberto; 3 colunas ok | extremo: nomes cortados com "…" / vazio: orientação em y=720 | duplicados (403 px, já em E086) e etiquetas claras × a lista de pessoas | 4 |
| `/contatos/:id` | rola 573 px (`src/components/navigation/PageHeader.tsx:133`); aba "Resumo" a -348 px, fora do alcance (`src/components/ui/tabs.tsx:15`) | fileira de 14672 px com coluna vazia (`src/pages/ContatoDetalhe.tsx:325`); rótulos DISC +22 a +43 px (`src/components/contact-detail/ContactIntelligenceWidget.tsx:118`) | DISC +9 px; dica "Modo Reunião" perto da borda | extremo: página de 31273 px, nome em 9 linhas no celular / vazio: "não encontrado" com volta, ok | Lux em degradê e "Concluir" verde disputam × próxima ação e telefone (E089) | 2 |
| `/contatos/:id/ficha-360` | rola 308 px (`src/pages/Ficha360.tsx:518` e `src/components/ui/accessible-chart.tsx:35`) | colunas 7608 × 2656 px (`Ficha360.tsx:518`); nome em y=331, depois do teste | colunas 7608 × 2486 px | extremo: igual / vazio: próxima ação com 145 px de conteúdo em 507 | "Modo de testes" (146 px) × nome e prontidão | 4 |
| `/interacoes` | card de 215 px, texto com 149 px (`src/pages/interacoes/InteracoesContent.tsx:651`); primeira conversa em y=1917 | mapa vazio de 440 px (E094); 554 px entre busca e primeira conversa (`InteracoesContent.tsx:550`); total repetido 6 vezes | igual, com mais área vazia no mapa | extremo: ok / vazio: mapa compacto, filtros antes da orientação | mapa de atividade × a primeira conversa | 4 |
| `/insights` | conteúdo de 786 px em 375 (src/pages/Insights.tsx:173) (E031) | busca com 54 px e 4 filtros escondidos (src/pages/insights/InsightsContent.tsx:68) (E031); 2 insights visíveis de 48 (B045) | busca com 193 px | vazio: texto sem botão | três blocos azuis × o insight | 3 |
| `/nlp-analytics` | ok fora o já registrado (abas, E044) | quadro "Dados indisponíveis" de ~190 px no topo e ~900 px vazios à direita (src/pages/NLPAnalytics.tsx:137) (B046) | mesmo vazio de ~900 px | vazio: 9 avisos iguais sem botão | aviso sem dados × análise | 4 |
| `/analytics` | 11 abas de 28 px com nomes sobrepostos (src/pages/Analytics.tsx:219) (E107) | período em y=1.078 (src/pages/Analytics.tsx:157) (E107) | mesma ordem | hoje não sai do carregamento (fora de escopo); vista com a consulta consertada só no navegador | blocos de apoio × indicadores do período | 3 |
| `/inteligencia-ramos` | ranking começa em y=1.066 (src/pages/InteligenciaRamos.tsx:169) (B049) | textos de indicador com 120 px, legendas cortadas (src/pages/InteligenciaRamos.tsx:183) (E020) | ok | extremo: "R$ 987.5…"; vazio: "com essa busca" sem busca | indicadores × ranking | 5 |
| `/funil-vendas` | 200 px de rolagem lateral, 4 cards cortados (src/pages/FunilVendas.tsx:248) (E032) | "R$ 4.079.…" no pipeline (src/pages/FunilVendas.tsx:86) (E020); % de conversão escondida (E032); buracos de ~220 px (B048) | tabelas cabem; buracos continuam | extremo: 213 px de rolagem lateral | gráfico de estágios × onde o funil vaza | 3 |
| `/configuracoes` | e-mail 41 px além da área útil (src/pages/Configuracoes.tsx:187) (B008); 5 linhas de abas, 210 px | 2 abas soltas centradas; moldura quadrada na foto (src/components/ui/optimized-avatar.tsx:105) (B052) | campo Nome com ~730 px | nome longo sai do card | moldura torta da foto × dados do perfil | 5 |
| `/calendario` | títulos ilegíveis em célula de ~40 px; "+1 mais" passa 8 px; mês em 2 linhas (`src/pages/calendario/CalendarioContent.tsx:81`) | semana de hoje em y=780, fora da tela; "+1 mais" cortado em 8 dias (`src/pages/calendario/CalendarioContent.tsx:86`) | cabe inteiro; 28 títulos truncados sem dica | ícones do painel encolhem para ~3 px (`src/pages/calendario/CalendarioContent.tsx:122`) / vazio já em E123 | contadores × dia de hoje | 5 |
| `/network` | rótulos 17 a 27 px além da coluna (src/components/network/NetworkVisualization.tsx:170) (E033); mapa de 800 px em 375 | desenho de 800 px em quadro de 936 (src/components/network/NetworkVisualization.tsx:40) (E033); nomes empilhados (E033) | 690 px vazios à direita | extremo: 601 nós cobertos por tarjas; vazio: um círculo de ~200 px sem texto (B047) | tarjas brancas × ligações | 2 |
| `/relatorio/:id` | e-mail +30; "Dominância (D)" +44; 3 botões empilhados (~180) (`RelatorioContato.tsx:434`, versão anterior à #1101) | registro de conformidade com ~5.500; análise em y=7.739 (`RelatorioContato.tsx:524`, versão anterior à #1101) | coluna central de ~830: ok | e-mail +296 em 375 e +36 em 1366 / "Contato não encontrado" sem volta (`src/pages/RelatorioContato.tsx:240`) | registro × análise do contato | 3 |
| `/embed/dashboard/:id` | 4 cards de 118 px, gráfico em y=600 (src/pages/EmbedDashboard.tsx:69) (B060) | ok; faixa técnica no fim (B059) | barras de ~1.800 px | extremo: "987654" sem ponto; vazio: pipeline some sem aviso | indicadores × pipeline, ok | 6 |
| `/cadastro` | "Pendências" a ~5 px da borda da barra, ícones somem (`src/pages/Cadastro.tsx:31`) | "Importar do WhatsApp" cai para a 2ª linha (~52 px); "Cadastrar empresa" ~135 px abaixo da tela (`src/pages/Cadastro.tsx:18`) | sobra ~410 e ~464 px dos lados; UF com ~350 px (`src/pages/cadastro/EmpresaForm.tsx:90`) | ok / ok | abas × formulário: ok | 7 |
| `/whatsapp/importar` | ok fora o já registrado | 3 campos com texto cortado, botão em y=799, histórico vazio de 712 px (src/pages/WhatsAppImport.tsx:101) (B044) | histórico vazio ainda maior | vazio: uma linha de texto | aba "Texto" azul × botão Importar | 5 |
| `/historico` | lista só depois de cerca de 1.000 px de filtros | filtros de cerca de 280 px, alturas [70,70,70,40], 2 a 3 conversas visíveis, rolagem dentro de rolagem (src/pages/Historico.tsx:197) | mesmas alturas desiguais | extremo: título passa 44 px e a data some (src/components/ui/scroll-area.tsx:11); vazio: 253 px livres, só texto | filtros × conversas | 5 |
| `/perfis-comportamentais` | 7 empresas cortadas sem dica | 2 perfis inteiros; filtro de cerca de 195 px; borda da grade 9 px desalinhada (src/pages/PerfisComportamentais.tsx:214) | ok, mesma dica de busca cortada | extremo: −44 px e 331 textos cortados a 375; vazio: 312 px livres | filtros × perfil da pessoa | 5 |
| `/notificacoes/configuracoes` | 4.180 px; "Push (browser)" em 2 linhas | 3.514 px em coluna única (src/pages/NotificacoesConfig.tsx:71) | 480 px livres de cada lado | igual em todos os cenários; chave desligada some no escuro (src/components/ui/switch.tsx:12) | pilha de cartões × o ajuste procurado | 5 |
| `/intelligence/relacionamento/auditoria` | tabela em y=2.679 | checklist com cerca de 1.650 px para 130 px de conteúdo (src/pages/CRMRelationshipAuditPage.tsx:92) | tabela em y=1.713 | extremo: 3.804 px; vazio: aviso em verde; claro: texto 1,15:1 (linha 127) | coluna vazia × total de divergências, que não aparece | 3 |
| `/biblioteca-relatorios` | 5 linhas de abas, página de 6.746 px | relatório clicado abre em y=2.579, fora da tela (src/pages/BibliotecaRelatorios.tsx:75) | 2 linhas de abas | ok | grade de cartões × relatório aberto | 4 |
| `/novidades-produtos` | 3 produtos visíveis, 1º em y=515; SKU quebra | 2 cartões de cerca de 505×105 px para dois números (src/pages/NovidadesProdutos.tsx:43); 7 linhas | 12 linhas | extremo: linha de 73 px (213 a 375); vazio: 384 px livres | números e selo de origem × produto | 6 |
| `/tarefas-vendas` | abas passam 185 (`src/pages/TarefasVendas.tsx:16`) | formulário de ~498, lista em y≈711, nenhuma tarefa visível (`src/components/vendas/SalesTasksPanel.tsx:51`) | campo Título com mais de 1.400 | lista longa / frase sem ação, com o formulário na mesma tela | formulário × tarefas de hoje | 4 |
| `/meu-dia` | abas passam 175 px, "Notificações" cortada (`src/pages/MeuDia.tsx:16`) | lista só em y≈744 (já em E098) | campo "Quando" com ~1.490 px (some com E098) | ok / frase sem ação, com o formulário na mesma tela | formulário × lembretes do dia | 5 |
| `/oportunidades` | abas passam 115; 48 títulos cortados sem dica (`src/pages/Oportunidades.tsx:25`) | card de ~155 a 166, 3 por tela; valor em cinza (`src/components/oportunidades/ListaOportunidades.tsx:102`) | ok | seletor vira "Mud…" (207 → 84) (`src/components/oportunidades/ListaOportunidades.tsx:107`) / ok, orienta | selo de etapa × valor | 5 |
| `/cadencias-automacoes` | ícone do título encolhe para cerca de 12 px | 9.568 px, inscrições no fim, botões desalinhados (src/components/cadencias-automacoes/CadenciasTab.tsx:63) | igual | extremo: cartão de cerca de 480 px a 1366 e mais de 900 px a 375; 1 item: ok | descrição × andamento das inscrições | 5 |
| `/modelos-webhooks` | passa 37 px da tela (src/components/modelos-webhooks/ModelosInteracaoPanel.tsx:38) | 49 botões azuis; botões desalinhados (linha 60) | cartões de ponta a ponta | vazio: ok | botões × nome do modelo | 5 |
| `/relatorios-agendados` | 16 nomes cortados sem dica | lista em y≈765, 0 linhas visíveis (src/pages/RelatoriosAgendados.tsx:28) | formulário de ponta a ponta | extremo: 100 cortados a 375; 1 item: também fora da dobra | formulário × agendamentos existentes | 4 |
| `/central-notificacoes` | abas em 3 linhas | "Marcar todas" cai de linha e deixa cerca de 120 px vazios (src/components/notificacoes-eventos/NotificacoesListaCard.tsx:56) | mesma quebra | extremo: aviso de cerca de 280 px; vazio: 297 px livres | botão azul × aviso novo | 6 |
| `/carteira-lote` | abas em 3 linhas (~133 px); 37 nomes cortados (76 no extremo) (`src/components/carteira-lote/LoteEmpresasCard.tsx:90`) | "Ação em lote" abaixo da tela (`src/components/carteira-lote/LoteEmpresasCard.tsx:108`) | igual a 1366 (conteúdo travado em max-w-6xl) | nomes cortados / vazio com orientação: ok | contador azul × escolher a ação | 6 |
| `/qualidade-cadastro` | margem 0; 145 px por contato, 8.114 px | margem 0 (src/pages/QualidadeCadastro.tsx:13) | mais de 900 px entre nome e campo (src/components/qualidade-cadastro/ApelidosCard.tsx:67) | margem 0 também no vazio | texto colado na borda × campo de apelido | 3 |
| `/avaliacao-parceiros` | 0 visíveis, 1º em y=690 | linha de 153 px, 1 parceiro visível (src/components/avaliacao-parceiros/ParceirosTabela.tsx:77) | linha de 111 px, 5 visíveis | extremo: 213 px a 375; vazio: 213 px livres | três botões por linha × nota do parceiro | 4 |
| `/territorios` | ok na largura; 2.920 px | "24 em / aberto" quebra (src/components/territories/TerritoryCard.tsx:57) | ok | extremo: alturas [201,217,217]; vazio: 438 px livres e sem botão (src/pages/Territorios.tsx:179) | nome × empresas e valor do mês | 6 |
| `/aprovacoes-follow-up` | datas em 2 colunas de 2 linhas; botões não ocupam a linha (`src/pages/AprovacoesFollowUp.tsx:120`) | card de ~183 px, 3 por tela | ok | 100.765 px em 1366 e 221.550 em 375 (`src/pages/AprovacoesFollowUp.tsx:115`) / ok | texto e Aprovar: ok | 6 |
| `/territory-optimization` | ícones de 2 indicadores saem do cartão | tabela em y=1.613 (src/pages/TerritoryOptimization.tsx:192); 1 vaga vazia na grade | tabela em y=1.552 | vazio: alarme vermelho "0/100" sem território e gráfico de 288 px vazio | faixa de saúde × território a corrigir | 5 |
| `/leads` | ok, sem rolagem lateral; 1,5 lead por tela (E095); busca com o texto de ajuda cortado | 3 leads por tela (E095, `src/pages/Leads.tsx:116`) | margens de 322 e 335 px (E061, `src/pages/Leads.tsx:51`) | extremo: ok / vazio: card de 130 px, sem próxima ação porque a tela não cria leads | nome e situação × nome e situação: hierarquia certa; sem defeito próprio | 6 |
| `/lead-scoring` | 1 lead visível, 1º em y=731 | cartão de 2.844 px para gráfico de 256 px (src/pages/LeadScoring.tsx:63); 4 leads | 10 leads visíveis, mesma coluna vazia | extremo: selo "A: Hot" quebra; 1 item: [259,358] | coluna vazia × leads quentes | 5 |
| `/lead-scoring/config` | chave cobre o campo de dias (src/components/lead-scoring/ScoreRulesEditor.tsx:72) | faixas esticadas a 4.556 px, conteúdo até 1.331 (src/pages/LeadScoringConfig.tsx:26) | igual | 1 item: coluna quase toda vazia; vazio: cartão só com título | regras × pesos, que ficam no fim | 4 |
| `/lead-scoring/automations` | passa 74 px (89 no extremo) (src/pages/LeadScoringAutomations.tsx:44) | ok | ok | extremo: 80 nomes cortados sem dica (src/components/lead-scoring/AutomationCard.tsx:49) | nome da regra × nome da regra: certo | 7 |
| `/enrichment` | passa 33 px; rótulos da fila saem até 25 px (src/components/enrichment/ValidationQueueCard.tsx:39) | buracos de 362 px e de cerca de 860 px (src/pages/Enrichment.tsx:67 e :73); 5.149 px | mesmos buracos | vazio: ok | "Custo R$ 0" × ferramentas | 4 |
| `/win-loss` | "R$ 25…" cortado; 0 linhas, 1ª em y=796 | "Qualidade d…" (src/pages/WinLoss.tsx:210); linha de 77 px, 3 visíveis | motivo ainda cortado; 7 linhas | extremo: linha de 193 px; vazio: 289 px livres, só texto | indicadores × principal motivo, cortado | 4 |
| `/win-loss/setup` | 9 motivos cortados sem dica | botão "+" com 16 px (src/components/win-loss/ReasonsEditor.tsx:78); 231 px vazios no cartão | igual | extremo: 100 cortados; vazio: botão igualmente espremido | listas × botão de adicionar | 4 |
| `/forecasting` | passa 82 px (src/pages/Forecasting.tsx:113); "R$" sozinho na linha | 1º negócio em y=932; cartão de meta 75% vazio (src/pages/Forecasting.tsx:88); 24 de 24 nomes cortados | mesmo cartão vazio | extremo: valores da meta se encostam; vazio: manda criar período sem botão no lugar | gráfico × negócios a ajustar | 4 |
| `/forecasting/setup` | Salvar em y=1.127 | Salvar em y=1.110, fora da tela (src/pages/ForecastingSetup.tsx:72); campos de mais de 580 px | igual | ok | campos largos × Salvar | 5 |
| `/revops` | passa 21 px; botão cortado (src/pages/RevOps.tsx:40) | "R$ / 1284.0k" em 2 linhas (src/components/revops/KPIComparisonGrid.tsx:68); avisos de cerca de 240 px antes dos números | 464 px vazios embaixo | extremo: nenhum indicador na 1ª tela; vazio: tudo 0,0% sem orientação | avisos × indicadores | 5 |
| `/customer-success` | página rola 357 px por causa das abas (src/pages/CustomerSuccess.tsx:59); 1ª conta em y≈685 | anel de 96 px come o nome: 22 de 24 cortados (src/components/customer-success/AccountPortfolioCard.tsx:35); 6 a 7 contas na 1ª tela | ok (3 colunas, 1781 px) | extremo: 200 nomes cortados, cartões de 154 e 176 px na mesma fileira, "ARR total" sai do cartão em 375; vazio: frase sem botão | anéis coloridos × nome do cliente em risco | 5 |
| `/customer-success/account/:id` | nome passa 40 px do cartão (src/pages/CustomerSuccessAccount.tsx:40); 12 descrições cortadas | ok | sobra de 190 px abaixo | extremo: nome em 11 linhas em 375; vazio: "Conta não encontrada" solto, 666 px vazios, sem voltar (src/pages/CustomerSuccessAccount.tsx:27) | nota de saúde × nome e próxima renovação | 6 |
| `/deal-rooms` | página rola 62 px pelas abas (src/pages/DealRooms.tsx:73); subtítulo em 4 linhas ao lado do botão | título em 1 linha esconde o cliente nos 14 cartões (src/components/deal-rooms/DealRoomCard.tsx:39) | mesmo corte de título; altura ok | extremo: ícone do marco encolhe a ~5 px; vazio: frase solta (coberto por B142) | selo de situação × nome do cliente | 6 |
| `/deal-rooms/:id` | página rola 251 px pelas abas; botões acabam em 363 de 345 px (src/pages/DealRoomDetail.tsx:58) | plano só começa em y≈550 de 768 (src/components/deal-rooms/MilestoneKanban.tsx:40) | sobra de 339 px abaixo | extremo: 2019 px, ok; vazio: frase solta, 666 px vazios (src/pages/DealRoomDetail.tsx:34) | quatro indicadores × etapas combinadas | 6 |
| `/playbooks` | página rola 40 px (67 no extremo) pelas abas (src/pages/Playbooks.tsx:51) | cartões de ~290 px: 3 inteiros na 1ª tela, 2233 px | ok | extremo: título com 4 linhas e botões Abrir desencontrados (src/components/playbooks/PlaybookCard.tsx:29); vazio: ok, com ação | ícone e selo × nome do roteiro | 6 |
| `/playbooks/new` | 1856 px até o botão Criar | Criar só no fim de 1449 px (src/pages/PlaybookForm.tsx:199) | ok (coluna de 736 px centralizada) | não muda com dados | campos × botão de salvar fora da vista | 6 |
| `/playbooks/battle-cards/new` | 2544 px até o botão; rótulos repetidos por linha (src/pages/BattleCardForm.tsx:171) | Criar só no fim de 1983 px (src/pages/BattleCardForm.tsx:228) | ok | não muda com dados | campos × botão de salvar fora da vista | 6 |
| `/playbooks/battle-cards/:id/edit` | 2888 px até o botão | Salvar só no fim de 2147 px (src/pages/BattleCardForm.tsx:228) | ok | vazio: abre formulário em branco (coberto por E122) | campos × botão de salvar fora da vista | 6 |
| `/playbooks/battle-cards/:id` | caixa do ícone 64 → 32 px (src/pages/BattleCardDetail.tsx:63) | ok | ok | extremo: caixa 64 → 44 px; vazio: ok, com voltar | nome do concorrente × forças e fraquezas: ok | 7 |
| `/playbooks/:id/edit` | 3880 px até o botão, quase 5 telas | Salvar só no fim de 2905 px (src/pages/PlaybookForm.tsx:199); itens cortados em caixas de ~80 px | ok | vazio: abre formulário em branco (coberto por E122) | campos × botão de salvar fora da vista | 5 |
| `/playbooks/:id` | ícone do título 24 → 4 px no extremo (src/pages/PlaybookDetail.tsx:85) | ok | ok | extremo: ícone 24 → ~10 px; vazio: ok, com voltar | título × primeiro passo do roteiro: ok | 7 |
| `/tarefas` | abas passam 101 px (110 no extremo); título em 2 linhas (`src/pages/Tarefas.tsx:114`) | 3 tarefas visíveis (já em E096) | cards esticados (largura global) | extremo ok / vazio sem próxima ação (`src/pages/Tarefas.tsx:125`) | contadores × tarefas atrasadas | 6 |
| `/minha-carteira` | rola 12 px, barra de abas de 334 px (`src/components/carteira/MinhaCarteiraTabela.tsx:58`) | primeira empresa em y=1363, 0 linhas visíveis (`src/components/carteira/AlertasCarteiraCard.tsx:61`); pesquisa com 212 px para um campo | igual, centralizada (E061) | extremo: primeira empresa em y=4327 (E097) / vazio: "Nenhum alerta", ok | pesquisa e alertas × a própria carteira | 5 |
| `/fila-ic` | cabe; chave "Mostrar decididas" quebra para a linha de baixo; botão "+" cobre a borda do 2º cartão | 6 empresas inteiras na primeira tela, prazo e botões na mesma linha | coluna central de 1.080 px, equilibrada | nome longo leva os botões para a linha de baixo, sem corte / vazio com orientação | prazo vencido em vermelho e Aprovar: ok (`src/pages/FilaInteligenciaComercial.tsx:33`) | 8 |
| `/comissoes` | 0 linhas visíveis, a 1ª em y=970 (src/pages/Comissoes.tsx:52) | valores passam 10 a 26 px da área interna (src/pages/Comissoes.tsx:59); equipe só depois de 3000 px | ok, 10 linhas | extremo: +79 px, entra no cartão vizinho, 27276 px; vazio: ok, explica e tem ação | quatro valores × comissão a aprovar | 5 |
| `/sms-marketing` | botão cobre o título e sai da tela (src/pages/SmsMarketing.tsx:56) | números desencontrados na fileira (src/pages/SmsMarketing.tsx:144); 4359 px | ok | extremo: números colam um no outro (+9 px), nomes de 5 a 6 linhas; vazio: sem botão (coberto por B142) | nome longo × enviados e falhas | 5 |
| `/marketing` | página rola 91 px pelos 3 atalhos (src/pages/MarketingHub.tsx:96) | gráfico DISC sem barras (src/pages/MarketingHub.tsx:146); indicadores com 131 a 161 px; 8ª aba escondida (src/pages/MarketingHub.tsx:116) | DISC sem barras; 131 e 146 px | extremo: valor passa 33 px e número fica sob o ícone; vazio: 146 a 182 px | perfil comportamental vazio × conversões e retorno | 4 |
| `/marketing/forms/:id` | página rola 111 px, Salvar fora da tela (src/pages/MarketingFormDetail.tsx:93) | rótulo do campo com ~10 px (src/components/marketing/FormBuilder.tsx:75); prévia some ao rolar | rótulo ainda curto | extremo: igual; vazio: ok, com voltar | três botões azuis × Salvar | 4 |
| `/marketing/lead-magnets/:id` | Salvar cortado, 7 px (src/pages/MarketingMagnetDetail.tsx:66) | ok | ok | extremo: e-mail empurra a data, 33 px em 1366 e 241 px em 375 (src/pages/MarketingMagnetDetail.tsx:119); vazio: "Carregando..." sem fim | configuração × quem baixou: ok | 5 |
| `/crm/copywriting` | página rola 555 px pelas abas (src/pages/crm/CopywritingEnterprise.tsx:34) | prévia branca sobre branco, 1,16:1 (src/components/crm/copywriting/CopyAnalyzer.tsx:143); "Objeções" cai de linha | mesma quebra de aba e contraste | não depende de dados; abre com "0% Melhoria Necessária" | nota 0% × campo para escrever | 4 |
| `/deduplicacao` | nomes do par somem (src/pages/Deduplicacao.tsx:26) | 1º par em y≈640, 1 a 2 visíveis (src/pages/Deduplicacao.tsx:107) | sobra de 338 px abaixo | extremo: 186.773 textos cortados, lista sem limite; vazio: ok | controles × pares a mesclar | 4 |
| `/erp` | página rola 44 px, Atualizar cortado (src/pages/ErpViewer.tsx:47); valor passa 93 px | 3 linhas visíveis, a 1ª em y=547; "Valor total" passa 40 px (src/pages/ErpViewer.tsx:31) | ok, 9 linhas | extremo: valor +94 px, 17598 px; vazio: ok | indicadores × preço e estoque | 5 |
| `/seguranca` | selo "5/5 camadas ativas" em 2 linhas (45 px); página de 1451 px | resumo de ~368 px (48% da tela) empurra as abas para y ≈ 560: src/components/security/SecurityDashboard.tsx:50 | sobra de 386 px de cada lado (global) | extremo: 12 chaves sem limite, 1902 px; vazio: "Inativo" tem o mesmo azul de "Ativo" | botão vermelho "Desativar" × estado das proteções | 6 |
| `/rodizio` | 4 abas sem nome; rola 13 px de lado (`src/components/lead-routing/LeadRoutingModule.tsx:72`) | 1 vendedor inteiro visível, em y=627; campo de 757 px para "10" (`src/components/lead-routing/QuickDistributeWidget.tsx:65`) | mesma ordem, com mais folga | rola 359 px de lado em 375 (`src/components/lead-routing/tabs/SalesTeamTab.tsx:262`) / ok | aviso âmbar e simulação × equipe | 4 |
| `/admin` | botões da redefinição de senha saem da tela (rola 63 px); página de 5302 px | selo cobre o título e sai 14–29 px do cartão: src/pages/AdminDashboard.tsx:186; ferramentas com +31 px de estouro: src/pages/AdminDashboard.tsx:285 | cartões ok; 253 px sem uso à direita | extremo: rola 334 px em 375; vazio: ok | 5 botões azuis de senha × saúde do sistema | 3 |
| `/admin/roles` | 3 indicadores empilhados = 336 px; 12120 px de página | lista só em y ≈ 565, 3 usuários visíveis: src/pages/RolesPage.tsx:153 | igual a 1366, coluna estreita (global) | extremo: "Atribuir" cai para a 2ª linha e nomes cortados sem dica; vazio: frase única | selos de papéis × lista de usuários | 5 |
| `/admin/permissions` | ok no cheio | 1 coluna, vão de ~500 px entre nome e selo; 3185 px: src/pages/PermissionsPage.tsx:55 | igual, sobra lateral maior | extremo: selo 12 px fora do cartão e 411 px de rolagem em 375: src/pages/PermissionsPage.tsx:69; vazio: cita outra tela sem link | títulos dos módulos × permissão e ação | 6 |
| `/admin/role-permissions` | só "admin" aparece ao lado do nome; o nome some ao rolar: src/pages/RolePermissionsPage.tsx:177 | coluna do mesmo papel muda 31 px entre módulos: src/pages/RolePermissionsPage.tsx:157; 8 linhas visíveis | mesmo desalinhamento | extremo: nenhum papel visível em 375; vazio: texto com nome de tabela, sem ação | chaves ligadas × qual papel e qual permissão | 5 |
| `/admin/seguranca` | "Rejeitar" fora da tela, rola 90 px: src/pages/admin/AdminSegurancaPage.tsx:41 | 24 botões cheios; 7 pedidos visíveis; histórico sem separação: src/pages/admin/AdminSegurancaPage.tsx:54 | igual, sobra lateral (global) | extremo: rola 361 px, botões inalcançáveis; vazio: frase centralizada, ok | botões azuis e vermelhos × e-mail de quem pediu | 4 |
| `/admin/schema-drift` | 8 de 8 mensagens cortadas em ~20 letras: src/pages/AdminSchemaDrift.tsx:41 | 1º alerta em y ≈ 385; 4,5 visíveis | ok | extremo: 80 alertas em 7817 px sem páginas; vazio: ok, com ícone e frase | selos coloridos do tipo × mensagem do erro | 5 |
| `/admin/carteira` | 6368 px; formulários ok | 48 vínculos × 58 px empurram 3 blocos para y ≈ 3700: src/pages/AdminCarteira.tsx:97 | igual a 1366 | extremo: 21503 px (71782 em 375); vazio: ok, 1884 px | lista de vínculos × formulários de estrutura | 5 |
| `/admin/sistema` | 7609 px, 1 rotina e meia por tela | 19 cartões em 1 coluna, 5588 px, 13 botões azuis e 6 vermelhos: src/components/admin/RotinaCard.tsx:56 | 386 px livres à esquerda e 435 à direita, ainda em 1 coluna: src/pages/AdminSistema.tsx:13 | sem lista de dados: igual em todos os cenários | botões × nome e efeito da rotina | 4 |
| `/admin/console-dados` | "Mais novos.." cortado: src/components/console-dados/ConsultaForm.tsx:42 | frase solta e 200 px vazios: src/components/console-dados/ResultadoTabela.tsx:26 | 512 px vazios abaixo da frase | inicial = vazio em todos os cenários; tabela de resultado não capturada | formulário × formulário (certo) | 6 |
| `/recalculos` | 3ª aba cortada, rola 68 px: src/pages/Recalculos.tsx:20 | cartão de score de ~760 px; aviso depois do botão: src/components/recalculos/PainelScores.tsx:57 | linhas de texto de ~1100 px | sem lista de dados: igual em todos os cenários | 3 opções altas × aviso de que já roda sozinho | 5 |
| `/exportacoes` | 6804 px, 16 cartões em fila | 212 px vazios em "lista básica"; 16 botões azuis; 4 erros antes do uso: src/components/exportacoes/CartaoExportacao.tsx:98 | campos vizinhos desalinhados ~15 px | igual em todos os cenários | botões e avisos vermelhos × qual arquivo baixar | 4 |
| `/agenda-documentos` | lista só depois do formulário inteiro | 0 compromissos na 1ª tela (src/components/agenda-documentos/AgendaPanel.tsx:40) | 386 a 439 px vazios de cada lado, 4 compromissos | extremo: 4907 px, ok; vazio: frase simples, com o formulário acima | formulário em branco × próximos compromissos | 5 |
| `/parceiros-rotinas` | filtros de 172/172/157 px em 337; tabela em y = 515; CNPJ em 2 linhas | "Todos os…" cortado e "Todos" sem assunto: src/components/parceiros-rotinas/BuscaParceiros.tsx:57; 6 linhas de 69 px | mesmo corte, com espaço sobrando | extremo: CNPJ e selo em 2 linhas: src/components/parceiros-rotinas/BuscaParceiros.tsx:86; vazio: frase, ok | tabela × tabela (certo) | 6 |
| `/rodizio-acoes` | barra de abas encosta na borda da tela (`src/pages/RodizioAcoes.tsx:19`) | "Desligado" e "Ligar" azuis a 12 px um do outro (`src/components/rodizio-acoes/ChaveGeralRodizioCard.tsx:30`) | sobra ~386 e ~394 px dos lados | ok / ok | dois azuis iguais × situação da chave | 6 |
| `/admin/catalogo-rpc` | ícones dos indicadores somem: src/pages/AdminCatalogoRpc.tsx:23 | 1ª função em y ≈ 415; 3,5 visíveis: src/pages/AdminCatalogoRpc.tsx:35 | ok | extremo: 160 funções em 18341 px; vazio: ok | selo vermelho "mutação" × nome da função | 5 |
| `/admin/barramento` | 6 indicadores empilhados = 1ª dobra inteira; 7401 px | 6 de 6 nomes cortados: src/pages/AdminBarramento.tsx:92; fila só em y = 2867: src/components/admin/barramento/RotasBarramento.tsx:54 | 1 nome ainda cortado; fila em y = 2847 | extremo: número +76 px fora do cartão, 23114 px; vazio: ok, com botão | lista de rotas × entregas que falharam | 3 |
| `/admin/email-diagnostics` | 0 px de margem; título e botão espremidos; rola 24 px | 0 px de margem à esquerda: src/pages/AdminEmailDiagnostics.tsx:157; alertas são o último bloco: src/pages/AdminEmailDiagnostics.tsx:234 | 0 px de margem | extremo: 1 de 10 nomes no eixo; 1 item: barra de ~720 px; vazio: 2 cartões só com título | gráfico × quem parou de enviar | 3 |
| `/admin/voice-diagnostics` | 0 px de margem; título em 2 linhas | 0 px de margem: src/pages/AdminVoiceDiagnostics.tsx:79; erro quebra "model/o": src/pages/AdminVoiceDiagnostics.tsx:53 | 0 px de margem; blocos ok | igual em todos os cenários | serviço com problema × serviço com problema (certo) | 5 |
| `/admin/lux-config` | título em 2 linhas; endereço cortado; 1875 px | botões desalinhados 18 px entre os 2 cartões: src/pages/AdminLuxConfig.tsx:67; títulos em 2 linhas: src/pages/AdminLuxConfig.tsx:36 | mesmos defeitos | vazio: "Não configurado" em 2 linhas; 1 item: cartões desiguais; extremo: ok | azul de "Salvar", chave e selo × erro do último teste | 5 |
| `/admin/secrets-management` | ok, 1739 px | botões desalinhados ~44 px em 2 de 3 fileiras: src/pages/AdminSecretsManagement.tsx:125; atenção e em dia com o mesmo azul: src/pages/AdminSecretsManagement.tsx:29 | mesmos defeitos | vazio e 1 item: ok, cartões iguais | selo azul de 12 dias × chaves vencidas na 4ª e 6ª posição | 6 |
| `/admin/conexoes` | abas em 3 linhas (~132 px); descrição +46 px sob os botões: src/components/admin/conexoes/ConnectionCard.tsx:29 | 3 de 4 indicadores cortados ("Su…"): src/pages/AdminConexoes.tsx:50; 3 conexões em 3600 px: src/components/admin/conexoes/ConnectionTestHistory.tsx:26 | indicadores ok; 1 conexão por tela | extremo: 10453 px; vazio: frase longe do botão "Nova" | fila de testes "ok" × conexão que falhou | 4 |
| `/admin/conexoes/logs` | botão "Escanear agora" a 1,5 px da borda do cartão, ícone de alerta a 7 px (src/components/admin/conexoes/AnomaliesWidget.tsx:31) | abas escritas umas sobre as outras (src/pages/AdminConexoesLogs.tsx:180); lista de eventos não rola: 461 de 5.759 px (src/components/ui/scroll-area.tsx:11); eventos só em y=1.434 | mesmas abas sobrepostas | 1 item: 373 px vazios no cartão de falhas (src/components/admin/conexoes/WebhookDlqPanel.tsx:46); vazio: ok, com orientação | avisos e falhas × lista de eventos | 3 |
| `/admin/audit-trail` | página de 41.516 px | 240 cartões de 97 px; 1º registro em y=1.082 (src/pages/AdminAuditTrail.tsx:267); totais repetidos em duas fileiras (171) | mesma pilha, coluna de até 1.152 px | extremo: 191.664 px de página; vazio: frase seca (258) | gráfico por hora × último registro | 4 |
| `/admin/knowledge-export` | 1º texto em y=1.242, depois de busca, categorias e índice | coluna lateral acaba em y=1.141 de 4.656: 75% vazia (src/pages/AdminKnowledgeExport.tsx:327) | mesma coluna vazia | conteúdo fixo, não muda com os dados | lista de categorias × texto | 5 |
| `/admin/error-logs` | fila de gravidade passa 31 px do cartão e 6 px da tela (src/pages/admin/ErrorLogs.tsx:92) | 171 px por erro, 2 de 48 visíveis (107, 121) | ok na largura, mesma altura por item | extremo: mensagem cortada, 979 px para fora da caixa (src/components/ui/scroll-area.tsx:11); 1 item: 277 px vazios | "Limpar Banco" vermelho (77) × erro mais recente | 4 |
| `/admin/docs` | caminho de arquivo passa 111 px do cartão e a página rola 58 px (src/pages/DocsPage.tsx:314) | índice corta 78 px e não rola (239); some ao descer, apesar de marcado para grudar (src/components/layout/AppLayout.tsx:255); texto em 546 px, entre dois menus | índice também some ao rolar | conteúdo fixo, não muda com os dados | ok | 5 |
| `/admin/feature-flags` | ok | formulário de 314 px antes da lista; 2 flags visíveis, 102 px cada (src/pages/admin/FeatureFlagsPage.tsx:75, 106) | conteúdo de 800 px no meio, largas sobras dos lados (E061) | vazio: tem orientação (97) | formulário × flags ligadas | 5 |
| `/admin/error-budget` | página rola 83 px por tabela escondida (src/components/ui/accessible-chart.tsx:35); nome da consulta com largura zero (src/components/admin/RpcPerfCard.tsx:54) | página de 6.112 px; estado repetido 4 vezes; indicadores em y=454 (src/pages/admin/ErrorBudget.tsx:100, 116, 126, 175) | mesmos blocos, mais largos e vazios | vazio: "Desconhecido" passa 50 px do cartão (45); extremo: "BLOQUEADO" passa 29 px | três avisos iguais × quanto do limite já foi gasto | 4 |
| `/admin/insight-feedback` | tabela rola dentro do cartão: ok | período e CSV caem para a 2ª linha; 1ª linha do ranking em y=923 (src/pages/admin/InsightFeedbackAnalytics.tsx:351) | sem teto de largura (E061) | vazio: frase simples | gráfico × rótulos mais reprovados | 6 |
| `/admin/behavioral-regen-audit` | título em y=2.089 | título em y=1.566, depois de alertas e gráfico (src/pages/admin/BehavioralRegenAudit.tsx:460); números do eixo cortados (src/components/admin/BehavioralRegenAlertsTrend.tsx:98) | mesma ordem | 1 item: dois botões de simulação que se contradizem (454) | pilha de alertas × fila de reanálises | 3 |
| `/` | rola 312 px de lado, cards de 671 px (`src/components/dashboard/tabs/OverviewTab.tsx:109`); saudação cobre a barra inferior por 5 s | fileira de 5 colunas de 191 px com 85 estouros (`OverviewTab.tsx:109`); 10 listas cortadas sem rolar (`src/components/ui/scroll-area.tsx:11`); página de 9057 px | mesma fileira, 30 textos cortados | extremo: igual, com mais nomes cortados / vazio: ok, indicadores zerados e guia presentes | cartão de boas-vindas de 281 px × quem procurar hoje, ilegível | 3 |
| `/grupos-economicos` | tabela em y=1230, depois de 4 cartões (src/pages/GruposEconomicos.tsx:156) | coluna Grupo com ~90 px, linha de 121 px, 1 grupo visível (src/pages/GruposEconomicos.tsx:256) | ok, 7 linhas de 69 px | extremo: linha de 277 px, números +35 a +56 px; vazio: ok | quatro totais × grupo com oportunidade | 5 |
| `/inbox` | tempo de 0 de 44 itens visível, conteúdo de 534 px em 309 (`src/pages/Inbox.tsx:192`) | tempo escondido em 44 de 44 itens; filtros colados no cabeçalho; detalhe quase vazio (E093) | igual | extremo: rola 220 px, detalhe sai da tela (`src/pages/Inbox.tsx:189`) / vazio: orientação com 2 ações, ok | "TAREFA VENCIDA" em todas as linhas × há quanto tempo e o que fazer | 5 |
| `/pipeline` | rola 200 px (`src/pages/Pipeline.tsx:462`); busca com 95 px; valores +42 e +36 px fora do cartão (E092); aviso sobre a barra inferior | quadro começa em y≈456 (E092); 44 de 44 nomes cortados sem dica (`Pipeline.tsx:64`); ticket médio +19 px (`Pipeline.tsx:250`) | 8 colunas pedem 1844 px em 1572: "Ganho" cortada e a última fora; rolagem do quadro funciona | extremo: valores +62 a +77 px fora do cartão / vazio: "Arraste deals para cá", ok | cartões e previsão indisponível × o quadro | 5 |
| `/notificacoes` | rola 28 de lado; "Aniversários" +18 e "Esfriando" +4 (`src/components/smart-reminders/SmartRemindersPanel.tsx:96`) | configuração antes da lista (y≈390), 2 itens inteiros visíveis (`src/pages/Notificacoes.tsx:145`) | mesma ordem | 63.810 em 1366 e 239.167 em 375 / vazio sem orientação (`src/components/notificacoes-eventos/NotificacoesListaCard.tsx:103`) | dois botões azuis × notificação não lida | 5 |
| `/intelligence` | página rola 101 px pela barra do mapa (src/components/intel/SectionFrame.tsx:31); mapa indisponível | painel lateral cortado, 122 px (src/pages/Intelligence.tsx:257); nomes sobrepostos (src/components/network/NetworkVisualization.tsx:124) | nomes sobrepostos; painel ok | extremo: faixa branca ilegível no topo do mapa; vazio: mapa com 1 ponto, sem orientação (coberto por B138) | caixas brancas de nomes × quem se liga a quem | 3 |
| `/intelligence/auditoria` | data quebra dentro do selo; ~350 px por registro | ~305 px por registro, 1 e meio visível, 16897 px (src/pages/RecommendationAudit.tsx:114) | mesmo ritmo, 2 registros e meio | extremo: 34919 px, avatar 40 → 22 px em 375; vazio: ok, diz que não há registro | cabeçalhos repetidos × motivo da sugestão | 5 |
| `/automacoes` | 0 regras visíveis: 3 cartões e abas em 5 linhas (src/pages/Automacoes.tsx:52); 48 nomes cortados | 157 px por regra, 2 inteiras, 8697 px (src/pages/automacoes/AutomacoesRulesList.tsx:79) | 4 regras visíveis; largura total, sem limite (coberto por E061) | extremo: 200 nomes cortados sem dica; vazio: ok, com ação e exemplo | indicadores × regra ligada, desligada ou com erro | 6 |
| `/sequencias` | página de 14.045 px; 12 nomes cortados sem dica (src/components/sequences/SequenceCard.tsx:43) | porcentagens passam da caixa (src/components/sequences/SequenceMetricsCard.tsx:27); vão de ~165 px sob cards não ativos; 1º card em y≈398 | porcentagens cabem; mesmo vão de ~165 px | extremo: números de 9 dígitos se sobrepõem +22 a +27 px; vazio sem botão (B142) | selo vermelho "Arquivada" × sequências ativas e taxa de resposta | 4 |
| `/mapa-empresas` | legenda quebra em 2 linhas e bolinhas viram ovais (src/pages/MapaEmpresas.tsx:233) | mapa começa em y≈355, ~410 px visíveis (src/pages/MapaEmpresas.tsx:239) | página passa 143 px da tela (docH 1.223) | extremo: botão Filtros cai para linha própria; vazio ok | botão Filtros azul × mapa | 5 |
| `/metas` | ok, empilhado | card de cotas com ~195 px vazios; 5ª meta cortada ao meio (`src/pages/Metas.tsx:38`) | mesmo vazio | 4 de 6 conquistas truncadas sem dica (`src/components/gamification/BadgesWidget.tsx:82`) / frases curtas: ok | quatro zeros × meta do mês | 5 |
| `/performance` | "Tempo Real" em 2 linhas; "Tempo Resposta" cortado (src/pages/Performance.tsx:218) | valores da gestão passam +26, +22 e +7 px (src/components/performance/ManagementPanel.tsx:68); Gargalos com ~metade vazia | valores cabem; "Interações no mês" cortado; mesma metade vazia | extremo: até +46 px; vazio ok | gráfico de atividade × receita e pipeline da gestão | 5 |
| `/abm` | rolagem lateral de 120 px, "Nova Conta" fora (src/pages/ABM.tsx:52); 1ª conta em y=1.055 | 1ª conta em y=496, 3 visíveis (src/pages/ABM.tsx:66) | 1ª em y=476, 8 visíveis: ok | extremo: receita-alvo +36 px; claro: selo "Enterprise" ilegível; vazio ok | 4 indicadores × lista de contas | 5 |
| `/abm/campanhas` | "Nova campanha" cortada (src/pages/ABMCampaigns.tsx:36) | carrega em 2 colunas e abre em 3 (src/pages/ABMCampaigns.tsx:51) | ok | extremo em 375: rolagem lateral de 414 px, editar e excluir fora (src/pages/ABMCampaigns.tsx:61); vazio ok | nome e status da campanha: ok | 6 |
| `/abm/:id` | rolagem lateral de 148 px; "Excluir" cortado (src/pages/ABMAccountDetail.tsx:70) | ~330 px de conteúdo em card de ~1.080 px (src/pages/ABMAccountDetail.tsx:117) | mesma coluna 69% vazia | extremo: página de 8.503 px, nome em 3 linhas (7 em 375), 511 px de rolagem lateral em 375 | nota da conta em 36 px (E058): ok, mas em card vazio | 4 |
| `/intent` | rolagem lateral de 164 px, 3º botão cortado (src/pages/Intent.tsx:59) | botões abaixo do título; 1ª linha em y=551, 3 visíveis (src/pages/Intent.tsx:50) | botões à direita: ok | extremo ok; vazio com orientação, sem botão | "Configurar pixel" azul × contas com intenção alta | 5 |
| `/intent/setup` | duas setas de voltar seguidas (barra do celular e página) | ok (197 px livres de cada lado; largura em E061) | conteúdo de ~670 px centralizado, 474 px de cada lado (E061) | extremo: selo do nome vira pílula de 2 linhas; vazio ok | código do pixel: ok | 7 |
| `/conversation-intelligence` | rolagem lateral de 60 px, "Setup" cortado (src/pages/ConversationIntelligence.tsx:23) | linha de 89 px, 2 visíveis (src/components/conversation-intel/ConversationAnalysesTable.tsx:60) | linha de 69 px, 7 visíveis | 48 de 48 títulos cortados sem dica; vazio em texto simples | selos azuis de tópico × sentimento e nota | 5 |
| `/conversation-intelligence/setup` | rolagem lateral de 43 px (src/pages/ConversationIntelligenceSetup.tsx:20) | campos de ~75 px, "Adicionar" +4 px (src/components/conversation-intel/TopicsEditor.tsx:44); ~2.800 px vazios à esquerda | campos cabem; mesma coluna vazia (src/components/conversation-intel/ScorecardEditor.tsx:49) | extremo em 375: 590 px de rolagem lateral; vazio ok | formulário de tópicos: ok | 4 |
| `/bi` | "Coorte" fora da tela, começa em −131 px (src/pages/BIAvancado.tsx:109) | 3 fileiras antes do conteúdo (src/pages/BIAvancado.tsx:84); 422 px vazios | 734 px vazios | só a aba Coorte, vazia, foi capturada; as outras 4 não foram vistas | barra de abas larga × gráfico | 5 |
| `/suporte` | assunto cortado pelo seletor; 5º indicador sozinho (src/pages/Suporte.tsx:171) | status "Em…" e filtro "Todos…" (src/pages/Suporte.tsx:192); respostas rápidas após ~3.900 px | mesmos cortes do seletor | escuro: selo "Média" ilegível (src/pages/Suporte.tsx:30); vazio sem botão (B142) | "SLA vencido" em vermelho × chamado mais urgente: ok | 4 |
| `/report-builder` | ok no cheio | 4º bloco sozinho, 2/3 da fileira vazios (src/pages/ReportBuilder.tsx:162) | igual a 1366 | extremo: valor +57 px (src/components/reports/widgets/WidgetShell.tsx:55); 286 px de rolagem lateral em 375 | número grande de cada bloco: ok | 5 |
| `/relatorios-customizaveis` | resultado depois de ~1.300 px (src/pages/CustomReports.tsx:124) | ~1.100 px vazios no card de resultado | mesmo vazio | o estado inicial é o vazio: uma linha de texto no topo do card | passos de configuração × resultado | 5 |
| `/assistente` | rolagem lateral de 41 px (src/pages/Assistente.tsx:69) | campo de pergunta fora da 1ª tela, página de 2.679 px (src/pages/Assistente.tsx:71) | igual a 1366; títulos cortados sem reticências (src/pages/Assistente.tsx:77) | extremo: 5.383 px; vazio e 1 item: ok, com sugestões | "Nova conversa" × campo de pergunta, que não aparece | 3 |
| `/nps` | rolagem lateral de 247 px; comentário com 1 palavra por linha (src/pages/NPS.tsx:101) | selo de nota ilegível (src/pages/NPS.tsx:141); distribuição no fim de 4.831 px | mesmos defeitos | extremo: comentário com até 7 linhas (src/pages/NPS.tsx:144); vazio ok, com botão | nota do NPS: ok | 4 |
| `/campanhas` | 1ª campanha em y≈700; ações ok | segmentação no fim de 3.829 px (src/pages/Campanhas.tsx:207); lupa ~5 px acima do centro (src/pages/Campanhas.tsx:126) | mesmos defeitos | extremo: destinatários em 2 linhas (src/pages/Campanhas.tsx:174); vazio sem botão (B142) | botão que abre a própria tela × "Nova Campanha" | 6 |
| `/knowledge-base` | selo em 3 linhas (src/pages/KnowledgeBase.tsx:137) | lupa ~5 px acima do centro (src/pages/KnowledgeBase.tsx:102); 4 artigos visíveis | 7 artigos visíveis; mesma lupa | extremo em 375: ícones somem, "24711100" sem ponto (src/pages/KnowledgeBase.tsx:89); vazio sem botão (B142) | título do artigo: ok | 6 |
| `/nurturing` | "3894" encosta na borda, ícones com 0 px (src/pages/Nurturing.tsx:68) | 3 fluxos visíveis; inscrições em y=8.415 (src/pages/Nurturing.tsx:139); "(3d)" ilegível (src/pages/Nurturing.tsx:121) | card largo com conteúdo só à esquerda | extremo: descrição sem limite, página de 68.157 px; vazio sem botão (B142) | selos azuis das etapas × nome e inscritos | 4 |
| `/landing-pages` | nome invisível, selo sob os ícones (src/pages/LandingPages.tsx:131) | botão de criar sozinho em ~56 px (src/pages/LandingPages.tsx:113); ícones desalinhados ~32 px (src/pages/LandingPages.tsx:147) | mesmo desalinhamento | extremo em 375: ícones somem; vazio sem botão (B142) | botão que abre a própria tela × "Nova Landing Page" | 5 |
| `/documentos` | margem de 0 px (src/pages/Documentos.tsx:168) | margem de 0 px; "Enviar" ~24 px fora de linha (src/pages/Documentos.tsx:235) | margem de 0 px | extremo ok, título limitado a 2 linhas; vazio ok, com botão | 48 botões azuis "Enviar" × nome do modelo | 5 |
| `/admin/telemetria` | indicadores com legenda em 3 linhas; tabela rola no cartão | 1ª linha em y=1.512; tabela passa 168 px e corta a coluna Erro (src/pages/AdminTelemetria.tsx:343) | ok na largura | vazio: tem orientação (338) | gráficos × consultas lentas | 5 |
| `/admin/readiness` | tabela rola 132 px dentro do cartão: ok | cartão repetido de cobertura; 0 linhas visíveis, 1ª em y=717 (src/pages/AdminReadiness.tsx:82) | ok | extremo: "39.506.166.120" passa 29 px do cartão, cabe com o padding do kit | indicadores × tabelas vazias | 6 |
| `/parceiros` | 4 indicadores empilhados antes de tudo; página de 13.784 px | linha do ranking com 144 px (src/pages/Parceiros.tsx:394); 394 de 708 px vazios em "Qualidade do cadastro" (262) | mesmo vão no cartão da esquerda | extremo: coluna "Sem avaliação" cortada; vazio: frases simples | barras de cadastro × ranking | 5 |
| `/carteira` | 4 cards empilhados, tabela em y=1.134; página de 20.891 px | coluna Vendedor com ~70 px, linha de 133 a 153 px; Data cortada em "22/12/" (`src/pages/Carteira.tsx:193`) | linha de 101 px | linha de 241 px, página de 40.106 px / vazio já em B142 | "Carteira em dia!" em 5 linhas × clientes em risco | 4 |
| `/admin/automacoes` | tabela rola 986 px dentro do cartão | tabela 367 px mais larga que o cartão, linhas de 101 px, 2 visíveis (src/pages/AdminAutomacoes.tsx:174); 2.327 px vazios no cartão Canais (196) | "Último erro" ainda cortado | extremo: "296.296.251.450" passa 54 px do cartão; página de 84.304 px; vazio: frase simples | indicadores × regras com falha | 4 |
| `/admin/ia` | colado nas bordas; abas fazem a página rolar 178 px (src/pages/GovernancaIA.tsx:134) | colado no menu, 0 px (101); preço quebra em 2 linhas (some com E073) | 0 px à esquerda | extremo: ok; vazio: frase simples | ok | 5 |
| `/admin/workspaces` | colado nas bordas | 0 px à esquerda (src/pages/Workspaces.tsx:111); 139 px por linha, 1 conta visível (52); última coluna cortada 33 px | ok nas linhas; 0 px à esquerda | extremo: 193 px por linha; vazio: frase simples | selos azuis empilhados × conta e último acesso | 4 |
| `/admin/qualidade-cadastral` | colado nas bordas; abas fazem a página rolar 178 px (src/pages/QualidadeCadastral.tsx:493) | 0 px à esquerda (458); 69 px por linha, 1 empresa visível (156) | 0 px à esquerda | extremo: nome longo quebra bem; vazio: frase simples | selos vermelhos × empresa a corrigir: ok | 5 |
| `/eventos` | margem de 0 px; 1ª linha em y=1.154 (src/pages/EventosCliente.tsx:114) | margem de 0 px; 1ª linha em y=531, 2 visíveis (src/pages/EventosCliente.tsx:135) | margem de 0 px; 7 linhas visíveis | extremo: linha de 853 px (src/pages/EventosCliente.tsx:239); vazio explica o filtro | 4 indicadores × linha do tempo | 5 |
| `/clientes` | rola 40 px, abas de 399 px (`src/pages/Clientes.tsx:220`); 5 cartões empilhados, primeiro cliente em y=1273 | números com degrau de 20 px (`src/pages/Clientes.tsx:182`); linha de 85 px, 1 inteira visível, primeira em y=609 | linha de 69 px, 7 visíveis; ok | extremo: linha de 197 px (337 no celular) / vazio: frase sem ação (B142) | cinco números grandes × a tabela de clientes | 5 |
| `/admin/field-mapping` | tabela rola dentro da borda: ok | ok: 12 linhas de 39 px, 1ª em y=296 (src/pages/AdminFieldMapping.tsx:209) | ok | conteúdo fixo, não muda com os dados | ok | 8 |
| `/admin/observabilidade` | consulta cortada em até 363 px, sem dica (src/pages/admin/Observability.tsx:198) | 4 de 8 consultas visíveis em caixa com rolagem própria (187); ícone solto que parece botão (104) | ok | vazio: "Nenhuma query lenta registrada", ok | ok | 6 |
| `/admin/component-gallery` | ok | página curta, 256 px livres embaixo; será absorvida por E149 (src/pages/admin/ComponentGallery.tsx:36) | ok | conteúdo fixo, não muda com os dados | ok | 6 |
| `/rota-inexistente` | ok | ok | ok | não se aplica | "404" × mensagem e botão de saída: aceitável em tela de erro | 8 |

## 5. Na cadeira do usuário

### Percurso das tarefas

Cada passo responde: (1) sabe o que fazer · (2) enxerga onde clicar · (3) entende o controle · (4) vê que deu certo. "n/a" = o passo não grava nada. "→ E000" aponta para a etapa do plano e "→ B000" para o backlog.

Como foi visto: código no commit 1669325 e capturas em 1366×768 com dados fictícios.

**Placar:** 39 passos. "Não" em (1) 6, (2) 13, (3) 13, (4) 4. O que mais atrapalha é enxergar onde clicar: o dado ou o botão principal existe, mas vem depois de resumo, enfeite ou formulário.

Em toda tela com o cabeçalho interno, os três selos fixos (src/components/layout/Header.tsx:99) disputam atenção com a ação principal → E088.

| Perfil | Passo | Tela | (1) | (2) | (3) | (4) | Causa e evidência |
|---|---|---|---|---|---|---|---|
| Vendedor | Pesquisar se a empresa existe | `/minha-carteira` | sim | sim | sim | sim | Campo e botão no topo; o resultado aparece embaixo. |
| Vendedor | Cadastrar a que não existe | `/empresas?novo=1` | sim | sim | não | sim | O formulário abre vazio: o CNPJ pesquisado não vem junto (src/components/carteira/PesquisaExistenciaCard.tsx:96). Fora de escopo, é comportamento. |
| Vendedor | Ver quem sai da carteira | `/minha-carteira` | sim | sim | sim | n/a | Lista sem limite empurra a tabela (src/components/carteira/AlertasCarteiraCard.tsx:81) → E097. |
| Vendedor | Proteger empresa | `/minha-carteira` | sim | sim | não | sim | Sem vaga, o botão segue clicável e o motivo só está na dica (src/components/carteira/ProtegerEmpresaButton.tsx:56) → E097. |
| Vendedor | Achar o contato | `/contatos` | sim | não | sim | n/a | Dois cabeçalhos com dois botões de criar (src/pages/contatos/ContatosContent.tsx:170) → E086; duplicados antes da lista (src/components/contacts/DuplicateContactsPanel.tsx:31) → E086. |
| Vendedor | Ligar ou chamar no WhatsApp | `/contatos/:id` | sim | não | sim | n/a | Canais depois de quatro blocos (src/components/contact-detail/ContactDetailHeader.tsx:302) → E089. |
| Vendedor | Mudar o estágio do contato | `/contatos/:id` | sim | sim | sim | não | O aviso mostra o código em inglês (src/components/contact-detail/ContactDetailHeader.tsx:80) → B143. |
| Vendedor | Registrar conversa pela ficha | `/contatos/:id` | sim | não | sim | sim | O botão fica dentro da 3ª de 11 abas (src/pages/ContatoDetalhe.tsx:301). Mudar de lugar altera a estrutura: só registro. |
| Vendedor | Achar uma conversa | `/interacoes` | não | não | sim | n/a | O menu diz Conversas e a tela, Interações (src/pages/Interacoes.tsx:197); busca abaixo de cards e mapa (src/pages/interacoes/InteracoesContent.tsx:436) → E094. O menu de cada conversa só aparece ao passar o mouse (src/pages/interacoes/InteracoesContent.tsx:681). |
| Vendedor | Achar a empresa | `/empresas` | sim | não | sim | n/a | Dois cards de resumo antes da busca (src/pages/Empresas.tsx:255) → E087. |
| Vendedor | Ler a ficha da empresa | `/empresas/:id` | sim | não | sim | n/a | Faixa de 224 px antes dos dados (src/pages/EmpresaDetalhe.tsx:240) → E090. |
| Vendedor | Excluir uma empresa | `/empresas` | sim | sim | não | sim | O diálogo diz que não dá para desfazer (src/pages/Empresas.tsx:296), mas o aviso seguinte oferece Desfazer (src/pages/Empresas.tsx:201). Ajuste de texto, sem achado próprio aqui. |
| Vendedor | Mover negócio | `/pipeline` | sim | não | sim | sim | O quadro começa em ~456 px (src/pages/Pipeline.tsx:442) → E092. |
| Vendedor | Fechar como ganho ou perdido | `/pipeline` | sim | sim | não | sim | Na gaveta grava no clique (src/components/pipeline/DealDetailDrawer.tsx:286); no quadro só depois do motivo (src/pages/Pipeline.tsx:375). Fora de escopo, é regra. |
| Vendedor | Excluir negócio | `/pipeline` | sim | sim | não | sim | Janela do navegador sem o nome do negócio (src/components/pipeline/DealDetailDrawer.tsx:164) → E116. |
| Vendedor | Abrir o Pipeline sem internet | `/pipeline` | não | não | n/a | não | Mensagem crua e nenhum botão (src/pages/Pipeline.tsx:408) → E124. |
| Vendedor | Escolher o que tratar na Inbox | `/inbox` | não | sim | não | n/a | Prioridade como número solto (src/pages/Inbox.tsx:291) e texto cortado em 90 letras (src/pages/Inbox.tsx:111) → E093; linha de 82 px (src/pages/Inbox.tsx:211) → E093. |
| Vendedor | Concluir tarefa na Inbox | `/inbox` | sim | sim | sim | não | Sucesso avisado antes da resposta (src/pages/Inbox.tsx:150) → E120. |
| SDR | Triar leads | `/leads` | sim | sim | sim | sim | Funciona, mas só 3 por tela (src/components/leads/LeadCard.tsx:43) → E095. |
| SDR | Ligar para o lead | `/leads` | sim | não | não | n/a | Telefone é texto, não link (src/components/leads/LeadCard.tsx:104). Tornar clicável é função nova: só registro. |
| SDR | Cadastrar empresa e pessoa | `/cadastro` | sim | sim | sim | sim | Abas claras; ao salvar, segue para Vínculo (src/pages/Cadastro.tsx:45). |
| SDR | Ver tarefas do dia | `/tarefas` | sim | sim | sim | n/a | Contadores repetidos e card de 128 px (src/pages/Tarefas.tsx:80) → E096. |
| SDR | Concluir tarefa | `/tarefas` | sim | não | sim | não | Círculo de 20 px sem texto (src/pages/tarefas/TaskCard.tsx:64); aviso antes da resposta (src/pages/Tarefas.tsx:30) → E120. |
| SDR | Ver lembretes | `/meu-dia` | não | não | sim | n/a | Formulário ocupa a primeira tela (src/components/meu-dia/LembretesPanel.tsx:42) → E098. |
| SDR | Concluir retorno no calendário | `/calendario` | sim | sim | sim | sim | Dia, item e botão com texto (src/pages/calendario/FollowUpDetailDialog.tsx:70); aviso só depois de gravar (src/pages/Calendario.tsx:72). |
| Gestor | Comparar carteiras | `/carteira` | sim | sim | sim | n/a | Tabela clara com números à direita (src/pages/Carteira.tsx:173); cards altos por causa do E064. |
| Gestor | Saber se o rodízio está ligado | `/rodizio` | não | sim | não | n/a | Nome de configuração e true/false (src/components/lead-routing/tabs/SalesTeamTab.tsx:239) → E099. |
| Gestor | Aprovar linha da onda | `/rodizio` | não | sim | não | sim | A linha mostra código do cliente e número do closer, não os nomes (src/components/lead-routing/tabs/RoutingRulesTab.tsx:86). Precisa de dado novo: fora de escopo. |
| Gestor | Aplicar a onda | `/rodizio` | sim | sim | não | sim | "DRY_RUN" e "REAL" nos botões (src/components/lead-routing/tabs/RoutingRulesTab.tsx:154) → E099. |
| Gestor | Reverter uma execução | `/rodizio` | sim | sim | não | sim | Reverte no primeiro clique (src/components/lead-routing/tabs/RoutingRulesTab.tsx:215) → E116. |
| Gestor | Redistribuir carteira | `/carteira-lote` | sim | sim | sim | sim | Confirmação forte (src/components/carteira-lote/RedistribuicaoCard.tsx:137). |
| Gestor | Aprovar follow-up | `/aprovacoes-follow-up` | sim | sim | sim | sim | A decisão avisa que gravou (src/hooks/useFollowUpApprovals.ts:94). Se a fila não carrega, falta o botão de tentar de novo (src/pages/AprovacoesFollowUp.tsx:74) → E124. |
| Gestor | Achar negócio parado | `/pipeline` | sim | não | não | n/a | Fica no fim da página e o item não abre o negócio (src/pages/Pipeline.tsx:294). Link é função nova: só registro. |
| IC | Validar empresa | `/fila-ic` | sim | sim | sim | sim | Prazo, vendedor e botões na mesma linha (src/components/carteira/ValidacaoIcLinha.tsx:49). |
| IC | Reprovar com motivo | `/fila-ic` | sim | sim | sim | sim | Diálogo cita a empresa e exige motivo (src/components/carteira/ValidacaoIcLinha.tsx:61). |
| IC | Abrir a ficha para conferir | `/fila-ic` | sim | sim | sim | n/a | O nome é link (src/components/carteira/ValidacaoIcLinha.tsx:36), sem sinal visual além do sublinhado ao passar o mouse. |
| Admin | Atribuir papel | `/admin/roles` | sim | sim | sim | sim | Lista, papel e botão na mesma linha (src/pages/RolesPage.tsx:274). |
| Admin | Revogar papel | `/admin/roles` | sim | não | não | sim | "×" pequeno dentro do selo, sem confirmação (src/pages/RolesPage.tsx:240) → E116. |
| Admin | Ligar ou desligar o rodízio | `/rodizio-acoes` | sim | sim | sim | sim | Botão com confirmação (src/components/rodizio-acoes/ChaveGeralRodizioCard.tsx:44). |


### As 10 regras de usabilidade de Nielsen

| Regra | Situação | Prova | Etapas |
|---|---|---|---|
| 1. Mostrar o estado do sistema | falha | aviso de sucesso antes de gravar (`src/pages/Inbox.tsx:150`); "0" enquanto carrega | E120, B144 |
| 2. Falar a língua de quem usa | falha | "Deal", "Commit", "DRY_RUN", "Hardened"; valores crus do banco | E142, E143, E099, E147 |
| 3. Controle e liberdade | parcial | voltar perde a posição, a aba e o filtro | E126, E127, E128 |
| 4. Consistência | falha | 36 das 100 telas do menu com mais de um nome; 42 formatos de data | E129, B177, E068 |
| 5. Prevenir erro | falha | 42 arquivos apagam no primeiro clique | E117, E118 |
| 6. Reconhecer em vez de lembrar | parcial | prioridade como número solto; campos só com texto de exemplo | E093, E132 |
| 7. Rapidez para quem tem prática | falha | Ctrl+K sem cursor; atalhos que capturam Enter e Ctrl+A | E009, E007 |
| 8. Só o necessário na tela | falha | selos fixos sem medida, resumos antes da lista, flutuantes empilhados | E088, E087, E006 |
| 9. Ajudar a sair do erro | falha | mensagem crua e nenhum botão em 14 telas; "não encontrado" quando a busca falhou | E124, E122, E125 |
| 10. Ajuda | parcial | vazios com frase solta e sem próxima ação | B137, E087 |


### Estados dos componentes interativos

Linhas entre parênteses são de `src/components/ui/<arquivo>`, salvo quando o nome do arquivo aparece. "Herda" = usa o Button ou o Input por baixo. "Só global" = o efeito vem da regra geral de `src/index.css`, não do componente.

| Componente | hover | focus-visible | active | disabled | loading | erro | Observação |
|---|---|---|---|---|---|---|---|
| `button.tsx` | tem (12–26) | tem (8) | tem (8), somado a 2 globais | tem (8) | **falta** (só no LoadingButton) | não se aplica | opacidade em disabled; 220 giros feitos à mão nas telas |
| `loading-button.tsx` | herda do Button | herda | herda | tem (16) | tem (20–22) | não se aplica | `mr-2` soma com o `gap-2` do Button (21); 9 usos |
| `input.tsx` | **falta** | tem (11) | não se aplica | tem (11) | não se aplica | **falta** | sem estilo para `aria-invalid` |
| `textarea.tsx` | **falta** | tem (11) | não se aplica | tem (11) | não se aplica | **falta** | sem estilo para `aria-invalid` |
| `select.tsx` (gatilho) | **falta** | usa `focus:ring` (20), acende no clique | **falta** | tem (20) | **falta** | **falta** | altura 40 fixa, campo é 44/40 |
| `select.tsx` (item) | não se aplica | `focus:bg-accent` (108) | não se aplica | tem (108) | não se aplica | não se aplica | realce saturado |
| `searchable-select.tsx` | tem (193, 214, 238) | só global (index.css:1003) | só global (index.css:984) | tem (156) | tem (34, 156) | tem (93, 102, 104) | o mais completo do kit |
| `masked-input.tsx` | herda do Input | herda | não se aplica | herda | não se aplica | **falta** | telefone, CPF e CNPJ sem retorno de inválido |
| `tag-input.tsx` | só no X (85) | X (85); caixa por `focus-within` | só global (index.css:984) | tem (69) | não se aplica | **falta** | X com alvo de 16 px |
| `checkbox.tsx` | **falta** | tem (14) | **falta** | tem (14) | não se aplica | **falta** | canto de 8 px em caixa de 16: vira círculo; sem desenho de "parcial" |
| `radio-group.tsx` | **falta** | tem (23) | **falta** | tem (23) | não se aplica | **falta** | alvo de 16 px |
| `switch.tsx` | **falta** | tem (12) | **falta** | tem (12) | **falta** | não se aplica | sem retorno enquanto salva |
| `slider.tsx` | **falta** | tem (18) | **falta** | tem (18) | não se aplica | não se aplica | trilho em azul `secondary` (15) |
| `tabs.tsx` | tem (30) | tem (30, 45) | só global (index.css:984) | tem (30) | não se aplica | não se aplica | aba ativa pintada de `primary`, igual a botão |
| `accordion.tsx` | **falta** | só global (index.css:1003) | só global (index.css:984) | **falta** | não se aplica | não se aplica | desabilitado sem aparência própria |
| `collapsible.tsx` | **falta** | só global (index.css:1003) | só global (index.css:984) | **falta** | não se aplica | não se aplica | repassa o Radix sem estilo |
| `collapsible-section.tsx` | tem (45) | tem (46) | só global (index.css:984) | não se aplica | não se aplica | não se aplica |  |
| `dropdown-menu.tsx` | não se aplica | `focus:bg-accent` (28, 82, 98, 121) | **falta** | tem (82, 98, 121) | não se aplica | **falta** | item de excluir sem variante; 1,87:1 no escuro |
| `context-menu.tsx` | não se aplica | `focus:bg-accent` (28, 81, 97, 120) | **falta** | tem (81, 97, 120) | não se aplica | **falta** | idem |
| `command.tsx` | não se aplica | seleção com `bg-accent` (114) | **falta** | tem (53, 114) | **falta** | não se aplica | sem linha de carregando |
| `popover.tsx` | não se aplica | não se aplica | não se aplica | não se aplica | não se aplica | não se aplica | só o contêiner |
| `tooltip.tsx` | não se aplica | não se aplica | não se aplica | não se aplica | não se aplica | não se aplica | abre no foco; sem Portal (16) |
| `dialog.tsx` (fechar) | opacidade (45) | `focus:ring` (45) | **falta** | tem (45) | não se aplica | não se aplica | alvo de 16 px, nome em inglês (47) |
| `sheet.tsx` (fechar) | opacidade (60) | `focus:ring` (60) | **falta** | tem (60) | não se aplica | não se aplica | idem (62) |
| `drawer.tsx` | não se aplica | não se aplica | não se aplica | não se aplica | não se aplica | não se aplica | fundo a 80 %, os outros a 60 % (25) |
| `alert-dialog.tsx` (confirmar) | herda do Button | herda | herda | herda | **falta** | **falta** (não há versão de exclusão, 76) | sempre azul |
| `calendar.tsx` | tem (23, 35) | só global (index.css:1003) | só global (index.css:984) | tem (39) | não se aplica | não se aplica | dia de hoje e intervalo em `accent` (36, 40) |
| `badge.tsx` (clicável/removível) | tem (13–19) mesmo sem clique | `focus:ring` (9) | **falta** | **falta** | não se aplica | não se aplica | X com nome "Remove" (88) |
| `card.tsx` (interativo) | tem em todo card (index.css:764) | **falta** | tem (15) | **falta** | **falta** | não se aplica | variante `interactive` sem foco nem papel de botão |
| `stat-card.tsx` (com onClick) | tem (108), também sem clique | **falta** | **falta** | não se aplica | **falta** | não se aplica | `div` com onClick, sem teclado (106) |
| `table.tsx` (linha) | tem (37) | **falta** | **falta** | não se aplica | **falta** | não se aplica | linha selecionada tem (37); vazio e carregando ficam na tela |
| `view-mode-switcher.tsx` | tem (53, 83, 111) | só global (index.css:1003) | só global (index.css:984) | não se aplica | não se aplica | não se aplica |  |
| `global-density-toggle.tsx` | herda do Button | herda | herda | herda | não se aplica | não se aplica |  |
| `prompt-chips.tsx` | tem (63–69) | herda do Button | herda | herda | **falta** | não se aplica | seta que desliza no hover por 300 ms (69) |
| `module-help.tsx` | tem (29) | herda do Button | herda | não se aplica | não se aplica | não se aplica | altura própria h-7 (29) |
| `pull-to-refresh.tsx` | não se aplica | não se aplica | arrasto | tem (18) | tem (21, 87) | não se aplica |  |
| `swipeable-list-item.tsx` | não se aplica | **falta** | arrasto | tem (31) | não se aplica | fundo vermelho (73) | excluir por arrasto; ver alternativa por teclado na tela |
| `toast.tsx` | tem (55, 70) | `focus:ring` (55, 70) | **falta** | tem (55) | não se aplica | tem (31) | segundo sistema de aviso; o padrão é o sonner |

**Faltas por estado** (em 38 linhas): hover 9 · focus-visible 4 · active 14 · disabled 4 · loading 9 · erro 10.

Etapas que cobrem: campo E069 · botão E066 e E068 · foco e clique E050 e B019 · menus E074 · fechar B026 · confirmação E116 · card E065. Em outra onda: carregando nos botões de gravar (B141) e linha de tabela clicável pelo teclado (E134). Sem etapa: carregando no Switch e teclado no StatCard clicável, que hoje nenhuma tela usa com clique.


### Achados por tela

Etapas do plano (E) e itens do backlog (B) que citam a rota de forma direta. As etapas de fundação e de componentes base (ondas 2, 3, 4 e 10) valem para todas as telas e não se repetem aqui.

| rota | etapas | backlog |
|---|---|---|
| `/auth` | E027 | B021, B184, B200 |
| `/survey/:token` | E028 | — |
| `/lp/:slug` | E029 | B056, B058, B166 |
| `/f/:slug` | só as etapas gerais | B055, B056 |
| `/lm/:slug` | só as etapas gerais | B056, B199 |
| `/dr/:token` | E147 | B056, B057, B164, B168 |
| `/signature/:token` | E030 | B005, B056, B166 |
| `/status` | só as etapas gerais | B054 |
| `/design-system` | só as etapas gerais | — |
| `/reset-password` | só as etapas gerais | B166, B184, B201 |
| `/sso/callback` | só as etapas gerais | — |
| `/onboarding` | E010 | B053, B059 |
| `/empresas` | E006, E007, E009, E015, E016, E022, E023, E024, E086, E087, E088, E116, E117, E124, E126, E131, E135, E137, E139 | B032, B036, B135, B137, B140, B144, B157, B164, B165, B167, B178, B198 |
| `/empresas/lixeira` | E129 | B051, B059, B147, B183 |
| `/empresas/:id` | E005, E017, E023, E024, E090, E097, E117, E125, E127, E131, E136, E141, E142, E145, E146, E147 | B036, B136, B140, B141, B158, B165, B172, B173, B177, B196 |
| `/empresas/:companyId/analytics` | E124, E130 | B050 |
| `/contatos` | E004, E006, E007, E009, E015, E024, E086, E087, E088, E116, E124, E126, E131, E135, E137, E139 | B032, B137, B140, B144, B145, B148, B153, B154, B155, B156, B157, B164, B165, B198 |
| `/contatos/:id` | E003, E005, E006, E018, E024, E089, E116, E117, E125, E127, E131, E132, E134, E135, E137, E139, E141, E142, E145, E146, E147 | B021, B134, B136, B143, B159, B163, B172, B173, B174, B177, B178, B179, B180 |
| `/contatos/:id/ficha-360` | E012, E091, E136, E138, E141 | B021, B147, B165, B180 |
| `/interacoes` | E004, E007, E088, E094, E106, E116, E124, E126, E129, E135, E137, E141 | B030, B137, B140, B152, B153, B155, B173, B177 |
| `/insights` | E031, E123 | B045, B152, B174 |
| `/nlp-analytics` | E044 | B046 |
| `/analytics` | E107, E124, E125, E129, E141, E142, E145, E146 | B059, B136, B152, B173, B176, B179, B180, B196 |
| `/inteligencia-ramos` | E020, E124 | B049 |
| `/funil-vendas` | E020, E032, E124 | B048 |
| `/configuracoes` | E118, E127 | B008, B052, B164 |
| `/calendario` | E088, E101, E123 | B152 |
| `/network` | E033, E037, E129, E145 | B047, B152 |
| `/relatorio/:id` | E026 | B042, B179 |
| `/embed/dashboard/:id` | E012 | B059, B060 |
| `/cadastro` | E005, E127, E136 | B031, B041, B044, B149 |
| `/whatsapp/importar` | E125 | B044 |
| `/historico` | E003, E108, E124 | B135, B149, B177 |
| `/perfis-comportamentais` | E003, E124 | B061, B156 |
| `/notificacoes/configuracoes` | E034 | B062 |
| `/intelligence/relacionamento/auditoria` | E035 | B063, B216 |
| `/biblioteca-relatorios` | E036, E124 | B064, B146 |
| `/novidades-produtos` | só as etapas gerais | B065 |
| `/tarefas-vendas` | E005, E102, E116, E127 | B141, B146 |
| `/meu-dia` | E005, E098, E116, E127, E129 | B141 |
| `/oportunidades` | E005, E104, E127 | B139, B191 |
| `/cadencias-automacoes` | só as etapas gerais | B066, B139, B216 |
| `/modelos-webhooks` | E138 | B067 |
| `/relatorios-agendados` | só as etapas gerais | B068, B077, B139 |
| `/central-notificacoes` | só as etapas gerais | B034 |
| `/carteira-lote` | E005 | B040, B139, B146, B181 |
| `/qualidade-cadastro` | E021 | B069, B139 |
| `/avaliacao-parceiros` | E115 | B029 |
| `/territorios` | E124 | B070, B077, B149 |
| `/aprovacoes-follow-up` | E105, E124 | — |
| `/territory-optimization` | E012, E129 | B071, B156, B180, B216 |
| `/leads` | E006, E095, E126, E128, E129 | B149 |
| `/lead-scoring` | E109, E121, E125 | B135, B196 |
| `/lead-scoring/config` | E034 | B009, B072, B151 |
| `/lead-scoring/automations` | E005, E034 | B077, B160 |
| `/enrichment` | E138 | B073, B156, B180, B216 |
| `/win-loss` | E020, E115, E116, E121, E129 | B162, B169, B198 |
| `/win-loss/setup` | E118 | B001, B074, B077, B147, B169 |
| `/forecasting` | E005, E020, E110, E121, E125, E129, E143, E146 | B005, B077, B216 |
| `/forecasting/setup` | E143 | B075 |
| `/revops` | E020, E129, E138, E146 | B076, B170, B176 |
| `/customer-success` | E005, E020, E111, E121, E129, E146, E147 | B011, B141, B161, B172, B176, B178 |
| `/customer-success/account/:id` | E111, E122 | B011, B078, B151, B172 |
| `/deal-rooms` | E005, E123, E129, E139, E145 | B011, B079, B135, B141, B142, B149, B161, B168 |
| `/deal-rooms/:id` | E005, E118, E122, E139, E147 | B011, B078, B080, B151, B161, B168 |
| `/playbooks` | E005, E123, E129 | B081, B135, B142 |
| `/playbooks/new` | E130 | B006 |
| `/playbooks/battle-cards/new` | E130 | B006 |
| `/playbooks/battle-cards/:id/edit` | E122, E130 | B006 |
| `/playbooks/battle-cards/:id` | E122 | B011, B021 |
| `/playbooks/:id/edit` | E122, E130 | B006 |
| `/playbooks/:id` | E116, E122 | B011, B147, B151 |
| `/tarefas` | E005, E008, E096, E116, E119, E120, E127, E128, E129, E134 | B032, B033, B043, B162, B177, B179, B191, B212 |
| `/minha-carteira` | E005, E097, E125, E129 | — |
| `/fila-ic` | só as etapas gerais | — |
| `/comissoes` | E020, E112 | — |
| `/sms-marketing` | E020, E118, E121, E134, E139, E146, E147 | B082, B142 |
| `/marketing` | E020, E038, E114, E118, E121, E139 | B176, B180 |
| `/marketing/forms/:id` | E039, E139 | B083, B147 |
| `/marketing/lead-magnets/:id` | E139 | B010, B078 |
| `/crm/copywriting` | E005, E040, E129 | B084, B180 |
| `/deduplicacao` | E140 | B085 |
| `/erp` | E020, E139 | B011, B086 |
| `/seguranca` | E118 | B108, B164 |
| `/rodizio` | E099, E116 | — |
| `/admin` | E008, E042, E043 | B014, B106, B107, B149 |
| `/admin/roles` | E116 | B109, B146, B147 |
| `/admin/permissions` | só as etapas gerais | B192, B205 |
| `/admin/role-permissions` | só as etapas gerais | B027, B110, B189 |
| `/admin/seguranca` | E043 | B111 |
| `/admin/schema-drift` | só as etapas gerais | B112, B187 |
| `/admin/carteira` | só as etapas gerais | B113 |
| `/admin/sistema` | E116 | B114 |
| `/admin/console-dados` | só as etapas gerais | B206 |
| `/recalculos` | só as etapas gerais | B115, B186 |
| `/exportacoes` | só as etapas gerais | B116 |
| `/agenda-documentos` | E113, E116 | B141 |
| `/parceiros-rotinas` | só as etapas gerais | B015, B117 |
| `/rodizio-acoes` | E005 | B039 |
| `/admin/catalogo-rpc` | só as etapas gerais | B112 |
| `/admin/barramento` | E020 | B007, B030 |
| `/admin/email-diagnostics` | E021 | B029, B118 |
| `/admin/voice-diagnostics` | E021 | B207 |
| `/admin/lux-config` | só as etapas gerais | B119 |
| `/admin/secrets-management` | só as etapas gerais | B120 |
| `/admin/conexoes` | E020, E133 | B029, B106, B121, B186, B188 |
| `/admin/conexoes/logs` | E003 | B016, B122 |
| `/admin/audit-trail` | só as etapas gerais | B123, B162 |
| `/admin/knowledge-export` | só as etapas gerais | B124 |
| `/admin/error-logs` | E003 | B125 |
| `/admin/docs` | E003, E004 | B193 |
| `/admin/feature-flags` | só as etapas gerais | B126, B164 |
| `/admin/error-budget` | só as etapas gerais | B017, B127 |
| `/admin/insight-feedback` | só as etapas gerais | B208 |
| `/admin/behavioral-regen-audit` | só as etapas gerais | B128, B194 |
| `/` | E003, E004, E006, E007, E008, E009, E013, E085, E121, E127, E130, E137, E138, E141, E142, E146 | B030, B139, B148, B153, B154, B155, B157, B174, B178, B179 |
| `/grupos-economicos` | E020, E115, E124, E133 | — |
| `/inbox` | E014, E088, E093, E119, E120, E128, E129 | B144, B179 |
| `/pipeline` | E006, E007, E019, E092, E116, E124, E128, E129, E134, E137, E138, E139, E142, E143 | B032, B033, B035, B145, B154, B170, B174, B177, B178, B191, B197 |
| `/notificacoes` | E005 | B037, B140, B148, B182 |
| `/intelligence` | E037, E116, E129, E134, E139 | B018, B138, B171 |
| `/intelligence/auditoria` | só as etapas gerais | B011, B087 |
| `/automacoes` | E129 | B088, B156, B160, B174, B180 |
| `/sequencias` | E020, E022, E116, E137 | B089, B090, B160, B190, B191 |
| `/mapa-empresas` | só as etapas gerais | B091 |
| `/metas` | só as etapas gerais | B038 |
| `/performance` | E020 | B092 |
| `/abm` | E020, E022, E121, E129, E137, E139, E146 | B093, B149, B161, B191, B198 |
| `/abm/campanhas` | E123, E138, E139 | — |
| `/abm/:id` | E022, E116, E122, E138, E139 | B094, B147, B161, B172 |
| `/intent` | E121, E129, E139 | B095, B135 |
| `/intent/setup` | E118, E136 | B151 |
| `/conversation-intelligence` | E121, E129, E139 | B096, B149, B198 |
| `/conversation-intelligence/setup` | E118, E138 | B012, B097 |
| `/bi` | E005, E012, E130 | B150, B173, B176, B202 |
| `/suporte` | E022, E118, E123, E130, E133, E134, E137 | B002, B004, B089, B135, B141, B142, B150, B162, B191, B204 |
| `/report-builder` | E020, E118, E129, E130, E133, E135, E138, E142 | B098, B150, B162 |
| `/relatorios-customizaveis` | E118, E133 | B099, B150 |
| `/assistente` | E041, E130, E133, E134, E135, E138 | B150, B163 |
| `/nps` | E022, E118, E123, E130, E137 | B003, B100, B150, B191, B197 |
| `/campanhas` | E118, E123, E127, E129, E134 | B089, B101, B102, B135, B142, B204 |
| `/knowledge-base` | E118, E123, E129, E130 | B005, B089, B142, B150, B156, B185, B204 |
| `/nurturing` | E012, E022, E118, E123, E129, E130, E133 | B013, B089, B101, B103, B142, B150, B163 |
| `/landing-pages` | E118, E123, E133, E139 | B089, B101, B142, B156, B203 |
| `/documentos` | E008, E021, E116, E123, E130, E133, E136 | B104, B135, B142, B156, B197 |
| `/admin/telemetria` | só as etapas gerais | B027, B129 |
| `/admin/readiness` | só as etapas gerais | B209 |
| `/parceiros` | E124 | B029, B130, B162, B176 |
| `/carteira` | E103, E124, E144 | B142, B176 |
| `/admin/automacoes` | só as etapas gerais | B131 |
| `/admin/ia` | E005, E021 | — |
| `/admin/workspaces` | E021, E124 | B132 |
| `/admin/qualidade-cadastral` | E005, E021, E124, E145 | B210 |
| `/eventos` | E021, E124, E144 | B105 |
| `/clientes` | E005, E006, E100, E126, E127, E128, E144 | B142, B162, B197 |
| `/admin/field-mapping` | só as etapas gerais | B027 |
| `/admin/observabilidade` | só as etapas gerais | B211 |
| `/admin/component-gallery` | só as etapas gerais | — |
| `/rota-inexistente` | só as etapas gerais | — |

## 6. Cobertura

### Rotas: 159 de 159

Fora da contagem: `/whatsapp` e `/ficha-360/:id`, que só redirecionam. O "não encontrado" (`*`) aparece como `/rota-inexistente`.

Vista = capturas abertas uma a uma (375, 1366 e 1920 px; dados cheios, extremos, vazios e com um item; tema claro e escuro), além da leitura do código.

| rota | arquivo | tipo | frequente | vista | nota |
|---|---|---|---|---|---:|
| `/auth` | src/pages/Auth.tsx | vitrine | N | sim | 5 |
| `/survey/:token` | src/pages/PublicSurvey.tsx | vitrine | N | sim | 5 |
| `/lp/:slug` | src/pages/PublicLandingPage.tsx | vitrine | N | sim | 3 |
| `/f/:slug` | src/pages/PublicForm.tsx | vitrine | N | sim | 6 |
| `/lm/:slug` | src/pages/PublicLeadMagnet.tsx | vitrine | N | sim | 6 |
| `/dr/:token` | src/pages/PublicDealRoom.tsx | vitrine | N | sim | 5 |
| `/signature/:token` | src/pages/PublicSignaturePage.tsx | vitrine | N | sim | 4 |
| `/status` | src/pages/StatusPage.tsx | painel | N | sim | 6 |
| `/design-system` | src/pages/DesignSystem.tsx | catálogo | N | sim | 5 |
| `/reset-password` | src/pages/ResetPassword.tsx | vitrine | N | sim | 6 |
| `/sso/callback` | src/pages/SSOCallbackPage.tsx | vitrine | N | sim | 8 |
| `/onboarding` | src/pages/Onboarding.tsx | formulário | N | sim | 5 |
| `/empresas` | src/pages/Empresas.tsx | lista/tabela | S | sim | 4 |
| `/empresas/lixeira` | src/pages/EmpresasLixeira.tsx | lista/tabela | N | sim | 5 |
| `/empresas/:id` | src/pages/EmpresaDetalhe.tsx | detalhe | S | sim | 3 |
| `/empresas/:companyId/analytics` | src/pages/CompanyProfileAnalytics.tsx | painel | N | sim | 4 |
| `/contatos` | src/pages/Contatos.tsx | lista/tabela | S | sim | 4 |
| `/contatos/:id` | src/pages/ContatoDetalhe.tsx | detalhe | S | sim | 2 |
| `/contatos/:id/ficha-360` | src/pages/Ficha360.tsx | detalhe | S | sim | 4 |
| `/interacoes` | src/pages/Interacoes.tsx | conversa | S | sim | 4 |
| `/insights` | src/pages/Insights.tsx | painel | N | sim | 3 |
| `/nlp-analytics` | src/pages/NLPAnalytics.tsx | painel | N | sim | 4 |
| `/analytics` | src/pages/Analytics.tsx | painel | N | parcial | 3 |
| `/inteligencia-ramos` | src/pages/InteligenciaRamos.tsx | painel | N | sim | 5 |
| `/funil-vendas` | src/pages/FunilVendas.tsx | painel | N | sim | 3 |
| `/configuracoes` | src/pages/Configuracoes.tsx | configuração | N | sim | 5 |
| `/calendario` | src/pages/Calendario.tsx | lista/tabela | S | sim | 5 |
| `/network` | src/pages/Network.tsx | painel | N | sim | 2 |
| `/relatorio/:id` | src/pages/RelatorioContato.tsx | detalhe | N | sim | 3 |
| `/embed/dashboard/:id` | src/pages/EmbedDashboard.tsx | painel | N | sim | 6 |
| `/cadastro` | src/pages/Cadastro.tsx | formulário | S | sim | 7 |
| `/whatsapp/importar` | src/pages/WhatsAppImport.tsx | formulário | N | sim | 5 |
| `/historico` | src/pages/Historico.tsx | lista/tabela | N | sim | 5 |
| `/perfis-comportamentais` | src/pages/PerfisComportamentais.tsx | painel | N | sim | 5 |
| `/notificacoes/configuracoes` | src/pages/NotificacoesConfig.tsx | configuração | N | sim | 5 |
| `/intelligence/relacionamento/auditoria` | src/pages/CRMRelationshipAuditPage.tsx | lista/tabela | N | sim | 3 |
| `/biblioteca-relatorios` | src/pages/BibliotecaRelatorios.tsx | catálogo | N | sim | 4 |
| `/novidades-produtos` | src/pages/NovidadesProdutos.tsx | catálogo | N | sim | 6 |
| `/tarefas-vendas` | src/pages/TarefasVendas.tsx | lista/tabela | N | sim | 4 |
| `/meu-dia` | src/pages/MeuDia.tsx | formulário | S | sim | 5 |
| `/oportunidades` | src/pages/Oportunidades.tsx | formulário | N | sim | 5 |
| `/cadencias-automacoes` | src/pages/CadenciasAutomacoes.tsx | configuração | N | sim | 5 |
| `/modelos-webhooks` | src/pages/ModelosWebhooks.tsx | configuração | N | sim | 5 |
| `/relatorios-agendados` | src/pages/RelatoriosAgendados.tsx | configuração | N | sim | 4 |
| `/central-notificacoes` | src/pages/CentralNotificacoes.tsx | lista/tabela | N | sim | 6 |
| `/carteira-lote` | src/pages/CarteiraLote.tsx | formulário | S | sim | 6 |
| `/qualidade-cadastro` | src/pages/QualidadeCadastro.tsx | lista/tabela | N | sim | 3 |
| `/avaliacao-parceiros` | src/pages/AvaliacaoParceiros.tsx | lista/tabela | N | sim | 4 |
| `/territorios` | src/pages/Territorios.tsx | lista/tabela | N | sim | 6 |
| `/aprovacoes-follow-up` | src/pages/AprovacoesFollowUp.tsx | lista/tabela | S | sim | 6 |
| `/territory-optimization` | src/pages/TerritoryOptimization.tsx | painel | N | sim | 5 |
| `/leads` | src/pages/Leads.tsx | lista/tabela | S | sim | 6 |
| `/lead-scoring` | src/pages/LeadScoring.tsx | painel | N | sim | 5 |
| `/lead-scoring/config` | src/pages/LeadScoringConfig.tsx | configuração | N | sim | 4 |
| `/lead-scoring/automations` | src/pages/LeadScoringAutomations.tsx | configuração | N | sim | 7 |
| `/enrichment` | src/pages/Enrichment.tsx | formulário | N | sim | 4 |
| `/win-loss` | src/pages/WinLoss.tsx | painel | N | sim | 4 |
| `/win-loss/setup` | src/pages/WinLossSetup.tsx | configuração | N | sim | 4 |
| `/forecasting` | src/pages/Forecasting.tsx | painel | N | sim | 4 |
| `/forecasting/setup` | src/pages/ForecastingSetup.tsx | configuração | N | sim | 5 |
| `/revops` | src/pages/RevOps.tsx | painel | N | sim | 5 |
| `/customer-success` | src/pages/CustomerSuccess.tsx | painel | N | sim | 5 |
| `/customer-success/account/:id` | src/pages/CustomerSuccessAccount.tsx | detalhe | N | sim | 6 |
| `/deal-rooms` | src/pages/DealRooms.tsx | lista/tabela | N | sim | 6 |
| `/deal-rooms/:id` | src/pages/DealRoomDetail.tsx | detalhe | N | sim | 6 |
| `/playbooks` | src/pages/Playbooks.tsx | catálogo | N | sim | 6 |
| `/playbooks/new` | src/pages/PlaybookForm.tsx | formulário | N | sim | 6 |
| `/playbooks/battle-cards/new` | src/pages/BattleCardForm.tsx | formulário | N | sim | 6 |
| `/playbooks/battle-cards/:id/edit` | src/pages/BattleCardForm.tsx | formulário | N | sim | 6 |
| `/playbooks/battle-cards/:id` | src/pages/BattleCardDetail.tsx | detalhe | N | sim | 7 |
| `/playbooks/:id/edit` | src/pages/PlaybookForm.tsx | formulário | N | sim | 5 |
| `/playbooks/:id` | src/pages/PlaybookDetail.tsx | detalhe | N | sim | 7 |
| `/tarefas` | src/pages/Tarefas.tsx | lista/tabela | S | sim | 6 |
| `/minha-carteira` | src/pages/MinhaCarteira.tsx | lista/tabela | S | sim | 5 |
| `/fila-ic` | src/pages/FilaInteligenciaComercial.tsx | lista/tabela | S | sim | 8 |
| `/comissoes` | src/pages/Comissoes.tsx | lista/tabela | N | sim | 5 |
| `/sms-marketing` | src/pages/SmsMarketing.tsx | formulário | N | sim | 5 |
| `/marketing` | src/pages/MarketingHub.tsx | painel | N | sim | 4 |
| `/marketing/forms/:id` | src/pages/MarketingFormDetail.tsx | detalhe | N | sim | 4 |
| `/marketing/lead-magnets/:id` | src/pages/MarketingMagnetDetail.tsx | detalhe | N | sim | 5 |
| `/crm/copywriting` | src/pages/crm/CopywritingEnterprise.tsx | formulário | N | sim | 4 |
| `/deduplicacao` | src/pages/Deduplicacao.tsx | lista/tabela | N | sim | 4 |
| `/erp` | src/pages/ErpViewer.tsx | catálogo | N | sim | 5 |
| `/seguranca` | src/pages/Security.tsx | configuração | N | sim | 6 |
| `/rodizio` | src/pages/Rodizio.tsx | lista/tabela | S | sim | 4 |
| `/admin` | src/pages/AdminDashboard.tsx | painel | S | sim | 3 |
| `/admin/roles` | src/pages/RolesPage.tsx | configuração | S | sim | 5 |
| `/admin/permissions` | src/pages/PermissionsPage.tsx | configuração | N | sim | 6 |
| `/admin/role-permissions` | src/pages/RolePermissionsPage.tsx | configuração | S | sim | 5 |
| `/admin/seguranca` | src/pages/admin/AdminSegurancaPage.tsx | painel | N | sim | 4 |
| `/admin/schema-drift` | src/pages/AdminSchemaDrift.tsx | painel | N | sim | 5 |
| `/admin/carteira` | src/pages/AdminCarteira.tsx | formulário | N | sim | 5 |
| `/admin/sistema` | src/pages/AdminSistema.tsx | configuração | N | sim | 4 |
| `/admin/console-dados` | src/pages/AdminConsoleDados.tsx | lista/tabela | N | sim | 6 |
| `/recalculos` | src/pages/Recalculos.tsx | formulário | N | sim | 5 |
| `/exportacoes` | src/pages/Exportacoes.tsx | formulário | N | sim | 4 |
| `/agenda-documentos` | src/pages/AgendaDocumentos.tsx | formulário | N | sim | 5 |
| `/parceiros-rotinas` | src/pages/ParceirosRotinas.tsx | formulário | N | sim | 6 |
| `/rodizio-acoes` | src/pages/RodizioAcoes.tsx | configuração | S | sim | 6 |
| `/admin/catalogo-rpc` | src/pages/AdminCatalogoRpc.tsx | catálogo | N | sim | 5 |
| `/admin/barramento` | src/pages/AdminBarramento.tsx | painel | N | sim | 3 |
| `/admin/email-diagnostics` | src/pages/AdminEmailDiagnostics.tsx | painel | N | sim | 3 |
| `/admin/voice-diagnostics` | src/pages/AdminVoiceDiagnostics.tsx | painel | N | sim | 5 |
| `/admin/lux-config` | src/pages/AdminLuxConfig.tsx | configuração | N | sim | 5 |
| `/admin/secrets-management` | src/pages/AdminSecretsManagement.tsx | configuração | N | sim | 6 |
| `/admin/conexoes` | src/pages/AdminConexoes.tsx | configuração | N | sim | 4 |
| `/admin/conexoes/logs` | src/pages/AdminConexoesLogs.tsx | lista/tabela | N | sim | 3 |
| `/admin/audit-trail` | src/pages/AdminAuditTrail.tsx | lista/tabela | N | sim | 4 |
| `/admin/knowledge-export` | src/pages/AdminKnowledgeExport.tsx | formulário | N | sim | 5 |
| `/admin/error-logs` | src/pages/admin/ErrorLogs.tsx | lista/tabela | S | sim | 4 |
| `/admin/docs` | src/pages/DocsPage.tsx | catálogo | N | sim | 5 |
| `/admin/feature-flags` | src/pages/admin/FeatureFlagsPage.tsx | configuração | N | sim | 5 |
| `/admin/error-budget` | src/pages/admin/ErrorBudget.tsx | painel | N | sim | 4 |
| `/admin/insight-feedback` | src/pages/admin/InsightFeedbackAnalytics.tsx | painel | N | sim | 6 |
| `/admin/behavioral-regen-audit` | src/pages/admin/BehavioralRegenAudit.tsx | lista/tabela | N | sim | 3 |
| `/` | src/pages/Index.tsx | painel | S | sim | 3 |
| `/grupos-economicos` | src/pages/GruposEconomicos.tsx | lista/tabela | N | sim | 5 |
| `/inbox` | src/pages/Inbox.tsx | conversa | S | sim | 5 |
| `/pipeline` | src/pages/Pipeline.tsx | lista/tabela | S | sim | 5 |
| `/notificacoes` | src/pages/Notificacoes.tsx | lista/tabela | N | sim | 5 |
| `/intelligence` | src/pages/Intelligence.tsx | painel | N | sim | 3 |
| `/intelligence/auditoria` | src/pages/RecommendationAudit.tsx | lista/tabela | N | sim | 5 |
| `/automacoes` | src/pages/Automacoes.tsx | configuração | N | sim | 6 |
| `/sequencias` | src/pages/Sequencias.tsx | lista/tabela | N | sim | 4 |
| `/mapa-empresas` | src/pages/MapaEmpresas.tsx | painel | N | sim | 5 |
| `/metas` | src/pages/Metas.tsx | painel | S | sim | 5 |
| `/performance` | src/pages/Performance.tsx | painel | N | sim | 5 |
| `/abm` | src/pages/ABM.tsx | lista/tabela | N | sim | 5 |
| `/abm/campanhas` | src/pages/ABMCampaigns.tsx | lista/tabela | N | sim | 6 |
| `/abm/:id` | src/pages/ABMAccountDetail.tsx | detalhe | N | sim | 4 |
| `/intent` | src/pages/Intent.tsx | painel | N | sim | 5 |
| `/intent/setup` | src/pages/IntentSetup.tsx | configuração | N | sim | 7 |
| `/conversation-intelligence` | src/pages/ConversationIntelligence.tsx | painel | N | sim | 5 |
| `/conversation-intelligence/setup` | src/pages/ConversationIntelligenceSetup.tsx | configuração | N | sim | 4 |
| `/bi` | src/pages/BIAvancado.tsx | painel | N | parcial | 5 |
| `/suporte` | src/pages/Suporte.tsx | lista/tabela | N | sim | 4 |
| `/report-builder` | src/pages/ReportBuilder.tsx | formulário | N | sim | 5 |
| `/relatorios-customizaveis` | src/pages/CustomReports.tsx | painel | N | sim | 5 |
| `/assistente` | src/pages/Assistente.tsx | conversa | N | sim | 3 |
| `/nps` | src/pages/NPS.tsx | painel | N | sim | 4 |
| `/campanhas` | src/pages/Campanhas.tsx | lista/tabela | N | sim | 6 |
| `/knowledge-base` | src/pages/KnowledgeBase.tsx | catálogo | N | sim | 6 |
| `/nurturing` | src/pages/Nurturing.tsx | lista/tabela | N | sim | 4 |
| `/landing-pages` | src/pages/LandingPages.tsx | lista/tabela | N | sim | 5 |
| `/documentos` | src/pages/Documentos.tsx | lista/tabela | N | sim | 5 |
| `/admin/telemetria` | src/pages/AdminTelemetria.tsx | painel | N | sim | 5 |
| `/admin/readiness` | src/pages/AdminReadiness.tsx | painel | N | sim | 6 |
| `/parceiros` | src/pages/Parceiros.tsx | lista/tabela | N | sim | 5 |
| `/carteira` | src/pages/Carteira.tsx | painel | S | sim | 4 |
| `/admin/automacoes` | src/pages/AdminAutomacoes.tsx | configuração | N | sim | 4 |
| `/admin/ia` | src/pages/GovernancaIA.tsx | configuração | N | sim | 5 |
| `/admin/workspaces` | src/pages/Workspaces.tsx | configuração | N | sim | 4 |
| `/admin/qualidade-cadastral` | src/pages/QualidadeCadastral.tsx | painel | N | sim | 5 |
| `/eventos` | src/pages/EventosCliente.tsx | lista/tabela | N | sim | 5 |
| `/clientes` | src/pages/Clientes.tsx | lista/tabela | S | sim | 5 |
| `/admin/field-mapping` | src/pages/AdminFieldMapping.tsx | configuração | N | sim | 8 |
| `/admin/observabilidade` | src/pages/admin/Observability.tsx | painel | N | sim | 6 |
| `/admin/component-gallery` | src/pages/admin/ComponentGallery.tsx | catálogo | N | sim | 6 |
| `/rota-inexistente` | src/pages/NotFound.tsx | vitrine | N | sim | 8 |

### Componentes compartilhados

Importadores = arquivos de `src/` (sem teste) que importam o arquivo direto; medido em 23/12/2026 seguindo `import`/`export … from`. E = etapa do plano, B = item do backlog. Nenhum arquivo destas pastas está sem importador.

#### src/components/ui

| Arquivo | Importadores | Situação |
|---|---:|---|
| `SystemStatusBadge.tsx` | 1 | etapa necessária: E060, E062, E081, E082, E055 |
| `accessible-chart.tsx` | 5 | etapa necessária: E054 · há outro igual em src/components/charts/AccessibleChart.tsx |
| `accordion.tsx` | 1 | ok |
| `alert-dialog.tsx` | 44 | etapa necessária: E052, E059, E072, E116 |
| `alert.tsx` | 44 | ok |
| `avatar.tsx` | 11 | ok |
| `badge.tsx` | 662 | etapa necessária: E062, B023, E070, E075, B029, E055 |
| `button.tsx` | 720 | etapa necessária: B019, E059, E066, E068, E075 |
| `calendar.tsx` | 9 | etapa necessária: E052, E074 |
| `card.tsx` | 745 | etapa necessária: B021, E064, E065 |
| `checkbox.tsx` | 36 | etapa necessária: E051 |
| `collapsible-section.tsx` | 2 | ok |
| `collapsible.tsx` | 15 | ok |
| `command.tsx` | 8 | etapa necessária: E060, E074 |
| `company-health-score.tsx` | 2 | etapa necessária: E058, E059, B022, E062, B024 |
| `context-menu.tsx` | 1 | etapa necessária: E052, E060, E074 |
| `dialog.tsx` | 118 | etapa necessária: E052, E059, B025, E072, B026, E074 |
| `disc-badge.tsx` | 5 | etapa necessária: E051, E059, B022, B023 |
| `drawer.tsx` | 1 | etapa necessária: E051, E052, E059 · usado só por responsive-dialog |
| `dropdown-menu.tsx` | 26 | etapa necessária: E052, E060, E074 |
| `empty-state.tsx` | 37 | etapa necessária: E051, E059, E067, B030 |
| `external-data-card.tsx` | 33 | etapa necessária: E062, E067, E055 |
| `form.tsx` | 12 | ok |
| `global-density-toggle.tsx` | 1 | etapa necessária: E067 |
| `input.tsx` | 314 | etapa necessária: E069 |
| `keyboard-hint.tsx` | 1 | etapa necessária: E055 |
| `keyboard-list-hint.tsx` | 2 | etapa necessária: E062, E055 |
| `label.tsx` | 251 | ok |
| `loading-button.tsx` | 5 | ok · 9 usos contra 220 giros à mão em Button |
| `masked-input.tsx` | 2 | ok |
| `module-help.tsx` | 2 | etapa necessária: E059, B022, E062, E067 |
| `multi-step-progress.tsx` | 1 | etapa necessária: E060, B023, E055 |
| `optimized-avatar.tsx` | 16 | etapa necessária: E059, E055 |
| `optimized-image.tsx` | 4 | etapa necessária: B023 |
| `popover.tsx` | 35 | etapa necessária: E052 |
| `priority-indicator.tsx` | 1 | etapa necessária: E062 |
| `progress.tsx` | 116 | etapa necessária: B023, E075, E076 |
| `prompt-chips.tsx` | 4 | etapa necessária: E062, B023, E067, E055 |
| `pull-to-refresh.tsx` | 1 | ok |
| `radio-group.tsx` | 7 | etapa necessária: E062 |
| `relationship-score.tsx` | 5 | etapa necessária: E062 |
| `relationship-stage.tsx` | 6 | etapa necessária: E060, B023, E081, E082, E055 |
| `responsive-dialog.tsx` | 4 | ok |
| `role-badge.tsx` | 3 | ok |
| `scroll-area.tsx` | 91 | ok |
| `searchable-select.tsx` | 5 | etapa necessária: E062, E067, E069 |
| `select.tsx` | 221 | etapa necessária: E052, E069, E074 |
| `sentiment-indicator.tsx` | 8 | ok |
| `separator.tsx` | 38 | ok |
| `sheet.tsx` | 21 | etapa necessária: E052, E059, B023, B025, B026, E075 |
| `sidebar.tsx` | 4 | ok |
| `sidebar/sidebar-context.tsx` | 3 | ok |
| `sidebar/sidebar-group.tsx` | 1 | ok |
| `sidebar/sidebar-layout.tsx` | 1 | etapa necessária: E051, E052, E067, E069 |
| `sidebar/sidebar-menu.tsx` | 1 | etapa necessária: B020 |
| `skeleton.tsx` | 305 | etapa necessária: B021, E077 |
| `slider.tsx` | 25 | etapa necessária: E075, E076 |
| `sonner.tsx` | 1 | ok |
| `stat-card.tsx` | 2 | etapa necessária: E051, E059, B022, E060, E062, E078, E055 |
| `surface.tsx` | 6 | etapa necessária: E051 |
| `swipeable-list-item.tsx` | 1 | ok |
| `switch.tsx` | 70 | ok |
| `table.tsx` | 58 | etapa necessária: E073 |
| `tabs.tsx` | 115 | etapa necessária: E051, B020, E071 |
| `tag-input.tsx` | 4 | etapa necessária: E062, B024 |
| `textarea.tsx` | 152 | etapa necessária: E069 |
| `toast.tsx` | 3 | etapa necessária: E052, E075 · segundo sistema de aviso (33 arquivos usam `use-toast`, 401 usam `sonner`) |
| `toaster.tsx` | 1 | ok · segundo sistema de aviso (33 arquivos usam `use-toast`, 401 usam `sonner`) |
| `tooltip.tsx` | 76 | etapa necessária: E052, B028 |
| `typography.tsx` | 5 | etapa necessária: E048, B021 |
| `view-mode-switcher.tsx` | 4 | etapa necessária: E051, E060, E062, E067, E075, E055 |

#### src/components/layout

| Arquivo | Importadores | Situação |
|---|---:|---|
| `AppLayout.tsx` | 18 | etapa necessária: B020, E052, E062, E075, E055 |
| `AppSidebar.tsx` | 1 | etapa necessária: B020, B021, B022, E060, E062, E067, E055 |
| `Header.tsx` | 15 | etapa necessária: E051, E052, E062, E067, E069, E055 |
| `MobileBottomNav.tsx` | 1 | etapa necessária: E051, B020, E052, E055 |
| `MobileHeader.tsx` | 1 | etapa necessária: E051, B020, E052, B022, E062 |
| `MobileSidebarDrawer.tsx` | 1 | etapa necessária: E010, E051, B020, E052, B021, E059, B022, E060, E055 |
| `SidebarPendingBadge.tsx` | 2 | etapa necessária: E055 |
| `SidebarQuickAccess.tsx` | 1 | etapa necessária: E060, E062, E055 |
| `navegacao.ts` | 2 | ok |
| `pageTitles.ts` | 1 | ok |
| `sidebarPendingBadges.ts` | 1 | ok |

#### src/components/navigation

| Arquivo | Importadores | Situação |
|---|---:|---|
| `BackButton.tsx` | 4 | etapa necessária: B022, E060, E062, E067, E055 |
| `NavigationPatterns.tsx` | 1 | etapa necessária: E062 |
| `PageHeader.tsx` | 14 | etapa necessária: E062 |
| `PageTransition.tsx` | 1 | ok |
| `PrefetchLink.tsx` | 1 | ok |
| `RouteAnnouncer.tsx` | 1 | ok |
| `RouteProgressBar.tsx` | 1 | etapa necessária: B020, E052 |
| `ScrollToTopButton.tsx` | 1 | etapa necessária: E052, E067 |
| `SkipNav.tsx` | 1 | etapa necessária: E052 |
| `SmartBackButton.tsx` | 9 | ok |
| `SmartBreadcrumbs.tsx` | 5 | ok |
| `SwipeBackIndicator.tsx` | 1 | etapa necessária: B020, E052 |

#### src/components/feedback

| Arquivo | Importadores | Situação |
|---|---:|---|
| `AriaLiveRegion.tsx` | 4 | ok |
| `ErrorBoundary.tsx` | 5 | etapa necessária: E059 |
| `ErrorState.tsx` | 5 | etapa necessária: E059, E062, E067 |
| `FeatureSpotlight.tsx` | 2 | etapa necessária: E052, E062, E067 |
| `GlobalSyncIndicator.tsx` | 1 | etapa necessária: E052, E062 |
| `NotificationGroup.tsx` | 2 | etapa necessária: E062, E067, B024, E055 |
| `PageLoadingFallback.tsx` | 7 | etapa necessária: E010, E051, B020, E062 |
| `ProgressStepper.tsx` | 1 | etapa necessária: E062 |
| `ProviderErrorBoundary.tsx` | 2 | etapa necessária: E059, E081 |
| `SlowQueryIndicator.tsx` | 1 | etapa necessária: E052, B023, E081 |
| `index.ts` | 12 | ok |

#### src/components/notifications

| Arquivo | Importadores | Situação |
|---|---:|---|
| `NotificationCenter.tsx` | 1 | ok |
| `SmartNotificationItem.tsx` | 1 | etapa necessária: E062, E074, E055 |
| `SmartNotificationsBell.tsx` | 1 | etapa necessária: B024, E074, E055 |
| `UnifiedNotificationsBell.tsx` | 1 | etapa necessária: E060, E062, E067, B024, E055 |

#### src/components/search

| Arquivo | Importadores | Situação |
|---|---:|---|
| `GlobalSearch.tsx` | 1 | etapa necessária: E060, E062, E074, E055 |
| `PresetFiltersDiff.tsx` | 3 | etapa necessária: E062, E055 |
| `SearchPresetsMenu.tsx` | 2 | etapa necessária: E060, E062, E067, E069, E055 |
| `VisualSearchButton.tsx` | 1 | etapa necessária: E067, B024 |
| `VoiceSearchOverlay.tsx` | 1 | etapa necessária: E051, E052, E060, E062, B023, E055 |
| `VoiceSearchOverlayConnected.tsx` | 1 | ok |
| `global-search/SearchLocalGroups.tsx` | 1 | etapa necessária: E062, B024, E055 |
| `global-search/SearchResultGroups.tsx` | 1 | etapa necessária: E062, B024, E055 |
| `voice/FloatingParticles.tsx` | 1 | ok |
| `voice/VoiceOrb.tsx` | 1 | ok |
| `voice/VoiceVisualEffects.tsx` | 2 | ok |
| `voice/usePhaseColors.ts` | 3 | ok |

#### src/components/skeletons

| Arquivo | Importadores | Situação |
|---|---:|---|
| `DashboardSkeleton.tsx` | 1 | etapa necessária: E051, E060, E062, E075, E055 |
| `EntitySkeletons.tsx` | 2 | etapa necessária: E051, E062, E075 |
| `PageSkeletons.tsx` | 6 | ok |
| `PageSpecificSkeletons.tsx` | 1 | etapa necessária: E051, E062 |
| `SkeletonPrimitives.tsx` | 2 | etapa necessária: E051, E062 |

**Total:** 126 arquivos · ok 39 · etapa necessária 87 · sem uso 0.


## 7. Fora de escopo: problemas de funcionamento encontrados no caminho

Não são ajuste visual, então não entram no plano. Achados por leitura do código, vários reproduzidos na cópia local. Nenhum foi corrigido.

**Derrubam a tela ou não carregam**

1. `/analytics` nunca sai do carregamento: `src/hooks/useActivityOverview.ts:85`. Reproduzido.
2. `/suporte` cai inteira com chamado em situação ou prioridade que o banco aceita e a tela não conhece (situação `cancelled`, `waiting_customer`, `waiting_internal`; prioridade `critical`): `src/pages/Suporte.tsx:35` e `:28`. Reproduzido.
3. `/campanhas` cai inteira com campanha pausada ou com falha: `src/pages/Campanhas.tsx:23`. Reproduzido.
4. Concluir um lembrete escalonado derruba a tela: `supabase/functions/smart-reminders/index.ts:278` emite um tipo que `src/components/smart-reminders/SmartRemindersPanel.tsx:37` não trata. Reproduzido.
5. Material de marketing inexistente fica em "Carregando..." para sempre: `src/pages/MarketingMagnetDetail.tsx:39`.

**Mostram número errado ou inventado**

6. Indicadores do Painel zerados: a tela lê nomes de campo que o banco não devolve. `src/components/dashboard/widgets/ExecutiveKpisWidget.tsx:13`, `WeeklySummaryWidget.tsx:35`, `DailyInsightsWidget.tsx:15`, `ChurnRiskReportWidget.tsx:9`, na mesma pasta.
7. Mesmo erro em `/intelligence` (`src/hooks/useInstantKpis.ts:5`), Metas (`src/components/gamification/GoalsDashboardWidget.tsx:24`), Ranking (`src/components/gamification/LeaderboardWidget.tsx:62`), Coorte do BI (`src/hooks/useReportsAnalytics.ts:116`), mapa de atividade de Conversas (`src/components/interactions/ActivityHeatmapChart.tsx:54`) e engajamento do contato (`src/components/contact-detail/EngagementScoreWidget.tsx:65`).
8. "Propensão de Expansão" é 72 fixo para toda empresa: `src/pages/EmpresaDetalhe.tsx:295`.
9. A ficha da empresa mostra análise pronta e fixa quando não há dado: `src/components/company-detail/CompanyExecutiveSummary.tsx:67`.
10. Relatório do contato com notas DISC e perfis fixos: `RelatorioContato.tsx:443`, `:475` (versão anterior à #1101; hoje em `src/pages/relatorio/SecoesComportamentais.tsx`).
11. "Projeção de LTV" é sempre o gasto vezes 1,4: `src/components/crm/commercial/PurchaseHistoryElite.tsx:180`.
12. Textos fixos vendidos como dado: `src/pages/NLPAnalytics.tsx:379`, `src/components/crm/marketing/components/MQLManager.tsx:154`, `PerformanceHistory.tsx:7` (arquivo retirado na #1101), `src/pages/auth/AuthBranding.tsx:115`.
13. "Taxa Conversão" do Pipeline não é conversão: `src/pages/Pipeline.tsx:215`. "Tempo por Estágio" vem zerado do banco (função `get_stage_velocity`).
14. A comparação com o período anterior em Relatórios usa o mesmo período quando se escolhe um período pronto (7, 30, 90 ou 365 dias); com intervalo escolhido à mão funciona: `src/pages/analytics/useAnalyticsPeriodo.ts:23`.
15. Sem amostra, Error Budget diz "SAUDÁVEL" (`src/pages/admin/ErrorBudget.tsx:85`), e com a busca falhando Schema Drift diz que não há alerta (`src/pages/AdminSchemaDrift.tsx:85`).

**Não fazem o que prometem**

16. A lista de Empresas para nas 60 primeiras, pela leitura do código: `src/pages/empresas/EmpresasContent.tsx:82`. Não testado com dados reais.
17. Ordenar tarefas por "Data limite" não ordena: `src/pages/Tarefas.tsx:61`.
18. O botão "+" e a busca avançada levam à lista, sem abrir o formulário: `src/components/quick-actions/FloatingQuickActions.tsx:54`, `src/components/search/GlobalSearch.tsx:62`.
19. Trocar o tema pela busca rápida se perde ao recarregar: `src/components/command/GlobalCommandBar.tsx:115`.
20. "Refazer tour" não abre nada: `src/components/settings/TourPreferencesPanel.tsx:102`.
21. Os filtros de formulários e de materiais no Marketing não filtram: `src/pages/MarketingHub.tsx:361`, `:428`.
22. No formulário de playbook não dá para criar linha nova digitando: `src/pages/PlaybookForm.tsx:190`. No editor de formulário, a vírgula das opções some: `src/components/marketing/FormBuilder.tsx:103`.
23. A primeira pergunta ao Assistente sem conversa aberta parece se perder: `src/pages/Assistente.tsx:43`.
24. Relatórios agendados não têm rotina de envio ligada: `src/components/relatorios-agendados/AgendarRelatorioCard.tsx:41`.
25. "Agendar" na ficha do contato avisa sucesso sem esperar a gravação: `src/components/contact-detail/NextBestActionCard.tsx:317`.
26. Clientes em estado crítico ficam sem selo vermelho na Carteira: `src/pages/Carteira.tsx:39`.

**Datas, dados e acesso**

27. Datas aparecem um dia antes no fuso do Brasil: `src/components/forecasting/PeriodSelector.tsx:11`, `src/components/revops/RevOpsSnapshotHistory.tsx:58`, `src/pages/PublicDealRoom.tsx:72`.
28. Telefone salvo com 55 é cortado ao editar: `src/components/ui/masked-input.tsx:23`.
29. Valor vazio vira R$ 0 ao salvar negócio: `src/components/pipeline/DealDialog.tsx:54`.
30. `/rodizio` e `/carteira` só abrem para admin, mas a tarefa é do gestor comercial: `src/app/AppRoutes.tsx:196`, `:262`.
31. O papel Inteligência Comercial não pode ser atribuído pela tela de Papéis: `src/lib/roleAssignment.ts:9`.
32. Um clique desliga a verificação em duas etapas, sem confirmação: `src/components/security/TwoFactorSetup.tsx:63`.
33. Cerca de 65 arquivos trocam erro de busca por lista vazia; o plano cobre as telas principais, não todas.

**Precisam de decisão sua**

34. O status cadastral da empresa ainda se chama "Inativo" (`src/components/forms/company/CompanyFormSchema.ts:117`), palavra que você aposentou para cliente. Mudar aqui mexe em dado gravado.
35. Nome em português para "Intelligence" e "Conversation Intel" no menu: `src/components/layout/navegacao.ts:57`, `:112`.
36. Manter ou não selos que não medem nada no cabeçalho: `src/components/ui/SystemStatusBadge.tsx:47`. O plano só tira da vista (E088).


## 8. Não verificado

- **Telas internas em produção.** Não havia usuário de teste no ambiente. Foram vistas na cópia local do mesmo commit, com dados fictícios. Nenhum dado real foi lido.
- **Aparelhos reais.** O celular foi simulado em 375×812 no Chromium. iPhone, Safari e Firefox: NÃO VERIFICADO. O zoom automático do iPhone (E083) foi deduzido do código.
- **Uso real.** Não há medição de quais telas são mais usadas; a frequência foi inferida do menu, das regras do dono e do código.
- **`/analytics`** não sai do carregamento por um defeito de funcionamento; foi vista com a consulta consertada só no navegador de teste.
- **`/bi`:** só a aba Coorte foi vista. As outras quatro: NÃO VERIFICADO VISUALMENTE.
- **Carregando e erro** foram vistos só em 1366 px, tema escuro. Em `/` e `/inbox` com o servidor fora, o estado final não foi visto; o comportamento veio do código.
- **Perfis.** Menu e telas abertos como admin; comparação com gestor e vendedor só em Painel, Pipeline e Empresas.
- **Correções.** Nenhuma foi aplicada ao sistema. Parte foi simulada no navegador (rolagem das listas, casca do celular, menu no tema claro, login, funil). As demais são proposta: altura e linhas visíveis nos aceites são metas.
- **Etapas marcadas com "NÃO VERIFICADO VISUALMENTE"** no plano foram confirmadas só no código.
- **Leitor de tela** não foi usado; os achados de acessibilidade vêm do axe e do código.

