# SINGU CRM — Edge Functions API Reference

> Documentação completa dos 30 endpoints de Edge Functions do sistema.

---

## 🔐 Autenticação

Todas as funções (exceto `health`) exigem autenticação via headers:

```
Authorization: Bearer <JWT>
apikey: <SUPABASE_ANON_KEY>
Content-Type: application/json
```

Método padrão: **POST** (todas as funções rejeitam outros métodos).

---

## 📂 Categorias

| Grupo | Autenticação | Funções |
|-------|-------------|---------|
| **Frontend (JWT)** | `withAuth` | ai-writing-assistant, disc-analyzer, elevenlabs-tts, elevenlabs-scribe-token, enrich-contacts, enrichlayer-linkedin, evolution-api, external-data, firecrawl-scrape, generate-insights, generate-offer-suggestions, lux-trigger, rfm-analyzer, social-behavior-analyzer, social-events-detector, social-profile-scraper, suggest-next-action, voice-agent, voice-to-text |
| **Cron** | `x-cron-secret` | check-health-alerts, check-notifications, client-notifications, template-success-notifications, weekly-digest |
| **Webhook** | Secret específico | evolution-webhook, lux-webhook |
| **Health** | Público (anon key) | health |
| **Push** | `withAuthOrServiceRole` | send-push-notification |

---

## ⚠️ Erro de contrato (payload recusado)

Toda edge function que recusa um corpo de requisição por **contrato** devolve
HTTP **422** com um envelope único — o mesmo formato tanto para quem valida com
Zod quanto para quem usa o validador próprio (`supabase/functions/_shared/validate.ts`):

```json
{
  "error": "VALIDATION_FAILED",
  "code": "VALIDATION_FAILED",
  "message": "Payload inválido: 2 campos recusados (slug, data).",
  "fields": [
    { "field": "slug", "code": "required", "message": "O campo 'slug' é obrigatório." },
    { "field": "data", "code": "invalid_type", "message": "O campo 'data' deve ser um objeto." }
  ]
}
```

- `error` repete `code` de propósito: o frontend já reconhece erro estruturado
  pelo campo `error` (mesma convenção de `CONCURRENT_EDIT`).
- `fields` traz **todos** os campos recusados, nunca só o primeiro.
- Campo aninhado usa ponto (`contato.email`); item de lista usa índice
  (`itens.0.id`); erro na raiz do corpo usa `_body`.

### Códigos por campo

| `code` | Quando |
|--------|--------|
| `required` | campo obrigatório ausente (ou `null`) |
| `empty` | texto/lista vazio onde se exige conteúdo |
| `invalid_type` | tipo diferente do contrato |
| `too_short` / `too_long` | tamanho fora do permitido |
| `out_of_range` | número fora do intervalo |
| `too_many_items` | lista acima do teto |
| `invalid_format` | formato recusado (UUID, e-mail, regex) |
| `invalid_enum` | valor fora da lista prevista |
| `unknown_field` | campo não aceito pelo contrato |

### Status por tipo de falha

| Status | Significado |
|--------|-------------|
| `400` | corpo ilegível (`Invalid JSON body`) ou versão de contrato não suportada (`UNSUPPORTED_CONTRACT_VERSION`) |
| `413` | corpo acima do teto de bytes (`guardBody`) |
| **`422`** | **JSON válido, contrato recusado** — é o envelope acima |

Trava de CI: `node scripts/check-edge-contracts.mjs` reprova edge function que lê
corpo de requisição sem validar payload. Isenção exige motivo escrito em
`scripts/edge-contracts-allowlist.json`.

---

## 🔀 Versionamento de contrato (webhooks)

Webhooks são chamados por sistema de terceiro que não sobe junto com o nosso, por
isso o contrato deles é versionado em vez de simplesmente apertado. Hoje vale para
`lux-webhook` e `form-submit-handler`.

O chamador escolhe a versão, nesta ordem de precedência:

1. cabeçalho `x-contract-version: v2`
2. query `?contract=v2` (ou `?v=2`)
3. último segmento do caminho (`/lux-webhook/v2`)
4. **padrão do endpoint** quando nada é declarado

O padrão **nunca** é a versão mais nova: quem não pediu `v2` continua no `v1`.

| Versão | Comportamento |
|--------|---------------|
| `v1` (padrão) | checagens herdadas, com os mesmos status e mensagens de antes (`400 {"error":"luxRecordId is required"}`, `400 {"error":"slug required (string ≤128 chars)"}`) |
| `v2` | contrato completo (tipos, formato, enum, teto de lista); recusa em `422` com o envelope acima |

Enquanto uma versão está em descontinuação, a resposta carrega:

```
Deprecation: true
Sunset: <data, quando houver prazo fechado>
Warning: 299 - "Contrato v1 sera descontinuado; migre para v2."
X-Contract-Version: v1
X-Contract-Successor: v2
```

Versão desconhecida devolve `400` com `code: "UNSUPPORTED_CONTRACT_VERSION"`.

---

## 📡 Endpoints

### `health`
Verifica saúde do sistema (DB local + externo).

```json
// Request: POST (body vazio ou {})
// Response:
{
  "status": "healthy",
  "checks": {
    "runtime": { "status": "healthy" },
    "database": { "status": "healthy", "latencyMs": 129 },
    "external_database": { "status": "healthy", "latencyMs": 599 }
  }
}
```

---

### `external-data`
Proxy autenticado para o banco de dados externo. Suporta 5 ações.

**Action: `select`**
```json
{
  "action": "select",
  "table": "contacts",
  "select": "id,name,email",
  "filters": [{ "type": "eq", "column": "status", "value": "active" }],
  "order": { "column": "created_at", "ascending": false },
  "range": { "from": 0, "to": 49 },
  "countMethod": "planned"
}
```

**Action: `insert`**
```json
{ "action": "insert", "table": "contacts", "record": { "name": "João" } }
```

**Action: `update`**
```json
{ "action": "update", "table": "contacts", "id": "uuid", "updates": { "name": "Maria" } }
```

**Action: `delete`**
```json
{ "action": "delete", "table": "contacts", "id": "uuid" }
```

**Action: `rpc`**
```json
{ "action": "rpc", "functionName": "get_contact_intelligence", "params": { "p_contact_id": "uuid" } }
```

---

### `disc-analyzer`
Analisa perfil DISC via texto usando AI.

```json
// Request:
{ "text": "Texto da interação para analisar", "contactId": "uuid" }

// Response:
{
  "profile": {
    "primary": "D",
    "secondary": "I",
    "scores": { "D": 85, "I": 60, "S": 30, "C": 45 },
    "confidence": 0.82,
    "summary": "Perfil dominante com influência..."
  }
}
```

---

### `generate-insights`
Gera insights inteligentes para um contato.

```json
// Request:
{ "contactId": "uuid" }

// Response:
{ "insights": [{ "title": "...", "description": "...", "category": "relationship", "confidence": 0.9 }] }
```

---

### `ai-writing-assistant`
Assistente de escrita adaptativo (estilo DISC + Carnegie).

```json
// Request:
{
  "prompt": "Escreva um email de follow-up",
  "contactId": "uuid",
  "style": "formal",
  "discProfile": "D"
}

// Response:
{ "text": "Texto gerado...", "suggestions": ["alternativa 1", "alternativa 2"] }
```

---

### `social-behavior-analyzer`
Análise comportamental via redes sociais.

```json
// Request:
{ "contactId": "uuid", "socialData": { "linkedin": "...", "instagram": "..." } }

// Response:
{ "analysis": { "personality_traits": [...], "communication_style": "..." } }
```

---

### `elevenlabs-tts`
Text-to-Speech via ElevenLabs.

```json
// Request:
{ "text": "Texto para falar", "voiceId": "4tRn1lSkEn13EVTuqb0g" }

// Response: audio/mpeg stream
```

---

### `elevenlabs-scribe-token`
Gera token de sessão para Scribe (STT).

```json
// Request: {}
// Response:
{ "token": "scribe-session-token" }
```

---

### `voice-agent`
Processa comandos de voz via NLU (Gemini).

```json
// Request:
{ "transcript": "Buscar contato João Silva" }

// Response:
{
  "action": "search",
  "response": "Encontrei João Silva...",
  "data": { "query": "João Silva" }
}
```

---

### `voice-to-text`
Speech-to-Text via ElevenLabs Scribe.

```json
// Request: FormData com arquivo de áudio
// Response:
{ "text": "Transcrição do áudio" }
```

---

### `rfm-analyzer`
Análise RFM (Recência, Frequência, Monetário).

```json
// Request:
{ "contactId": "uuid" }

// Response:
{ "rfm": { "recency": 5, "frequency": 3, "monetary": 4, "segment": "Champions" } }
```

---

### `suggest-next-action`
Sugere próxima ação para um contato.

```json
// Request:
{ "contactId": "uuid" }

// Response:
{ "suggestion": { "action": "follow_up", "reason": "...", "priority": "high" } }
```

---

### `generate-offer-suggestions`
Gera sugestões de ofertas cruzando o contexto do contato (interações, perfil
analítico, comportamento social) com o catálogo real de produtos em
`public.products`. Sem produto cadastrado, cai no catálogo legado de ofertas de
serviço (comportamento anterior).

```json
// Request:
{ "contactId": "uuid" }   // opcional: sem contactId processa todos os contatos do usuário

// Response:
{ "success": true, "suggestionsGenerated": 12,
  "suggestions": [{ "contactId": "uuid", "offerName": "Caneca plástica PP 400ml",
                    "offerCategory": "Bebidas", "reason": "...", "confidenceScore": 70 }] }
```

---

### `enrich-contacts`
Enriquece dados de contato via APIs externas.

```json
// Request:
{ "contactId": "uuid" }

// Response:
{ "enriched": { "linkedin_url": "...", "company": "...", "title": "..." } }
```

---

### `enrichlayer-linkedin`
Enriquecimento via EnrichLayer (LinkedIn).

```json
// Request:
{ "linkedinUrl": "https://linkedin.com/in/..." }

// Response:
{ "profile": { "name": "...", "headline": "...", "company": "..." } }
```

---

### `social-profile-scraper`
Scraping de perfis sociais.

```json
// Request:
{ "url": "https://instagram.com/...", "platform": "instagram" }

// Response:
{ "profile": { "bio": "...", "followers": 1500, "posts": 200 } }
```

---

### `social-events-detector`
Detecta eventos sociais relevantes.

```json
// Request:
{ "contactId": "uuid" }

// Response:
{ "events": [{ "type": "job_change", "details": "...", "date": "2026-04-01" }] }
```

---

### `firecrawl-scrape`
Web scraping via Firecrawl.

```json
// Request:
{ "url": "https://example.com" }

// Response:
{ "content": "Markdown do site...", "metadata": { "title": "..." } }
```

---

### `lux-trigger`
Dispara enriquecimento LUX Intelligence.

```json
// Request:
{ "entityId": "uuid", "entityType": "contact", "requestType": "full" }

// Response:
{ "id": "lux-request-id", "status": "processing" }
```

---

### `evolution-api`
Proxy para Evolution API (WhatsApp).

```json
// Request:
{ "action": "sendMessage", "phone": "5511999999999", "message": "Olá!" }

// Response:
{ "success": true, "messageId": "..." }
```

---

### Funções Cron

Todas exigem header `x-cron-secret`:

| Função | Descrição |
|--------|-----------|
| `check-health-alerts` | Verifica alertas de saúde de relacionamentos |
| `check-notifications` | Processa fila de notificações |
| `client-notifications` | Envia notificações programadas |
| `smart-reminders` | Gera lembretes inteligentes baseados em cadência (JWT ou service role, não cron) |
| `template-success-notifications` | Notifica sucesso de templates |
| `weekly-digest` | Gera e envia resumo semanal |
| `sync-product-catalog` | Espelha o catálogo de produtos do ERP (`ERP_SUPABASE_URL`) em `public.products`; aceita `{ "dryRun": true }`. Alimenta o `generate-offer-suggestions` |

---

### Webhooks

| Função | Secret Header | Descrição |
|--------|--------------|-----------|
| `evolution-webhook` | `apikey` (`EVOLUTION_API_SECRET`) | Recebe mensagens WhatsApp (e chamadas — `call_logs`) |
| `lux-webhook` | `x-lux-secret` | Callback de enriquecimento LUX |

---

## ⚠️ Rate Limiting

| Endpoint | Limite |
|----------|--------|
| `external-data` | 60 req/min por IP |
| `disc-analyzer` | 30 req/min |
| `generate-insights` | 20 req/min |
| Demais | 60 req/min (padrão) |

---

## 🔄 Códigos de Resposta

| Código | Significado |
|--------|-------------|
| 200 | Sucesso |
| 400 | Payload inválido (validação Zod) |
| 401 | Não autenticado |
| 405 | Método não permitido (só POST) |
| 429 | Rate limit atingido |
| 500 | Erro interno |
