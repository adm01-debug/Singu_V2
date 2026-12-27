-- A pessoa mudou de ideia ou corrigiu um dado do pedido que já virou lead (kit 0.23.4, combinado com o site em 27/12/2026).
--
-- lead.consentimento.retirado: o contato daquele lead para na hora: some o prazo de primeiro retorno e quem cuida é avisado.
--   Cadastro que nasceu do lead vira "não contatar". O que já existia, também, se foi achado pelo e-mail ou telefone que a
--   pessoa provou ser dela (comprovado_por); sem prova, só depois que alguém confirma: o formulário é público.
--   Conta do site que nunca virou lead também conta: vem o código do e-mail provado (email_sha256), nunca o e-mail.
--   Pedido de apagamento (dono, 27/12/2026): fica registrado e bloqueia o contato comercial. Nada se apaga.
-- lead.dados.corrigidos: fica como pendência no lead. Nada troca sozinho no cadastro: o número novo ninguém provou de quem é.
-- Os dois podem chegar antes do lead: ficam na caixa de entrada e valem quando ele chegar.
--
-- E "não contatar" passa a ser avisado aos outros sistemas (singu.consentimento.alterado, finalidade contato_comercial).
-- Nada se apaga: telefone e e-mail antigos continuam no cadastro, sem ser o principal.

SET lock_timeout TO '5s';

ALTER TABLE public.lead_entradas ADD COLUMN IF NOT EXISTS retirado_em timestamptz;
COMMENT ON COLUMN public.lead_entradas.retirado_em IS 'Quando a pessoa retirou a autorização deste pedido (lead.consentimento.retirado).';
ALTER TABLE public.contato_nao_contatar ADD COLUMN IF NOT EXISTS apagamento_pedido_em timestamptz;
COMMENT ON COLUMN public.contato_nao_contatar.apagamento_pedido_em IS 'Quando a pessoa pediu para apagar os dados. Só registro: nada se apaga até a decisão do jurídico.';
CREATE INDEX IF NOT EXISTS idx_evento_inbox_do_pedido ON public.evento_inbox ((ids->>'lead_captado_id'))
  WHERE tipo IN ('lead.consentimento.retirado', 'lead.dados.corrigidos');

CREATE TABLE IF NOT EXISTS public.lead_correcoes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lead_id uuid NOT NULL REFERENCES public.leads(id) ON DELETE RESTRICT,
  origem_sistema text NOT NULL,
  correcao_id text NOT NULL,
  campo text NOT NULL CONSTRAINT lead_correcoes_campo_valido CHECK (campo IN ('nome', 'empresa', 'cnpj', 'telefone', 'email')),
  valor_novo text NOT NULL,
  corrigido_em timestamptz NOT NULL,
  situacao text NOT NULL DEFAULT 'a_confirmar' CONSTRAINT lead_correcoes_situacao_valida
    CHECK (situacao IN ('a_confirmar', 'confirmada', 'recusada', 'substituida')),
  decidido_por uuid,
  decidido_em timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT lead_correcoes_unica UNIQUE (origem_sistema, correcao_id)
);
COMMENT ON TABLE public.lead_correcoes IS 'Dado que a pessoa corrigiu depois do pedido. Só muda o cadastro quando alguém confirma. Nada se apaga.';
CREATE INDEX IF NOT EXISTS idx_lead_correcoes_lead ON public.lead_correcoes (lead_id);
ALTER TABLE public.lead_correcoes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.lead_correcoes FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.lead_correcoes TO authenticated;
GRANT UPDATE (situacao) ON TABLE public.lead_correcoes TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.lead_correcoes TO service_role;
-- Vê quem vê o lead; decide quem enxerga o contato (dono, carteira, gestor), e a gravação no cadastro segue a regra de lá.
DROP POLICY IF EXISTS lead_correcoes_leitura ON public.lead_correcoes;
CREATE POLICY lead_correcoes_leitura ON public.lead_correcoes FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.leads l WHERE l.id = lead_correcoes.lead_id));
DROP POLICY IF EXISTS lead_correcoes_decisao ON public.lead_correcoes;
CREATE POLICY lead_correcoes_decisao ON public.lead_correcoes FOR UPDATE TO authenticated
  USING (EXISTS (SELECT 1 FROM public.leads l JOIN public.contacts c ON c.id = l.contact_id WHERE l.id = lead_correcoes.lead_id))
  WITH CHECK (EXISTS (SELECT 1 FROM public.leads l JOIN public.contacts c ON c.id = l.contact_id WHERE l.id = lead_correcoes.lead_id));
DROP POLICY IF EXISTS lead_correcoes_servico ON public.lead_correcoes;
CREATE POLICY lead_correcoes_servico ON public.lead_correcoes FOR ALL TO service_role USING (true) WITH CHECK (true);

INSERT INTO public.contratos_produzidos (tipo, versao, dono, chave_negocio)
VALUES ('singu.consentimento.alterado', 1, 'Singu_V2', 'contato:{singu_contato_id}:contato_comercial:{alterado_em}')
ON CONFLICT (tipo) DO NOTHING;

-- ── 1. o que chega ──
-- A mesma trava dos dois lados: se o pedido e a retirada chegam juntos, o segundo espera e enxerga o primeiro.
CREATE OR REPLACE FUNCTION public.fn_lead_travar_pedido(p_sistema text, p_captado text)
RETURNS void
LANGUAGE sql
SET search_path TO 'pg_catalog'
AS $fn$ SELECT pg_advisory_xact_lock(hashtextextended('lead_captado:' || p_sistema || ':' || p_captado, 0)) $fn$;

-- Grava o pedido de não contatar de um cadastro. Devolve a situação, ou nulo se nada mudou (reentrega ou pedido mais velho).
CREATE OR REPLACE FUNCTION public.fn_contato_gravar_retirada(p_contato uuid, p_origem text, p_referencia text, p_quando timestamptz, p_provada boolean, p_apagamento boolean)
RETURNS text
LANGUAGE sql
SET search_path TO 'public', 'pg_temp'
AS $fn$
  INSERT INTO public.contato_nao_contatar AS n (contact_id, origem, referencia, pedido_em, situacao, apagamento_pedido_em)
  SELECT c.id, p_origem, p_referencia, p_quando,
         -- autorizou de novo, em outro pedido, depois desta retirada: aviso atrasado não bloqueia sozinho
         CASE WHEN p_provada AND NOT EXISTS (SELECT 1 FROM public.leads o JOIN public.lead_entradas oe ON oe.lead_id = o.id
                WHERE o.contact_id = c.id AND oe.aceita_contato IS TRUE AND oe.captado_em > p_quando) THEN 'valendo' ELSE 'a_confirmar' END,
         CASE WHEN p_apagamento THEN p_quando END
    FROM public.contacts c WHERE c.id = p_contato
  ON CONFLICT (origem, referencia) DO UPDATE SET pedido_em = EXCLUDED.pedido_em,
    apagamento_pedido_em = coalesce(n.apagamento_pedido_em, EXCLUDED.apagamento_pedido_em),
    -- quem retira de novo depois de uma decisão contrária reabre a pergunta; quem prova que é a pessoa responde a que estava aberta
    situacao = CASE WHEN n.situacao = 'a_confirmar' OR (n.situacao IN ('nao_procede', 'autorizou_de_novo') AND n.decidido_em < EXCLUDED.pedido_em)
                    THEN EXCLUDED.situacao ELSE n.situacao END
    WHERE EXCLUDED.pedido_em > n.pedido_em
  RETURNING situacao
$fn$;

CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_retirada(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  d jsonb := p_evento.dados;
  v_captado text := nullif(btrim(p_evento.ids->>'lead_captado_id'), '');
  v_registro text := nullif(btrim(p_evento.ids->>'origem_registro_id'), '');
  v_sistema text := nullif(d->>'origem_sistema', '');
  v_quando timestamptz := coalesce(nullif(d->>'retirado_em', '')::timestamptz, p_evento.ocorrido_em, p_evento.recebido_em);
  v_provado text := d->>'comprovado_por';
  v_email text := nullif(d->>'email_sha256', '');  -- código do e-mail provado: acha a pessoa sem o e-mail viajar
  v_apagar boolean := coalesce((d->>'pediu_apagamento')::boolean, false);
  e public.lead_entradas;
  l public.leads;
  c record;
  v_situacao text;
BEGIN
  IF v_sistema IS NULL OR (v_captado IS NULL AND (v_email IS NULL OR v_registro IS NULL)) THEN
    RETURN 'RETIRADA_INCOMPLETA';
  END IF;
  IF v_email IS NOT NULL AND (v_provado IS DISTINCT FROM 'email' OR v_email !~ '^[0-9a-f]{64}$') THEN
    RETURN 'EMAIL_SEM_PROVA';
  END IF;
  PERFORM public.fn_lead_travar_pedido(v_sistema, coalesce(v_captado, v_registro));

  SELECT * INTO e FROM public.lead_entradas WHERE origem_sistema = v_sistema AND lead_captado_id = v_captado FOR UPDATE;
  -- Ainda sem lead: fn_lead_aplicar_guardados aplica quando ele chegar.
  IF e.lead_id IS NOT NULL AND (e.retirado_em IS NULL OR e.retirado_em < v_quando) THEN
    SELECT * INTO l FROM public.leads WHERE id = e.lead_id;
    UPDATE public.lead_entradas SET retirado_em = v_quando, aceita_contato = false, prazo_em = NULL WHERE lead_id = e.lead_id;
    SELECT public.fn_contato_gravar_retirada(x.id, v_sistema, v_captado, v_quando,
             -- nasceu deste lead (mesma transação), ainda é cadastro pendente, ou foi achado pelo dado que a pessoa provou
             x.created_at = e.created_at OR 'cadastro_pendente' = ANY (coalesce(x.tags, '{}'))
               OR (v_provado IN ('email', 'telefone') AND coalesce(e.achado_por IN (v_provado, 'email_e_telefone'), false)), v_apagar)
      INTO v_situacao FROM public.contacts x WHERE x.id = l.contact_id;
    PERFORM public.fn_lead_avisar(l.id, CASE WHEN l.owner_id IS NOT NULL THEN ARRAY[l.owner_id] ELSE ARRAY(SELECT public.fn_leads_gestores()) END,
      'A pessoa não quer mais contato',
      coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') || ' retirou a autorização. '
        || CASE WHEN v_situacao = 'a_confirmar' THEN 'Não procure por este pedido e confirme no lead se foi mesmo o cliente.' ELSE 'Não faça contato comercial.' END);
  END IF;

  -- Os outros cadastros da mesma pessoa, por qualquer caminho que tenham entrado.
  IF v_email IS NOT NULL THEN
    FOR c IN SELECT DISTINCT x.id, x.user_id, coalesce(nullif(btrim(concat_ws(' ', x.first_name, x.last_name)), ''), 'Contato sem nome') AS nome
               FROM public.contact_emails m JOIN public.contacts x ON x.id = m.contact_id AND x.deleted_at IS NULL
              WHERE encode(sha256(convert_to(lower(btrim(m.email::text)), 'UTF8')), 'hex') = v_email AND NOT public.fn_contato_nao_contatar(x.id)
    LOOP
      v_situacao := public.fn_contato_gravar_retirada(c.id, v_sistema, coalesce(v_registro, v_captado) || ':' || c.id, v_quando, true, v_apagar);
      IF v_situacao = 'valendo' THEN
        INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id, action_url)
        SELECT p.id, 'A pessoa não quer mais contato', c.nome || ' retirou a autorização. Não faça contato comercial.', 'action_required', 'contact', c.id, '/contatos/' || c.id
          FROM public.profiles p WHERE p.id = c.user_id;
      END IF;
    END LOOP;
  END IF;
  RETURN 'OK';
END;
$fn$;

CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_correcao(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  d jsonb := p_evento.dados;
  v_captado text := nullif(btrim(p_evento.ids->>'lead_captado_id'), '');
  v_sistema text := nullif(d->>'origem_sistema', '');
  v_id text := nullif(btrim(d->>'correcao_id'), '');
  v_campo text := d->>'campo';
  v_valor text := nullif(btrim(regexp_replace(d->>'valor_novo', '\s+', ' ', 'g')), '');
  v_quando timestamptz := coalesce(nullif(d->>'corrigido_em', '')::timestamptz, p_evento.ocorrido_em, p_evento.recebido_em);
  l public.leads;
  v_velha boolean;
BEGIN
  IF v_captado IS NULL OR v_sistema IS NULL OR v_id IS NULL THEN
    RETURN 'CORRECAO_INCOMPLETA';
  END IF;
  v_valor := CASE v_campo
    WHEN 'telefone' THEN (SELECT CASE WHEN length(t) BETWEEN 10 AND 13 THEN t END FROM regexp_replace(v_valor, '\D', '', 'g') t)
    WHEN 'email' THEN CASE WHEN lower(v_valor) ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' AND length(v_valor) <= 255 THEN lower(v_valor) END
    WHEN 'cnpj' THEN CASE WHEN length(public.fn_cnpj_chave(v_valor)) = 14 THEN public.fn_cnpj_chave(v_valor) END
    WHEN 'nome' THEN left(v_valor, 100)
    WHEN 'empresa' THEN left(v_valor, 255) END;
  IF v_valor IS NULL THEN
    RETURN 'CORRECAO_INVALIDA';  -- fica pendente na caixa de entrada, com este motivo
  END IF;
  PERFORM public.fn_lead_travar_pedido(v_sistema, v_captado);
  SELECT x.* INTO l FROM public.leads x JOIN public.lead_entradas e ON e.lead_id = x.id
   WHERE e.origem_sistema = v_sistema AND e.lead_captado_id = v_captado;
  IF l.id IS NULL OR EXISTS (SELECT 1 FROM public.lead_correcoes WHERE origem_sistema = v_sistema AND correcao_id = v_id) THEN
    RETURN 'OK';
  END IF;
  -- vale a correção mais nova de cada campo
  v_velha := EXISTS (SELECT 1 FROM public.lead_correcoes WHERE lead_id = l.id AND campo = v_campo AND corrigido_em > v_quando);
  IF NOT v_velha THEN
    UPDATE public.lead_correcoes SET situacao = 'substituida' WHERE lead_id = l.id AND campo = v_campo AND situacao = 'a_confirmar';
  END IF;
  INSERT INTO public.lead_correcoes (lead_id, origem_sistema, correcao_id, campo, valor_novo, corrigido_em, situacao)
  VALUES (l.id, v_sistema, v_id, v_campo, v_valor, v_quando, CASE WHEN v_velha THEN 'substituida' ELSE 'a_confirmar' END);
  IF NOT v_velha THEN
    PERFORM public.fn_lead_avisar(l.id, CASE WHEN l.owner_id IS NOT NULL THEN ARRAY[l.owner_id] ELSE ARRAY(SELECT public.fn_leads_gestores()) END,
      'Correção em um lead', coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') || ' corrigiu '
        || CASE v_campo WHEN 'nome' THEN 'o nome' WHEN 'empresa' THEN 'o nome da empresa' WHEN 'cnpj' THEN 'o CNPJ' WHEN 'telefone' THEN 'o telefone' ELSE 'o e-mail' END
        || '. Confira no lead antes de mudar o cadastro.');
  END IF;
  RETURN 'OK';
END;
$fn$;

-- O lead chegou depois da retirada ou da correção dele.
CREATE OR REPLACE FUNCTION public.fn_lead_aplicar_guardados()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  r public.evento_inbox;
BEGIN
  PERFORM public.fn_lead_travar_pedido(NEW.origem_sistema, NEW.lead_captado_id);
  FOR r IN SELECT i.* FROM public.evento_inbox i
            WHERE i.ids->>'lead_captado_id' = NEW.lead_captado_id AND i.tipo IN ('lead.consentimento.retirado', 'lead.dados.corrigidos')
              AND i.dados->>'origem_sistema' = NEW.origem_sistema ORDER BY i.ocorrido_em
  LOOP
    IF r.tipo = 'lead.consentimento.retirado' THEN
      PERFORM public.fn_evento_inbox_aplicar_retirada(r);
    ELSE
      PERFORM public.fn_evento_inbox_aplicar_correcao(r);
    END IF;
  END LOOP;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_lead_entradas_guardados ON public.lead_entradas;
CREATE TRIGGER trg_lead_entradas_guardados AFTER INSERT ON public.lead_entradas
  FOR EACH ROW EXECUTE FUNCTION public.fn_lead_aplicar_guardados();

-- ── 2. a pessoa que confirma ──
-- Roda com o acesso de quem decide: quem não pode mexer no contato não confirma a correção dele.
CREATE OR REPLACE FUNCTION public.fn_lead_correcao_decidir()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_contato uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN NEW;  -- o servidor só marca "substituida"
  END IF;
  IF OLD.situacao <> 'a_confirmar' OR NEW.situacao NOT IN ('confirmada', 'recusada') THEN
    RAISE EXCEPTION 'Esta correção já foi decidida ou trocada por outra mais nova. Atualize a tela.' USING ERRCODE = '22023';
  END IF;
  NEW.decidido_por := auth.uid();
  NEW.decidido_em := now();
  IF NEW.situacao = 'confirmada' THEN
    SELECT l.contact_id INTO v_contato FROM public.leads l WHERE l.id = NEW.lead_id;
    IF NEW.campo = 'nome' THEN
      UPDATE public.contacts SET first_name = split_part(NEW.valor_novo, ' ', 1),
             last_name = btrim(substr(NEW.valor_novo, length(split_part(NEW.valor_novo, ' ', 1)) + 2)) WHERE id = v_contato;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Só quem cuida deste contato confirma a correção' USING ERRCODE = '42501';
      END IF;
    ELSIF NEW.campo = 'telefone' THEN
      UPDATE public.contact_phones SET is_primary = false WHERE contact_id = v_contato AND is_primary AND numero_normalizado <> NEW.valor_novo;
      INSERT INTO public.contact_phones (contact_id, numero, numero_normalizado, is_primary, is_verified, fonte, observacao)
      VALUES (v_contato, NEW.valor_novo, NEW.valor_novo, true, false, NEW.origem_sistema, 'Corrigido pela pessoa no pedido')
      ON CONFLICT (contact_id, numero_normalizado) DO UPDATE SET is_primary = true;
    ELSIF NEW.campo = 'email' THEN
      UPDATE public.contact_emails SET is_primary = false WHERE contact_id = v_contato AND is_primary AND lower(email::text) <> NEW.valor_novo;
      INSERT INTO public.contact_emails (contact_id, email, is_primary, is_verified, fonte)
      VALUES (v_contato, NEW.valor_novo, true, false, NEW.origem_sistema)
      ON CONFLICT (contact_id, lower(email::text)) DO UPDATE SET is_primary = true;
    END IF;
    -- empresa e CNPJ: confirmar é tomar ciência. Trocar a empresa do contato continua na ficha dele.
  END IF;
  RETURN NEW;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_lead_correcoes_decidir ON public.lead_correcoes;
CREATE TRIGGER trg_lead_correcoes_decidir BEFORE UPDATE OF situacao ON public.lead_correcoes
  FOR EACH ROW WHEN (NEW.situacao IS DISTINCT FROM OLD.situacao) EXECUTE FUNCTION public.fn_lead_correcao_decidir();

-- ── 3. avisar os outros sistemas ──
-- DEFINER: quem decide na tela não publica evento por conta própria.
CREATE OR REPLACE FUNCTION public.fn_nao_contatar_publicar()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_vale boolean := NEW.situacao = 'valendo';
  v_agora text := public.fn_instante_iso(clock_timestamp());
BEGIN
  IF TG_OP = 'INSERT' AND NOT v_vale THEN RETURN NULL; END IF;
  IF TG_OP = 'UPDATE' AND NEW.contact_id = OLD.contact_id AND v_vale = (OLD.situacao = 'valendo') THEN RETURN NULL; END IF;
  -- outro pedido do mesmo contato já bloqueia, ou ainda bloqueia: para fora nada mudou
  IF EXISTS (SELECT 1 FROM public.contato_nao_contatar n WHERE n.contact_id = NEW.contact_id AND n.id <> NEW.id AND n.situacao = 'valendo') THEN
    RETURN NULL;
  END IF;
  IF TG_OP = 'UPDATE' AND NEW.contact_id <> OLD.contact_id AND NOT v_vale THEN RETURN NULL; END IF;
  PERFORM public.eventos_publicar('singu.consentimento.alterado', 'singu',
    jsonb_build_object('canal', 'todos', 'situacao', CASE WHEN v_vale THEN 'recusado' ELSE 'autorizado' END, 'finalidade', 'contato_comercial',
      'alterado_em', v_agora, 'origem', CASE WHEN auth.uid() IS NULL THEN 'cliente' ELSE 'colaborador' END),
    jsonb_build_object('singu_contato_id', NEW.contact_id::text),
    'contato:' || NEW.contact_id || ':contato_comercial:' || v_agora, 1);
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_contato_nao_contatar_publicar ON public.contato_nao_contatar;
CREATE TRIGGER trg_contato_nao_contatar_publicar AFTER INSERT OR UPDATE OF situacao, contact_id ON public.contato_nao_contatar
  FOR EACH ROW EXECUTE FUNCTION public.fn_nao_contatar_publicar();

-- ── 4. caixa de entrada ──
CREATE OR REPLACE FUNCTION public.eventos_tratador_do_sistema(p_evento_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_evento public.evento_inbox;
  v_resultado text;
BEGIN
  SELECT * INTO v_evento FROM public.evento_inbox e WHERE e.evento_id = p_evento_id;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;
  IF v_evento.tipo = 'lead.captado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_lead(v_evento);
  ELSIF v_evento.tipo = 'lead.repassado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_repasse(v_evento);
  ELSIF v_evento.tipo = 'lead.consentimento.retirado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_retirada(v_evento);
  ELSIF v_evento.tipo = 'lead.dados.corrigidos' THEN
    v_resultado := public.fn_evento_inbox_aplicar_correcao(v_evento);
  ELSE
    v_resultado := public.fn_evento_inbox_aplicar(v_evento);
  END IF;
  IF v_resultado IS DISTINCT FROM 'OK' AND v_resultado IS DISTINCT FROM 'IGNORADO' THEN
    RAISE EXCEPTION '%', coalesce(v_resultado, 'SEM_RESULTADO');
  END IF;
  -- IGNORADO em tipo que o Singu conhece e decisao da regra (ligacao de ramal); em tipo que ele nao
  -- conhece, e aviso sem quem trate: fica visivel ate alguem tratar (kit 0.23.0).
  IF v_resultado = 'IGNORADO' AND v_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida',
       'pagamento.efetuado', 'ocorrencia.aberta', 'ligacao.registrada', 'kit.rota.teste') THEN
    RETURN jsonb_build_object('resultado', v_resultado, 'sem_tratador', true);
  END IF;
  RETURN jsonb_build_object('resultado', v_resultado);
END;
$fn$;

CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
RETURNS TABLE (evento_id uuid, tipo text, resultado text)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  r record;
  v_ret jsonb;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT e.evento_id AS id, e.tipo AS t FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta',
                      'ligacao.registrada', 'lead.captado', 'lead.repassado', 'lead.consentimento.retirado', 'lead.dados.corrigidos')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    v_ret := public.evento_inbox_processar(r.id, NULL);
    evento_id := r.id; tipo := r.t;
    resultado := coalesce(v_ret->>'resultado',
                          (SELECT x.erro FROM public.evento_inbox_erros x WHERE x.evento_id = r.id AND x.resolvido_em IS NULL),
                          'OK');
    RETURN NEXT;
  END LOOP;
END;
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_lead_travar_pedido(text, text)', 'fn_evento_inbox_aplicar_retirada(public.evento_inbox)',
    'fn_contato_gravar_retirada(uuid, text, text, timestamptz, boolean, boolean)',
    'fn_evento_inbox_aplicar_correcao(public.evento_inbox)', 'fn_lead_aplicar_guardados()', 'fn_lead_correcao_decidir()',
    'fn_nao_contatar_publicar()', 'eventos_tratador_do_sistema(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; retiradas e correções já gravadas ficam):
-- DROP TRIGGER IF EXISTS trg_lead_entradas_guardados ON public.lead_entradas;
-- DROP TRIGGER IF EXISTS trg_contato_nao_contatar_publicar ON public.contato_nao_contatar;
-- (recriar eventos_tratador_do_sistema e fn_evento_inbox_reprocessar a partir de 20261231230000: os dois tipos voltam a
--  ficar guardados como sem tratador.)
