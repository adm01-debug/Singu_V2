# Scorecard, top 10, roadmap e nota final

## 1. Scorecard

```
+----+------------------------------+------+------+------------+----------+
| #  | Dimensao                     | Peso | Nota | 0........10| Situacao |
+----+------------------------------+------+------+------------+----------+
|  1 | Arquitetura                  |  x2  | 5,5  | #####+.... | atencao  |
|  2 | Autenticacao                 |  x3  | 6,0  | ######.... | bom      |
|  3 | Autorizacao                  |  x3  | 5,0  | #####..... | atencao  |
|  4 | Banco de Dados               |  x2  | 4,5  | ####+..... | atencao  |
|  5 | CI/CD                        |  x1  | 4,5  | ####+..... | atencao  |
|  6 | Data Integrity               |  x3  | 4,5  | ####+..... | atencao  |
|  7 | Documentacao                 |  x1  | 5,0  | #####..... | atencao  |
|  8 | Infraestrutura/DevOps        |  x1  | 4,0  | ####...... | atencao  |
|  9 | Logging/Monitoring           |  x1  | 3,5  | ###+...... | critico  |
| 10 | Observabilidade              |  x1  | 3,5  | ###+...... | critico  |
| 11 | Logica de Negocio            |  x1  | 4,0  | ####...... | atencao  |
| 12 | Manutenibilidade             |  x1  | 5,0  | #####..... | atencao  |
| 13 | Operacionalidade             |  x1  | 4,5  | ####+..... | atencao  |
| 14 | Performance                  |  x1  | 5,0  | #####..... | atencao  |
| 15 | Qualidade de Codigo          |  x1  | 6,5  | ######+... | bom      |
| 16 | Seguranca                    |  x3  | 5,0  | #####..... | atencao  |
| 17 | Testes                       |  x2  | 6,0  | ######.... | bom      |
| 18 | Tipagem                      |  x2  | 6,5  | ######+... | bom      |
| 19 | Validacao                    |  x2  | 5,0  | #####..... | atencao  |
| 20 | Operacoes (processos)        |  x1  | 4,0  | ####...... | atencao  |
+----+------------------------------+------+------+------------+----------+
|      NOTA GERAL PONDERADA                 | 5,0  | #####..... | atencao  |
+-------------------------------------------+------+------------+----------+
```

Legenda: `#` vale 1 ponto e `+` vale meio. Situação: crítico abaixo de 4; atenção de 4 a 5,9; bom de
6 a 7,9; ótimo de 8 para cima. O quadro está sem acento para não desalinhar.

### Conta da nota ponderada

| Grupo | Dimensões e notas | Soma das notas | Peso | Pontos |
|---|---|---:|---:|---:|
| Peso 3 | Segurança 5,0 · Autenticação 6,0 · Autorização 5,0 · Data Integrity 4,5 | 20,5 | ×3 | 61,5 |
| Peso 2 | Banco de Dados 4,5 · Tipagem 6,5 · Validação 5,0 · Testes 6,0 · Arquitetura 5,5 | 27,5 | ×2 | 55,0 |
| Peso 1 | CI/CD 4,5 · Documentação 5,0 · Infraestrutura 4,0 · Logging 3,5 · Observabilidade 3,5 · Lógica de Negócio 4,0 · Manutenibilidade 5,0 · Operacionalidade 4,5 · Performance 5,0 · Qualidade de Código 6,5 · Operações 4,0 | 49,5 | ×1 | 49,5 |
| **Total** | | | **33** | **166,0** |

**166,0 ÷ 33 = 5,03, arredondado para 5,0.** A média simples, sem peso, é 4,9.

Nenhuma dimensão recebeu 9 ou 10: em nenhuma houve evidência repetida no tempo que sustentasse.

## 2. Top 10 ações por retorno sobre o esforço

Ordem: quanto risco de dado ou de segurança a ação fecha, dividido pelo trabalho que dá.

| # | Ação | O que muda para o negócio | Esforço | Depende do dono? |
|---|---|---|---|---|
| 1 | **SEG-1** "Pergunte ao CRM" lendo com a identidade do usuário (contenção: desligar ou restringir a administradores até corrigir) | fecha a leitura de dado de outros vendedores | P para conter, M para corrigir | sim: desligar afeta o uso; a correção tem migration |
| 2 | **AZ-1** travar as colunas de vínculo em `profiles` | o vendedor não troca a própria carteira | P | sim: migration em produção |
| 3 | **INF-1** tirar da Vercel a chave de serviço e a senha do banco, e trocar as chaves | a chave que ignora toda a proteção sai de onde não é usada | P | sim: segredos |
| 4 | **CI-1 e CI-2** tirar a produção da esteira de PR e avisar quando a `main` quebra | uma PR não trava nem altera o banco real; o dono sabe no dia que o CI quebrou | M | sim: CI e segredos |
| 5 | **LOG-1** sonda externa e alerta entregue ao dono | queda avisada em minutos | P | não |
| 6 | **SEG-2** ligar as varreduras de segredo e de código do GitHub | segredo colado por engano é barrado no envio | P | sim: pode ter custo de licença |
| 7 | **DI-1 e VAL-1** CNPJ único e com dígito validado | fim dos 433 CNPJs repetidos entre ativas e da entrada de novos | M | sim: mesclar dado e migration |
| 8 | **AUT-1** segundo fator de administrador cobrado no servidor | senha de administrador vazada não abre o sistema | M | sim: migration; decidir se vale para todos |
| 9 | **BD-1** consultas lentas de empresas, contatos e tarefas | telas principais deixam de esperar de 1 a 2,5 s | M | sim: índice em produção |
| 10 | **DI-5 e OPE-1** cópia externa, recuperação a um ponto no tempo e ensaio mensal | perda máxima de dado conhecida e provada | M | sim: custo |

## 3. Roadmap em 3 ondas

Os códigos apontam para as ações descritas nos arquivos 2 a 5. As notas projetadas são estimativa
do auditor, não medição: valem se as ações da onda forem concluídas com o critério de aceite.

### 🔴 Onda 1 — ganhos rápidos (1 a 3 dias)

Objetivo: fechar o que está aberto em produção e passar a ser avisado.

| Ação | Resumo |
|---|---|
| SEG-1 (contenção) | restringir ou desligar o "Pergunte ao CRM" até a correção |
| AZ-1, AZ-6 | travar `profiles`; `security_invoker` nas 2 views |
| INF-1 | remover segredos de servidor da Vercel e trocar as chaves |
| SEG-2 | ligar varredura de segredos e de código |
| SEG-3 | fechar o redirecionamento aberto |
| CI-2 | consertar a matriz de RLS e avisar quando a `main` falha |
| LOG-1 | sonda externa e alerta entregue |
| AUT-2 | troca obrigatória de senha que não pode ser pulada |
| DI-7 | teste de regressão de "interações nunca são apagadas" |
| OBS-4 | corrigir a impressão digital do erro |

Nota projetada ao fim da onda: cerca de 5,5.

### 🟠 Onda 2 — Sprint 1 (1 a 2 semanas)

Objetivo: tirar a produção do caminho dos testes, proteger o cadastro central e a entrada no sistema.

| Ação | Resumo |
|---|---|
| SEG-1 (correção) | execução com o token do usuário e função `SECURITY INVOKER` |
| CI-1, CI-3, CI-4, CI-5, CI-7 | CI fora da produção; portão antes do deploy; deploy de funções e migrations com aprovação |
| DI-1, VAL-1 | mesclar duplicados; CNPJ único e validado |
| AUT-1, AUT-3, AUT-4, AUT-6 | segundo fator no servidor; limpeza de cache; PKCE; token do MCP conferido no banco |
| AZ-3, AZ-4 | revisar as 137 policies abertas; tarefas globais só por agendador ou administrador |
| BD-1, BD-3 (duplicados), BD-4 | consultas lentas; índices duplicados; ledger igual ao repositório |
| DI-5, OPE-1 | cópia externa, ponto no tempo e ensaio mensal |
| SEG-4, SEG-5, SEG-6 | IP confiável; erro genérico; webhooks com assinatura |
| LOG-2, LOG-3 | job falhando vira aviso; log estruturado sem dado pessoal |
| VAL-2, TST-4, QC-3 | esquema nas 37 funções; todos os testes no CI; erro visível nas telas de segurança |
| PROC-1, PROC-2 | revisão proporcional ao risco; incidentes registrados |

Nota projetada ao fim da onda: cerca de 6,4.

### 🟡 Onda 3 — Sprint 2 (2 a 4 semanas)

Objetivo: integridade profunda, ambiente de teste, observabilidade e regra de negócio no servidor.

| Ação | Resumo |
|---|---|
| DI-2, DI-3, DI-4 | auditoria com autor; gravações em transação; um gatilho por finalidade |
| BD-2, BD-3 (sem uso), BD-6 | `audit_log` particionado; índices sem uso; folga de conexões |
| INF-2, INF-3 | ambiente de teste separado; menor privilégio no CI |
| TST-1, TST-2, TST-3 | E2E de escrita; teste de cálculo das regras; piso por pasta |
| OBS-1, OBS-2, OBS-3 | erros com versão; rastreio ponta a ponta; metas medidas |
| LN-1, LN-2, LN-3, LN-5 | uma implementação por regra; fechamento no servidor; fuso único; cálculos completos |
| PERF-2, PERF-3 | paginação no servidor; uma camada de repetição |
| OPE-2, OPE-3 | rollback ensaiado; deploy reprodutível |
| TIP-1, VAL-3, AZ-5 | tipos conferidos no CI; formulários com esquema do domínio; permissão por rota |
| DOC-1, PROC-3 | documentos corrigidos; um documento de processo |

Nota projetada ao fim da onda: cerca de 7,5.

### 🟢 Backlog (depois das 3 ondas)

ARQ-1, ARQ-2, ARQ-3, ARQ-4 · AUT-5 · CI-6 · DI-6, DI-8 · DOC-2, DOC-3, DOC-4 · INF-4, INF-5 · LOG-4, LOG-5 ·
LN-4 · MAN-1, MAN-2, MAN-3, MAN-4 · OPE-4 · PERF-4 · QC-1, QC-2, QC-4 · SEG-7, SEG-8 · TST-5 ·
TIP-2, TIP-3, TIP-4 · VAL-4 · PROC-4, PROC-5.

AZ-2, BD-5 e PERF-1 não aparecem nas ondas porque são a mesma ação que SEG-1, DI-4 e BD-1.

Chegar a 10 em qualquer dimensão pede, além das ações, prova no tempo: três meses de ensaio de
restauração com evidência, um trimestre de metas medidas, `main` verde com entrega rastreável.

## 4. Nota final

**5,0 de 10.** O Singu V2 é um sistema grande, em produção, com base técnica melhor do que a média
em tipagem, lint, RLS e cabeçalhos de segurança, e com as regras que o dono decidiu em dezembro
implementadas no lugar certo. O que segura a nota na metade não é falta de recurso, é falta de
fechamento: um caminho de leitura que ignora a proteção por usuário, um vínculo de carteira que o
próprio vendedor pode trocar, testes que rodam dentro do banco real com credencial administrativa,
uma esteira vermelha que não avisa ninguém, um cadastro central com 433 CNPJs repetidos e nenhuma
sonda que diga quando o sistema caiu. Quase tudo isso se resolve com mudanças pequenas e bem
delimitadas: a primeira onda cabe em 1 a 3 dias e fecha os riscos abertos. Com as três ondas
concluídas, a estimativa é chegar perto de 7,5; passar disso depende de reduzir o tamanho do sistema
ao que o negócio usa e de provar, mês após mês, que backup, alerta e entrega funcionam.
