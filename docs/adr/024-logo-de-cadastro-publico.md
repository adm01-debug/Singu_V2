# ADR-024: logo de cadastro continua público; arte de produção vai para o Design

**Status:** Aceita
**Data:** 2026-12-27
**Decisores:** coordenação do ecossistema

## Contexto

A pasta `logos` guarda o logo de cadastro das empresas (`companies.logo_url`). Gifts, Zapp e Finance mostram essa imagem pelo endereço público.

## Decisão

1. A pasta `logos` continua pública para leitura. É a marca pública da empresa, e fechar apagaria a imagem nas telas dos outros sistemas.
2. Só o servidor grava em `logos`. O logo trocado na ficha vai para `company-logos`, e a troca segue a regra de quem edita a empresa.
3. Arte de produção (vetor, manual, cores) não entra aqui: o dono é o Design, com login.

## Consequências

- Nada que não possa ser público vai para `logos` nem para `company-logos`.
- Fechar a leitura no futuro exige adaptar antes Gifts, Zapp e Finance.
