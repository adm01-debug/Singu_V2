# Fonte única de dados: Produtos (Promo Gifts V4), Empresas/Contatos (Singu V2) e Colaboradores (Departamento Pessoal V3)

Medido em **07/12/2026** direto nos bancos de produção via REST (`Prefer: count=exact`).
Nenhum número aqui é estimativa.

## Regra

Cada domínio tem **um dono**. Quem precisa do dado **lê do dono** ou, quando isso não é
possível, mantém um **espelho explícito** (campo de origem + rotina de sincronização).
Nunca dois cadastros editáveis sobre o mesmo tema: isso cria duas verdades, e a segunda
verdade é sempre a errada em algum momento.

| Domínio | Banco dono | Projeto Supabase | Espelhos |
|---|---|---|---|
| Produtos, variações, personalizações, preços | **Promo Gifts V4** | `doufsxqlfjyuvxuezpln` | `sync-product-catalog` (Singu V2), `product_*` de leitura no CRM |
| Empresas (clientes, fornecedores, transportadoras) e contatos | **Singu V2** | `pgxfvjmuubtbowutlide` | `crm-db-bridge` (Promo Gifts V4), `bitrix_company_id`/`bitrix_users` (Bitrix24), `sync-crm-queue` |
| Colaboradores (efetivo e cargos) | **Departamento Pessoal V3** | `frjbfeamybqsejlvmqbl` | nenhum hoje — ver §3 |

Regra de ouro: **mock nesses domínios é bug**. Se uma tela precisa de empresa, contato,
produto ou colaborador, ela lê do dono ou do espelho rastreável — nunca de seed local.

---

## 1. Produtos — Promo Gifts V4 (`doufsxqlfjyuvxuezpln`)

| Tabela | Linhas | Papel |
|---|---|---|
| `products` | **8.481** | catálogo de produtos |
| `product_variants` | **21.178** | variações (cor, tamanho, SKU) |
| `personalization_techniques` | **11** | técnicas de personalização |
| `product_customization_prices` | **28.449** | preço por produto × técnica × faixa |
| `print_area_techniques` | **25.428** | área de impressão × técnica, com dimensões |
| `tecnicas_gravacao` | **17** | catálogo de técnicas usado pela simulação |
| `tabela_preco_gravacao_oficial` | **92** | tabela de preço de gravação vigente |

> **`personalization_locations` e `personalization_sizes` não existem em produção**
> (PostgREST devolve `PGRST205`). Elas só aparecem em
> `supabase/migrations/20251214201605_...sql` e nenhum arquivo de `src/` as
> consulta. A origem real de área/tamanho de personalização é `print_area_techniques`,
> lida por `src/hooks/simulation/usePrintAreas.ts:39`. Não recriar as duas tabelas:
> seria uma terceira verdade sobre o mesmo tema.

Tabelas de apoio: `product_images`, `product_materials`, `product_components`,
`product_component_locations`, `product_group_*`, `product_fiscal`, `product_ai*`,
`color_groups`, `color_variations`, `color_nuances`, `personalization_technique_mappings`,
`product_technique_pricing_tiers`, `supplier_*`.

**Personalização é sempre produto × técnica × local × tamanho.** Preço de gravação só existe
em `product_customization_prices`; qualquer outra tabela com preço de personalização é
espelho e precisa apontar para cá.

---

## 2. Empresas e contatos — Singu V2 (`pgxfvjmuubtbowutlide`)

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
-- transportadora (com o detalhe logístico)
select c.*, t.* from companies c join carriers t on t.company_id = c.id;
```

Uma empresa pode ser cliente **e** fornecedor **e** transportadora ao mesmo tempo — os
três booleanos não são mutuamente exclusivos. Tela que "escolhe um tipo" deve gravar os
booleanos, nunca substituir a linha.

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

### Como os outros sistemas leem daqui

- **Promo Gifts V4**: `src/lib/crm-db.ts` → Edge Function `crm-db-bridge`, com feature flag
  `crmDbBridge` (kill-switch) e circuit breaker. Não há cópia de `companies`/`contacts`
  no projeto `doufsxqlfjyuvxuezpln`; toda leitura de empresa/contato sai por esse caminho.
- **Bitrix24**: espelho reverso. `companies.bitrix_company_id` guarda o id do Bitrix e
  `bitrix_users` mapeia usuário. Bitrix é **destino**, Singu V2 é a fonte.

---

## 3. Colaboradores e cargos — Departamento Pessoal V3 (`frjbfeamybqsejlvmqbl`)

Todo colaborador da Promo Brindes (efetivo, estagiário, terceiro com vínculo) e o cargo
que ele ocupa vêm daqui — inclusive salário, admissão, desligamento e hierarquia.

| Tabela | Papel |
|---|---|
| `colaboradores` | vínculo: `nome`, `matricula`, `cpf`, `cargo` (texto), `departamento` (texto), `status`, `data_admissao`, `data_demissao`, `gestor_id`, `email`, `telefone` |
| `cargos` | catálogo de cargos: `nome`, `cbo`, `nivel`, faixa salarial |
| `departamentos` | estrutura: `nome`, `centro_custo`, `gestor_id`, `departamento_pai_id` |
| `colaboradores_historico` | trilha de alteração (cargo, salário, lotação) |

Regras de leitura para qualquer outro sistema:

- **Quem está ativo**: `status = 'ativo'` (valores válidos: `ativo`, `ferias`, `afastado`,
  `desligado`, `admissao`). Nunca filtrar por `data_demissao is null` sozinho — desligado
  tem `data_demissao` mas status também muda.
- **Cargo do colaborador** é o texto `colaboradores.cargo`; o catálogo com CBO e nível é
  `cargos`. Tela de RH mostra os dois; tela de outro sistema mostra nome + cargo.
- **CPF e salário são PII**: `colaboradores` tem projeção de PII por papel
  (`20261203330000_colaboradores_projecao_pii_por_papel.sql`). Consumidor externo recebe
  apenas `id`, `nome`, `cargo`, `departamento`, `status`, `email` corporativo.
- **Id do colaborador é a chave de referência** para outros sistemas. Espelho, se existir,
  guarda `departamento_pessoal_colaborador_id` e nunca deixa editar nome/cargo localmente.

Hoje **nenhum outro sistema tem colaborador cadastrado em próprio banco**. Se aparecer
campo de "vendedor", "atendente", "responsável" em outro sistema, a lista de pessoas deve
vir de cá; o sistema de origem guarda apenas o id.

---

## 4. Cuidados

- **Soft delete**: `companies.deleted_at`. Filtrar `deleted_at is null` em toda leitura
  de negócio, senão empresa excluída continua aparecendo.
- **Duplicidade** por `cnpj_base` (matriz/filial) usa `matriz_id`/`is_matriz` — não
  deduplicar por CNPJ completo.
- `companies` também guarda dados de RF (`situacao_rf`, `porte_rf`, `capital_social`),
  enriquecimento de IA (`vak_profile`, `metaprogram_profile`) e espelho do Bitrix
  (`bitrix_company_id`). Não são fonte de verdade para cadastro.
- `staging_bitrix_companies` e `supplier_products_raw*` são **staging**, não catálogo.
- **Contato de contato center não é contato de CRM.** O `hello.contacts`
  (`cfmlmcdyjuotqobjapng`) é a agenda telefônica do atendimento (nome, telefone, e-mail,
  empresa em texto livre); não existe vínculo com `companies`/`contacts` do Singu V2.
  Unificar é trabalho pendente, não um caminho já implementado.

## 5. Quando o espelho é inevitável

1. O espelho **nunca** recebe edição pelo lado espelho: campo de origem obrigatório
   (`companies.id` ou `colaboradores.id`) e colunas de espelho marcadas como leitura.
2. A sincronização é **idempotente** e roda por rotina (cron/edge), registrando
   `synced_at` e o motivo da última falha.
3. Divergência se resolve no dono. Se o espelho divergir, o espelho está errado.
