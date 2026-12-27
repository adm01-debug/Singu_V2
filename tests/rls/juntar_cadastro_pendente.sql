-- Juntar cadastro pendente ao contato que já existe (migration 20270101170000):
--   1. só o gestor, só pendente com conferido;  2. parecidos por e-mail, telefone e nome;
--   3. tudo passa, o principal do certo continua, e o lead vai ao vendedor da carteira;  4. o que não pode mudar fica anotado;
--   5. a volta devolve tudo;  6. sem vendedor, o lead continua na fila;  7. a permissão da junção não sobra para ninguém.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'juntar.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'juntar.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text, p_aal text DEFAULT 'aal2') RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true),
          set_config('request.jwt.claims', CASE WHEN p_uid IS NULL THEN '{"role":"service_role"}' ELSE jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', p_aal)::text END, true);
  IF p_uid IS NULL THEN SET LOCAL ROLE service_role; ELSE SET LOCAL ROLE authenticated; END IF;
  BEGIN EXECUTE p_sql INTO v; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;
CREATE FUNCTION pg_temp.chega(p_captado text, p_dados jsonb) RETURNS uuid LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_temp.como(NULL, format('SELECT public.eventos_receber(gen_random_uuid(), ''lead.captado'', ''site'', now(), %L, %L)', jsonb_build_object('lead_captado_id', p_captado), p_dados || '{"origem_sistema":"site","canal":"formulario"}'));
  RETURN (SELECT lead_id FROM public.lead_entradas WHERE lead_captado_id = p_captado);
END $$;
-- telefones, e-mails, conversas, tarefa e situação de um contato, numa linha
CREATE FUNCTION pg_temp.retrato(p_contato uuid) RETURNS text LANGUAGE sql AS $$
  SELECT concat_ws(' | ', (SELECT string_agg(t.numero_normalizado || CASE WHEN t.is_primary THEN '*' ELSE '' END, ',' ORDER BY t.numero_normalizado) FROM public.contact_phones t WHERE t.contact_id = c.id),
    (SELECT string_agg(split_part(m.email::text, '@', 1) || CASE WHEN m.is_primary THEN '*' ELSE '' END, ',' ORDER BY m.email::text) FROM public.contact_emails m WHERE m.contact_id = c.id),
    'conversas=' || (SELECT count(*) FROM public.interactions i WHERE i.contact_id = c.id), 'leads=' || (SELECT count(*) FROM public.leads l WHERE l.contact_id = c.id),
    'tarefa=' || coalesce((SELECT string_agg(k.status::text, ',') FROM public.tasks k WHERE k.contact_id = c.id), '-'), CASE WHEN c.deleted_at IS NULL THEN 'ativo' ELSE 'arquivado' END, 'fone=' || coalesce(c.phone, '-'))
    FROM public.contacts c WHERE c.id = p_contato $$;

DO $prova$
DECLARE
  g uuid := gen_random_uuid(); adm uuid := gen_random_uuid(); va uuid := gen_random_uuid(); co uuid; certo uuid; livre uuid; pend uuid; pend2 uuid;
  l uuid; l2 uuid; l3 uuid; r jsonb; v_fusao uuid; antes_p text; antes_c text; f public.contato_fusoes;
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@juntar.example.invalid' FROM unnest(ARRAY[g, adm, va]) u;
  INSERT INTO public.profiles(id, email, full_name, is_active) SELECT u, u || '@juntar.example.invalid', n, true FROM (VALUES (g, 'Gestor'), (adm, 'Admin'), (va, 'Vendedora')) t(u, n) ON CONFLICT (id) DO UPDATE SET is_active = true, full_name = EXCLUDED.full_name;
  INSERT INTO public.user_roles(user_id, role) VALUES (g, 'manager'), (adm, 'admin'), (va, 'salesperson') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor, is_active) VALUES (987690001, 'Vendedora', true, true);
  UPDATE public.profiles SET bitrix_user_id = 987690001 WHERE id = va;
  INSERT INTO public.companies(nome_crm, is_customer) VALUES ('Juntar Cliente', true) RETURNING id INTO co;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (co, 987690001) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (va, co, 'Ana', 'Juntar Lima') RETURNING id INTO certo;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (va, 'Bia', 'Sem Empresa') RETURNING id INTO livre;
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado, is_primary) VALUES (certo, '20990000001', '20990000001', true);
  INSERT INTO public.contact_emails(contact_id, email, is_primary) VALUES (certo, 'ana@juntar.example.invalid', true);

  -- a Ana escreve com outro e-mail e outro celular: entra como pendente, na fila
  l := pg_temp.chega('jun-1', '{"nome":"Ana Juntar Lima","email":"ana.casa@juntar.example.invalid","telefone":"20990000077"}');
  SELECT contact_id INTO pend FROM public.leads WHERE id = l;
  IF pend IS NULL OR pend = certo OR (SELECT na_fila_desde FROM public.lead_entradas WHERE lead_id = l) IS NULL THEN RAISE EXCEPTION 'a cena não montou'; END IF;
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (pend, '20990000001', '20990000001');  -- o mesmo número do certo: não pode ter dois
  INSERT INTO public.interactions(contact_id, user_id, type, title) VALUES (pend, adm, 'note', 'conversa da Ana');
  DELETE FROM public.tasks WHERE contact_id = pend;
  INSERT INTO public.tasks(user_id, contact_id, title, status) VALUES (adm, pend, 'Cadastro pendente: Ana', 'pending');
  antes_p := pg_temp.retrato(pend); antes_c := pg_temp.retrato(certo);

  -- 1. quem pode, e o que se junta
  PERFORM pg_temp.confere('vendedora junta', pg_temp.como(va, format('SELECT public.contato_juntar_pendente(%L, %L)', pend, certo)), '42501');
  PERFORM pg_temp.confere('vendedora vê parecidos', pg_temp.como(va, format('SELECT nome FROM public.contato_pendente_parecidos(%L)', pend)), '42501');
  PERFORM pg_temp.confere('administrador sem segundo fator', pg_temp.como(adm, format('SELECT public.contato_juntar_pendente(%L, %L)', pend, certo), 'aal1'), '42501');
  PERFORM pg_temp.confere('conferido como pendente', pg_temp.como(g, format('SELECT public.contato_juntar_pendente(%L, %L)', livre, certo)), '22023');
  PERFORM pg_temp.confere('com ele mesmo', pg_temp.como(g, format('SELECT public.contato_juntar_pendente(%L, %L)', pend, pend)), '22023');
  PERFORM pg_temp.confere('sem motivo', pg_temp.como(g, format('SELECT public.contato_juntar_pendente(%L, %L, '' '')', pend, certo)), '22023');
  l2 := pg_temp.chega('jun-2', '{"nome":"Caio","email":"caio@juntar.example.invalid"}');
  SELECT contact_id INTO pend2 FROM public.leads WHERE id = l2;
  PERFORM pg_temp.confere('dois pendentes', pg_temp.como(g, format('SELECT public.contato_juntar_pendente(%L, %L)', pend, pend2)), '22023');

  -- 2. parecidos: pelo telefone que os dois têm e pelo nome; só para pendente
  PERFORM pg_temp.confere('parecidos', pg_temp.como(g, format('SELECT string_agg(concat_ws(''/'', nome, empresa, vendedor, array_to_string(por, ''+'')), '';'') FROM public.contato_pendente_parecidos(%L)', pend)), 'Ana Juntar Lima/Juntar Cliente/Vendedora/nome+telefone');
  PERFORM pg_temp.confere('parecidos de conferido', pg_temp.como(g, format('SELECT count(*)::text FROM public.contato_pendente_parecidos(%L)', certo)), '0');

  INSERT INTO public.contacts(user_id, first_name) VALUES (adm, 'Caio');
  PERFORM pg_temp.confere('só o primeiro nome não basta', pg_temp.como(g, format('SELECT count(*)::text FROM public.contato_pendente_parecidos(%L)', pend2)), '0');
  INSERT INTO public.contacts(user_id, first_name, tags) VALUES (adm, 'Sem lead', ARRAY['cadastro_pendente']) RETURNING id INTO v_fusao;
  PERFORM pg_temp.confere('vendedora junta pendente sem lead', pg_temp.como(va, format('SELECT public.contato_juntar_pendente(%L, %L)', v_fusao, certo)), '42501');

  -- 3 e 4. junta
  r := pg_temp.como(g, format('SELECT public.contato_juntar_pendente(%L, %L, ''é a Ana'')', pend, certo))::jsonb;
  v_fusao := (r->>'fusao_id')::uuid;
  PERFORM pg_temp.confere('o certo depois', pg_temp.retrato(certo), '20990000001*,20990000077 | ana.casa,ana* | conversas=1 | leads=1 | tarefa=completed | ativo | fone=20990000001');
  PERFORM pg_temp.confere('o pendente depois', pg_temp.retrato(pend), '20990000001 | conversas=0 | leads=0 | tarefa=- | arquivado | fone=' || substring(pg_temp.retrato(pend) from 'fone=(.*)$'));
  IF (SELECT duplicate_of FROM public.contacts WHERE id = pend) IS DISTINCT FROM certo THEN RAISE EXCEPTION 'sem ligação para o certo'; END IF;
  SELECT * INTO f FROM public.contato_fusoes WHERE id = v_fusao;
  PERFORM pg_temp.confere('anotado o que ficou', f.nao_movidos->0->>'tabela' || '/' || (f.nao_movidos->0->>'motivo'), 'contact_phones/23505');
  PERFORM pg_temp.confere('quem fez', f.feita_por::text || f.motivo, g || 'é a Ana');
  IF (r->>'leads_entregues')::int <> 1 OR (SELECT owner_id FROM public.leads WHERE id = l) IS DISTINCT FROM va OR (SELECT na_fila_desde FROM public.lead_entradas WHERE lead_id = l) IS NOT NULL THEN
    RAISE EXCEPTION 'o lead não foi para a vendedora da carteira: %', r; END IF;
  PERFORM pg_temp.confere('sai da triagem', pg_temp.como(g, format('SELECT count(*)::text FROM public.get_triagem_cadastros(200) t WHERE t.contact_id = %L', pend)), '0');
  -- escreve de novo com o e-mail novo: já é a Ana
  l3 := pg_temp.chega('jun-3', '{"nome":"Ana","email":"ana.casa@juntar.example.invalid"}');
  PERFORM pg_temp.confere('reconhecida depois', (SELECT contact_id || '/' || owner_id FROM public.leads WHERE id = l3), certo || '/' || va);
  UPDATE public.leads SET contact_id = NULL WHERE id = l3;  -- fora da conta da volta

  -- 7. a permissão da junção acabou com ela
  PERFORM pg_temp.confere('a permissão da junção fechou', coalesce(current_setting('singu.juntando_contatos', true), ''), '');
  PERFORM pg_temp.confere('outro grava telefone do pendente', pg_temp.como(va, format('INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (%L, ''20990000088'', ''20990000088'') RETURNING id::text', pend)), '42501');
  PERFORM pg_temp.confere('servidor apaga a história', pg_temp.como(NULL, 'DELETE FROM public.contato_fusoes RETURNING id::text'), '42501');
  PERFORM pg_temp.confere('vendedora não lê', pg_temp.como(va, 'SELECT count(*)::text FROM public.contato_fusoes'), '0');
  PERFORM pg_temp.confere('gestor lê', pg_temp.como(g, 'SELECT count(*)::text FROM public.contato_fusoes'), '1');

  -- 5. a volta
  PERFORM pg_temp.confere('vendedora desfaz', pg_temp.como(va, format('SELECT public.contato_fusao_desfazer(%L)', v_fusao)), '42501');
  r := pg_temp.como(g, format('SELECT public.contato_fusao_desfazer(%L)', v_fusao))::jsonb;
  PERFORM pg_temp.confere('nada ficou para trás', r->>'nao_devolvidos', '[]');
  PERFORM pg_temp.confere('a permissão da volta fechou', coalesce(current_setting('singu.juntando_contatos', true), ''), '');
  PERFORM pg_temp.confere('o pendente voltou', pg_temp.retrato(pend), antes_p);
  PERFORM pg_temp.confere('o certo voltou', pg_temp.retrato(certo), antes_c);
  PERFORM pg_temp.confere('desfazer duas vezes', pg_temp.como(g, format('SELECT public.contato_fusao_desfazer(%L)', v_fusao)), '55000');
  -- e pode juntar de novo; o que alguém mudou de lugar no meio não é arrastado
  r := pg_temp.como(g, format('SELECT public.contato_juntar_pendente(%L, %L)', pend, certo))::jsonb;
  UPDATE public.interactions SET contact_id = livre WHERE title = 'conversa da Ana';
  r := pg_temp.como(g, format('SELECT public.contato_fusao_desfazer(%L)', r->>'fusao_id'))::jsonb;
  PERFORM pg_temp.confere('avisa o que não voltou', r->'nao_devolvidos'->0->>'tabela', 'interactions');

  -- 6. sem vendedor: continua na fila, agora com o contato certo
  r := pg_temp.como(g, format('SELECT public.contato_juntar_pendente(%L, %L)', pend2, livre))::jsonb;
  UPDATE public.contacts SET user_id = adm WHERE id = livre;
  PERFORM pg_temp.confere('do dono do contato', r->>'leads_entregues', '1');
  l2 := pg_temp.chega('jun-4', '{"nome":"Davi","email":"davi@juntar.example.invalid"}');
  r := pg_temp.como(g, format('SELECT public.contato_juntar_pendente((SELECT contact_id FROM public.leads WHERE id = %L), %L)', l2, livre))::jsonb;
  IF (r->>'leads_entregues')::int <> 0 OR (SELECT e.na_fila_desde IS NULL OR l0.contact_id <> livre FROM public.lead_entradas e JOIN public.leads l0 ON l0.id = e.lead_id WHERE l0.id = l2) THEN RAISE EXCEPTION 'sem vendedor devia ficar na fila: %', r; END IF;
END $prova$;
SELECT 'juntar_cadastro_pendente: OK' AS result;
ROLLBACK;
