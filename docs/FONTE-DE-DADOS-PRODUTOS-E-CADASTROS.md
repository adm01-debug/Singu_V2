# Fonte única de dados: Produtos (Promo Gifts V4) e Clientes/Fornecedores/Transportadoras (Singu V2)

Medido em **07/12/2026** direto nos bancos de produção via REST (`Prefer: count=exact`).
Nenhum número aqui é estimativa.

## Regra geral

| Domínio | Banco dono | Projeto Supabase |
|---|---|---|
| Produtos, variações, personalizações, preços | **Promo Gifts V4** | `doufsxqlfjyuvxuezpln` |
| Empresas, contatos, fornecedores, transportadoras | **Singu V2** | `pgxfvjmuubtbowutlide` |

Qualquer tela que precise desses dados lê desse banco. Não existe cópia local nem
"dado de exemplo" — mock nesses domínios é bug.

---

## Produtos — Promo Gifts V4 (`doufsxqlfjyuvxuezpln`)

| Tabela | Linhas | Papel |
|---|---|---|
| `products` | **8.481** | catálogo de produtos |
| `product_variants` | **21.178** | variações (cor, tamanho, SKU) |
| `personalization_techniques` | **11** | técnicas de personalização |
| `product_customization_prices` | **28.449** | preço por produto × técnica × faixa |
| `personalization_locations` | _(inacessível via REST)_ | locais de personalização |
| `personalization_sizes` | _(inacessível via REST)_ | áreas/tamanhos de gravação |

Tabelas de apoio: `product_images`, `product_materials`, `product_components`,
`product_component_locations`, `product_group_*`, `product_fiscal`, `product_ai*`,
`color_groups`, `color_variations`, `color_nuances`, `personalization_technique_mappings`,
`product_technique_pricing_tiers`, `supplier_*`.

---

## Clientes / Fornecedores / Transportadoras — Singu V2 (`pgxfvjmuubtbowutlide`)

**Não são três cadastros.** `companies` é uma tabela só, com três papéis booleanos.
`suppliers` e `carriers` são extensões 1:1 por `company_id` (UNIQUE).

| Entidade | Fonte real | Linhas |
|---|---|---|
| Empresas (total) | `companies` | **57.475** |
| ↳ Clientes | `companies.is_customer = true` | **55.301** |
| ↳ Fornecedores | `companies.is_supplier = true` | **754** |
| ↳ Transportadoras | `companies.is_carrier = true` | **114** |
| Contatos (todos os papéis) | `contacts` | **4.755** |
| Detalhe do fornecedor | `suppliers` | 754 (bate com `is_supplier`) |
| Detalhe da transportadora | `carriers` | 114 (bate com `is_carrier`) |
| `clients` (legado) | — | **0** (vazia; não usar) |

Os números fecham: `suppliers` = `is_supplier` = 754 e `carriers` = `is_carrier` = 114.
Somar fornecedores e transportadoras como cadastros separados de empresas
duplica a contagem — sempre leia `companies` e filtre pelo papel.

### Papel do registro

```sql
-- cliente
select * from companies where is_customer = true;
-- fornecedor (com o detalhe de relacionamento)
select c.*, s.* from companies c join suppliers s on s.company_id = c.id;
-- transportadora
select c.*, t.* from companies c join carriers t on t.company_id = c.id;
```

### Contatos

`contacts` não distingue papel: o vínculo é `contacts.company_id`. Para saber se o
contato é de cliente, fornecedor ou transportadora, olhe o papel da empresa dele.

```sql
select ct.*, c.razao_social, c.is_customer, c.is_supplier, c.is_carrier
from contacts ct join companies c on c.id = ct.company_id;
```

### Colunas relevantes

`companies`: `is_customer`, `is_supplier`, `is_carrier`, `cnpj`, `cnpj_base`,
`razao_social`, `nome_fantasia`, `grupo_economico_id`, `matriz_id`, `is_matriz`,
`lead_status`, `lead_score`, `status`, `deleted_at` (soft delete).

`suppliers`: `categoria`, `tipo_fornecedor`, `ramo_atividade`, `produtos`, `servicos`,
`api_url`, `tem_integracao`, `perfil_preco`/`perfil_qualidade`/`perfil_prazo`,
`prazo_entrega_medio`, `pedido_minimo`, `forma_pagamento`, `prazo_pagamento`.

`carriers`: `tipo_transporte`, `estados_atendidos`, `cidades_atendidas`,
`prazo_por_trecho`, `tipo_frete`, `tabela_frete`, `transportadora_validada`,
`data_validacao`, `ultimo_transporte`.

### Avaliações e homologação

`supplier_evaluations`, `supplier_homologations`, `supplier_qualification_config`,
`supplier_risk_assessments`, `supplier_scores`/`_score_history` e os equivalentes
`carrier_*`. As tabelas `*_homologations` e `*_evaluations` estão **vazias** hoje:
o cadastro existe, a avaliação ainda não é usada.

---

## Cuidados

- **Soft delete**: `companies.deleted_at`. Filtrar `deleted_at is null` em toda leitura
  de negócio, senão empresa excluída continua aparecendo.
- **Duplicidade** por `cnpj_base` (matriz/filial) usa `matriz_id`/`is_matriz` — não
  deduplicar por CNPJ completo.
- `companies` também guarda dados de RF (`situacao_rf`, `porte_rf`, `capital_social`),
  enriquecimento de IA (`vak_profile`, `metaprogram_profile`) e espelho do Bitrix
  (`bitrix_company_id`). Não são fonte de verdade para cadastro.
- `staging_bitrix_companies` e `supplier_products_raw*` são **staging**, não catálogo.