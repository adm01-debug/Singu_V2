-- Volta de 20261225221501_remove_triggers_duplicados_contacts.
-- Os gatilhos retirados eram repeticao: o que cada um fazia (updated_at e versao do contato)
-- continua em set_contact_version_at e no gatilho de versao que ficou. Recriar os quatro
-- duplicaria a escrita. Nada a desfazer; registrado para a conferencia saber o motivo.
DO $v$ BEGIN
  RAISE NOTICE 'volta vazia de proposito: os gatilhos retirados eram duplicados dos que ficaram em contacts';
END $v$;
