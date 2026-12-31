CREATE OR REPLACE FUNCTION public.trg_pix_accounts_historico_e_eventos()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_acao text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    v_acao := 'cadastrada';
  ELSIF NEW.status IS DISTINCT FROM OLD.status THEN
    v_acao := CASE NEW.status WHEN 'em_validacao' THEN 'gravacao_registrada' ELSE NEW.status END;
  ELSE
    RETURN NEW;
  END IF;

  INSERT INTO public.pix_accounts_historico
    (pix_account_id, company_id, acao, status_anterior, status_novo, detalhes, feito_por)
  VALUES (
    NEW.id, NEW.company_id, v_acao,
    CASE WHEN TG_OP = 'UPDATE' THEN OLD.status END,
    NEW.status,
    jsonb_strip_nulls(jsonb_build_object(
      'pix_tipo', NEW.pix_tipo, 'pix_chave', NEW.pix_chave, 'titular_documento', NEW.titular_documento,
      'liberada_em', NEW.liberada_em,
      'gravacao_url', CASE WHEN v_acao = 'gravacao_registrada' THEN NEW.gravacao_url END,
      'gravacao_arquivo', CASE WHEN v_acao = 'gravacao_registrada' THEN NEW.gravacao_arquivo END,
      'gravacao_plataforma', CASE WHEN v_acao = 'gravacao_registrada' THEN NEW.gravacao_plataforma END,
      'motivo', CASE WHEN v_acao = 'bloqueada' THEN NEW.motivo_bloqueio END
    )),
    auth.uid()
  );

  IF v_acao = 'validada' THEN
    PERFORM public.fn_chave_pix_publicar_evento(NEW, 'fornecedor.chave_pix.validada');
  ELSIF v_acao = 'bloqueada' THEN
    PERFORM public.fn_chave_pix_publicar_evento(NEW, 'fornecedor.chave_pix.bloqueada');
  END IF;
  RETURN NEW;
END;
$function$
