CREATE OR REPLACE FUNCTION public.trg_pix_accounts_imutavel()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'chave PIX de fornecedor não se apaga (histórico guardado para sempre); bloqueie a chave'
      USING ERRCODE = '42501';
  END IF;
  IF NEW.company_id IS DISTINCT FROM OLD.company_id
     OR NEW.pix_tipo IS DISTINCT FROM OLD.pix_tipo
     OR NEW.pix_chave IS DISTINCT FROM OLD.pix_chave
     OR NEW.titular_documento IS DISTINCT FROM OLD.titular_documento
     OR NEW.created_by IS DISTINCT FROM OLD.created_by
     OR NEW.created_at IS DISTINCT FROM OLD.created_at
     OR NEW.liberada_em IS DISTINCT FROM OLD.liberada_em THEN
    RAISE EXCEPTION 'chave PIX não muda depois de cadastrada; para trocar, cadastre uma chave nova'
      USING ERRCODE = '42501';
  END IF;
  IF OLD.status = 'bloqueada' AND (NEW.status <> 'bloqueada' OR NEW.is_active) THEN
    RAISE EXCEPTION 'chave PIX bloqueada não volta a valer; cadastre uma chave nova' USING ERRCODE = '42501';
  END IF;
  IF OLD.status = 'validada' AND NEW.status NOT IN ('validada', 'bloqueada') THEN
    RAISE EXCEPTION 'chave PIX validada só pode ser bloqueada' USING ERRCODE = '42501';
  END IF;
  -- Gravação registrada fica para sempre.
  IF OLD.gravacao_registrada_em IS NOT NULL
     AND (NEW.gravacao_url IS DISTINCT FROM OLD.gravacao_url
          OR NEW.gravacao_arquivo IS DISTINCT FROM OLD.gravacao_arquivo
          OR NEW.gravacao_registrada_por IS DISTINCT FROM OLD.gravacao_registrada_por
          OR NEW.gravacao_registrada_em IS DISTINCT FROM OLD.gravacao_registrada_em) THEN
    RAISE EXCEPTION 'gravação da videochamada já registrada não se altera' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$function$
