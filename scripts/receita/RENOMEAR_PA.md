# Nome do PA no padrão "Singular | PA Cidade/UF - NN"

Regra do dono (06/12/2026): o nome do PA no CRM (`companies.nome_crm`, `tipo_cooperativa = 'PAC'`) é
**"Sicoob X | PA Cidade/UF - NN"**. Exemplo: `Sicoob Aliança | PA Manoel Ribas/PR - 13`. Vale para Sicredi,
Cresol, Unicred, Ailos etc., com o nome da singular no lugar de "Sicoob X".

`renomear_pa_padrao.py` faz isso em dois grupos:

| Grupo | O que é | O que o script faz |
|---|---|---|
| A | nome no padrão de outubro (`… \| PA Cidade - NN`, sem UF) | acrescenta a UF do endereço do próprio PA. A cidade do nome tem de bater com a do endereço (sem acento e sem caixa); se não bater ou se a UF for ambígua, o PA vai para `A_excecoes.csv` e não muda |
| B | nome fora de padrão | monta o nome novo com a singular, a cidade/UF e o número do PA e classifica: **CONFIÁVEL** (as 3 partes confirmadas por 2 fontes, sem divergência), **PROVÁVEL** (alguma parte com 1 fonte ou divergente) ou **SEM DADOS** |
| — | Unimed, agro e bancos | não são PA de cooperativa de crédito: vão para `fora_de_credito.csv`, sem renomear |

Fontes conferidas: endereço (`company_addresses` + `cidades`), Receita (`extra_data_rf`), IBGE do BCB gravado em
`merge_notes`, vínculo `singular_id`, singular dona da raiz do CNPJ do PA, campo `numero_cooperativa` e as planilhas
auditadas do BCB/sites oficiais (`*_AGENCIAS_AUDITADAS_2026-10.xlsx`, por CNPJ do PA ou por nº da cooperativa + nº do PA).

## Como rodar

A conexão vem só da variável `SINGU_DB_URL`. Dependências: `psycopg` 3 e `openpyxl`.

```bash
# simulação (padrão): não grava nada; a sessão é aberta como somente leitura
SINGU_DB_URL=... python3 scripts/receita/renomear_pa_padrao.py --planilhas "<pasta 04 - Dados>" --saida <pasta>

# gravação: só A (UF) e B CONFIÁVEL, um lote de 500 por transação
SINGU_DB_URL=... python3 scripts/receita/renomear_pa_padrao.py --planilhas "<pasta 04 - Dados>" --saida <pasta> --aplicar

# desfazer o que este script gravou (sem --aplicar só conta)
SINGU_DB_URL=... python3 scripts/receita/renomear_pa_padrao.py --saida <pasta> --reverter --aplicar
```

Saída em `--saida`: `RELATORIO.md`, `A_recebem_uf.csv`, `A_excecoes.csv`, `B_simulacao.csv`, `fora_de_credito.csv`.

## Garantias

- **Reversível:** o nome antigo fica em `extra_data_rf.nome_pa_padrao` (`anterior`, `novo`, `regra`, `em`). Não usamos
  `merge_notes` porque nos PAs ele é texto livre separado por `|`, o mesmo caractere do nome. Se `extra_data_rf` é
  objeto, continua objeto; se é texto com JSON dentro, continua texto.
- **Idempotente:** depois de gravado, o nome já está no padrão novo e o PA é ignorado. Rodar 2 vezes não muda nada.
- **Sem atropelar:** cada linha só é alterada se o nome e o `extra_data_rf` ainda forem os lidos na análise.
- **Sem duplicar:** se o nome novo for igual ao de outro PA (cadastro duplicado), nenhum dos dois é gravado.

Testes das regras (sem banco): `python3 -m unittest scripts/receita/test_renomear_pa_padrao.py`.
