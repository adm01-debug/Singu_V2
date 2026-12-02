# 📊 Diagrama Entidade-Relacionamento (ER) — núcleo do CRM

> Gerado a partir do schema real do banco canônico `pgxfvjmuubtbowutlide`, conferido
> em 02/12/2026 com a consulta de "Como regerar" abaixo. O arquivo anterior tinha um
> bloco `erDiagram` **vazio** desde 13/05/2026 (UX-026).
>
> **Escopo:** as 22 tabelas do núcleo do CRM e as chaves estrangeiras **entre elas**.
> O banco tem 431 tabelas em `public`; desenhar todas num só diagrama não é legível.
> Para o inventário completo use `docs/DATA_DICTIONARY.md` e `inventario/estado/`.
>
> Só as colunas de identidade, de dono e de relacionamento aparecem aqui — o tipo e a
> lista completa de colunas de cada tabela estão no dicionário de dados.
>
> **`FK` aqui só marca a chave estrangeira desenhada no diagrama.** Coluna que aponta
> para fora deste escopo, ou que não tem chave estrangeira nenhuma, aparece sem o
> marcador: `user_roles.user_id` referencia `auth.users`; `companies.grupo_economico_id`
> e `deals.loss_reason_id` referenciam tabelas fora do núcleo; `insights.user_id`,
> `life_events.user_id`, `interactions.user_id` e os campos `bitrix_*` não têm chave
> estrangeira para `profiles`.

```mermaid
erDiagram
    profiles {
        uuid id PK
        text email
        integer bitrix_user_id
    }
    user_roles {
        uuid id PK
        uuid user_id
    }
    companies {
        uuid id PK
        uuid user_id FK
        company_status status
        uuid grupo_economico_id
        uuid matriz_id FK
        uuid central_id FK
        uuid singular_id FK
        uuid confederacao_id FK
        integer bitrix_company_id
        timestamptz deleted_at
    }
    contacts {
        uuid id PK
        uuid user_id FK
        uuid company_id FK
        uuid duplicate_of FK
        text email
        integer bitrix_contact_id
        timestamptz deleted_at
    }
    interactions {
        uuid id PK
        uuid user_id
        uuid contact_id FK
        uuid company_id FK
        text title
        text status
    }
    deals {
        uuid id PK
        uuid user_id FK
        uuid company_id FK
        uuid contact_id FK
        uuid loss_reason_id
        text status
    }
    tasks {
        uuid id PK
        uuid user_id FK
        uuid company_id FK
        uuid contact_id FK
        uuid deal_id FK
        uuid parent_task_id FK
        text title
        text status
    }
    proposals {
        uuid id PK
        uuid user_id FK
        uuid company_id FK
        uuid contact_id FK
        uuid deal_id FK
        text status
    }
    meetings {
        uuid id PK
        uuid user_id FK
        uuid company_id FK
        uuid contact_id FK
        uuid deal_id FK
        text title
        text status
    }
    activities {
        uuid id PK
        uuid user_id FK
        uuid contact_id FK
        uuid company_id FK
        uuid interaction_id FK
    }
    insights {
        uuid id PK
        uuid user_id
        uuid contact_id FK
        text title
    }
    alerts {
        uuid id PK
        uuid user_id FK
        uuid contact_id FK
        uuid company_id FK
        uuid interaction_id FK
        text title
        text status
    }
    life_events {
        uuid id PK
        uuid user_id
        uuid contact_id FK
        text title
    }
    contact_phones {
        uuid id PK
        uuid contact_id FK
    }
    contact_emails {
        uuid id PK
        uuid contact_id FK
        varchar email
    }
    contact_addresses {
        uuid id PK
        uuid contact_id FK
        text google_place_id
    }
    contact_social_media {
        uuid id PK
        uuid contact_id FK
    }
    company_phones {
        uuid id PK
        uuid company_id FK
    }
    company_emails {
        uuid id PK
        uuid company_id FK
        varchar email
    }
    company_addresses {
        uuid id PK
        uuid company_id FK
        text google_place_id
    }
    company_social_media {
        uuid id PK
        uuid company_id FK
    }
    company_cnaes {
        uuid id PK
        uuid company_id FK
    }

    profiles ||--o{ tasks : "responsavel"
    profiles ||--o{ activities : "autor"
    profiles ||--o{ meetings : "organizador"
    profiles ||--o{ alerts : "destinatario"
    profiles ||--o{ deals : "dono"
    profiles ||--o{ proposals : "dono"

    companies ||--o{ companies : "hierarquia (matriz, central, singular, confederacao)"
    companies ||--o{ contacts : "trabalha em"
    companies ||--o{ interactions : "sobre a empresa"
    companies ||--o{ deals : "negocio da empresa"
    companies ||--o{ tasks : "tarefa da empresa"
    companies ||--o{ proposals : "proposta da empresa"
    companies ||--o{ meetings : "reuniao da empresa"
    companies ||--o{ activities : "atividade da empresa"
    companies ||--o{ alerts : "alerta da empresa"
    companies ||--o{ company_phones : "telefone"
    companies ||--o{ company_emails : "e-mail"
    companies ||--o{ company_addresses : "endereco"
    companies ||--o{ company_social_media : "rede social"
    companies ||--o{ company_cnaes : "CNAE"

    contacts ||--o{ contacts : "duplicata de"
    contacts ||--o{ interactions : "interagiu"
    contacts ||--o{ deals : "negocio do contato"
    contacts ||--o{ tasks : "tarefa do contato"
    contacts ||--o{ proposals : "proposta do contato"
    contacts ||--o{ meetings : "reuniao do contato"
    contacts ||--o{ activities : "atividade do contato"
    contacts ||--o{ insights : "insight do contato"
    contacts ||--o{ alerts : "alerta do contato"
    contacts ||--o{ life_events : "evento de vida"
    contacts ||--o{ contact_phones : "telefone"
    contacts ||--o{ contact_emails : "e-mail"
    contacts ||--o{ contact_addresses : "endereco"
    contacts ||--o{ contact_social_media : "rede social"

    tasks ||--o{ tasks : "subtarefa"

    deals ||--o{ tasks : "tarefa do negocio"
    deals ||--o{ proposals : "proposta do negocio"
    deals ||--o{ meetings : "reuniao do negocio"

    interactions ||--o{ activities : "gerou atividade"
    interactions ||--o{ alerts : "gerou alerta"
```

## Como regerar

As relações acima saem de uma consulta direta ao catálogo do Postgres:

```sql
SELECT src.relname AS de, tgt.relname AS para, att.attname AS coluna
FROM pg_constraint c
JOIN pg_class src ON src.oid = c.conrelid
JOIN pg_class tgt ON tgt.oid = c.confrelid
JOIN pg_attribute att ON att.attrelid = c.conrelid AND att.attnum = c.conkey[1]
WHERE c.contype = 'f'
  AND src.relnamespace = 'public'::regnamespace
ORDER BY 1, 2;
```
