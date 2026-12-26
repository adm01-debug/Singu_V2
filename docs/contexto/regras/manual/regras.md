# Regras de negócio do dono: carteira, status do cliente e cadastro de empresas

> **Fonte:** decisões do dono (Joaquim), reunidas em 06/12/2026 a partir das conversas com IAs (Acervo-IA) e das
> respostas dele nesse dia. A evidência de cada regra, com data e local, está em
> `_docs/analise-cadastro-empresas-cooperativas-2026-12-06/02_DECISOES_DO_DONO_NO_ACERVO.md` (cópia em
> `\\192.168.1.200\Gestão\40 - SISTEMAS\Singu\02 - Planos e Análises\`).
> **Este arquivo vence o que foi extraído do código.** Regra marcada "PENDENTE" ainda não foi aprovada: não a
> trate como decidida e não a implemente sem o dono.

## 1. O que o sistema faz e para quem
O Singu é o cadastro mestre de **empresas e contatos** da Promo Brindes: clientes, prospects, fornecedores,
prestadores, transportadoras e parceiros. Guarda também a **carteira** de cada vendedor. Produtos ficam no
Promo Gifts. Pedidos ficam no ERP em construção (Promo Champions). A especialidade da Promo são as
**cooperativas de crédito** (decisão de 26/11/2026).

## 2. Atores e o que cada um pode fazer
| Perfil | Pode | Não pode |
|---|---|---|
| Vendedor (closer) | Ver e trabalhar **só a própria carteira**. Pesquisar uma empresa por nome ou CNPJ e saber se ela: não existe (e então cadastrá-la na própria carteira), é de outro vendedor, está sem responsável, já é dele ou está fora do perfil (reprovada pela Inteligência Comercial) | Ver qualquer dado de empresa fora da carteira (06/12/2026) |
| SDR | Prospectar prospects e ex-clientes e entregar ao closer no orçamento. Comissão **só na 1ª compra** (24/09 e 27/11/2026) | Ficar com a carteira depois da ativação |
| Gestor comercial | Ver tudo. Distribuir as empresas **sem responsável**, que ficam com ele (06/12/2026). Aprovar as ondas do rodízio e as trocas de carteira. Redistribuir em até **48 h** a carteira de vendedor desligado (27/11/2026) | — |
| Admin | Ver tudo | — |
| Inteligência Comercial | Validar, antes de entrar no rodízio, se a empresa cadastrada por um vendedor se encaixa no IPC (06/12/2026) | — |

## 3. Glossário
| Termo | Significa | Tabela/arquivo |
|---|---|---|
| **Ativo** | Cliente que compra **no mínimo a cada 6 meses** (03/02, 24/09 e 27/11/2026) | segmento `ATIVO` |
| **Ex-cliente** | Já comprou ao menos 1 vez e parou: última compra há mais de 6 meses | hoje `INATIVO` (motor) / `EX_CLIENTE` (view) |
| **Prospect** | Nunca comprou | hoje `NAO_ATIVADO` (motor) / `PROSPECT` (view) |
| **IPC** | Marca do **prospect** que se encaixa no perfil de cliente ideal (ramo de atividade, capital social etc.) | ainda não existe |
| ~~Inativo~~ | **Palavra aposentada em 06/12/2026.** Teve dois sentidos opostos ao longo do tempo. Não use em tela, relatório ou código novo | — |
| Compra | **Pedido emitido no ERP** (Promo Champions, em construção). O relógio dos 6 meses conta do **fechamento do pedido no ERP** (24/09/2026, D3 e D7) | `customer_purchases`, `registrar_pedido_erp` |
| Hierarquia de cooperativas | Confederação > Central > Singular > PA/PAC, tudo **dentro de `companies`**, sem tabelas `coop_*` (18–19/02/2026) | `companies` |
| Singular × PA | **A singular possui os PAs.** A carteira da cooperativa é da singular e os PAs a acompanham (06/12/2026) | — |
| Nome do PA no CRM | **"Sicoob X \| PA Cidade/UF - NN"** (ex.: "Sicoob Aliança \| PA Manoel Ribas/PR - 13"): nome da singular, barra vertical, "PA", cidade/UF e número do PA com 2 dígitos. Decisão do dono em 06/12/2026; substitui "{fantasia} - PAC {Cidade}/{UF}" (20/03/2026) e acrescenta a UF ao padrão aplicado em out/2026 | `companies.nome_crm` |

## 4. Ciclo de vida do cliente
**Empresa encerrada na Receita (dono, 06/12/2026):**
- empresa com situação **baixada, inapta, nula ou suspensa** na Receita **sai do rodízio** e não é apagada;
- continua acessível, com o **motivo** visível na ficha e nas listas: situação + data da Receita (ex.: "Baixada na Receita em 12/03/2025");
- se a Receita voltar a mostrar "ativa", ela volta automaticamente às regras normais;
- substitui a ordem de março/2026 de excluir as baixadas;
- cooperativas seguem o Banco Central, não a Receita.

**Empresa nova cadastrada pelo vendedor (dono, 06/12/2026):**
- a empresa que não existia no banco e foi cadastrada por um vendedor **fica com ele por 6 meses**;
- nesse período, quem pesquisar o nome ou o CNPJ vê que ela **está em outra carteira**;
- se ele vender, ela vira ativa e continua com ele;
- se não vender em 6 meses, ela **não vai direto ao rodízio**: antes, a **Inteligência Comercial** verifica se ela se encaixa no **IPC**;
- **se a Inteligência Comercial reprovar** (não é IPC), a empresa **continua no banco, mas sem acesso de nenhum vendedor**, e não entra no rodízio. Ficam gravados: **reprovada pela Inteligência Comercial**, o **motivo**, **quem reprovou** e a data (dono, 06/12/2026);
- para uma empresa reprovada, a pesquisa de existência responde **"já cadastrada, fora do perfil, fale com o gestor"**, sem mostrar nenhum dado dela, para o vendedor não cadastrá-la de novo (dono, 06/12/2026);
- a Inteligência Comercial tem **até 7 dias** para validar; enquanto isso, a empresa **continua com o vendedor que a cadastrou** (dono, 06/12/2026).

- prospect → **ativo** na 1ª compra;
- ativo → **ex-cliente** depois de 6 meses sem compra;
- ex-cliente → **ativo** na compra seguinte.

Prospects e ex-clientes entram no **rodízio**:
- passam por todos os closers e só voltam ao primeiro depois de completar a volta (24/09/2026);
- cada vendedor tem **6 meses para ativar ou reativar** (27/11/2026).

## 5. Regras de crédito e comissão
- **Crédito ao vendedor anterior:** o pedido feito até 30 dias depois da troca conta para o anterior, **só se o atual ainda não tiver entrado em contato** com o cliente (24/09/2026, D4).
- **Comissão do SDR:** só na 1ª compra.

## 6. Prazos e limites
- **Ativo:** compra a cada 6 meses (180 dias).
- **Prazo para ativar ou reativar:** 6 meses.
- **Lead ou orçamento sem ação do vendedor por 15 dias:** volta ao gestor para redistribuir (27/11/2026).
- **20 empresas protegidas por vendedor (06/12/2026, substitui o bloqueio):**
  - cada vendedor escolhe até **20** prospects ou ex-clientes da própria carteira que **não saem no rodízio**;
  - nessas 20 ele coloca primeiro os clientes com **negociação aberta**;
  - **a proteção vale 6 meses**, contados do dia em que a empresa entrou na lista, como se ela tivesse virado cliente ativo naquele dia (dono, 06/12/2026);
  - se a empresa comprar nesse período, vira ativa de verdade e libera a vaga;
  - se não comprar em 6 meses, sai da proteção e entra no rodízio normal;
  - **cada empresa só pode ser protegida UMA vez** (dono, 06/12/2026): se a proteção vencer sem compra, ela entra no rodízio e **não pode mais ser protegida**, por nenhum vendedor. A contagem recomeça só depois de uma nova compra, quando a empresa vira ativa e, mais tarde, ex-cliente de novo (interpretação, a confirmar);
  - o vendedor pode tirar uma empresa da lista antes do prazo para usar a vaga em outra, e o gestor vê todas as listas com a data de vencimento de cada proteção;
  - cliente ativo não ocupa vaga, porque já não roda;
  - fora das 20, o prospect ou ex-cliente segue o rodízio normal.
- **Limites do rodízio (todos decididos em 06/12/2026; o código ainda tem os valores antigos, e a troca vai por migration em PR):**
  - **Bloqueio:** os parâmetros atuais (até 60 dias, 10 por mês aprovados automaticamente, `rodizio_bloquear_cliente`) foram **substituídos** pelas 20 protegidas (decisão de 06/12/2026). O código ainda segue o modelo antigo; a troca é por migration em PR.
  - **Pool frio: NÃO EXISTE (dono, 06/12/2026, "GIRA PRA SEMPRE").** O prospect ou ex-cliente que não compra continua no rodízio indefinidamente, de vendedor em vendedor, até comprar. O parâmetro `RODIZIO_CICLOS_ATE_POOL_FRIO=2` e o segmento `POOL_FRIO` precisam sair do motor por migration em PR.
  - **Teto por onda: 100** clientes novos por closer por semana (era 250; dono, 06/12/2026).
  - **Primeiro contato:** com **7 dias** sem contato, o vendedor e o gestor recebem um aviso; com **15 dias** sem nenhuma ação, o cliente volta ao gestor para redistribuir (dono, 06/12/2026). Hoje `RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS` não é usado por nenhuma função.
  - Esses valores estão em `config_regras_negocio`, mas vieram de proposta da IA. O limite de 10 bloqueios por mês é a pergunta D10, que o dono respondeu "NÃO ENTENDI".

## 6.1 Selos e alertas para o vendedor (decisão do dono em 06/12/2026)
- **Selo na empresa e em cada contato (stakeholder) dela**, visível na ficha, nas listas e na conversa:
  - **ex-cliente:** "Ex-cliente há X dias", contando da última compra;
  - **ativo:** "Última compra há X dias";
  - **prospect:** "Na sua carteira há X dias".
  
  O objetivo é o vendedor tentar vender de novo enquanto o cliente ainda é dele.
- **Contagem para sair da carteira:** "Sai da sua carteira em X dias", até a data em que o cliente passa para outro vendedor no rodízio.
- **Alertas ao vendedor faltando 90, 60, 30 e 15 dias** para o cliente sair da carteira. O gestor vê a mesma lista.
- **Cliente nas 20 protegidas:** não recebe contagem de saída, mas mantém o selo de dias sem compra.
- **Dependência:** o "X dias" de ativo e ex-cliente precisa das compras chegando ao Singu (seção 7). Para o prospect, conta da data em que ele entrou na carteira.
- **Substitui** o alerta único de 150 dias (`DIAS_ALERTA_INATIVACAO`).


## 7. Integrações
- **Compras:** devem vir do pedido do ERP (Champions). Em 06/12/2026, **nenhuma compra entra no Singu**:
  - `customer_purchases` = 0;
  - `registrar_pedido_erp` não é chamado por ninguém;
  - o Champions só tem dados de demonstração.
  
  **Não ligue a data de rotação do rodízio antes de as compras entrarem:** isso redistribuiria a carteira ativa.
- **Histórico real de compras:** fica nas **notas fiscais de saída do Bling** (3 CNPJs emissores). O Bitrix **não é usado como CRM funcional** (dono, 06/12/2026), então negócio ganho no Bitrix não conta como compra. Enquanto o Champions não emitir pedidos reais, a compra do Singu vem da NF do Bling, ligada à empresa pelo CNPJ.
- **Bitrix:** o Singu é a fonte de empresas e contatos; o Bitrix é o destino.
  - **O cadastro de empresas do Bitrix está desatualizado em relação ao Singu (dono, 08/12/2026).** Em qualquer divergência, **vale o Singu**; o Bitrix nunca sobrescreve um dado do Singu.
  - O Bitrix será desligado em cerca de 6 meses (dono, 08/12/2026). Até lá, o que existir só no Bitrix é importado para o Singu **apenas em campo vazio**, com o rastro da origem (campo e data da importação).
  - Divergência entre o Bitrix e o Singu (CNPJ, razão social, nome fantasia, inscrição estadual, dono da carteira) **não é gravada**: vai para o relatório de revisão. CNPJ diferente pode indicar empresa vinculada errada e é revisado um a um.
  - Para dado fiscal (CNPJ, razão social, situação, natureza, porte, capital, CNAE), a fonte é a **Receita** (BigQuery `br_me_cnpj`), não o Bitrix.
- **Bureau de cooperativas (dono, 06/12/2026):** o Singu guarda, para confederação, central e singular, os números oficiais do Banco Central (IF.data):
  - ranking;
  - ativo total e carteira de crédito;
  - depósitos, captações e recursos sob custódia;
  - patrimônio líquido e índice de Basileia;
  - número de associados e de PAs.

  Esses números são **atualizados automaticamente a cada trimestre** e mantêm o histórico por data-base. Nunca sobrescreva um trimestre anterior.
  **Escopo = tudo o que o painel público do Bureau Cooperativo mostra** (https://bureau.coop.br/index.php/public-panel/, fonte BCB; o dono pediu "tudo do bureau dentro do banco", 06/12/2026), além do BI.COOP. Os indicadores que o IF.data do Banco Central não tiver são buscados no próprio painel.
- **Regime tributário (dono, 06/12/2026):** detalhado, com ano-base: **MEI, Simples Nacional, Lucro Presumido, Lucro Real, Lucro Arbitrado, Imune/Isenta**.
  - Hoje o Singu tem "Lucro Real ou Presumido" juntos (30.912 clientes), "Simples Nacional" (9.025) e vazio (14.982).
  - Fontes: opção pelo Simples/MEI vem da Receita (BigQuery `br_me_cnpj.simples` ou CNPJá); Lucro Real/Presumido/Arbitrado/Imune vem dos dados abertos de "regime tributário" da Receita (anuais) ou do CNPJá.

## 8. Exceções comerciais e decisões que não se mudam
- **Troca de carteira:**
  - o cliente pode pedir outro vendedor, por e-mail ao gestor, e a troca é imediata, mesmo se for ativo (regulamento de 2025 e 06/12/2026);
  - vendedor que atende cliente de outro sem consentimento perde o cliente e a venda para o gerente da conta (regulamento de 2025).
- **Disputa por cliente novo:** vence o **primeiro contato registrado** (27/11/2026).
- **Fora da hierarquia de cooperativas:** Unimed, cooperativas agro e bancos são **clientes comuns**; ficam só com grupo econômico (06/12/2026).
- **Uniprime:** as 6 cooperativas ligadas a ela ficam como **Independentes** na árvore, com **vínculo comercial** com a Uniprime (06/12/2026).
- **Papéis de empresa:** cliente, prospect, fornecedor (revenda ou suprimentos, com tipo de atuação: importadora, fabricante, distribuidor…), prestador de serviço, transportadora e parceiro (06/12/2026).
- **Transportadora:** tem matriz e filiais e **praças** (cidades atendidas). As praças vêm de API, de raspagem do site ou de cadastro manual; o manual vence, e o que é automático passa por conferência (06/12/2026).
- **Membros estatutários do Banco Central viram contatos** da singular (06/12/2026).
- **Dados pessoais do contato (dono, 06/12/2026):**
  - **data de nascimento** como campo de destaque na ficha (hoje existem 2 campos duplicados, `data_nascimento` e `birthday`; vale um só);
  - **formação acadêmica**: curso, instituição, nível (técnico, graduação, pós, MBA, mestrado…) e ano de conclusão; pode haver mais de uma;
  - **histórico profissional**: empresa, cargo, data de início e de saída. Daí saem quando o contato entrou na empresa atual e sua trajetória no mercado;
  - **tudo o que for possível coletar do LinkedIn**: URL do perfil, foto, título, localização, cargo e empresa atuais com data de início, experiências anteriores, formação, competências, idiomas, certificações e cursos, prêmios, trabalho voluntário e publicações/atividade recente. Cada dado guarda a fonte e a data da coleta. A coleta usa só serviços autorizados (Lusha, Apollo, datasets/APIs de dados públicos), com custo confirmado com o dono antes de cada lote;
  - **religião** como campo opcional. Por ser **dado pessoal sensível na LGPD (art. 11)**, junto com ela ficam registrados o consentimento do contato (sim/não), a data e a forma como ele foi obtido. Só vendedor e gestor da carteira veem esse campo. Não aparece em listas nem em exportação.
- **Não apagar** as tabelas de fornecedores e transportadoras (`suppliers`, `carriers`, `supplier_*`, `carrier_*`). A recomendação BANC-006 da auditoria, de removê-las como "sistema estrangeiro", **contraria a decisão de 06/12/2026**.

- **Interações nunca são apagadas (ordem do dono, 10/12/2026: "JAMAIS, PROIBIDO APAGAR").** Nenhuma interação
  com cliente, fornecedor ou contato sai do Singu, por motivo nenhum: nem por idade, nem por retenção LGPD, nem
  por limpeza, nem pela tela, nem por script, edge function ou cron. Vale para `interactions`,
  `interactions_audit`, `whatsapp_messages` e `call_logs`, inclusive o histórico importado do Bitrix e do
  WhaTicket. Conteúdo errado se corrige editando; pedido LGPD do titular se atende anonimizando (UPDATE), nunca
  apagando. O banco recusa DELETE e TRUNCATE nessas tabelas (gatilho `bloqueia_exclusao`) e não aceita política
  de retenção ativa para elas (`data_retention_policies_interacoes_nunca_apagadas`), migration
  `20261210213000_retencao_mantem_historico_de_interacoes.sql`. Motivo: em 10/12/2026 a retenção de 3 anos
  apagou 12.027 atividades do Bitrix, que foram restauradas pela auditoria.

## 9. Dúvidas em aberto
- Pesquisa de existência: mostrar o nome do vendedor dono? Ter um botão "pedir ao gestor"?
- Carteira inicial: usar a que já está no Singu (`customers.vendedor_id`, 12 vendedores)?
