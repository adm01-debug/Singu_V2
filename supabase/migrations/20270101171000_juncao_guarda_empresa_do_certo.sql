-- Desfazer a junção depois que o cadastro certo mudou de empresa (recomendação do conferente, 27/12/2026).
--
-- contato_fusao_desfazer devolve ao lead a empresa que ele tinha, comparando com a empresa atual do cadastro certo. Se o certo
-- mudou de empresa no meio, a comparação falha e o lead fica preso à empresa antiga. Agora a junção guarda a empresa que o
-- certo tinha na hora, e a volta usa também essa. As duas funções aprovadas não mudam.

SET lock_timeout TO '5s';

ALTER TABLE public.contato_fusoes ADD COLUMN IF NOT EXISTS empresa_do_certo uuid;
COMMENT ON COLUMN public.contato_fusoes.empresa_do_certo IS 'Empresa do cadastro certo na hora da junção. Preenchida pelo banco.';

CREATE OR REPLACE FUNCTION public.fn_contato_fusao_empresa()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF TG_OP = 'INSERT' THEN
    NEW.empresa_do_certo := (SELECT c.company_id FROM public.contacts c WHERE c.id = NEW.contato_fica_id);
  ELSE
    -- Só o lead que voltou para o contato arquivado e ainda está com a empresa que a junção lhe deu.
    UPDATE public.leads l SET company_id = (x->>'company_id')::uuid
      FROM jsonb_array_elements(NEW.leads_antes) x
     WHERE l.id = (x->>'id')::uuid AND l.contact_id = NEW.contato_arquivado_id
       AND l.company_id = NEW.empresa_do_certo AND l.company_id IS DISTINCT FROM (x->>'company_id')::uuid;
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_contato_fusao_empresa() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_contato_fusao_empresa() TO service_role;
DROP TRIGGER IF EXISTS trg_contato_fusao_empresa ON public.contato_fusoes;
CREATE TRIGGER trg_contato_fusao_empresa BEFORE INSERT ON public.contato_fusoes
  FOR EACH ROW EXECUTE FUNCTION public.fn_contato_fusao_empresa();
DROP TRIGGER IF EXISTS trg_contato_fusao_empresa_volta ON public.contato_fusoes;
CREATE TRIGGER trg_contato_fusao_empresa_volta BEFORE UPDATE OF desfeita_em ON public.contato_fusoes
  FOR EACH ROW WHEN (OLD.desfeita_em IS NULL AND NEW.desfeita_em IS NOT NULL) EXECUTE FUNCTION public.fn_contato_fusao_empresa();

-- Quem envia pergunta por contato, e o pedido segura também o e-mail: a busca é por e-mail em minúsculas.
CREATE INDEX IF NOT EXISTS idx_contact_emails_email_minusculo ON public.contact_emails (lower(email::text));

RESET lock_timeout;

-- DOWN MIGRATION (manual; a coluna fica, com o histórico):
-- DROP TRIGGER IF EXISTS trg_contato_fusao_empresa_volta ON public.contato_fusoes;
-- DROP TRIGGER IF EXISTS trg_contato_fusao_empresa ON public.contato_fusoes;
-- DROP FUNCTION IF EXISTS public.fn_contato_fusao_empresa();
-- DROP INDEX IF EXISTS public.idx_contact_emails_email_minusculo;
