# Auditoria técnica do Singu V2 em 20 dimensões (25/12/2026)

> Rodada nova dentro de `docs/auditoria/`. Não substitui o backlog vivo de itens abertos
> (`docs/auditoria/atualizacao-2026-12-14/README.md`); onde um achado daqui já tem item lá, o código
> do item aparece entre parênteses (ex.: INFR-048). Só documentação: nada de código, workflow ou
> banco foi alterado por esta auditoria. Toda leitura do banco de produção foi `SELECT`.

## Resultado em uma tela

**Nota geral ponderada: 5,0 / 10.**

O sistema funciona e tem engenharia séria em vários pontos: RLS ligada em 470 de 470 tabelas,
TypeScript em modo estrito com zero `any`, CI com mais de 30 verificações, cabeçalhos de segurança
corretos em produção, e a regra "interações nunca são apagadas" imposta por gatilho no banco
(conferido ao vivo). A nota fica na metade por dois motivos: há riscos de segurança e de dado
abertos em produção, e ninguém é avisado quando algo quebra.

### As 3 lacunas mais graves

1. **O "Pergunte ao CRM" consegue ler dado de outros usuários.** O SQL que a IA gera roda com a
   chave de serviço, que ignora a RLS. A única barreira é um filtro de texto, e ele aceita formas que
   anulam o filtro por usuário. Detalhe em [Segurança, SEG-1](05_DIMENSOES_16_A_20.md).
2. **O vendedor consegue trocar o próprio vínculo de carteira.** A tabela `profiles` deixa o usuário
   alterar qualquer coluna da própria linha, inclusive a que decide quais clientes ele enxerga.
   Detalhe em [Autorização, AZ-1](02_DIMENSOES_01_A_05.md).
3. **Os testes de cada PR rodam dentro do banco de produção com credencial administrativa, e a
   `main` ficou vermelha em 5 envios seguidos sem aviso a ninguém.** O deploy do site continua saindo
   mesmo com o CI vermelho. Detalhe em [CI/CD, CI-1 a CI-3](02_DIMENSOES_01_A_05.md).

Logo atrás: 433 CNPJs repetidos entre empresas ativas do cadastro central (DI-1); nenhum aviso externo de queda e nenhum
alerta entregue a uma pessoa (LOG-1); chave de serviço e senha do banco guardadas no projeto do site
na Vercel, que não precisa delas (INF-1); varredura de segredos e de código desligadas no GitHub
(SEG-2); só 1 dos 18 usuários com segundo fator verificado, havendo 2 administradores (AUT-1).

### O que está bom e deve ser preservado

- RLS em 100% das tabelas de `public`; 0 funções `SECURITY DEFINER` sem `search_path`; papéis em
  tabela própria, só administrador grava papel.
- Cadastro de usuário restrito por domínio de e-mail no próprio banco (gatilho ativo); os 18
  usuários são de um único domínio.
- Cabeçalhos de produção conferidos ao vivo: HSTS de 2 anos, CSP sem `unsafe-inline` em script,
  `frame-ancestors 'none'`, `nosniff`.
- Zero segredo escrito em código nas pastas varridas; CORS por lista de origens em 118 de 122
  funções; proteção contra SSRF compartilhada.
- Tipos de dinheiro em `numeric` e datas em `timestamptz` em todo o banco (0 colunas
  `timestamp` sem fuso).

## Ordem de leitura

A ordem é a pedida no roteiro da auditoria: inventário, dimensões, scorecard, top 10, roadmap, nota final.

| # | Arquivo | Conteúdo |
|---|---|---|
| 1 | [01_INVENTARIO.md](01_INVENTARIO.md) | Fase 0: o que existe, medido |
| 2 | [02_DIMENSOES_01_A_05.md](02_DIMENSOES_01_A_05.md) | Arquitetura, Autenticação, Autorização, Banco de Dados, CI/CD |
| 3 | [03_DIMENSOES_06_A_10.md](03_DIMENSOES_06_A_10.md) | Data Integrity, Documentação, Infraestrutura/DevOps, Logging/Monitoring, Observabilidade |
| 4 | [04_DIMENSOES_11_A_15.md](04_DIMENSOES_11_A_15.md) | Lógica de Negócio, Manutenibilidade, Operacionalidade, Performance, Qualidade de Código |
| 5 | [05_DIMENSOES_16_A_20.md](05_DIMENSOES_16_A_20.md) | Segurança, Testes, Tipagem, Validação, Operações (processos) |
| 6 | [06_SCORECARD_TOP10_ROADMAP.md](06_SCORECARD_TOP10_ROADMAP.md) | Scorecard, nota ponderada, top 10 por ROI, roadmap em 3 ondas, nota final |
| 7 | [07_NAO_AUDITAVEL_DECISOES_E_EVIDENCIAS.md](07_NAO_AUDITAVEL_DECISOES_E_EVIDENCIAS.md) | O que não deu para auditar, decisões que são só do dono, consultas usadas como prova |

## Sobre as "22 dimensões"

O roteiro da auditoria fala em 22 dimensões, mas descreve 20. Esta auditoria cobre as 20 descritas,
na ordem do roteiro. Nenhuma dimensão foi inventada para completar 22.

## Escopo e método

- **Código:** repositório `adm01-debug/Singu_V2`, lido no commit `95ff461` (24/12/2026, 13h51 de
  Brasília). Durante a auditoria a `main` avançou até `a0d432e` (25/12, 03h40); a diferença são 4
  arquivos de workflow e de documentação de CI, sem efeito nas citações de código. As citações
  `arquivo:linha` passaram pelo verificador do repositório (o arquivo existe e tem a linha).
- **Banco:** produção, projeto Supabase `pgxfvjmuubtbowutlide`, lido em 25/12 entre 03h e 04h de
  Brasília pelo conector de banco, somente com `SELECT` em catálogo e contagens. As consultas estão
  no arquivo 7.
- **GitHub:** configurações do repositório, proteção de branch, secrets (só nomes), alertas e
  execuções do Actions, lidos pela API.
- **Vercel:** projeto `singu-v2`, deployments, nomes de variáveis de ambiente (valores não foram
  lidos nem decifrados), firewall e cabeçalhos da página em produção.
- **Sentry:** as duas organizações da conta foram consultadas; não existe projeto do Singu nelas.

### O que não foi executado

- A suíte de testes não foi rodada localmente (instalar as dependências do projeto depende de
  autorização). O estado dos testes vem das execuções reais do GitHub Actions.
- Nenhuma falha de segurança foi explorada em produção. Onde o achado vem de leitura de código ou de
  configuração, o texto diz isso.
- Não foi feito build local; tamanho de bundle e Lighthouse vêm da configuração dos gates, não de
  medição nova.

### Regras seguidas

- Nenhuma nota 10 sem evidência; nenhuma nota para o que não pôde ser lido (vira "NÃO AUDITÁVEL"
  no arquivo 7, com o que falta para auditar).
- Toda afirmação aponta arquivo e linha, resultado de consulta ou resposta de API. Contagens feitas
  por busca de texto no código estão marcadas como "contagem estática".
- Segredo encontrado é citado por nome, arquivo e linha, nunca por valor. Dado pessoal de terceiros
  não entra no relatório; só contagens.
- O padrão de segurança e de integridade de dados não foi rebaixado pelo tamanho do time. Nas
  demais dimensões a régua considera o contexto: 18 usuários, 7 ativos nos últimos 30 dias, dono que
  não programa e agentes de IA fazendo a engenharia.

## Escalas usadas

**Nota (0 a 10):** 0 a 2 ausente ou perigoso; 3 a 4 existe, com falhas graves; 5 a 6 funcional, com
lacunas relevantes; 7 a 8 bom, com lacunas pontuais; 9 excelente, falta prova no tempo; 10 excelente
e provado por evidência repetida.

**Prioridade:** 🔴 P0 fazer agora (risco de dado ou de segurança aberto) · 🟠 P1 próximo ciclo ·
🟡 P2 ciclo seguinte · 🟢 P3 backlog.

**Esforço:** P até 1 dia · M de 2 a 5 dias · G de 1 a 2 semanas · GG mais de 2 semanas.

**Tipo:** código · config · migration · procedimento.

## Relação com as auditorias anteriores

A pasta `docs/auditoria/` já tinha o plano mestre de julho (`docs/auditoria/00_PLANO_MESTRE_AUDITORIA.md`),
os achados por área (arquivos 01 a 06 e 99) e a atualização de 14/12 com 1.086 itens. Nenhum deles
tem o formato de scorecard por dimensão; por isso esta rodada entra como pasta datada, seguindo a
convenção das outras rodadas. Divergências encontradas entre documentos antigos e o estado real
estão na dimensão Documentação.
