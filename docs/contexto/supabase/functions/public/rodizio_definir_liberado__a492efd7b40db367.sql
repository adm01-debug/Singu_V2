CREATE OR REPLACE FUNCTION public.rodizio_definir_liberado(p_liberado boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
BEGIN
  IF v_uid IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = v_uid AND ur.role::text IN ('admin', 'manager')
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só admin ou gestor liga/desliga o rodízio automático');
  END IF;

  IF p_liberado IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'PARAMETRO_INVALIDO');
  END IF;

  UPDATE public.config_regras_negocio
  SET valor = CASE WHEN p_liberado THEN 'true' ELSE 'false' END, updated_at = now()
  WHERE chave = 'RODIZIO_LIBERADO';

  RETURN jsonb_build_object('status', 'success', 'liberado', p_liberado,
    'trava_atual', public.fn_rodizio_trava_motivo(true));
END;
$function$
