-- Ciclo do lead com o Champions (migration 20261231230000). Os avisos que o Champions usa para abrir, fechar e reabrir
-- "Distribuir lead" e "Primeiro contato", e o repasse do SDR ao closer que chega de lá:
--   1. entrou na fila -> entregue: a mesma volta abre e fecha;  2. voltou à fila: volta nova, com a entrega desfeita;
--   3. descartado e reaberto por engano: outra volta;           4. troca direta de vendedor também passa pela fila;
--   5. vendedor sem id do DP: a tarefa fecha na hora e lead.atribuido espera, sem sumir;
--   6. repasse aceito, repetido, recusado (não é o dono, é da carteira) e com pessoa sem cadastro.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'ciclo.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'ciclo.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.quem(p_uid uuid) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true),
         set_config('request.jwt.claims', CASE WHEN p_uid IS NULL THEN '{"role":"service_role"}'
           ELSE jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', 'aal1')::text END, true);
$$;
CREATE FUNCTION pg_temp.recebe(p_tipo text, p_ids jsonb, p_dados jsonb) RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v uuid := gen_random_uuid();
BEGIN
  PERFORM pg_temp.quem(NULL);
  SET LOCAL ROLE service_role;
  PERFORM public.eventos_receber(v, p_tipo, 'prova', now(), p_ids, p_dados);
  RESET ROLE;
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.lead(p_captado text, p_email text) RETURNS uuid LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_temp.recebe('lead.captado', jsonb_build_object('lead_captado_id', p_captado),
    jsonb_build_object('captado_em', '2026-12-27T13:00:00Z', 'origem_sistema', 'site', 'canal', 'formulario', 'nome', 'Prova Ciclo', 'empresa', 'Loja Ciclo', 'email', p_email));
  RETURN (SELECT lead_id FROM public.lead_entradas WHERE lead_captado_id = p_captado);
END $$;
CREATE FUNCTION pg_temp.repassa(p_lead uuid, p_repasse text, p_de text, p_para text) RETURNS uuid LANGUAGE sql AS $$
  SELECT pg_temp.recebe('lead.repassado', jsonb_build_object('singu_lead_id', p_lead, 'dp_colaborador_anterior_id', p_de, 'dp_colaborador_id', p_para),
    jsonb_build_object('repasse_id', p_repasse, 'repassado_em', '2026-12-27T14:00:00Z'))
$$;
CREATE FUNCTION pg_temp.gestor(p_uid uuid, p_sql text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_temp.quem(p_uid);
  SET LOCAL ROLE authenticated;
  EXECUTE p_sql;
  RESET ROLE; PERFORM pg_temp.quem(NULL);
END $$;
-- Os avisos de um lead, em ordem: "na_fila:0:sem_vendedor", "atribuido:coordenador:<dp>"...
CREATE FUNCTION pg_temp.avisos(p_lead uuid) RETURNS text[] LANGUAGE sql AS $$
  SELECT coalesce(array_agg(CASE f.tipo WHEN 'lead.atribuido'
           THEN concat_ws(':', 'atribuido', f.dados->>'criterio', f.ids->>'dp_colaborador_id', 'aceito=' || (f.dados->>'repasse_aceito'))
           ELSE concat_ws(':', f.dados->>'situacao', f.dados->>'volta', f.dados->>'motivo') END ORDER BY f.id), '{}')
    FROM public.evento_publicacao_falha f
   WHERE f.tipo IN ('lead.fila.alterada', 'lead.atribuido') AND f.ids->>'singu_lead_id' = p_lead::text
$$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_lead uuid, p_esperado text[]) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF pg_temp.avisos(p_lead) IS DISTINCT FROM p_esperado THEN
    RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, pg_temp.avisos(p_lead);
  END IF;
END $$;

DO $ciclo$
DECLARE
  g uuid := gen_random_uuid(); s uuid := gen_random_uuid(); c1 uuid := gen_random_uuid(); c2 uuid := gen_random_uuid(); x uuid := gen_random_uuid();
  co uuid; ct uuid; ct_sdr uuid; l uuid; l2 uuid; l3 uuid; l4 uuid; ev uuid; r record; f1 record; n int;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data)
  SELECT u, u || '@ciclo.example.invalid', '{"first_name":"Prova","last_name":"Ciclo"}' FROM unnest(ARRAY[g, s, c1, c2, x]) u;
  INSERT INTO public.profiles(id, email, full_name, is_active)
  SELECT u, u || '@ciclo.example.invalid', nm, true FROM (VALUES (g, 'Gestor'), (s, 'SDR'), (c1, 'Closer Um'), (c2, 'Closer Dois'), (x, 'Sem DP')) t(u, nm)
  ON CONFLICT (id) DO UPDATE SET is_active = true, full_name = EXCLUDED.full_name;
  INSERT INTO public.user_roles(user_id, role) VALUES (g, 'manager'), (g, 'admin'), (s, 'salesperson'), (c1, 'salesperson'), (c2, 'salesperson'), (x, 'salesperson') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor, dp_colaborador_id) VALUES (987640001, 'SDR', true, 'dp-s'), (987640002, 'Closer Um', true, 'dp-1'),
    (987640003, 'Closer Dois', true, 'dp-2'), (987640004, 'Sem DP', true, NULL);
  UPDATE public.profiles p SET bitrix_user_id = v.b FROM (VALUES (s, 987640001), (c1, 987640002), (c2, 987640003), (x, 987640004)) v(u, b) WHERE p.id = v.u;
  INSERT INTO public.companies(nome_crm, user_id, is_customer) VALUES ('Prova Ciclo Carteira', g, true) RETURNING id INTO co;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (co, 987640002) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
  INSERT INTO public.contacts(user_id, company_id, first_name) VALUES (g, co, 'Prova') RETURNING id INTO ct;
  INSERT INTO public.contacts(user_id, first_name) VALUES (s, 'Prova') RETURNING id INTO ct_sdr;
  INSERT INTO public.contact_emails(contact_id, email) VALUES (ct, 'carteira@ciclo.example.invalid'), (ct_sdr, 'sdr@ciclo.example.invalid');

  -- 1. fila -> entregue: a tarefa abre e fecha na volta 0; o vendedor recebe a dele
  l := pg_temp.lead('cic-1', 'novo@ciclo.example.invalid');
  PERFORM pg_temp.confere('entrou na fila', l, ARRAY['na_fila:0:sem_vendedor']);
  SELECT f.ids, f.dados, f.chave_negocio INTO r FROM public.evento_publicacao_falha f WHERE f.tipo = 'lead.fila.alterada' AND f.ids->>'singu_lead_id' = l::text;
  IF r.chave_negocio <> 'lead:' || l || ':fila:0:na_fila' OR jsonb_typeof(r.dados->'volta') <> 'number' OR r.dados->>'prazo_em' IS NULL
     OR r.dados->>'empresa_nome' <> 'Loja Ciclo' OR r.ids->>'lead_captado_id' <> 'cic-1' OR r.ids->>'singu_contato_id' IS NULL
     OR r.dados - ARRAY['situacao', 'volta', 'alterado_em', 'prazo_em', 'motivo', 'empresa_nome', 'atribuicao_id'] <> '{}'
     OR r.ids - ARRAY['singu_lead_id', 'singu_contato_id', 'singu_empresa_id', 'lead_captado_id'] <> '{}' THEN
    RAISE EXCEPTION 'lead.fila.alterada fora do contrato: % %', r.ids, r.dados;
  END IF;
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_distribuir(%L, %L)', l, c1));
  PERFORM pg_temp.confere('entregue', l, ARRAY['na_fila:0:sem_vendedor', 'entregue:0', 'atribuido:coordenador:dp-1']);
  SELECT f.ids, f.dados, f.chave_negocio INTO f1 FROM public.evento_publicacao_falha f WHERE f.tipo = 'lead.atribuido' AND f.ids->>'singu_lead_id' = l::text;
  IF f1.chave_negocio <> 'lead:' || l || ':atribuicao:' || (f1.dados->>'atribuicao_id') OR f1.dados->>'prazo_em' IS NULL
     OR f1.dados - ARRAY['atribuicao_id', 'atribuido_em', 'criterio', 'prazo_em', 'atribuicao_anterior_id', 'empresa_nome', 'vendedor_nome', 'vendedor_email', 'repasse_id', 'repasse_aceito'] <> '{}'
     OR f1.dados->>'vendedor_nome' IS DISTINCT FROM 'Closer Um' OR f1.dados->>'vendedor_email' IS DISTINCT FROM c1 || '@ciclo.example.invalid'
     OR f1.ids - ARRAY['singu_lead_id', 'dp_colaborador_id', 'singu_contato_id', 'singu_empresa_id', 'lead_captado_id'] <> '{}' THEN
    RAISE EXCEPTION 'lead.atribuido fora do contrato: % %', f1.ids, f1.dados;
  END IF;

  -- 2. 15 dias parado: volta 1, e o aviso diz qual entrega foi desfeita
  UPDATE public.lead_entradas SET distribuido_em = now() - interval '16 days' WHERE lead_id = l;
  PERFORM public.leads_verificar_prazos();
  PERFORM pg_temp.confere('voltou', l, ARRAY['na_fila:0:sem_vendedor', 'entregue:0', 'atribuido:coordenador:dp-1', 'na_fila:1:parado_15_dias']);
  IF (SELECT dados->>'atribuicao_id' FROM public.evento_publicacao_falha WHERE tipo = 'lead.fila.alterada' AND ids->>'singu_lead_id' = l::text ORDER BY id DESC LIMIT 1)
     IS DISTINCT FROM f1.dados->>'atribuicao_id' THEN RAISE EXCEPTION 'a volta não diz qual entrega fechar'; END IF;
  -- o mesmo vendedor de novo: entrega nova, tarefa nova
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_distribuir(%L, %L)', l, c1));
  SELECT count(DISTINCT dados->>'atribuicao_id') INTO n FROM public.evento_publicacao_falha WHERE tipo = 'lead.atribuido' AND ids->>'singu_lead_id' = l::text;
  IF n <> 2 THEN RAISE EXCEPTION 'a segunda entrega ao mesmo vendedor repetiu o id'; END IF;
  -- 4. troca direta: sai da mão de um pela fila (volta 2) e entra na do outro; a ordem fica no alterado_em
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_distribuir(%L, %L)', l, c2));
  IF (pg_temp.avisos(l))[7:9] IS DISTINCT FROM ARRAY['na_fila:2:reaberto', 'entregue:2', 'atribuido:coordenador:dp-2'] THEN RAISE EXCEPTION 'troca direta: %', pg_temp.avisos(l); END IF;
  IF (SELECT array_agg(dados->>'situacao' ORDER BY (dados->>'volta')::int, (dados->>'alterado_em')::timestamptz) FROM public.evento_publicacao_falha
       WHERE tipo = 'lead.fila.alterada' AND ids->>'singu_lead_id' = l::text)
     IS DISTINCT FROM ARRAY['na_fila', 'entregue', 'na_fila', 'entregue', 'na_fila', 'entregue']
     OR (SELECT count(DISTINCT dados->>'alterado_em') FROM public.evento_publicacao_falha WHERE tipo = 'lead.fila.alterada' AND ids->>'singu_lead_id' = l::text) <> 6 THEN RAISE EXCEPTION 'volta e hora não dão a ordem'; END IF;

  -- 3. descartado fecha a tarefa; engano reabre em outra volta; descartar de novo também avisa
  l2 := pg_temp.lead('cic-2', 'outro@ciclo.example.invalid');
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_triar(%L, %L)', l2, 'fornecedor'));
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_triar(%L, %L)', l2, 'cliente'));
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_triar(%L, %L, %L)', l2, 'sem_qualidade', 'propaganda'));
  PERFORM pg_temp.confere('triagem', l2, ARRAY['na_fila:0:sem_vendedor', 'descartado:0:fornecedor', 'na_fila:1:reaberto', 'descartado:1:sem_qualidade']);

  -- 5. vendedor sem id do DP: "Distribuir lead" fecha na hora; lead.atribuido espera e sai uma vez quando o id chega
  l3 := pg_temp.lead('cic-3', 'terceiro@ciclo.example.invalid');
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_distribuir(%L, %L)', l3, x));
  PERFORM public.leads_publicar_pendentes();
  PERFORM pg_temp.confere('sem id do DP', l3, ARRAY['na_fila:0:sem_vendedor', 'entregue:0']);
  UPDATE public.users SET dp_colaborador_id = 'dp-x' WHERE id = 987640004;
  PERFORM public.leads_publicar_pendentes(); PERFORM public.leads_publicar_pendentes();
  PERFORM pg_temp.confere('id chegou', l3, ARRAY['na_fila:0:sem_vendedor', 'entregue:0', 'atribuido:coordenador:dp-x']);

  -- cliente da carteira nunca passou pela fila: só a entrega
  l4 := pg_temp.lead('cic-4', 'carteira@ciclo.example.invalid');
  PERFORM pg_temp.confere('carteira', l4, ARRAY['atribuido:carteira:dp-1']);

  -- 6a. repasse aceito: o closer vira dono, o contato do SDR vai junto e o aviso diz qual entrega fechar, sem abrir a fila
  l2 := pg_temp.lead('cic-5', 'sdr@ciclo.example.invalid');
  PERFORM pg_temp.confere('do SDR', l2, ARRAY['atribuido:carteira:dp-s']);
  SELECT atribuicao_id AS ant INTO r FROM public.lead_entradas WHERE lead_id = l2;
  PERFORM pg_temp.repassa(l2, 'rep-1', 'dp-s', 'dp-2');
  PERFORM pg_temp.confere('repasse aceito', l2, ARRAY['atribuido:carteira:dp-s', 'atribuido:repasse:dp-2:aceito=true']);
  IF (SELECT owner_id FROM public.leads WHERE id = l2) IS DISTINCT FROM c2 OR (SELECT user_id FROM public.contacts WHERE id = ct_sdr) IS DISTINCT FROM c2
     OR (SELECT dados->>'atribuicao_anterior_id' FROM public.evento_publicacao_falha WHERE tipo = 'lead.atribuido' AND dados->>'repasse_id' = 'rep-1') IS DISTINCT FROM r.ant::text
     OR NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = l2 AND user_id = c2) THEN RAISE EXCEPTION 'repasse aceito não passou o lead'; END IF;
  -- repetido (outro aviso, mesmo repasse): nada muda
  ev := pg_temp.repassa(l2, 'rep-1', 'dp-s', 'dp-2');
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev) IS NULL THEN RAISE EXCEPTION 'repasse repetido ficou pendente'; END IF;
  -- 6b. quem passou já não é o dono: recusa, e a resposta traz o dono que vale, com chave própria
  PERFORM pg_temp.repassa(l2, 'rep-2', 'dp-s', 'dp-1');
  PERFORM pg_temp.confere('repasse recusado', l2, ARRAY['atribuido:carteira:dp-s', 'atribuido:repasse:dp-2:aceito=true', 'atribuido:repasse:dp-2:aceito=false']);
  IF (SELECT owner_id FROM public.leads WHERE id = l2) IS DISTINCT FROM c2
     OR NOT EXISTS (SELECT 1 FROM public.evento_publicacao_falha WHERE tipo = 'lead.atribuido' AND chave_negocio LIKE 'lead:' || l2 || ':atribuicao:%:repasse:rep-2')
     OR NOT EXISTS (SELECT 1 FROM public.lead_repasses WHERE repasse_id = 'rep-2' AND NOT aceito AND motivo = 'nao_e_o_dono' AND respondido_em IS NOT NULL) THEN RAISE EXCEPTION 'recusa sem resposta'; END IF;
  -- 6c. cliente da carteira: troca de vendedor é feita na carteira
  PERFORM pg_temp.repassa(l4, 'rep-3', 'dp-1', 'dp-2');
  IF (SELECT owner_id FROM public.leads WHERE id = l4) IS DISTINCT FROM c1 OR (SELECT motivo FROM public.lead_repasses WHERE repasse_id = 'rep-3') <> 'cliente_da_carteira' THEN RAISE EXCEPTION 'repasse tirou cliente da carteira'; END IF;
  -- 6d. na fila: recusa sem dono para informar; a resposta é a próxima entrega
  l3 := pg_temp.lead('cic-6', 'sexto@ciclo.example.invalid');
  PERFORM pg_temp.repassa(l3, 'rep-4', 'dp-s', 'dp-1');
  IF (SELECT respondido_em FROM public.lead_repasses WHERE repasse_id = 'rep-4') IS NOT NULL OR (SELECT owner_id FROM public.leads WHERE id = l3) IS NOT NULL THEN RAISE EXCEPTION 'repasse mexeu em lead da fila'; END IF;
  PERFORM pg_temp.gestor(g, format('SELECT public.lead_distribuir(%L, %L)', l3, c1));
  PERFORM public.leads_publicar_pendentes();
  IF (SELECT respondido_em FROM public.lead_repasses WHERE repasse_id = 'rep-4') IS NULL THEN RAISE EXCEPTION 'repasse recusado ficou sem resposta depois da entrega'; END IF;
  -- 6e. pessoa sem cadastro ou lead que não existe: fica pendente com o motivo, e vale quando o vínculo chega
  ev := pg_temp.repassa(l3, 'rep-5', 'dp-1', 'dp-novo');
  IF (SELECT erro FROM public.evento_inbox_erros WHERE evento_id = ev AND resolvido_em IS NULL) IS DISTINCT FROM 'VENDEDOR_SEM_CADASTRO' THEN RAISE EXCEPTION 'pessoa sem cadastro sumiu'; END IF;
  UPDATE public.users SET dp_colaborador_id = 'dp-novo', is_active = false WHERE id = 987640003;
  PERFORM public.fn_evento_inbox_reprocessar(500);
  IF (SELECT owner_id FROM public.leads WHERE id = l3) IS NOT DISTINCT FROM c2 THEN RAISE EXCEPTION 'repasse para ficha desativada'; END IF;
  UPDATE public.users SET is_active = true WHERE id = 987640003;
  PERFORM public.fn_evento_inbox_reprocessar(500);
  IF (SELECT owner_id FROM public.leads WHERE id = l3) IS DISTINCT FROM c2 THEN RAISE EXCEPTION 'reprocessamento não aplicou o repasse'; END IF;
  ev := pg_temp.repassa(gen_random_uuid(), 'rep-6', 'dp-1', 'dp-s');
  IF (SELECT erro FROM public.evento_inbox_erros WHERE evento_id = ev) IS DISTINCT FROM 'LEAD_NAO_ENCONTRADO' THEN RAISE EXCEPTION 'lead inexistente aceito'; END IF;

  IF EXISTS (SELECT 1 FROM unnest(ARRAY['authenticated', 'anon']) papel WHERE has_table_privilege(papel, 'public.lead_repasses', 'SELECT')
       OR has_function_privilege(papel, 'public.leads_publicar_pendentes()', 'EXECUTE') OR has_function_privilege(papel, 'public.fn_lead_publicar_atribuicao(uuid, text, boolean)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'ciclo do lead aberto à API';
  END IF;
END $ciclo$;
SELECT 'ciclo_do_lead: OK' AS result;
ROLLBACK;
