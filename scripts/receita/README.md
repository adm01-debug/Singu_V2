# Preenchimento de dados da Receita (BigQuery)

`preencher_receita_bigquery.py` completa no Singu os dados da Receita que estão **vazios** nos clientes:
data de abertura, natureza jurídica, porte, situação, CNAE principal e secundários e capital social.
A fonte é a base pública `basedosdados.br_me_cnpj`, no BigQuery.

- **Só preenche, nunca sobrescreve.** Quando o valor existe nos dois lados e é diferente, a diferença vai
  para `divergencias.csv` e não é aplicada.
- **PA de cooperativa:** o capital social é da singular e não é copiado. Razão social e nomes nunca são alterados.
- **Rastro:** cada empresa alterada recebe `extra_data_rf.rf_bigquery` com a data da base, o momento e os
  campos preenchidos. Os CNAEs inseridos levam `origem = receita_bigquery_<data>`.
- **Custo:** cada consulta tem teto de 200 GB. Na prática, a consulta por partição sai perto de zero.
- **Base defasada:** a carga pública completa mais recente é de 11/01/2026. Para a situação atual, usar o CNPJá.

```bash
# simulação (padrão, não grava nada)
SINGU_DB_URL=... GOOGLE_APPLICATION_CREDENTIALS=... python3 scripts/receita/preencher_receita_bigquery.py --saida /tmp/rf
# gravação
... python3 scripts/receita/preencher_receita_bigquery.py --saida /tmp/rf --aplicar
```

O script gera `RELATORIO.md`, `alteracoes.csv` e `divergencias.csv` na pasta de saída. Dependências:
`google-cloud-bigquery` e `psycopg[binary]`.

**Reverter:** apague os CNAEs com `origem like 'receita_bigquery_%'`. Nas empresas com
`extra_data_rf ? 'rf_bigquery'`, volte a `NULL` os campos listados em `extra_data_rf->'rf_bigquery'->'campos'`.
