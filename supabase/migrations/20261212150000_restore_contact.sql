-- VEND-211: não existia restore_contact. Sem ele o "Desfazer" de um contato
-- excluído não restaurava o registro (o TOAST reinseria o snapshot e batia na
-- PK, enquanto o registro continuava em deleted_at), e a lixeira de empresas
-- restaurava apenas empresas.
-- Espelha restore_company: guard de ownership padrão do projeto e cascata
-- implícita (contatos não têm filhos com deleted_at).
CREATE OR REPLACE FUNCTION public.restore_contact(p_contact_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $$
DECLARE
  result   jsonb;
  affected int;
BEGIN
  UPDATE contacts
  SET deleted_at = NULL
  WHERE id = p_contact_id
    AND deleted_at IS NOT NULL
    AND (auth.uid() IS NULL OR user_id = auth.uid());
  GET DIAGNOSTICS affected = ROW_COUNT;

  IF affected = 0 THEN
    result := jsonb_build_object('success', false, 'message', 'Contato não encontrado, ativo ou acesso negado');
  ELSE
    result := jsonb_build_object('success', true, 'contact_id', p_contact_id, 'message', 'Contato restaurado');
  END IF;
  RETURN result;
END;
$$;

REVOKE ALL ON FUNCTION public.restore_contact(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.restore_contact(uuid) TO authenticated, service_role;
