-- E182 — Bitrix24: tirar os últimos resíduos depois de confirmado o desligamento
--
-- Decisão D52 (PLANO_200_ETAPAS.md): "O Bitrix24 está definitivamente fora?"
-- Resposta A, provada em produção em 27/12/2026 e registrada na PR:
--   · connection_configs está VAZIA (0 linhas) e o CHECK de connection_type já
--     não aceita 'bitrix24' desde a migration 20261222050000 (FNC-007, PR #914).
--   · Nenhuma edge function chama o Bitrix: as duas que existiam foram removidas
--     de produção em 21/12/2026.
--   · O importador do Bitrix não roda mais: nada grava bitrix_* (ver inventário
--     em docs/bitrix/substituicao-bitrix24.md).
--
-- Fecha A5-004: contacts.bitrix_contact_id era o único resíduo — tinha índice
-- simples, mas não único, e uma "duplicata" que se revelou FALSO POSITIVO: são
-- duas linhas de "Ellen Santos" (bitrix_contact_id 4710), uma delas apagada
-- (deleted_at preenchido) e sem nenhuma linha em interactions, activities ou
-- contact_addresses. O contato vivo é o único com dado.
--
-- O índice abaixo é PARCIAL por esse motivo: garante a unicidade do vínculo do
-- Bitrix entre contatos vivos, sem impedir que uma linha apagada conviva com a
-- viva do mesmo id legado. Medido antes de criar: 0 conflitos.
--
-- O QUE ESTA MIGRATION NÃO FAZ (escopo proibido pela E182):
--   · não apaga a coluna bitrix_contact_id nem os 7.128 dados importados;
--   · não apaga a linha apagada da Ellen;
--   · não recria o CHECK de connection_type (já está sem bitrix24).

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE schemaname = 'public'
      AND indexname = 'uq_contacts_bitrix_contact_id_vivo'
  ) THEN
    CREATE UNIQUE INDEX uq_contacts_bitrix_contact_id_vivo
      ON public.contacts (bitrix_contact_id)
      WHERE bitrix_contact_id IS NOT NULL
        AND deleted_at IS NULL;
  END IF;
END
$$;

COMMENT ON INDEX public.uq_contacts_bitrix_contact_id_vivo IS
  'A5-004/E182: impede o mesmo contato do Bitrix de aparecer duas vezes na lista de contatos vivos. O índice antigo (idx_contacts_bitrix_contact_id) continua para busca por id legado, inclusive de apagados.';
