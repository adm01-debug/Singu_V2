-- Rodízio: teto por onda = 100 clientes novos por closer (era 250; dono, 06/12/2026; regras.md, seção 6).
-- Só a chave de configuração muda; idempotente.

DO $migration$
BEGIN
  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    UPDATE public.config_regras_negocio
    SET valor = '100',
        descricao = 'Teto de clientes novos por closer por onda (semana). 100, decidido pelo dono em 06/12/2026 (era 250).',
        updated_at = now()
    WHERE chave = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA' AND valor IS DISTINCT FROM '100';
  END IF;
END;
$migration$;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- UPDATE public.config_regras_negocio SET valor = '250', descricao = 'Teto de clientes por closer por onda'
--   WHERE chave = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA';
-- COMMIT;
