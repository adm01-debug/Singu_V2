-- MARK-044: o formulario publico passa a inscrever o contato no nurturing escolhido.
--
-- forms.nurturing_workflow_id existia e era lido pela tela (src/hooks/useForms.ts:25),
-- mas nenhuma rotina o usava: quem preenchia o formulario virava contato e nao entrava
-- no fluxo de nutricao. Agora o preenchimento inscreve o contato no fluxo do proprio
-- dono do formulario.
--
-- Por que no trigger: form_submissions_link_contact() roda BEFORE INSERT e ja devolve
-- NEW.contact_id preenchido. A inscricao naquele ponto cobre todos os caminhos que
-- gravam form_submissions (RPC submit_public_form, edge form-submit-handler e qualquer
-- importacao), em vez de so um deles.
--
-- A inscricao usa as duas tabelas que o nurturing ja le: nurturing_executions (lida pelo
-- nurturing-runner) e nurturing_enrollments (lida pela tela de inscricoes), com as
-- mesmas colunas e chaves unicas que ja existem em cada uma. E idempotente: reenviar o
-- mesmo formulario nao duplica inscricao.

CREATE OR REPLACE FUNCTION public.form_submissions_inscreve_nurturing()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  _workflow_id UUID;
  _workflow_user UUID;
  _ativo BOOLEAN;
  _inserted BOOLEAN := false;
  _id UUID;
BEGIN
  IF NEW.contact_id IS NULL OR NEW.form_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT f.nurturing_workflow_id, f.user_id
    INTO _workflow_id, _workflow_user
    FROM public.forms f
   WHERE f.id = NEW.form_id;

  IF _workflow_id IS NULL OR _workflow_user IS DISTINCT FROM NEW.user_id THEN
    RETURN NEW;
  END IF;

  -- Fluxo pausado nao recebe inscricao nova.
  SELECT w.is_active INTO _ativo
    FROM public.nurturing_workflows w
   WHERE w.id = _workflow_id AND w.user_id = NEW.user_id;
  IF NOT COALESCE(_ativo, false) THEN
    RETURN NEW;
  END IF;

  INSERT INTO public.nurturing_executions (user_id, workflow_id, contact_id, status, next_action_at)
  VALUES (NEW.user_id, _workflow_id, NEW.contact_id, 'active', now())
  ON CONFLICT (workflow_id, contact_id) DO NOTHING
  RETURNING id INTO _id;

  IF _id IS NOT NULL THEN
    UPDATE public.nurturing_workflows
       SET total_enrolled = COALESCE(total_enrolled, 0) + 1,
           enrolled_count = COALESCE(enrolled_count, 0) + 1
     WHERE id = _workflow_id;
  ELSE
    -- Retoma so inscricao cancelada ou que falhou; ativa ou concluida nao recomeca
    -- (mesma regra do motor de gatilhos, para nao reenviar o mesmo conteudo).
    UPDATE public.nurturing_executions
       SET status = 'active',
           completed_at = NULL,
           next_action_at = COALESCE(next_action_at, now())
     WHERE workflow_id = _workflow_id
       AND contact_id = NEW.contact_id
       AND status IN ('cancelled', 'failed')
    RETURNING id INTO _id;
  END IF;

  IF _id IS NOT NULL THEN
    INSERT INTO public.nurturing_enrollments (workflow_id, contact_id, user_id, status, next_action_at)
    VALUES (_workflow_id, NEW.contact_id, NEW.user_id, 'active', now())
    ON CONFLICT (workflow_id, contact_id) DO UPDATE
      SET status = 'active',
          completed_at = NULL,
          next_action_at = COALESCE(public.nurturing_enrollments.next_action_at, now());
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.form_submissions_inscreve_nurturing() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.form_submissions_inscreve_nurturing() FROM anon, authenticated;

DROP TRIGGER IF EXISTS trg_form_submissions_inscreve_nurturing ON public.form_submissions;
CREATE TRIGGER trg_form_submissions_inscreve_nurturing
  AFTER INSERT ON public.form_submissions
  FOR EACH ROW EXECUTE FUNCTION public.form_submissions_inscreve_nurturing();
