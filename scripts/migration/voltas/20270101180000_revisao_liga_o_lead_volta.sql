-- Volta da 20270101180000_revisao_liga_o_lead (E259).
-- Deriva a tabela e os direitos junto com as funcoes, para nao sobrar tabela orfa na volta.
DROP POLICY IF EXISTS lead_vinculo_revisao_leitura ON public.lead_vinculo_revisao;
DROP INDEX IF EXISTS public.uq_lead_vinculo_revisao_ativo;
DROP INDEX IF EXISTS public.idx_lead_vinculo_revisao_caso;
DROP TABLE IF EXISTS public.lead_vinculo_revisao;
DROP TRIGGER IF EXISTS trg_fila_revisao_ligar_lead ON public.fila_revisao;
DROP FUNCTION IF EXISTS public.fn_fila_revisao_ligar_lead(), public.revisao_lead_vincular(uuid, uuid, text), public.revisao_lead_nenhum(uuid, text),
  public.revisao_lead_desfazer(uuid), public.revisao_lead_candidatos(uuid), public.fn_lead_vinculo_aplicar(uuid, uuid, text),
  public.fn_revisao_lead_abrir(uuid), public.fn_contato_retrato(uuid, uuid), public.fn_lead_do_caso(uuid);
CREATE OR REPLACE FUNCTION public.fila_revisao_guarda()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN
    RAISE EXCEPTION 'Casos da fila de revisão não podem ser apagados (dono, 25/12/2026).'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF OLD.status <> 'pendente' THEN
    RAISE EXCEPTION 'Caso % já foi decidido (%); a decisão é definitiva.', OLD.id, OLD.status
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF NEW.tipo IS DISTINCT FROM OLD.tipo OR NEW.chave_origem IS DISTINCT FROM OLD.chave_origem
     OR NEW.origem IS DISTINCT FROM OLD.origem OR NEW.payload IS DISTINCT FROM OLD.payload
     OR NEW.created_at IS DISTINCT FROM OLD.created_at OR NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'Na fila de revisão só a decisão muda; tipo, chave, origem e proposta ficam como chegaram.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.revisao_fila_listar(p_tipo text DEFAULT NULL::text, p_status text DEFAULT 'pendente'::text, p_limite integer DEFAULT 100, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, tipo text, chave_origem text, origem text, payload jsonb, status text, decidido_por uuid, decidido_em timestamp with time zone, motivo text, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT f.id, f.tipo, f.chave_origem, f.origem, f.payload, f.status, f.decidido_por, f.decidido_em, f.motivo, f.created_at
  FROM public.fila_revisao f
  WHERE (p_tipo IS NULL OR f.tipo = p_tipo)
    AND (p_status IS NULL OR f.status = p_status)
  ORDER BY (f.status = 'pendente') DESC, f.created_at ASC, f.id
  LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;
