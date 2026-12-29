-- A5-004 / E182: o mesmo contato importado nao pode aparecer duas vezes na lista de contatos vivos.
--
-- Resgate da PR #1125, que nunca entrou. Medido em producao em 29/12/2026: contacts.bitrix_contact_id
-- tem so o indice simples idx_contacts_bitrix_contact_id e 0 pares duplicados entre contatos vivos
-- (a "duplicata" da Ellen Santos e falso positivo: a segunda linha esta com deleted_at preenchido).
--
-- Por isso o indice e PARCIAL: garante a unicidade entre os vivos e deixa a linha apagada conviver com a
-- viva do mesmo id legado. Nao apaga coluna nem dado importado (escopo proibido pela E182).
--
-- Rollback: DROP INDEX public.uq_contacts_bitrix_contact_id_vivo;
CREATE UNIQUE INDEX IF NOT EXISTS uq_contacts_bitrix_contact_id_vivo
  ON public.contacts (bitrix_contact_id)
  WHERE bitrix_contact_id IS NOT NULL
    AND deleted_at IS NULL;

COMMENT ON INDEX public.uq_contacts_bitrix_contact_id_vivo IS
  'A5-004/E182: impede o mesmo contato importado de aparecer duas vezes na lista de vivos. O indice antigo continua para busca por id legado, inclusive de apagados.';
