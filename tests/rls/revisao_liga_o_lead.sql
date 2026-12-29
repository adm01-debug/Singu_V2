-- Aprovar o caso de um lead do Bitrix grava a ligação (migration 20270101180000):
--   1. só quem decide a fila;  2. com proposta, aprovar cria ou liga;  3. sem proposta, exige escolha;  4. candidatos;
--   5. "nenhum destes" segue pendente, no fim da lista;  6. a volta devolve o valor de antes e reabre o caso;
--   7. mudança posterior não é atropelada;  8. recusar não muda nada, e a decisão continua definitiva por fora.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'revisa.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'revisa.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_uid::text, true), set_config('request.jwt.claims', jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql INTO v; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;
CREATE FUNCTION pg_temp.lead(p_bitrix integer, p_nome text, p_email text, p_tel text, p_empresa text, p_dono uuid) RETURNS uuid LANGUAGE sql AS $$
  INSERT INTO public.leads (bitrix_lead_id, contato_nome, contato_email, contato_telefone, empresa_nome, owner_id, status, pipeline_id, stage_id)
  SELECT p_bitrix, p_nome, p_email, p_tel, p_empresa, p_dono, 'novo', s.pipeline_id, s.id FROM public.pipeline_stages s ORDER BY s.id LIMIT 1 RETURNING id $$;
-- caso com proposta (chave pelo número do Bitrix) ou de escolha (referência ao lead)
CREATE FUNCTION pg_temp.caso(p_lead uuid, p_motivo text, p_acao text DEFAULT NULL, p_contato uuid DEFAULT NULL) RETURNS uuid LANGUAGE sql AS $$
  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload)
  SELECT 'lead_bitrix_vinculo', format('lead:%s:%s:x', l.bitrix_lead_id, CASE WHEN p_acao IS NULL THEN 'revisao' ELSE 'contato' END) || p_motivo, 'prova',
    jsonb_strip_nulls(jsonb_build_object('motivo_revisao', p_motivo, 'proposta', CASE WHEN p_acao IS NOT NULL THEN jsonb_build_object('Acao', p_acao) END,
      'prova', jsonb_strip_nulls(jsonb_build_object('Emails', l.contato_email, 'Telefones', l.contato_telefone)),
      'referencias', CASE WHEN p_acao IS NULL THEN jsonb_build_object('lead_id', l.id) ELSE jsonb_strip_nulls(jsonb_build_object('contact_id', p_contato)) END))
    FROM public.leads l WHERE l.id = p_lead RETURNING id $$;

DO $prova$
DECLARE
  ic uuid := gen_random_uuid(); g uuid := gen_random_uuid(); va uuid := gen_random_uuid(); e1 uuid; e2 uuid; e3 uuid; ana uuid; bia uuid;
  l1 uuid; l2 uuid; l3 uuid; l4 uuid; l5 uuid; c1 uuid; c2 uuid; c3 uuid; c4 uuid; c5 uuid; novo uuid; r jsonb; caso_uso record; i integer := 987695010;
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@revisa.example.invalid' FROM unnest(ARRAY[ic, g, va]) u;
  INSERT INTO public.profiles(id, email, first_name, is_active) SELECT u, u || '@revisa.example.invalid', n, true FROM (VALUES (ic, 'IC'), (g, 'Gestor'), (va, 'Vendedora')) t(u, n) ON CONFLICT (id) DO UPDATE SET is_active = true, first_name = EXCLUDED.first_name;
  INSERT INTO public.user_roles(user_id, role) VALUES (ic, 'inteligencia_comercial'), (g, 'manager'), (va, 'salesperson') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor, is_active) VALUES (987695001, 'Vendedora', true, true);
  INSERT INTO public.companies(nome_crm, is_customer) VALUES ('Zorvane Metais Matriz', true) RETURNING id INTO e1;
  INSERT INTO public.companies(nome_crm, is_customer) VALUES ('Zorvane Metais Filial', true) RETURNING id INTO e2;
  INSERT INTO public.companies(nome_crm, is_customer) VALUES ('Quiplotec', true) RETURNING id INTO e3;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (e1, 987695001) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
  INSERT INTO public.company_phones(company_id, numero, numero_normalizado) VALUES (e1, '20991110001', '5520991110001'), (e2, '2091110001', '2091110001');
  INSERT INTO public.company_emails(company_id, email) VALUES (e1, 'compras@zorvane.example.invalid'), (e2, 'filial@zorvane.example.invalid'), (e3, 'loja@gmail.com');
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (va, e1, 'Ana', 'Zorvane') RETURNING id INTO ana;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (va, 'Bia', 'Outra') RETURNING id INTO bia;
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (ana, '20991110077', '20991110077');

  -- 1. papel
  l1 := pg_temp.lead(987695001, 'Caio  Souza Lima', 'Caio.Souza@revisa.example.invalid', NULL, NULL, va);
  c1 := pg_temp.caso(l1, 'contato_s_com_e_mail_sem_telefone', 'criar contato');
  l3 := pg_temp.lead(987695003, 'Ana', 'pedidos@zorvane.example.invalid', '20991110001', 'Zorvane Metais', va);
  c3 := pg_temp.caso(l3, 'empresa_telefone_em_vrios_registros');
  PERFORM pg_temp.confere('vendedora vê candidatos', pg_temp.como(va, format('SELECT count(*)::text FROM public.revisao_lead_candidatos(%L)', c3)), '42501');
  PERFORM pg_temp.confere('vendedora liga', pg_temp.como(va, format('SELECT public.revisao_lead_vincular(%L, %L)', c3, e1)), '42501');
  PERFORM pg_temp.confere('vendedora diz nenhum', pg_temp.como(va, format('SELECT public.revisao_lead_nenhum(%L, ''nenhum'')', c3)), '42501');
  PERFORM pg_temp.confere('ninguém aplica por fora', pg_temp.como(g, format('SELECT public.fn_lead_vinculo_aplicar(%L, %L, NULL)', c3, e1)), '42501');
  PERFORM pg_temp.confere('ninguém escreve no registro', pg_temp.como(g, format('INSERT INTO public.lead_vinculo_revisao(caso_id, acao, motivo) VALUES (%L, ''nenhum'', ''abc'') RETURNING id::text', c3)), '42501');

  -- 2. com proposta: aprovar cria o contato e liga; o segundo caso do mesmo e-mail usa o mesmo contato
  PERFORM pg_temp.confere('IC aprova', pg_temp.como(ic, format('SELECT public.revisao_decidir(%L, ''aprovada'')->>''status''', c1)), 'success');
  SELECT contact_id INTO novo FROM public.leads WHERE id = l1;
  PERFORM pg_temp.confere('a liberação fechou', coalesce(current_setting('singu.juntando_contatos', true), ''), '');
  PERFORM pg_temp.confere('contato criado', (SELECT concat_ws('/', p.first_name, p.last_name, p.user_id = va, m.email, m.is_primary) FROM public.contacts p JOIN public.contact_emails m ON m.contact_id = p.id WHERE p.id = novo), 'Caio/Souza Lima/t/caio.souza@revisa.example.invalid/t');
  PERFORM pg_temp.confere('registro', (SELECT concat_ws('/', campo, coalesce(valor_anterior::text, 'vazio'), valor_novo = novo, contato_criado, feito_por = ic) FROM public.lead_vinculo_revisao WHERE caso_id = c1), 'contact_id/vazio/t/t/t');
  l2 := pg_temp.lead(987695002, 'Caio Souza', 'caio.souza@revisa.example.invalid', NULL, NULL, va);
  c2 := pg_temp.caso(l2, 'contato_s_com_e_mail_sem_telefone', 'criar contato');
  PERFORM pg_temp.confere('segundo caso', pg_temp.como(ic, format('SELECT public.revisao_decidir(%L, ''aprovada'')->>''status''', c2)), 'success');
  PERFORM pg_temp.confere('mesmo contato', (SELECT (l.contact_id = novo)::text || '/' || v.contato_criado FROM public.leads l JOIN public.lead_vinculo_revisao v ON v.lead_id = l.id WHERE l.id = l2), 'true/false');
  -- ligar ao que existe
  l4 := pg_temp.lead(987695004, 'Bia', 'bia@revisa.example.invalid', NULL, NULL, va);
  c4 := pg_temp.caso(l4, 'contato_s_com_e_mail_sem_telefone', 'ligar contato', bia);
  PERFORM pg_temp.confere('liga à Bia', pg_temp.como(g, format('SELECT public.revisao_decidir(%L, ''aprovada'')->>''status''', c4)), 'success');
  PERFORM pg_temp.confere('ligada', (SELECT contact_id::text FROM public.leads WHERE id = l4), bia::text);

  -- 3. sem proposta não se aprova às cegas
  PERFORM pg_temp.confere('aprovar sem escolher', pg_temp.como(g, format('SELECT public.revisao_decidir(%L, ''aprovada'')', c3)), '22023');
  PERFORM pg_temp.confere('continua pendente', (SELECT status FROM public.fila_revisao WHERE id = c3), 'pendente');
  PERFORM pg_temp.confere('escolha vazia', pg_temp.como(g, format('SELECT public.revisao_lead_vincular(%L, NULL)', c3)), '22023');
  PERFORM pg_temp.confere('escolha de outro tipo', pg_temp.como(g, format('SELECT public.revisao_lead_vincular(%L, %L)', c3, ana)), '55000');

  -- 4. candidatos: a matriz combina por telefone, domínio e nome; a filial tem o número sem o nono dígito; gmail não junta ninguém
  PERFORM pg_temp.confere('candidatos', pg_temp.como(ic, format('SELECT string_agg(concat_ws(''/'', nome, vendedor, array_to_string(por, ''+''), total), '';'' ORDER BY nome DESC) FROM public.revisao_lead_candidatos(%L)', c3)),
    'Zorvane Metais Matriz/Vendedora/mesmo domínio+nome parecido+telefone/2;Zorvane Metais Filial/mesmo domínio+nome parecido+telefone/2');
  l5 := pg_temp.lead(987695005, 'Ana', 'alguem@gmail.com', '20991110077', NULL, va);
  c5 := pg_temp.caso(l5, 'contato_telefone_em_vrios_registros');
  PERFORM pg_temp.confere('candidatos de contato', pg_temp.como(ic, format('SELECT string_agg(concat_ws(''/'', nome, detalhe, vendedor, array_to_string(por, ''+'')), '';'') FROM public.revisao_lead_candidatos(%L)', c5)), 'Ana Zorvane/Zorvane Metais Matriz/Vendedora/telefone');
  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload) SELECT 'lead_bitrix_vinculo', 'lead:987695005:revisao:empresa_email', 'prova', jsonb_build_object('motivo_revisao', 'empresa_email_em_vrios_registros', 'referencias', jsonb_build_object('lead_id', l5));
  PERFORM pg_temp.confere('gmail não é empresa', pg_temp.como(ic, 'SELECT count(*)::text FROM public.revisao_lead_candidatos((SELECT id FROM public.fila_revisao WHERE chave_origem = ''lead:987695005:revisao:empresa_email''))'), '0');

  -- 5. nenhum destes
  PERFORM pg_temp.confere('nenhum sem motivo', pg_temp.como(ic, format('SELECT public.revisao_lead_nenhum(%L, '' '')', c3)), '22023');
  PERFORM pg_temp.confere('nenhum', pg_temp.como(ic, format('SELECT public.revisao_lead_nenhum(%L, ''o telefone é da contabilidade'')->>''status''', c3)), 'success');
  PERFORM pg_temp.confere('segue pendente, com quem e por quê', (SELECT f.status || '/' || v.motivo || '/' || (v.feito_por = ic) FROM public.fila_revisao f JOIN public.lead_vinculo_revisao v ON v.caso_id = f.id WHERE f.id = c3), 'pendente/o telefone é da contabilidade/true');
  PERFORM pg_temp.confere('vai para o fim', pg_temp.como(ic, 'SELECT (array_agg(x.id ORDER BY o DESC))[1]::text FROM public.revisao_fila_listar(''lead_bitrix_vinculo'', ''pendente'', 500) WITH ORDINALITY x(id, tipo, chave_origem, origem, payload, status, decidido_por, decidido_em, motivo, created_at, o)'), c3::text);
  PERFORM pg_temp.confere('vendedora não lê o registro', pg_temp.como(va, 'SELECT count(*)::text FROM public.lead_vinculo_revisao'), '0');

  -- depois alguém escolhe
  UPDATE public.leads SET company_id = e3 WHERE id = l3;  -- alguém tinha ligado a outra: a escolha explícita vale, e o valor de antes fica
  PERFORM pg_temp.confere('escolhe', pg_temp.como(ic, format('SELECT public.revisao_lead_vincular(%L, %L)->>''status''', c3, e1)), 'success');
  PERFORM pg_temp.confere('gravou', (SELECT concat_ws('/', l.company_id = e1, v.valor_anterior = e3, f.status, f.decidido_por = ic) FROM public.leads l, public.lead_vinculo_revisao v, public.fila_revisao f WHERE l.id = l3 AND v.caso_id = c3 AND v.acao = 'ligou' AND f.id = c3), 't/t/aprovada/t');
  PERFORM pg_temp.confere('de novo', pg_temp.como(ic, format('SELECT public.revisao_lead_vincular(%L, %L)', c3, e2)), '55000');

  -- 6. a volta
  PERFORM pg_temp.confere('vendedora desfaz', pg_temp.como(va, format('SELECT public.revisao_lead_desfazer(%L)', c3)), '42501');
  PERFORM pg_temp.confere('desfaz', pg_temp.como(g, format('SELECT public.revisao_lead_desfazer(%L)', c3)), '{"status": "success", "lead_devolvido": true, "contato_arquivado": false}');
  PERFORM pg_temp.confere('voltou', (SELECT concat_ws('/', l.company_id = e3, f.status, coalesce(f.decidido_por::text, 'ninguém'), v.desfeito_por = g) FROM public.leads l, public.lead_vinculo_revisao v, public.fila_revisao f WHERE l.id = l3 AND v.caso_id = c3 AND v.acao = 'ligou' AND f.id = c3), 't/pendente/ninguém/t');
  PERFORM pg_temp.confere('desfazer duas vezes', pg_temp.como(g, format('SELECT public.revisao_lead_desfazer(%L)', c3)), '55000');
  PERFORM pg_temp.confere('e decide outra', pg_temp.como(ic, format('SELECT public.revisao_lead_vincular(%L, %L)->>''status''', c3, e2)), 'success');
  -- o contato criado só sai quando ninguém mais usa
  r := pg_temp.como(g, format('SELECT public.revisao_lead_desfazer(%L)', c1))::jsonb;
  PERFORM pg_temp.confere('outro lead usa: fica', (r->>'contato_arquivado') || (SELECT (deleted_at IS NULL)::text FROM public.contacts WHERE id = novo), 'falsetrue');
  PERFORM pg_temp.confere('refaz', pg_temp.como(g, format('SELECT public.revisao_decidir(%L, ''aprovada'')->>''status''', c1)), 'success');
  PERFORM pg_temp.confere('liga ao que já existe', (SELECT (l.contact_id = novo)::text FROM public.leads l WHERE l.id = l1), 'true');
  l5 := pg_temp.lead(987695006, 'Davi Rocha', 'davi@revisa.example.invalid', NULL, NULL, NULL);
  c5 := pg_temp.caso(l5, 'contato_s_com_e_mail_sem_telefone', 'criar contato');
  PERFORM pg_temp.confere('sem dono no lead', pg_temp.como(g, format('SELECT public.revisao_decidir(%L, ''aprovada'')->>''status''', c5)), 'success');
  PERFORM pg_temp.confere('fica com quem aprovou', (SELECT (p.user_id = g)::text FROM public.leads l JOIN public.contacts p ON p.id = l.contact_id WHERE l.id = l5), 'true');
  PERFORM pg_temp.confere('sozinho: arquiva', pg_temp.como(g, format('SELECT public.revisao_lead_desfazer(%L)->>''contato_arquivado''', c5)), 'true');

  -- e só quando está como nasceu: qualquer uso ou mudança depois da criação segura o contato
  FOR caso_uso IN SELECT * FROM (VALUES
      ('tarefa', 'INSERT INTO public.tasks(user_id, contact_id, title) VALUES ($2, $1, ''Ligar'')'),
      ('negócio', 'INSERT INTO public.deals(user_id, contact_id, titulo) VALUES ($2, $1, ''Negócio'')'),
      ('anotação', 'INSERT INTO public.contact_notes(user_id, contact_id, content) VALUES ($2, $1, ''Anotação'')'),
      ('telefone', 'INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) SELECT $1, ''20991119999'', ''20991119999'' WHERE $2 IS NOT NULL'),
      ('segundo e-mail', 'INSERT INTO public.contact_emails(contact_id, email) SELECT $1, ''outro@revisa.example.invalid'' WHERE $2 IS NOT NULL'),
      ('compartilhado', 'INSERT INTO public.user_contacts_link(user_id, contact_id, shared_by, permission) SELECT p.id, $1, $2, ''view'' FROM public.profiles p WHERE p.first_name = ''IC'' AND p.email LIKE ''%@revisa.example.invalid'''),
      ('nome mudado', 'UPDATE public.contacts SET first_name = ''Outra'' WHERE id = $1 AND $2 IS NOT NULL'),
      ('empresa ligada', 'UPDATE public.contacts SET company_id = (SELECT e.id FROM public.companies e WHERE e.nome_crm = ''Quiplotec'' ORDER BY e.created_at DESC LIMIT 1) WHERE id = $1 AND $2 IS NOT NULL'),
      ('lead convertido', 'UPDATE public.leads SET status = ''convertido'' WHERE contact_id = $1 AND $2 IS NOT NULL'),
      ('ninguém', NULL)) x(caso, uso) LOOP
    i := i + 1;
    l5 := pg_temp.lead(i, 'Elo Teste', format('elo%s@revisa.example.invalid', i), NULL, NULL, va);
    c5 := pg_temp.caso(l5, 'contato_s_com_e_mail_sem_telefone', 'criar contato');
    PERFORM pg_temp.confere('aprova: ' || caso_uso.caso, pg_temp.como(g, format('SELECT public.revisao_decidir(%L, ''aprovada'')->>''status''', c5)), 'success');
    SELECT contact_id INTO novo FROM public.leads WHERE id = l5;
    IF caso_uso.uso IS NOT NULL THEN EXECUTE caso_uso.uso USING novo, va; END IF;
    r := pg_temp.como(g, format('SELECT public.revisao_lead_desfazer(%L)', c5))::jsonb;
    PERFORM pg_temp.confere('desfaz depois de: ' || caso_uso.caso, (r->>'lead_devolvido') || '/' || (r->>'contato_arquivado') || '/' || (SELECT (deleted_at IS NOT NULL)::text FROM public.contacts WHERE id = novo),
      CASE WHEN caso_uso.uso IS NULL THEN 'true/true/true' ELSE 'true/false/false' END);
  END LOOP;

  -- 7. mudança posterior
  UPDATE public.leads SET contact_id = ana WHERE id = l4;
  PERFORM pg_temp.confere('não atropela', pg_temp.como(g, format('SELECT public.revisao_lead_desfazer(%L)->>''lead_devolvido''', c4)), 'false');
  PERFORM pg_temp.confere('fica como a pessoa deixou', (SELECT contact_id::text FROM public.leads WHERE id = l4), ana::text);
  PERFORM pg_temp.confere('aprovar a proposta agora', pg_temp.como(g, format('SELECT public.revisao_decidir(%L, ''aprovada'')', c4)), '55000');

  -- 8. recusar não muda nada; decisão definitiva por fora
  PERFORM pg_temp.confere('recusa', pg_temp.como(ic, format('SELECT public.revisao_decidir(%L, ''recusada'', ''é outra pessoa'')->>''status''', c4)), 'success');
  PERFORM pg_temp.confere('nada mudou', (SELECT contact_id::text FROM public.leads WHERE id = l4), ana::text);
  PERFORM pg_temp.confere('recusada não se desfaz', pg_temp.como(g, format('SELECT public.revisao_lead_desfazer(%L)', c4)), '55000');
  BEGIN
    UPDATE public.fila_revisao SET status = 'pendente', decidido_por = NULL, decidido_em = NULL, motivo = NULL WHERE id = c2;
    RAISE EXCEPTION 'reabriu caso sem desfazer a ligação' USING ERRCODE = 'P0099';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $prova$;
SELECT 'revisao_liga_o_lead: OK' AS result;
ROLLBACK;
