-- contacts tinha 24 gatilhos, com tres pares/trios que executam exatamente a
-- mesma acao no mesmo evento. Medido em producao (query_telemetry, 2 dias):
-- insert/update em contacts ia de 113 ms (mediana) a 8114 ms, e sob carga a
-- escrita estourava o statement_timeout de 15s da edge function external-data
-- (HTTP 500 "Write failed: canceling statement due to statement timeout").
-- O E2E contato-carnegie falhava porque o dialogo de criação nunca fechava.
--
-- Mantido o gatilho que executa PRIMEIRO em cada evento, para preservar a
-- ordem observada em producao (BEFORE dispara em ordem alfabetica de nome).

-- updated_at: 3 gatilhos identicos (set_updated_at -> update_updated_at_column
-- -> update_updated_at), todos fazem NEW.updated_at := now().
DROP TRIGGER IF EXISTS set_updated_at_contacts ON public.contacts;
DROP TRIGGER IF EXISTS trg_contacts_updated_at ON public.contacts;

-- version: 2 gatilhos identicos (+1 em NEW.version).
DROP TRIGGER IF EXISTS tr_increment_contact_version ON public.contacts;

-- sync_contact_fields_dynamic: 2 gatilhos com a MESMA funcao, o segundo
-- recalculava o que o primeiro ja tinha calculado.
DROP TRIGGER IF EXISTS trg_sync_contact_fields_dynamic ON public.contacts;
