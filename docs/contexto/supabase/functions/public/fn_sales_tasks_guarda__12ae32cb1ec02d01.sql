CREATE OR REPLACE FUNCTION public.fn_sales_tasks_guarda()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_novo boolean := TG_OP = 'INSERT';
BEGIN
  IF current_user <> 'authenticated' OR public.fn_gestao_com_segundo_fator() THEN
    RETURN NEW;
  END IF;
  IF NOT v_novo AND NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'Quem criou a tarefa não muda' USING ERRCODE = '42501';
  END IF;
  IF NEW.salesperson_id IS NOT NULL AND (v_novo OR NEW.salesperson_id IS DISTINCT FROM OLD.salesperson_id)
     AND NOT EXISTS (SELECT 1 FROM public.salespeople s WHERE s.id = NEW.salesperson_id AND s.auth_user_id = auth.uid()) THEN
    RAISE EXCEPTION 'Só a gestão passa a tarefa a outro vendedor' USING ERRCODE = '42501';
  END IF;
  -- a leitura de clients é a da própria pessoa: o que ela não vê, não existe aqui
  IF NEW.client_id IS NOT NULL AND (v_novo OR NEW.client_id IS DISTINCT FROM OLD.client_id)
     AND NOT EXISTS (SELECT 1 FROM public.clients c WHERE c.id = NEW.client_id) THEN
    RAISE EXCEPTION 'Escolha um cliente seu para a tarefa' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$function$
