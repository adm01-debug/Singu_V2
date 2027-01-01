-- Entrada de leads (migration 20261231220000). O servidor entrega pelo mesmo caminho da API (papel service_role,
-- eventos_receber) e as pessoas usam o papel authenticated com JWT:
--   1. contato que já tem vendedor fica com ele;        2. contato sem vendedor vai para a fila do gestor;
--   3. pessoa nova vira cadastro pendente, sem criar empresa;  4. o mesmo lead_captado_id não duplica nada;
--   5. dado repetido em dois cadastros, vendedor sem acesso e aviso sem telefone/e-mail não somem;
--      e nada do que se digita no formulário troca o dono de um cliente, prova identidade ou abre o contato de alguém;
--   6. quem vê, distribui e tria; 7. status, prazos, alerta no 10º dia e volta à fila no 15º.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'lead.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'lead.example.invalid'), updated_at = now();

-- 'fator' (aal2) vale para a sessão de quem a prova diz; o resto é aal1.
CREATE FUNCTION pg_temp.quem(p_uid uuid) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true),
         set_config('request.jwt.claims', CASE WHEN p_uid IS NULL THEN '{"role":"service_role"}'
           ELSE jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', coalesce(nullif(current_setting('prova.fator', true), ''), 'aal1'))::text END, true);
$$;
-- O aviso como o site manda; devolve o lead criado (nulo quando não criou).
CREATE FUNCTION pg_temp.chega(p_captado text, p_dados jsonb, p_evento uuid DEFAULT gen_random_uuid(), p_sistema text DEFAULT 'site')
RETURNS uuid LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_temp.quem(NULL);
  SET LOCAL ROLE service_role;
  PERFORM public.eventos_receber(p_evento, 'lead.captado', p_sistema, now(), jsonb_build_object('lead_captado_id', p_captado),
    jsonb_build_object('captado_em', '2026-12-27T13:00:00.000Z', 'origem_sistema', p_sistema, 'canal', 'formulario') || p_dados);
  RESET ROLE;
  RETURN (SELECT lead_id FROM public.lead_entradas WHERE origem_sistema = p_sistema AND lead_captado_id = p_captado);
END $$;
-- Executa como a pessoa e devolve o código do erro (nulo = passou).
CREATE FUNCTION pg_temp.tenta(p_uid uuid, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text;
BEGIN
  PERFORM pg_temp.quem(p_uid);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM pg_temp.quem(NULL);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.ve(p_uid uuid, p_tabela text, p_id uuid) RETURNS boolean LANGUAGE plpgsql AS $$
DECLARE v boolean;
BEGIN
  PERFORM pg_temp.quem(p_uid);
  SET LOCAL ROLE authenticated;
  EXECUTE format('SELECT EXISTS (SELECT 1 FROM public.%I WHERE %s = $1)', p_tabela, CASE p_tabela WHEN 'lead_entradas' THEN 'lead_id' ELSE 'id' END) INTO v USING p_id;
  RESET ROLE; PERFORM pg_temp.quem(NULL);
  RETURN v;
END $$;

CREATE FUNCTION pg_temp.contato_do(p_uid uuid, p_lead uuid) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v jsonb;
BEGIN
  PERFORM pg_temp.quem(p_uid);
  SET LOCAL ROLE authenticated;
  SELECT to_jsonb(x) INTO v FROM public.lead_contato(p_lead) x;
  RESET ROLE; PERFORM pg_temp.quem(NULL);
  RETURN v;
END $$;

DO $lead$
DECLARE
  g uuid := gen_random_uuid(); adm uuid := gen_random_uuid(); va uuid := gen_random_uuid(); vb uuid := gen_random_uuid();
  co_a uuid; co_livre uuid; co_sem_acesso uuid; ct_a uuid; ct_livre uuid; ct_dup uuid; ct_sem uuid; ct_vend uuid;
  l1 uuid; l2 uuid; l3 uuid; l5 uuid; l6 uuid; l7 uuid; l8 uuid; l9 uuid; l10 uuid; lb uuid; ct_fixo uuid;
  ev uuid := gen_random_uuid(); c3 uuid; erro text; n int; n2 int; r record; x jsonb; avisos int; padrao uuid;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data)
  SELECT u, u || '@lead.example.invalid', jsonb_build_object('first_name', 'Prova', 'last_name', nm)
    FROM (VALUES (g, 'Gestor'), (adm, 'Admin'), (va, 'Vendedor A'), (vb, 'Vendedor B')) t(u, nm);
  INSERT INTO public.profiles(id, email, full_name, is_active)
  SELECT u, u || '@lead.example.invalid', nm, true FROM (VALUES (g, 'Prova Gestor'), (adm, 'Prova Admin'), (va, 'Prova Vendedor A'), (vb, 'Prova Vendedor B')) t(u, nm)
  ON CONFLICT (id) DO UPDATE SET is_active = true, full_name = EXCLUDED.full_name;
  INSERT INTO public.user_roles(user_id, role) VALUES (g, 'manager'), (adm, 'admin'), (va, 'salesperson'), (vb, 'salesperson') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor) VALUES (987650001, 'Prova Vendedor A', true), (987650002, 'Prova Vendedor B', true), (987650003, 'Prova Sem Acesso', true);
  UPDATE public.profiles SET bitrix_user_id = 987650001 WHERE id = va;
  UPDATE public.profiles SET bitrix_user_id = 987650002 WHERE id = vb;
  SELECT p.id INTO padrao FROM public.profiles p WHERE p.is_active IS TRUE
     AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin') ORDER BY p.created_at ASC NULLS LAST LIMIT 1;

  INSERT INTO public.companies(nome_crm, user_id, is_customer) VALUES ('Prova Lead A', adm, true) RETURNING id INTO co_a;
  INSERT INTO public.companies(nome_crm, user_id, is_customer) VALUES ('Prova Lead Livre', adm, true) RETURNING id INTO co_livre;
  INSERT INTO public.companies(nome_crm, user_id, is_customer) VALUES ('Prova Lead Sem Acesso', adm, true) RETURNING id INTO co_sem_acesso;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (co_a, 987650001), (co_livre, NULL), (co_sem_acesso, 987650003)
  ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (adm, co_a, 'Ana', 'Lead') RETURNING id INTO ct_a;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (adm, co_livre, 'Bia', 'Lead') RETURNING id INTO ct_livre;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (adm, 'Caio', 'Lead') RETURNING id INTO ct_dup;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (adm, co_sem_acesso, 'Dora', 'Lead') RETURNING id INTO ct_sem;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (vb, 'Eva', 'Lead') RETURNING id INTO ct_vend;
  -- DDD 20 não existe: não colide com cadastro real quando a matriz roda em banco com dados
  INSERT INTO public.contact_emails(contact_id, email) VALUES (ct_a, 'ana@lead.example.invalid'), (ct_dup, 'caio@lead.example.invalid'), (ct_sem, 'dora@lead.example.invalid');
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (ct_a, '20991110001', '20991110001'), (ct_livre, '20991110002', '20991110002'), (ct_vend, '20991110005', '20991110005');

  -- 1. já tem vendedor: fica com ele, e o que a pessoa digitou não altera o cadastro
  l1 := pg_temp.chega('ped-1', '{"nome":"Ana Souza","empresa":"Nome Digitado","email":" ANA@lead.example.invalid ","telefone":"20991119999","cidade":"Curitiba","campanha":"/kits"}', ev);
  SELECT l.*, e.criterio, e.na_fila_desde, e.divergencias, e.achado_por, e.publicado_em, e.prazo_em INTO r
    FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.id = l1;
  IF r.owner_id IS DISTINCT FROM va OR r.contact_id <> ct_a OR r.company_id <> co_a OR r.criterio <> 'carteira' OR r.na_fila_desde IS NOT NULL
     OR r.achado_por <> 'email' OR r.divergencias <> ARRAY['telefone'] OR r.prazo_em IS NULL OR r.codigo IS NULL THEN
    RAISE EXCEPTION 'cliente com vendedor: %', to_jsonb(r);
  END IF;
  IF (SELECT count(*) FROM public.contact_phones WHERE contact_id = ct_a) <> 1 OR (SELECT last_name FROM public.contacts WHERE id = ct_a) <> 'Lead' THEN
    RAISE EXCEPTION 'o que foi digitado no site mudou o cadastro';
  END IF;
  IF (SELECT count(*) FROM public.notifications WHERE entity_id = l1 AND user_id = va) <> 1
     OR EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l1 AND user_id <> va) THEN RAISE EXCEPTION 'aviso do lead 1 errado'; END IF;
  -- sem o id do vendedor no DP o aviso espera; com o id, sai uma vez e leva os três ids
  IF r.publicado_em IS NOT NULL THEN RAISE EXCEPTION 'cliente com vendedor saiu como se não tivesse dono'; END IF;
  UPDATE public.users SET dp_colaborador_id = 'dp-prova-a' WHERE id = 987650001;
  PERFORM public.leads_verificar_prazos(); PERFORM public.leads_verificar_prazos();
  SELECT count(*), max(f.ids::text)::jsonb INTO n, x FROM public.evento_publicacao_falha f WHERE f.tipo = 'lead.criado' AND f.ids->>'singu_lead_id' = l1::text;
  IF n <> 1 OR x->>'dp_colaborador_id' <> 'dp-prova-a' OR x->>'lead_captado_id' <> 'ped-1' OR x->>'singu_contato_id' <> ct_a::text THEN RAISE EXCEPTION 'lead.criado do vendedor: % %', n, x; END IF;

  -- 2. sem vendedor: fila do gestor. O telefone chega sem o nono dígito e com o 55.
  l2 := pg_temp.chega('ped-2', '{"nome":"Bia Lead","telefone":"552091110002"}');
  SELECT l.*, e.criterio, e.na_fila_desde, e.motivo_fila, e.achado_por, e.publicado_em INTO r FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.id = l2;
  IF r.owner_id IS NOT NULL OR r.contact_id <> ct_livre OR r.motivo_fila <> 'sem_vendedor' OR r.na_fila_desde IS NULL OR r.achado_por <> 'telefone' THEN
    RAISE EXCEPTION 'contato sem vendedor: %', to_jsonb(r);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l2 AND user_id = g AND action_url = '/leads?fila=1') THEN RAISE EXCEPTION 'gestor não foi avisado'; END IF;
  SELECT f.ids, f.dados INTO r FROM public.evento_publicacao_falha f WHERE f.tipo = 'lead.criado' AND f.ids->>'singu_lead_id' = l2::text;
  IF r.ids->>'lead_captado_id' <> 'ped-2' OR r.ids ? 'dp_colaborador_id' OR r.dados->>'cliente_novo' <> 'true' OR r.dados->>'empresa_nome' <> 'Prova Lead Livre'
     OR r.dados - ARRAY['criado_em', 'origem_sistema', 'canal', 'cliente_novo', 'empresa_nome', 'campanha'] <> '{}' THEN RAISE EXCEPTION 'lead.criado da fila: % %', r.ids, r.dados; END IF;

  -- 3. pessoa nova: cadastro pendente com o que veio; empresa citada, nunca criada
  SELECT count(*) INTO n FROM public.companies;
  l3 := pg_temp.chega('ped-3', '{"nome":"Fábio  de Souza","empresa":"Padaria Nova","email":"fabio@lead.example.invalid","telefone":"20991110003"}');
  SELECT count(*) INTO n2 FROM public.companies;
  SELECT contact_id INTO c3 FROM public.leads WHERE id = l3;
  SELECT c.*, t.origem, t.empresa_citada INTO r FROM public.contacts c JOIN public.cadastro_triagem t ON t.contact_id = c.id WHERE c.id = c3;
  IF n <> n2 OR r.company_id IS NOT NULL OR r.first_name <> 'Fábio' OR r.last_name <> 'de Souza' OR NOT 'cadastro_pendente' = ANY (r.tags) OR r.user_id <> padrao
     OR r.origem <> 'site' OR r.empresa_citada <> 'Padaria Nova' OR r.email <> 'fabio@lead.example.invalid' OR r.phone <> '20991110003' THEN RAISE EXCEPTION 'pessoa nova: %', to_jsonb(r); END IF;
  -- o que falta aparece para o gestor
  PERFORM pg_temp.quem(g); SET LOCAL ROLE authenticated;
  SELECT pendencias INTO r FROM public.vw_leads_full WHERE id = l3;
  RESET ROLE; PERFORM pg_temp.quem(NULL);
  IF NOT r.pendencias @> ARRAY['empresa'] OR r.pendencias && ARRAY['nome', 'telefone', 'email'] THEN RAISE EXCEPTION 'pendências: %', r.pendencias; END IF;

  -- 4. repetição: o mesmo aviso, e outro aviso com o mesmo pedido
  SELECT (SELECT count(*) FROM public.leads) + (SELECT count(*) FROM public.contacts) + (SELECT count(*) FROM public.notifications) + (SELECT count(*) FROM public.evento_publicacao_falha WHERE tipo = 'lead.criado') INTO n;
  PERFORM pg_temp.chega('ped-1', '{"nome":"Ana Souza","email":"ana@lead.example.invalid"}', ev);
  PERFORM pg_temp.chega('ped-1', '{"nome":"Ana Souza","email":"ana@lead.example.invalid"}');
  PERFORM pg_temp.chega('ped-3', '{"nome":"Fábio","email":"fabio@lead.example.invalid"}');
  SELECT (SELECT count(*) FROM public.leads) + (SELECT count(*) FROM public.contacts) + (SELECT count(*) FROM public.notifications) + (SELECT count(*) FROM public.evento_publicacao_falha WHERE tipo = 'lead.criado') INTO n2;
  IF n <> n2 THEN RAISE EXCEPTION 'repetição duplicou: % -> %', n, n2; END IF;
  IF EXISTS (SELECT 1 FROM public.evento_inbox WHERE tipo = 'lead.captado' AND processado_em IS NULL) THEN RAISE EXCEPTION 'repetição ficou pendente'; END IF;
  -- a mesma pessoa em outro pedido: outro lead, mesmo contato
  l8 := pg_temp.chega('ped-8', '{"nome":"Fábio de Souza","email":"fabio@lead.example.invalid"}');
  IF (SELECT contact_id FROM public.leads WHERE id = l8) <> c3 THEN RAISE EXCEPTION 'segundo pedido abriu outro cadastro'; END IF;

  -- 5a. e-mail de um cadastro e celular de outro: uma pessoa decide
  l5 := pg_temp.chega('ped-5', '{"nome":"Caio Lead","email":"caio@lead.example.invalid","telefone":"20991110002"}');
  SELECT l.contact_id, e.motivo_fila, c.notes INTO r FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id JOIN public.contacts c ON c.id = l.contact_id WHERE l.id = l5;
  IF r.contact_id IN (ct_dup, ct_livre) OR r.motivo_fila <> 'cadastro_repetido' OR r.notes NOT LIKE '%decidir com qual juntar%' THEN RAISE EXCEPTION 'cadastro repetido: %', to_jsonb(r); END IF;
  -- dois cadastros da mesma pessoa, os dois do vendedor A: é dele, com o cadastro novo para ele decidir
  INSERT INTO public.contacts(user_id, company_id, first_name) VALUES (adm, co_a, 'Gil') RETURNING id INTO lb;
  INSERT INTO public.contact_emails(contact_id, email) VALUES (lb, 'gil@lead.example.invalid');
  INSERT INTO public.contacts(user_id, first_name) VALUES (va, 'Gil') RETURNING id INTO lb;
  INSERT INTO public.contact_emails(contact_id, email) VALUES (lb, 'gil@lead.example.invalid');
  lb := pg_temp.chega('ped-10', '{"nome":"Gil","email":"gil@lead.example.invalid"}');
  SELECT l.owner_id, e.motivo_fila, c.user_id, c.notes INTO r FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id JOIN public.contacts c ON c.id = l.contact_id WHERE l.id = lb;
  IF r.owner_id IS DISTINCT FROM va OR r.motivo_fila IS NOT NULL OR r.user_id <> va OR r.notes NOT LIKE '%decidir com qual juntar%' THEN RAISE EXCEPTION 'cadastros repetidos do mesmo vendedor: %', to_jsonb(r); END IF;
  -- 5b. o vendedor da carteira não tem acesso ao sistema: fila, com o nome dele
  l6 := pg_temp.chega('ped-6', '{"nome":"Dora Lead","email":"dora@lead.example.invalid"}');
  SELECT l.owner_id, e.motivo_fila, e.vendedor_nome INTO r FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.id = l6;
  IF r.owner_id IS NOT NULL OR r.motivo_fila <> 'vendedor_sem_acesso' OR r.vendedor_nome <> 'Prova Sem Acesso' THEN RAISE EXCEPTION 'vendedor sem acesso: %', to_jsonb(r); END IF;
  -- 5c. contato sem empresa que é de um vendedor
  l7 := pg_temp.chega('ped-7', '{"nome":"Eva Lead","telefone":"20991110005"}');
  IF (SELECT owner_id FROM public.leads WHERE id = l7) IS DISTINCT FROM vb THEN RAISE EXCEPTION 'contato do vendedor B não ficou com ele'; END IF;
  -- 5d. sem nada que identifique: não vira lead, fica pendente com o motivo e volta a tentar
  lb := pg_temp.chega('ped-9', '{"nome":"Sem Contato","empresa":"X"}');
  IF lb IS NOT NULL OR NOT EXISTS (SELECT 1 FROM public.evento_inbox i JOIN public.evento_inbox_erros x2 USING (evento_id)
          WHERE i.ids->>'lead_captado_id' = 'ped-9' AND i.processado_em IS NULL AND x2.erro = 'SEM_TELEFONE_EMAIL_OU_CNPJ' AND x2.resolvido_em IS NULL) THEN
    RAISE EXCEPTION 'aviso sem identificação sumiu';
  END IF;
  UPDATE public.evento_inbox SET dados = dados || '{"email":"zeca@lead.example.invalid"}' WHERE ids->>'lead_captado_id' = 'ped-9';
  PERFORM public.fn_evento_inbox_reprocessar(500);
  IF NOT EXISTS (SELECT 1 FROM public.lead_entradas WHERE lead_captado_id = 'ped-9') THEN RAISE EXCEPTION 'reprocessamento não aplicou o lead'; END IF;

  -- 5e. CNPJ digitado não troca a empresa nem o vendedor de quem já é cliente; o gestor é avisado
  UPDATE public.companies SET cnpj = '11444777000161' WHERE id = co_livre;
  UPDATE public.companies SET cnpj = '45723174000110' WHERE id = co_a;
  lb := pg_temp.chega('atq-1', '{"nome":"Ana Lead","email":"ana@lead.example.invalid","cnpj":"11.444.777/0001-61"}');
  SELECT l.owner_id, l.company_id, e.divergencias INTO r FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.id = lb;
  IF r.owner_id IS DISTINCT FROM va OR r.company_id <> co_a OR r.divergencias <> ARRAY['cnpj'] OR NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = lb AND user_id = g AND title = 'CNPJ diferente do cadastro') THEN RAISE EXCEPTION 'CNPJ digitado mexeu no cliente: %', to_jsonb(r); END IF;
  -- pessoa nova com o CNPJ de um cliente: vai para quem atende a empresa
  lb := pg_temp.chega('atq-2', '{"nome":"Nova","email":"nova@lead.example.invalid","cnpj":"45723174000110"}');
  IF (SELECT owner_id FROM public.leads WHERE id = lb) IS DISTINCT FROM va THEN RAISE EXCEPTION 'CNPJ de cliente em pessoa nova'; END IF;
  -- 5f. formulário falso (e-mail de um, celular do cliente do vendedor B): não vai para B, não prova nada depois e não abre cadastro a cada envio
  lb := pg_temp.chega('atq-3', '{"nome":"Caio Lead","email":"caio@lead.example.invalid","telefone":"20991110005"}');
  SELECT l.owner_id, l.contact_id, e.motivo_fila INTO r FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.id = lb;
  SELECT count(*) INTO n FROM public.contacts;
  l9 := pg_temp.chega('atq-4', '{"nome":"Caio Lead","email":"caio@lead.example.invalid","telefone":"20991110005"}');
  l10 := pg_temp.chega('atq-5', '{"nome":"Caio Lead","email":"caio@lead.example.invalid"}');
  IF r.owner_id IS NOT NULL OR r.motivo_fila <> 'cadastro_repetido' OR (SELECT contact_id FROM public.leads WHERE id = l9) <> r.contact_id OR (SELECT contact_id FROM public.leads WHERE id = l10) <> ct_dup
     OR (SELECT count(*) FROM public.contacts) <> n THEN RAISE EXCEPTION 'cadastro pendente valeu como prova, ou se multiplicou'; END IF;
  -- 5g. telefone fixo é da empresa: João pelo fixo da Maria é João, ligado à empresa, e o segundo pedido dele não abre outro cadastro
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (adm, co_livre, 'Maria', 'Fixo') RETURNING id INTO ct_fixo;
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (ct_fixo, '2033330003', '2033330003');
  lb := pg_temp.chega('atq-6', '{"nome":"João","telefone":"2033330003"}');
  l9 := pg_temp.chega('atq-7', '{"nome":"João","telefone":"2033330003"}');
  l10 := pg_temp.chega('atq-8', '{"nome":"Pedro","telefone":"2033330003"}');
  SELECT l.contact_id, l.company_id, c.first_name INTO r FROM public.leads l JOIN public.contacts c ON c.id = l.contact_id WHERE l.id = lb;
  IF r.contact_id = ct_fixo OR r.first_name <> 'João' OR r.company_id IS DISTINCT FROM co_livre OR (SELECT contact_id FROM public.leads WHERE id = l9) <> r.contact_id
     OR (SELECT contact_id FROM public.leads WHERE id = l10) = r.contact_id THEN RAISE EXCEPTION 'telefone fixo identificou pessoa: %', to_jsonb(r); END IF;
  -- 5h. nome comprido não para o aviso
  lb := pg_temp.chega('atq-9', jsonb_build_object('nome', repeat('A', 150) || ' Silva', 'email', 'longo@lead.example.invalid'));
  IF lb IS NULL OR (SELECT length(btrim(concat_ws(' ', c.first_name, c.last_name))) > 100 FROM public.leads l JOIN public.contacts c ON c.id = l.contact_id WHERE l.id = lb) OR (SELECT length(contato_nome) FROM public.leads WHERE id = lb) <> 156 THEN RAISE EXCEPTION 'nome comprido'; END IF;
  -- 5i. o contato entrou na carteira do vendedor A antes da entrega: não vai para B
  lb := pg_temp.chega('atq-10', '{"nome":"Zu","email":"zu@lead.example.invalid"}');
  UPDATE public.contacts SET company_id = co_a, tags = '{}' WHERE id = (SELECT contact_id FROM public.leads WHERE id = lb);
  IF pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', lb, vb)) IS DISTINCT FROM '22023' OR pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', lb, va)) IS NOT NULL THEN RAISE EXCEPTION 'entrega ignorou a carteira de agora'; END IF;

  -- 5j. não quer mensagem: cadastro novo vale na hora; contato que já existia espera uma pessoa confirmar
  lb := pg_temp.chega('atq-11', '{"nome":"Nova Recusa","email":"recusa@lead.example.invalid","aceita_contato":false}');
  l9 := pg_temp.chega('atq-12', '{"nome":"Ana Lead","email":"ana@lead.example.invalid","aceita_contato":false}');
  -- atq-12 tem o e-mail de ct_a (cadastro que j? existia): o pedido cai na ficha dele como "a_confirmar" e n?o decide
  -- pelo telefone/e-mail da ficha certa at? algu?m confirmar. atq-11 ? cadastro novo e vale na hora ("valendo").
  IF public.fn_contato_nao_contatar((SELECT contact_id FROM public.leads WHERE id = lb)) IS NOT TRUE
     OR (SELECT situacao FROM public.contato_nao_contatar WHERE referencia = 'atq-11' LIMIT 1) IS DISTINCT FROM 'valendo'
     OR (SELECT situacao FROM public.contato_nao_contatar WHERE referencia = 'atq-12' LIMIT 1) IS DISTINCT FROM 'a_confirmar'
     OR (SELECT contact_id FROM public.leads WHERE id = l9) IS DISTINCT FROM ct_a
     OR public.fn_contato_nao_contatar((SELECT contact_id FROM public.leads WHERE id = l9)) IS NOT TRUE THEN RAISE EXCEPTION 'n?o contatar valeu no contato errado'; END IF;
  -- de fora não decide (nada muda); quem atende o cliente confirma, com autor e data, e só a situação muda
  PERFORM pg_temp.tenta(vb, 'UPDATE public.contato_nao_contatar SET situacao = ''valendo'' WHERE referencia = ''atq-12''');
  IF public.fn_contato_nao_contatar((SELECT contact_id FROM public.leads WHERE id = l9)) IS NOT TRUE THEN RAISE EXCEPTION 'vendedor de fora confirmou'; END IF;
  erro := pg_temp.tenta(va, 'UPDATE public.contato_nao_contatar SET situacao = ''valendo'' WHERE referencia = ''atq-12''');
  IF erro IS NOT NULL OR NOT public.fn_contato_nao_contatar(ct_a)
     OR NOT EXISTS (SELECT 1 FROM public.contato_nao_contatar WHERE referencia = 'atq-12' AND decidido_por = va AND decidido_em IS NOT NULL)
     OR pg_temp.tenta(va, 'UPDATE public.contato_nao_contatar SET contact_id = contact_id WHERE referencia = ''atq-12''') IS DISTINCT FROM '42501'
     OR pg_temp.tenta(va, 'DELETE FROM public.contato_nao_contatar') IS DISTINCT FROM '42501' THEN RAISE EXCEPTION 'confirmação de não contatar'; END IF;

  -- 6. quem vê
  IF NOT pg_temp.ve(va, 'leads', l1) OR NOT pg_temp.ve(va, 'contacts', ct_a) OR pg_temp.ve(vb, 'leads', l1) OR pg_temp.ve(va, 'leads', l2) OR pg_temp.ve(vb, 'lead_entradas', l2)
     OR NOT pg_temp.ve(g, 'leads', l1) OR NOT pg_temp.ve(g, 'leads', l2) OR NOT pg_temp.ve(g, 'lead_entradas', l2) OR pg_temp.ve(adm, 'leads', l2) THEN RAISE EXCEPTION 'visibilidade dos leads errada'; END IF;
  -- quem distribui: só o gestor (ou o administrador com segundo fator), só da fila e só para vendedor
  IF pg_temp.tenta(va, format('SELECT public.lead_distribuir(%L, %L)', l2, va)) IS DISTINCT FROM '42501'
     OR pg_temp.tenta(va, format('SELECT public.lead_triar(%L, %L)', l2, 'fornecedor')) IS DISTINCT FROM '42501'
     OR pg_temp.tenta(va, 'SELECT * FROM public.lead_vendedores()') IS DISTINCT FROM '42501'
     OR pg_temp.tenta(adm, format('SELECT public.lead_distribuir(%L, %L)', l2, vb)) IS DISTINCT FROM '42501'
     OR pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', l1, vb)) IS DISTINCT FROM '22023'
     OR pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', l2, g)) IS DISTINCT FROM '22023' THEN RAISE EXCEPTION 'distribuição aberta a quem não pode'; END IF;
  -- nem o servidor apaga a entrada do lead ou o pedido de não contatar
  IF EXISTS (SELECT 1 FROM unnest(ARRAY['lead_entradas', 'contato_nao_contatar']) t, unnest(ARRAY['DELETE', 'TRUNCATE']) p WHERE has_table_privilege('service_role', 'public.' || t, p)) THEN RAISE EXCEPTION 'o servidor pode apagar'; END IF;
  -- papel de vendedor sem ficha da equipe ligada, ativa e de vendedor não recebe lead: nem do gestor, nem pelo contato, nem pela carteira
  FOREACH erro IN ARRAY ARRAY['UPDATE public.users SET is_active = false WHERE id = 987650002', 'UPDATE public.users SET is_vendedor = false, is_active = true WHERE id = 987650002',
      format('UPDATE public.profiles SET bitrix_user_id = NULL WHERE id = %L', vb)] LOOP
    EXECUTE erro;
    SELECT * INTO r FROM public.fn_lead_vendedor(ct_vend, NULL);
    IF r.motivo IS DISTINCT FROM 'sem_vendedor' OR pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', l2, vb)) IS DISTINCT FROM '22023' THEN RAISE EXCEPTION 'recebeu lead sem ficha de vendedor: %', erro; END IF;
    UPDATE public.users SET is_active = true, is_vendedor = true WHERE id = 987650002;
  END LOOP;
  UPDATE public.profiles SET bitrix_user_id = 987650002 WHERE id = vb;
  UPDATE public.users SET is_active = false WHERE id = 987650001;
  SELECT * INTO r FROM public.fn_lead_vendedor(ct_a, co_a);
  IF r.vendedor IS NOT NULL OR r.motivo IS DISTINCT FROM 'vendedor_sem_acesso' THEN RAISE EXCEPTION 'vendedor da carteira com ficha desativada recebeu lead: %', r; END IF;
  UPDATE public.users SET is_active = true WHERE id = 987650001;
  -- o vendedor não passa adiante, não apaga e ninguém escreve a fila nem chama o tratador pela API
  IF pg_temp.tenta(va, format('UPDATE public.leads SET created_by_id = %L, owner_id = %L WHERE id = %L', va, vb, l1)) IS DISTINCT FROM '42501'
     OR pg_temp.tenta(va, format('DELETE FROM public.leads WHERE id = %L', l1)) IS DISTINCT FROM '23503'
     OR pg_temp.tenta(va, format('UPDATE public.leads SET deleted_at = now() WHERE id = %L', l1)) IS DISTINCT FROM '42501'
     OR pg_temp.tenta(g, format('UPDATE public.lead_entradas SET prazo_em = NULL WHERE lead_id = %L', l2)) IS DISTINCT FROM '42501'
     OR pg_temp.tenta(adm, 'SELECT public.leads_verificar_prazos()') IS DISTINCT FROM '42501'
     OR pg_temp.tenta(adm, 'SELECT public.eventos_receber(gen_random_uuid(), ''lead.captado'', ''site'', now(), ''{}'', ''{}'')') IS DISTINCT FROM '42501'
     OR has_table_privilege('anon', 'public.lead_entradas', 'SELECT') OR has_function_privilege('anon', 'public.lead_distribuir(uuid, uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'escrita indevida aceita';
  END IF;
  -- contato que já existia: quem recebe vê só o comercial, por lead_contato, e a linha do contato segue fechada. O pendente vai junto.
  UPDATE public.contacts SET cpf = '11122233344', personal_notes = 'anotação pessoal', role_title = 'Compradora' WHERE id = ct_livre;
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (ct_livre, '2033330009', '2033330009');
  UPDATE public.contact_phones SET is_primary = true WHERE contact_id = ct_livre AND numero_normalizado = '20991110002';
  INSERT INTO public.contact_emails(contact_id, email) VALUES (ct_livre, 'prova.bia.lead@gmail.com');
  erro := pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', l2, vb));
  PERFORM set_config('prova.fator', 'aal2', true);
  IF erro IS NOT NULL OR NOT pg_temp.ve(adm, 'leads', l2) OR pg_temp.tenta(adm, format('SELECT public.lead_distribuir(%L, %L)', l3, vb)) IS NOT NULL THEN RAISE EXCEPTION 'gestor ou administrador com segundo fator não distribuiu: %', erro; END IF;
  PERFORM set_config('prova.fator', '', true);
  IF NOT pg_temp.ve(vb, 'leads', l2) OR pg_temp.ve(vb, 'contacts', ct_livre) OR NOT pg_temp.ve(vb, 'contacts', c3)
     OR (SELECT user_id FROM public.contacts WHERE id = ct_livre) <> adm OR (SELECT user_id FROM public.contacts WHERE id = c3) <> vb
     OR NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l2 AND user_id = vb)
     OR NOT EXISTS (SELECT 1 FROM public.lead_entradas WHERE lead_id = l2 AND criterio = 'gestor' AND distribuido_por = g AND na_fila_desde IS NULL AND triagem = 'cliente') THEN
    RAISE EXCEPTION 'lead distribuído não chegou ao vendedor';
  END IF;
  IF pg_temp.contato_do(vb, l2) IS DISTINCT FROM '{"nome": "Bia Lead", "cargo": "Compradora", "email": null, "empresa": "Prova Lead Livre", "telefone": "2033330009"}'::jsonb
     OR pg_temp.contato_do(va, l2) IS NOT NULL THEN RAISE EXCEPTION 'porta do contato: %', pg_temp.contato_do(vb, l2); END IF;
  IF pg_temp.tenta(vb, format('INSERT INTO public.suggested_rapport_intel(user_id, contact_id) VALUES (%L, %L)', vb, ct_livre)) IS NULL THEN RAISE EXCEPTION 'quem recebeu o lead mexeu na sugestão de rapport'; END IF;
  -- trocar o contato do lead não serve de atalho para ler contato de outra carteira; para contato próprio, pode
  IF pg_temp.tenta(vb, format('UPDATE public.leads SET contact_id = %L WHERE id = %L', ct_a, l2)) IS DISTINCT FROM '42501' OR pg_temp.contato_do(vb, l2)->>'nome' <> 'Bia Lead'
     OR pg_temp.tenta(vb, format('UPDATE public.leads SET contact_id = %L WHERE id = %L', ct_vend, l2)) IS NOT NULL THEN RAISE EXCEPTION 'troca de contato do lead'; END IF;
  UPDATE public.leads SET contact_id = ct_livre WHERE id = l2;
  IF pg_temp.contato_do(vb, l2)->>'nome' <> 'Bia Lead' THEN RAISE EXCEPTION 'contato do lead não voltou'; END IF;
  -- lead antigo, sem entrada, não abre o contato para quem é dono do lead
  INSERT INTO public.leads(pipeline_id, stage_id, owner_id, contact_id) SELECT pipeline_id, stage_id, va, ct_dup FROM public.leads WHERE id = l1 RETURNING id INTO lb;
  IF pg_temp.ve(va, 'contacts', ct_dup) THEN RAISE EXCEPTION 'lead antigo abriu contato de outra carteira'; END IF;
  -- triagem: fornecedor sai da fila com registro, volta se foi engano; sem qualidade guarda o motivo
  erro := pg_temp.tenta(g, format('SELECT public.lead_triar(%L, %L)', l5, 'fornecedor'));
  IF erro IS NOT NULL OR NOT EXISTS (SELECT 1 FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id JOIN public.cadastro_triagem t ON t.contact_id = l.contact_id
          WHERE l.id = l5 AND l.status = 'desqualificado' AND e.na_fila_desde IS NULL AND t.papel = 'fornecedor' AND t.status = 'sugerido') THEN RAISE EXCEPTION 'triagem de fornecedor'; END IF;
  erro := pg_temp.tenta(g, format('SELECT public.lead_triar(%L, %L)', l5, 'cliente'));
  IF erro IS NOT NULL OR NOT EXISTS (SELECT 1 FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.id = l5 AND l.status = 'novo' AND e.na_fila_desde IS NOT NULL) THEN RAISE EXCEPTION 'engano na triagem não volta'; END IF;
  IF pg_temp.tenta(g, format('SELECT public.lead_triar(%L, %L)', l5, 'sem_qualidade')) IS DISTINCT FROM '22023' THEN RAISE EXCEPTION 'descartou sem motivo'; END IF;
  erro := pg_temp.tenta(g, format('SELECT public.lead_triar(%L, %L, %L)', l5, 'sem_qualidade', 'propaganda'));
  IF erro IS NOT NULL OR (SELECT motivo_desqualificacao FROM public.leads WHERE id = l5) <> 'Cliente potencial sem qualidade: propaganda' THEN RAISE EXCEPTION 'sem qualidade sem registro'; END IF;

  -- 7. o vendedor muda o status e a etapa (o histórico grava) e cumpre o prazo do primeiro contato
  erro := pg_temp.tenta(vb, format('UPDATE public.leads SET status = ''contatado'', stage_id = (SELECT id FROM public.pipeline_stages s WHERE s.pipeline_id = leads.pipeline_id AND NOT s.is_initial ORDER BY ordem LIMIT 1) WHERE id = %L', l2));
  IF erro IS NOT NULL OR (SELECT count(*) FROM public.lead_history WHERE lead_id = l2 AND campo IN ('status', 'stage_id') AND changed_by = vb) <> 2
     OR (SELECT data_primeiro_contato FROM public.leads WHERE id = l2) IS NULL OR (SELECT prazo_em FROM public.lead_entradas WHERE lead_id = l2) IS NOT NULL THEN RAISE EXCEPTION 'mudança de status e etapa'; END IF;
  -- 1 hora útil estourada: um aviso ao gestor, uma vez
  UPDATE public.lead_entradas SET prazo_em = now() - interval '1 minute' WHERE lead_id IN (l3, l6);
  PERFORM public.leads_verificar_prazos(); PERFORM public.leads_verificar_prazos();
  SELECT count(*) INTO avisos FROM public.notifications WHERE entity_id IN (l3, l6) AND user_id = g AND title IN ('Lead sem primeiro contato', 'Lead esperando distribuição');
  IF avisos <> 2 THEN RAISE EXCEPTION 'aviso de prazo: %', avisos; END IF;
  -- quem ligou cumpriu o primeiro contato, sem mexer no status; mensagem do cliente não cumpre
  l9 := pg_temp.chega('ped-20', '{"nome":"Hugo","email":"hugo@lead.example.invalid"}');
  l10 := pg_temp.chega('ped-21', '{"nome":"Iris","email":"iris@lead.example.invalid"}');
  PERFORM pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', l9, vb)), pg_temp.tenta(g, format('SELECT public.lead_distribuir(%L, %L)', l10, vb));
  UPDATE public.lead_entradas SET distribuido_em = now() - interval '3 hours', prazo_em = now() - interval '1 hour' WHERE lead_id IN (l9, l10);
  INSERT INTO public.interactions(contact_id, type, title, channel, direction, data_interacao)
  SELECT contact_id, CASE id WHEN l9 THEN 'call' ELSE 'whatsapp' END, 'Prova prazo', 'x', 'inbound', now() - interval '2 hours' FROM public.leads WHERE id IN (l9, l10);
  PERFORM public.leads_verificar_prazos();
  IF (SELECT prazo_em FROM public.lead_entradas WHERE lead_id = l9) IS NOT NULL OR (SELECT data_primeiro_contato FROM public.leads WHERE id = l9) IS NULL
     OR EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l9 AND title = 'Lead sem primeiro contato')
     OR NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l10 AND title = 'Lead sem primeiro contato') THEN RAISE EXCEPTION 'primeiro contato por ligação ou por mensagem do cliente'; END IF;
  -- parado 25 dias com o cliente escrevendo ontem, depois de um alerta antigo: agiu e parou de novo, então alerta outra vez
  UPDATE public.lead_entradas SET distribuido_em = now() - interval '40 days', ultima_acao_em = now() - interval '25 days', alerta_parado_em = now() - interval '26 days', criterio = 'carteira' WHERE lead_id = l10;
  UPDATE public.interactions SET data_interacao = now() - interval '1 day' WHERE contact_id = (SELECT contact_id FROM public.leads WHERE id = l10) AND title = 'Prova prazo';
  PERFORM public.leads_verificar_prazos(); PERFORM public.leads_verificar_prazos();
  IF (SELECT count(*) FROM public.notifications WHERE entity_id = l10 AND user_id = g AND title = 'Lead parado há 10 dias') <> 1 THEN RAISE EXCEPTION 'alerta em novo silêncio'; END IF;

  -- 10º dia: alerta uma vez; interação recente zera a conta; 15º: volta à fila e o contato deixa de abrir
  UPDATE public.lead_entradas SET distribuido_em = now() - interval '11 days', ultima_acao_em = NULL WHERE lead_id IN (l2, l3);
  INSERT INTO public.interactions(contact_id, type, title, channel, direction, data_interacao) VALUES (c3, 'note', 'Prova lead', 'note', 'outbound', now() - interval '1 day');
  PERFORM public.leads_verificar_prazos(); PERFORM public.leads_verificar_prazos();
  IF (SELECT count(*) FROM public.notifications WHERE entity_id = l2 AND title = 'Lead parado há 10 dias') <> 2
     OR EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l3 AND title = 'Lead parado há 10 dias') THEN RAISE EXCEPTION 'alerta do 10º dia'; END IF;
  UPDATE public.lead_entradas SET distribuido_em = now() - interval '16 days', ultima_acao_em = NULL WHERE lead_id IN (l1, l2, l3);
  UPDATE public.interactions SET data_interacao = now() - interval '16 days' WHERE contact_id = c3 AND title = 'Prova lead';
  PERFORM public.leads_verificar_prazos();
  IF (SELECT count(*) FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.id IN (l2, l3) AND l.owner_id IS NULL AND e.motivo_fila = 'parado_15_dias' AND e.na_fila_desde IS NOT NULL) <> 2
     OR pg_temp.ve(vb, 'leads', l2) OR pg_temp.contato_do(vb, l2) IS NOT NULL OR (SELECT user_id FROM public.contacts WHERE id = c3) <> padrao THEN RAISE EXCEPTION 'lead parado não voltou para a fila'; END IF;
  IF (SELECT owner_id FROM public.leads WHERE id = l1) IS DISTINCT FROM va OR NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l1 AND user_id = g) THEN
    RAISE EXCEPTION 'cliente da carteira perdeu o vendedor por prazo';
  END IF;

  -- hora útil: sexta 17h30 -> segunda 8h30; sábado -> segunda 9h; antes de abrir -> 9h
  IF public.fn_prazo_horas_uteis('2027-01-08 17:30-03', 1) <> '2027-01-11 08:30-03'::timestamptz
     OR public.fn_prazo_horas_uteis('2027-01-09 10:00-03', 1) <> '2027-01-11 09:00-03'::timestamptz
     OR public.fn_prazo_horas_uteis('2027-01-11 06:00-03', 1) <> '2027-01-11 09:00-03'::timestamptz THEN RAISE EXCEPTION 'hora útil errada'; END IF;
END $lead$;
SELECT 'entrada_de_leads: OK' AS result;
ROLLBACK;
