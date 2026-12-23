-- IA-001: o front le 12 eixos de metaprograma, a tabela tem 6.
-- `src/hooks/useMetaprogramAnalysis.ts:136` pede os 12 *_score; em producao existem so
-- toward, away_from, internal, external, options e procedures (conferido em pg_attribute,
-- 01/12/2026). O SELECT inteiro falha, entao o perfil de metaprogramas nunca carrega.
--
-- O dicionario `METAPROGRAM_KEYWORDS` (src/types/metaprograms.ts:300) tem lista de palavras
-- para os 12 eixos e `analyzeText` computa os 12; quem para em 6 e a tabela e o
-- `saveAnalysis`. Entao o certo e completar a tabela, nao cortar a leitura: os campos
-- chunkSize / actionFilter / comparisonStyle do perfil dependem desses 6 eixos.
--
-- Colunas nullable, com default 0 nos scores, no mesmo formato dos 6 que ja existem
-- (score integer + words text[]). A tabela tem 0 linhas, entao nao ha backfill.
--
-- ROLLBACK:
--   ALTER TABLE public.metaprogram_analysis
--     DROP COLUMN IF EXISTS general_score,   DROP COLUMN IF EXISTS general_words,
--     DROP COLUMN IF EXISTS specific_score,  DROP COLUMN IF EXISTS specific_words,
--     DROP COLUMN IF EXISTS proactive_score, DROP COLUMN IF EXISTS proactive_words,
--     DROP COLUMN IF EXISTS reactive_score,  DROP COLUMN IF EXISTS reactive_words,
--     DROP COLUMN IF EXISTS sameness_score,  DROP COLUMN IF EXISTS sameness_words,
--     DROP COLUMN IF EXISTS difference_score,DROP COLUMN IF EXISTS difference_words;

ALTER TABLE public.metaprogram_analysis
  ADD COLUMN IF NOT EXISTS general_score    integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS general_words    text[],
  ADD COLUMN IF NOT EXISTS specific_score   integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS specific_words   text[],
  ADD COLUMN IF NOT EXISTS proactive_score  integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS proactive_words  text[],
  ADD COLUMN IF NOT EXISTS reactive_score   integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS reactive_words   text[],
  ADD COLUMN IF NOT EXISTS sameness_score   integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS sameness_words   text[],
  ADD COLUMN IF NOT EXISTS difference_score integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS difference_words text[];

COMMENT ON COLUMN public.metaprogram_analysis.general_score IS 'Eixo chunk size (general x specific) — IA-001';
COMMENT ON COLUMN public.metaprogram_analysis.proactive_score IS 'Eixo filtro de acao (proactive x reactive) — IA-001';
COMMENT ON COLUMN public.metaprogram_analysis.sameness_score IS 'Eixo estilo de comparacao (sameness x difference) — IA-001';
