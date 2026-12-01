# MKT-041 — o que as 59 regras de automação realmente fariam

> Medido no banco canônico `pgxfvjmuubtbowutlide` em 01/12/2026, por query direta.
>
> **Atualização de 01/12/2026, depois da PR #410.** O `trigger_config` das 19 regras foi
> normalizado de `"negativo"` para `"negative"`, e as 3001 interações gravadas como
> `"positivo"` viraram `"positive"`. Isso corrigiu o contrato, que era pré-condição, mas
> **não mudou a conclusão deste documento**: as 19 regras continuam sem ter o que disparar.
> Reconferido depois da normalização: `interactions` tem 10.458 linhas com sentimento,
> **zero** delas `negative`, última escrita em **02/04/2026** e **0** nos últimos 30 dias.
> Onde eu disse ao dono que a #410 "faz as 19 automações dispararem pela primeira vez",
> estava errado: sem produtor gravando sentimento, o gatilho segue em 0. O ganho real e
> verificado da #410 é outro — os 3001 positivos passaram a aparecer na interface.
> A auditoria de 28/11 classificou `MKT-041` como ❌ com a recomendação "motor real
> (trigger/worker) que leia as regras e execute as ações". **Construir o motor como
> especificado não é a decisão certa**, e este documento mostra por quê, com números.

## 1. O estado das regras

| Medida | Valor |
|---|---:|
| regras em `automation_rules` | 59 |
| regras com `is_active = true` | **59** |
| linhas em `automation_executions` | 0 |
| linhas em `automation_logs` | 0 |

As 59 se distribuem em 5 tipos de gatilho, e **57 delas são 19 cópias de 3 tipos** — uma
cópia por usuário, com `conditions` vazio (`[]`). Só o `trigger_config` diferencia.

## 2. Quantos candidatos cada gatilho tem hoje

| Gatilho | Regras | `trigger_config` | Ação | Candidatos reais hoje |
|---|---:|---|---|---:|
| `health_score_drop` | 19 | `{"threshold":30}` | `create_alert` crítico **+** `send_notification` | **1.001 contatos** |
| `cadence_overdue` | 19 | `{"days_overdue":3}` | `create_alert` médio | **0** |
| `interaction_sentiment` | 19 | `{"sentiment":"negativo"}` | `create_alert` alto | **0** |
| `disc_high_compatibility` | 1 | `{"min_score":80}` | `create_insight` oportunidade | **0** |
| `objection_keywords` | 1 | `{"keywords":["mas","talvez","vou pensar","não sei"]}` | `create_hidden_objection` | **0** (7 dias) |

Ou seja: **4 dos 5 gatilhos não produzem nada**, e o quinto produz mais de mil alertas
críticos de uma vez.

## 3. Por que ligar o motor hoje seria um erro

### 3.1 `health_score_drop` viraria enxurrada no sino

`health_alerts` tem **102.098 linhas**, e **1.001 contatos distintos** com
`health_score < 30`. O cron `check-health-alerts` roda de hora em hora e grava entre
422 e 588 linhas por execução (confirmado na auditoria de 29/11 por `net._http_response`).

Um motor que crie um alerta por candidato dispara, na primeira execução, **1.001 alertas
de prioridade `critical` mais 1.001 notificações** — para dado que já tem tela própria
(`health_alerts`). Na segunda hora, o `check-health-alerts` repõe o estoque.

Qualquer motor aqui precisa, no mínimo: idempotência por `(rule_id, entity_id)` usando
`automation_logs`, teto por execução, e um limiar de negócio decidido pelo dono — 30 é o
valor que veio no seed, não uma escolha informada.

### 3.2 `interaction_sentiment` não tem como disparar — nunca

O `trigger_config` pede `sentiment = "negativo"`. Valores que existem em
`interactions.sentiment`:

| valor | linhas | período |
|---|---:|---|
| `neutral` | 7.454 | 15/12/2025 → 02/04/2026 |
| `positivo` | 3.001 | 05/02/2026 → 22/03/2026 |
| `positive` | 3 | 01/04/2026 |

Três problemas de uma vez:

1. **`negativo` não existe em forma nenhuma.** Nem `negativo`, nem `negative`: zero linhas.
2. **O contrato do código é em inglês:** `src/types/index.ts:9` define
   `type SentimentType = 'positive' | 'neutral' | 'negative'`. O `trigger_config` das 19
   regras está em português, então não casaria nem se houvesse dado negativo.
3. **Há dois produtores com idiomas diferentes:** 3.001 linhas `positivo` contra 3
   `positive`. E **nada escreve `sentiment` desde 02/04/2026** — oito meses.

Corrigir o `trigger_config` para `negative` é um `UPDATE` de uma linha, mas não resolve:
sem produtor gravando sentimento, continua 0.

### 3.3 `cadence_overdue`, `disc_high_compatibility` e `objection_keywords` estão sem dado

- `contact_cadence` não tem nenhuma linha com `next_contact_due` vencido há 3 dias.
- `vw_disc_compatibility` não tem nenhuma linha com `compatibility_score >= 80`.
- Nenhuma interação dos últimos 7 dias casa com as palavras-chave de objeção.

Essas três regras funcionariam, mas hoje não têm o que processar.

## 4. Decisão que falta, e é do dono

O motor é construível: as 4 ações (`create_alert`, `create_insight`,
`create_hidden_objection`, `send_notification`) são todas gravação interna, sem integração
externa. `create_hidden_objection` inclusive resolveria o `hidden_objections` sem produtor
(`IA-002`…`011`).

O que falta não é código, é decisão:

1. **Qual limiar de `health_score` merece alerta no sino?** Com 30, são 1.001 contatos.
   Um valor mais baixo, ou só a queda recente, ou só os contatos da carteira de quem vê o
   alerta — são respostas diferentes com volumes muito diferentes.
2. **Alerta de saúde deve ir para o sino, ou a tela `health_alerts` já basta?** Hoje o
   dado já é mostrado; o motor duplicaria o canal.
3. **Vale ligar as 19 cópias de cada regra, ou uma por usuário é seed e não intenção?**
   `conditions` vazio nas 57 sugere seed.

Enquanto isso não for respondido, o caminho seguro é um motor com **dry-run por padrão**:
ele mede e registra em `automation_executions` o que faria, sem gravar alerta nenhum, e o
dono liga regra por regra com o limiar que escolher.

## 5. Como reproduzir estes números

```sql
-- distribuição das regras
SELECT trigger_type, count(*), (array_agg(trigger_config))[1], (array_agg(actions))[1]
FROM public.automation_rules GROUP BY trigger_type ORDER BY 2 DESC;

-- candidatos por gatilho
SELECT
 (SELECT count(*) FROM public.contact_cadence WHERE next_contact_due < now() - interval '3 days') AS cadence_vencida_3d,
 (SELECT count(DISTINCT contact_id) FROM public.health_alerts WHERE health_score < 30) AS health_abaixo_30,
 (SELECT count(*) FROM public.vw_disc_compatibility WHERE compatibility_score >= 80) AS disc_compat_80,
 (SELECT count(*) FROM public.interactions WHERE sentiment ILIKE '%negativ%') AS interacoes_negativas;

-- valores reais de sentimento
SELECT sentiment, count(*), min(COALESCE(data_interacao, created_at))::date,
       max(COALESCE(data_interacao, created_at))::date
FROM public.interactions WHERE sentiment IS NOT NULL GROUP BY 1 ORDER BY 2 DESC;
```
