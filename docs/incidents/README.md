# Incidentes e post-mortems

Post-mortem obrigatorio para incidente de producao (ver CONTRIBUTING.md).

## Como registrar

1. Abra AAAA-MM-DD-titulo-curto.md neste diretorio, copiando o modelo abaixo.
2. Preencha em ate 5 dias uteis apos o incidente.
3. Ligue ao commit/PR da correcao.

## Modelo

```markdown
# <titulo>

- **Data:** AAAA-MM-DD
- **Duracao:** HH:MM
- **Severidade:** SEV1 (dados/seguranca), SEV2 (indisponibilidade), SEV3 (degradacao)
- **Status:** resolvido | monitorando

## Impacto
Quem foi afetado, por quanto tempo e o que deixou de funcionar.

## Linha do tempo
- HH:MM deteccao
- HH:MM mitigacao
- HH:MM causa raiz identificada
- HH:MM correcao definitiva

## Causa raiz
O fato tecnico, com arquivo:linha ou query.

## Correcao
Commit/PR que resolve.

## Acoes preventivas
| Acao | Responsavel | Prazo | Status |
| --- | --- | --- | --- |