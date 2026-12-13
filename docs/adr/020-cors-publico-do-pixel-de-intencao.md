# ADR-020: CORS público no endpoint do pixel de intenção

**Status:** Aceita
**Data:** 2026-12-13
**Decisores:** Equipe de Engenharia

## Contexto

`intent-tracker` é chamado pelo snippet instalado no **site do cliente** (`intent-pixel-snippet/index.ts:27`),
não pelo app. O domínio que faz a chamada é escolhido pelo cliente no momento em que ele instala o pixel, então
não existe em tempo de build e não pode estar na allowlist de `scopedCorsHeaders()` (ADR-007) — com CORS
escopado o preflight falhava e nenhum sinal chegava. O `check-edge-cors` bloqueia `Access-Control-Allow-Origin: *`
fora de `scripts/edge-cors-allowlist.txt`, então a função deixava a `main` vermelha.

## Decisão

Autorizar `intent-tracker` na allowlist de CORS, com duas condições:

1. **Sem credencial de navegador.** O endpoint não lê cookie nem `Authorization`; a autenticação é o `pixel_key`
   do corpo e o acesso ao banco usa `service_role` no servidor.
2. **Origem obrigatória e conferida contra o domínio do pixel.** O `domain` registrado no pixel
   (`intent_tracking_pixels.domain`, exigido pela UI em `src/components/intent/PixelSetupCard.tsx:53`) é a prova
   de origem. Requisição sem domínio registrado, ou com origem ausente/ilegível/divergente, é recusada com 403
   (falha fechada) — antes a conferência só acontecia quando o pixel tinha domínio, e um pixel sem domínio
   aceitava qualquer origem.

O wildcard de CORS só libera a leitura da resposta por qualquer site; quem decide aceitar o sinal é a conferência
de origem acima.

## Consequências

- **Positivo:** o pixel funciona em qualquer domínio de cliente sem editar código; o preflight deixa de falhar.
- **Positivo:** `main` volta a passar no `check-edge-cors`.
- **Negativo:** o `pixel_key` continua público (vai no HTML do site do cliente); quem o descobrir ainda pode
  injetar sinais **se** replicar o domínio registrado. Fechar isso exige assinatura do snippet (nonce/HMAC) por
  pixel — registrado como próximo passo, não implementado aqui.
- **Neutro:** hoje `intent_tracking_pixels` está vazia em produção (0 pixels, 0 sinais), então a mudança para
  falha fechada não quebra nenhum pixel em uso.
