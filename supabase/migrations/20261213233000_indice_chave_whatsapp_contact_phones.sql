-- ============================================================================
-- Indice da chave DDD + 8 ultimos digitos em contact_phones.
--
-- Causa:
--   * 20261213190000 (#763) fez sync_interaction_from_zapp procurar, depois
--     das buscas exatas, por
--       WHERE public.whatsapp_phone_key(cp.numero_normalizado) = v_phone_key
--   * Nao ha indice nessa expressao (producao em 13/12, so leitura:
--     pkey, numero_normalizado, (contact_id, numero_normalizado) e dois
--     parciais por contact_id). Toda interacao que nao casa pelo numero exato
--     faz Seq Scan nos ~21 mil telefones e chama whatsapp_phone_key uma vez
--     por linha (a funcao tem SET search_path, entao nao e inlined).
--   * Medido em Postgres 17 descartavel com 21.378 telefones sinteticos:
--     Seq Scan, 21.377 linhas descartadas, ~150 ms por chamada.
--
-- O que muda:
--   * Indice btree na mesma expressao que a funcao escreve. whatsapp_phone_key
--     e IMMUTABLE (20261207090000; provolatile = 'i' em producao), requisito
--     de indice de expressao. O filtro de contato ativo (deleted_at IS NULL)
--     fica em contacts, ligado pela PK; contact_phones nao tem deleted_at, por
--     isso o indice nao e parcial.
--   * Sem CONCURRENTLY: o apply do Singu roda cada migration em transacao
--     (scripts/lib/sql-split.mjs tira o CONCURRENTLY pelo mesmo motivo, erro
--     25001). Com ~21 mil linhas o build leva menos de 1 s; durante ele
--     INSERT/UPDATE em contact_phones esperam, leitura segue normal.
--     lock_timeout evita ficar na fila atras de transacao longa.
--   * Nao muda dado, funcao, grant nem policy.
--
-- Idempotente (IF NOT EXISTS). Pre-condicao: whatsapp_phone_key existe.
-- Reversao: ver rodape.
-- ============================================================================

SET LOCAL lock_timeout = '5s';

DO $pre$
BEGIN
  IF to_regprocedure('public.whatsapp_phone_key(text)') IS NULL THEN
    RAISE EXCEPTION 'pre-condicao: public.whatsapp_phone_key(text) ausente (aplicar 20261207090000 antes)';
  END IF;
END
$pre$;

CREATE INDEX IF NOT EXISTS idx_contact_phones_whatsapp_key
  ON public.contact_phones (public.whatsapp_phone_key(numero_normalizado));

-- ============================================================================
-- Reversao (DOWN MIGRATION):
--   DROP INDEX IF EXISTS public.idx_contact_phones_whatsapp_key;
-- Nenhum dado muda na ida nem na volta.
-- ============================================================================
