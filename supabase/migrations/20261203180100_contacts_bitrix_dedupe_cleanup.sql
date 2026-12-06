-- Limpeza das linhas de contato duplicadas por bitrix_contact_id (1 grupo, 2 linhas).
--
-- Grupo bitrix_contact_id = 4710 (Ellen Santos / ellen.santos@cebrace.com.br):
--   * linha SEM company_id, updated_at 2026-07-24 -> é a antiga, o vínculo com a empresa
--     foi preenchido na outra linha em 2026-04-17;
--   * linha COM company_id, só um registro em contact_emails apontando para ela.
-- A linha sem empresa é removida (soft delete, preservando auditoria/LGPD) e as filhas
-- simples são reatribuídas para a linha sobrevivente antes da remoção.

DO $$
DECLARE
  r record;
  v_survivor uuid;
BEGIN
  FOR r IN
    SELECT bitrix_contact_id FROM public.contacts
     WHERE bitrix_contact_id IS NOT NULL AND deleted_at IS NULL
     GROUP BY bitrix_contact_id HAVING count(*) > 1
  LOOP
    SELECT id INTO v_survivor
      FROM public.contacts
     WHERE bitrix_contact_id = r.bitrix_contact_id AND deleted_at IS NULL
     ORDER BY company_id IS NOT NULL DESC, updated_at DESC
     LIMIT 1;

    UPDATE public.contact_emails e
       SET contact_id = v_survivor
     WHERE e.contact_id IN (
       SELECT id FROM public.contacts
        WHERE bitrix_contact_id = r.bitrix_contact_id
          AND deleted_at IS NULL AND id <> v_survivor)
       AND NOT EXISTS (
         SELECT 1 FROM public.contact_emails x
          WHERE x.contact_id = v_survivor AND lower(x.email) = lower(e.email));

    UPDATE public.contact_phones p
       SET contact_id = v_survivor
     WHERE p.contact_id IN (
       SELECT id FROM public.contacts
        WHERE bitrix_contact_id = r.bitrix_contact_id
          AND deleted_at IS NULL AND id <> v_survivor);

    UPDATE public.contacts
       SET deleted_at = now()
     WHERE bitrix_contact_id = r.bitrix_contact_id
       AND deleted_at IS NULL AND id <> v_survivor;
  END LOOP;
END $$;

-- Rollback: o soft delete pode ser revertido limpando o deleted_at das linhas
-- alteradas por esta migration; o estado anterior de cada UPDATE fica registrado
-- em public.audit_log (trigger audit_contacts).