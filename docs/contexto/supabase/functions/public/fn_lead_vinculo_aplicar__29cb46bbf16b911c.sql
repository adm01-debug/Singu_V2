CREATE OR REPLACE FUNCTION public.fn_lead_vinculo_aplicar(p_caso_id uuid, p_escolha uuid, p_motivo text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  c record;
  l public.leads;
  v_antes uuid;
  v_novo uuid := p_escolha;
  v_criado boolean := false;
  v_achados uuid[];
  v_nome text;
BEGIN
  SELECT * INTO c FROM public.fn_lead_do_caso(p_caso_id);
  IF c.lead_id IS NULL THEN
    RAISE EXCEPTION 'O lead deste caso não existe mais' USING ERRCODE = '55000';
  END IF;
  -- A mesma trava de quem recebe lead e conversa: duas aprovações do mesmo e-mail não criam dois contatos.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  SELECT * INTO l FROM public.leads WHERE id = c.lead_id FOR UPDATE;
  v_antes := CASE c.campo WHEN 'contact_id' THEN l.contact_id ELSE l.company_id END;

  IF v_novo IS NULL THEN
    IF c.acao IS DISTINCT FROM 'criar contato' AND c.acao IS DISTINCT FROM 'ligar contato' THEN
      RAISE EXCEPTION 'Este caso não traz proposta: escolha qual cadastro é o certo' USING ERRCODE = '22023';
    END IF;
    -- Dois casos do mesmo e-mail: o segundo liga ao contato que o primeiro criou.
    v_achados := ARRAY(SELECT DISTINCT x.contato FROM unnest(c.emails) e CROSS JOIN LATERAL public.fn_lead_candidatos(e, NULL, false) x);
    IF c.acao = 'ligar contato' THEN
      v_novo := (SELECT (f.payload->'referencias'->>'contact_id')::uuid FROM public.fila_revisao f WHERE f.id = p_caso_id);
    ELSIF cardinality(v_achados) = 1 THEN
      v_novo := v_achados[1];
    ELSIF cardinality(v_achados) > 1 THEN
      RAISE EXCEPTION 'Já existe mais de um contato com este e-mail: escolha qual é' USING ERRCODE = '22023';
    ELSIF v_antes IS NULL THEN
      v_nome := btrim(regexp_replace(left(coalesce(l.contato_nome, ''), 100), '\s+', ' ', 'g'));
      IF v_nome = '' OR cardinality(c.emails) = 0 THEN
        RAISE EXCEPTION 'O lead não tem nome e e-mail para criar o contato' USING ERRCODE = '22023';
      END IF;
      INSERT INTO public.contacts (user_id, company_id, first_name, last_name, notes)
      VALUES (coalesce((SELECT p.id FROM public.profiles p WHERE p.id = l.owner_id), auth.uid()), l.company_id, split_part(v_nome, ' ', 1),
        btrim(substr(v_nome, length(split_part(v_nome, ' ', 1)) + 2)), 'Criado na revisão dos leads antigos do Bitrix (lead ' || coalesce(l.bitrix_lead_id::text, '-') || ').')
      RETURNING id INTO v_novo;
      -- O contato é do vendedor do lead, e quem aprova é outra pessoa: libera só este contato, só neste ponto (20270101170000).
      PERFORM set_config('singu.juntando_contatos', v_novo::text, true);
      INSERT INTO public.contact_emails (contact_id, email, is_primary, fonte)
      SELECT v_novo, e, row_number() OVER (ORDER BY e = lower(l.contato_email) DESC NULLS LAST, e) = 1, 'revisao_lead' FROM unnest(c.emails) e;
      PERFORM set_config('singu.juntando_contatos', '', true);
      v_criado := true;
    END IF;
    IF v_antes IS NOT NULL AND v_antes IS DISTINCT FROM v_novo THEN
      RAISE EXCEPTION 'Este lead já foi ligado a outro cadastro depois que o caso entrou na fila: escolha qual vale' USING ERRCODE = '55000';
    END IF;
  END IF;

  -- Trava o escolhido: quem estiver arquivando ao mesmo tempo espera, ou chegou antes e o caso é recusado.
  IF c.campo = 'contact_id' THEN
    PERFORM 1 FROM public.contacts x WHERE x.id = v_novo AND x.deleted_at IS NULL FOR SHARE;
  ELSE
    PERFORM 1 FROM public.companies x WHERE x.id = v_novo AND x.deleted_at IS NULL FOR SHARE;
  END IF;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'O cadastro escolhido não existe ou foi arquivado' USING ERRCODE = '55000';
  END IF;
  IF c.campo = 'contact_id' THEN
    UPDATE public.leads SET contact_id = v_novo WHERE id = l.id AND contact_id IS DISTINCT FROM v_novo;
  ELSE
    UPDATE public.leads SET company_id = v_novo WHERE id = l.id AND company_id IS DISTINCT FROM v_novo;
  END IF;
  INSERT INTO public.lead_vinculo_revisao (caso_id, acao, lead_id, campo, valor_anterior, valor_novo, contato_criado, como_nasceu, motivo, feito_por)
  VALUES (p_caso_id, 'ligou', l.id, c.campo, v_antes, v_novo, v_criado, CASE WHEN v_criado THEN public.fn_contato_retrato(v_novo, l.id) END, nullif(btrim(coalesce(p_motivo, '')), ''), auth.uid());
END;
$function$
