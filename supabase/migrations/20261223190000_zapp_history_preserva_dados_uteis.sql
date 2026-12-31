-- =============================================================================
-- Preserva o unico dado vivo de zapp_history antes de aposentar o schema
--
-- Contexto (medido em producao em 2026-12-23):
--   * zapp_history.messages tem 0 linhas contra 82048 em
--     public.whatsapp_messages. Nenhuma edge function escreve no schema:
--     zapp-messages-sync so LE. O pipeline inteiro esta morto desde abril.
--   * 20 triggers em zapp_history.messages (NLP, lead score, churn, auto-tag,
--     product dictionary, spam, quadrantes) por isso nunca disparam.
--   * O substituto ja existe e roda: evolution-webhook grava em
--     public.interactions e chama nlp-analyzer.
--   * Das ~200 tabelas do schema, so 4 tem linha:
--       message_links        0
--       whatsapp_connections 1   (metadado da instancia wpp2, parada desde 10/04)
--       phone_to_contact     2984 (carga unica de 08/04, ja inerte)
--       product_dictionary   101 (dicionario de produtos do NLP) <-- dado util
--
-- product_dictionary e o unico conteudo com valor: sao os padroes de sinonimo
-- que o NLP usava para reconhecer produto na mensagem ("bone", "bones",
-- "touca" -> "bone"). Nao existe equivalente em public. Joga-lo fora seria
-- perder trabalho de outro agente.
--
-- O que esta migration faz: copia o dicionario para public, com os mesmos
-- dados, para o pipeline novo poder usa-lo. Nao remove nada do schema antigo.
-- Idempotente.
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.product_dictionary (
  canonical_name text        NOT NULL,
  patterns       text[]      NOT NULL DEFAULT '{}',
  category       text,
  origem         text        NOT NULL DEFAULT 'zapp_history',
  created_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT product_dictionary_canonical_key UNIQUE (canonical_name)
);

COMMENT ON TABLE public.product_dictionary IS
  'Padroes de sinonimo para o NLP reconhecer produto na mensagem. Migrado de zapp_history.product_dictionary (101 linhas de 2026-04-09), unico dado util daquele schema.';

-- Copia so o que ainda nao existe, para poder rodar de novo sem duplicar.
-- O schema antigo pode nao existir no ambiente (ensaios, bancos novos): nesse caso a
-- copia nao tem origem e a tabela nasce vazia, pronta para o dicionario oficial.
DO $bloco$
BEGIN
  IF to_regclass('zapp_history.product_dictionary') IS NULL THEN
    RAISE NOTICE 'zapp_history.product_dictionary ausente: tabela criada vazia, nada a copiar';
    RETURN;
  END IF;
  INSERT INTO public.product_dictionary (canonical_name, patterns, category, created_at)
  SELECT d.canonical_name, d.patterns, d.category, d.created_at
    FROM zapp_history.product_dictionary d
   WHERE NOT EXISTS (
     SELECT 1 FROM public.product_dictionary p
      WHERE p.canonical_name = d.canonical_name
   );
END
$bloco$;

-- RLS: dicionario e lista de referencia, leitura para quem tem sessao.
ALTER TABLE public.product_dictionary ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS product_dictionary_leitura ON public.product_dictionary;
CREATE POLICY product_dictionary_leitura
  ON public.product_dictionary
  FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS product_dictionary_admin ON public.product_dictionary;
CREATE POLICY product_dictionary_admin
  ON public.product_dictionary
  FOR ALL
  TO authenticated
  USING (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role))
  WITH CHECK (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role));

GRANT SELECT ON public.product_dictionary TO authenticated;
GRANT ALL    ON public.product_dictionary TO service_role;

-- =============================================================================
-- Rollback:
--   DROP TABLE IF EXISTS public.product_dictionary;
-- =============================================================================
