-- Normaliza public.interactions.sentiment para o contrato em inglês do app.
--
-- Causa: src/types/index.ts:9 define `SentimentType = 'positive' | 'neutral' | 'negative'`
-- e toda a leitura do front compara com esses literais (ex.: NeuromarketingTimeline.tsx:89-90,
-- SentimentTimeline.tsx:7, ContactInteractionsTab.tsx:259). Mas o form grava o valor cru do
-- campo (ContactInteractionsTab.tsx:95 faz `String(data.sentiment)` sem validar), e em
-- producao ha 3001 linhas com 'positivo'. Essas linhas nao casam com nenhum literal do front,
-- entao aparecem como neutras: o sentimento positivo de 3001 interacoes esta invisivel na UI.
--
-- Conferido em producao (pgxfvjmuubtbowutlide, 01/12/2026):
--   interactions.sentiment -> neutral 7454 | positivo 3001 | positive 3 | NULL 3
--   automation_rules com trigger_config->>'sentiment' -> 'negativo' em 19 regras, e nenhuma
--   linha de interactions tem 'negativo' nem 'negative': essas 19 regras nunca dispararam.
--
-- Deliberadamente NAO adiciona CHECK constraint: a escrita vem de varios caminhos (form livre,
-- webhooks evolution/bitrix24, voice-to-text, NextBestAction) e um CHECK passaria a rejeitar
-- insercao em producao. Um trigger BEFORE normalizador aceita tudo e grava dentro do contrato.
--
-- Rollback:
--   -- 1) restaura a funcao sem o bloco de sentiment:
--   --    pegue o corpo anterior em docs/ ou reaplique a migration que a criou por ultimo
--   --    (o bloco `type`/`direction` abaixo e identico ao que havia antes).
--   -- 2) UPDATE public.interactions SET sentiment = 'positivo' WHERE sentiment = 'positive';
--   -- 3) UPDATE public.automation_rules
--   --      SET trigger_config = jsonb_set(trigger_config, '{sentiment}', '"negativo"')
--   --    WHERE trigger_config->>'sentiment' = 'negative';

-- 1. Estende o normalizador que ja roda BEFORE INSERT OR UPDATE em interactions.
--    O trigger `a_singu_normalize_interactions` continua o mesmo (prefixo `a_` o mantem
--    primeiro na ordem alfabetica, antes de sync_interaction_fields e dos AFTER de auditoria);
--    so o corpo da funcao ganha o bloco de sentiment.
CREATE OR REPLACE FUNCTION public.singu_interactions_compat_sync()
RETURNS trigger
LANGUAGE plpgsql
-- Atributos identicos aos de producao: SECURITY INVOKER (default) e search_path=public.
-- CREATE OR REPLACE descarta atributo nao listado, por isso o SET vem repetido aqui.
SET search_path = public
AS $$
BEGIN
  -- Job único: NORMALIZAR type para vocabulário do CHECK constraint
  -- Valores válidos: whatsapp, call, email, meeting, note, social, system, commercial, sdr_alert
  -- O sync_interaction_fields do CRM fará type↔channel depois
  IF NEW.type IS NOT NULL THEN
    NEW.type := CASE
      WHEN NEW.type = ANY(ARRAY['whatsapp','call','email','meeting','note','social','system','commercial','sdr_alert']) THEN NEW.type
      WHEN NEW.type ILIKE '%whats%' OR NEW.type = 'wa' THEN 'whatsapp'
      WHEN NEW.type ILIKE '%email%' OR NEW.type ILIKE '%e-mail%' OR NEW.type = 'mail' THEN 'email'
      WHEN NEW.type ILIKE '%call%' OR NEW.type ILIKE '%liga%' OR NEW.type ILIKE '%phone%' OR NEW.type ILIKE '%telefone%' THEN 'call'
      WHEN NEW.type ILIKE '%meet%' OR NEW.type ILIKE '%reun%' THEN 'meeting'
      WHEN NEW.type ILIKE '%note%' OR NEW.type ILIKE '%nota%' OR NEW.type ILIKE '%obs%' THEN 'note'
      WHEN NEW.type ILIKE '%social%' OR NEW.type ILIKE '%insta%' OR NEW.type ILIKE '%linkedin%' OR NEW.type ILIKE '%facebook%' THEN 'social'
      WHEN NEW.type ILIKE '%sdr%' OR NEW.type ILIKE '%alert%' THEN 'sdr_alert'
      WHEN NEW.type ILIKE '%commerc%' OR NEW.type ILIKE '%comerc%' THEN 'commercial'
      WHEN NEW.type ILIKE '%system%' OR NEW.type ILIKE '%sistema%' THEN 'system'
      ELSE 'note'
    END;
  END IF;

  -- NORMALIZAR sentiment para o contrato do app: positive | neutral | negative.
  -- Valor irreconhecivel vira NULL em vez de um sentimento inventado; a UI ja trata
  -- NULL como neutro na exibicao (ex.: ContactInteractionsTab.tsx:259).
  IF NEW.sentiment IS NOT NULL THEN
    NEW.sentiment := CASE
      WHEN NEW.sentiment = ANY(ARRAY['positive','neutral','negative']) THEN NEW.sentiment
      WHEN NEW.sentiment ILIKE '%positiv%' THEN 'positive'
      WHEN NEW.sentiment ILIKE '%negativ%' THEN 'negative'
      WHEN NEW.sentiment ILIKE '%neutr%' THEN 'neutral'
      ELSE NULL
    END;
  END IF;

  -- direction default: se NULL, setar outbound
  -- (sync_interaction_fields vai popular initiated_by depois)
  IF NEW.direction IS NULL THEN
    NEW.direction := 'outbound';
  END IF;

  RETURN NEW;
END;
$$;

-- 2. Backfill das linhas gravadas antes do normalizador. Idempotente: a segunda execucao
--    nao encontra mais nenhuma linha fora do contrato.
UPDATE public.interactions
   SET sentiment = CASE
         WHEN sentiment ILIKE '%positiv%' THEN 'positive'
         WHEN sentiment ILIKE '%negativ%' THEN 'negative'
         WHEN sentiment ILIKE '%neutr%' THEN 'neutral'
         ELSE NULL
       END
 WHERE sentiment IS NOT NULL
   AND sentiment <> ALL (ARRAY['positive','neutral','negative']);

-- 3. As 19 regras de automacao esperam 'negativo', que nunca existiu na coluna. Sem isto a
--    normalizacao nao as conserta: elas passariam a comparar 'negativo' com 'negative'.
--    Idempotente pelo proprio WHERE.
UPDATE public.automation_rules
   SET trigger_config = jsonb_set(trigger_config, '{sentiment}', '"negative"')
 WHERE trigger_config->>'sentiment' IS NOT NULL
   AND trigger_config->>'sentiment' <> ALL (ARRAY['positive','neutral','negative'])
   AND trigger_config->>'sentiment' ILIKE '%negativ%';

UPDATE public.automation_rules
   SET trigger_config = jsonb_set(trigger_config, '{sentiment}', '"positive"')
 WHERE trigger_config->>'sentiment' IS NOT NULL
   AND trigger_config->>'sentiment' <> ALL (ARRAY['positive','neutral','negative'])
   AND trigger_config->>'sentiment' ILIKE '%positiv%';

UPDATE public.automation_rules
   SET trigger_config = jsonb_set(trigger_config, '{sentiment}', '"neutral"')
 WHERE trigger_config->>'sentiment' IS NOT NULL
   AND trigger_config->>'sentiment' <> ALL (ARRAY['positive','neutral','negative'])
   AND trigger_config->>'sentiment' ILIKE '%neutr%';
