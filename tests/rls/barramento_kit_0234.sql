-- E673, kit de eventos 0.23.4 no banco (20270101220000 e 20270101221000). O servidor entra como service_role,
-- pelo mesmo caminho das funções de borda:
--   1. os 8 tipos que o Singu publica estão declarados;  2. aviso com conteúdo inválido fica registrado como erro;
--   3. aviso repetido não tem segundo efeito;            4. tipo que ninguém trata fica visível, sem erro;
--   5. o teste de rota enfileira;                        6. aviso antigo só sai como histórico para quem aceita;
--   7. quem usa o app não executa as funções novas.
BEGIN;
SET LOCAL ROLE service_role;
DO $t$
DECLARE
  ev uuid := gen_random_uuid();
  solto uuid := gen_random_uuid();
  leads bigint := (SELECT count(*) FROM public.leads);
  contatos bigint := (SELECT count(*) FROM public.contacts);
  ret jsonb;
BEGIN
  IF (SELECT count(*) FROM public.contratos_produzidos WHERE dono = 'Singu_V2' AND ativo AND tipo IN (
        'lead.criado', 'empresa.criada', 'empresa.atualizada', 'responsavel.alterado', 'contato.criado',
        'contato.atualizado', 'fornecedor.chave_pix.validada', 'fornecedor.chave_pix.bloqueada')) <> 8 THEN
    RAISE EXCEPTION '1: faltam contratos declarados';
  END IF;

  IF NOT public.eventos_receber(ev, 'lead.captado', 'site', now(), '{}', '{}') THEN
    RAISE EXCEPTION '2: aviso novo deveria ser aceito';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.evento_inbox_erros WHERE evento_id = ev AND erro LIKE '%SEM_LEAD_CAPTADO%' AND resolvido_em IS NULL)
     OR EXISTS (SELECT 1 FROM public.evento_inbox WHERE evento_id = ev AND processado_em IS NOT NULL) THEN
    RAISE EXCEPTION '2: aviso inválido deveria ficar em evento_inbox_erros, sem ser dado como tratado';
  END IF;

  IF public.eventos_receber(ev, 'lead.captado', 'site', now(), '{}', '{}')
     OR (SELECT count(*) FROM public.evento_inbox WHERE evento_id = ev) <> 1
     OR (SELECT tentativas FROM public.evento_inbox_erros WHERE evento_id = ev) <> 1 THEN
    RAISE EXCEPTION '3: a repetição teve efeito';
  END IF;
  IF (SELECT count(*) FROM public.leads) <> leads OR (SELECT count(*) FROM public.contacts) <> contatos THEN
    RAISE EXCEPTION '2/3: aviso inválido mexeu em lead ou contato';
  END IF;

  PERFORM public.eventos_receber(solto, 'ensaio.inexistente', 'ensaio', now(), '{}', '{}');
  IF NOT EXISTS (SELECT 1 FROM public.evento_inbox WHERE evento_id = solto AND motivo = 'sem_tratador' AND processado_em IS NULL)
     OR EXISTS (SELECT 1 FROM public.evento_inbox_erros WHERE evento_id = solto) THEN
    RAISE EXCEPTION '4: tipo sem tratador deveria ficar marcado, sem erro';
  END IF;

  IF public.eventos_publicar('ensaio.e673', 'singu', '{}', '{}', 'ensaio:e673:1') <> 'sem_destino_ativo' THEN
    RAISE EXCEPTION '6: sem destino, a publicação deveria ficar guardada';
  END IF;
  UPDATE public.evento_publicacao_falha SET criado_em = now() - interval '1 day' WHERE tipo = 'ensaio.e673';
  INSERT INTO public.evento_destinos (nome, url, tipos, segredo_env, ativo)
  VALUES ('ensaio.e673', 'http://127.0.0.1:9/eventos', ARRAY['ensaio.e673'], 'PROMO_EVENTOS_ENSAIO', true);
  ret := public.eventos_rota_testar('singu', 'ensaio.e673');
  IF ret->0->>'resultado' IS DISTINCT FROM 'enfileirado' THEN
    RAISE EXCEPTION '5: o teste de rota não enfileirou: %', ret;
  END IF;
  IF public.eventos_republicar_sem_destino('ensaio.e673') <> 0 THEN
    RAISE EXCEPTION '6: aviso antigo saiu para destino que não entende histórico';
  END IF;
  PERFORM public.eventos_destino_aceitar_historico('ensaio.e673', true);
  leads := public.eventos_republicar_sem_destino('ensaio.e673');  -- em instrução própria: a consulta abaixo tem de enxergar a linha
  IF leads <> 1
     OR NOT EXISTS (SELECT 1 FROM public.outbox WHERE tipo = 'ensaio.e673' AND historico AND ocorrido_em < now() - interval '23 hours') THEN
    RAISE EXCEPTION '6: o aviso antigo deveria sair como histórico, com a data original';
  END IF;
END
$t$;
RESET ROLE;
DO $t$
BEGIN
  IF EXISTS (SELECT 1 FROM unnest(ARRAY['anon', 'authenticated']) papel, unnest(ARRAY[
       'public.eventos_receber_identificado(text,uuid,text,text,timestamptz,jsonb,jsonb)',
       'public.eventos_receber_historico(text,uuid,text,text,timestamptz,jsonb,jsonb)',
       'public.eventos_publicar_em(text,text,jsonb,jsonb,text,integer,timestamptz,boolean)',
       'public.eventos_republicar_como_atual(text,integer)', 'public.eventos_reprocessar_erros(integer)',
       'public.eventos_destino_aceitar_historico(text,boolean)', 'public.eventos_contrato_ativar(text,boolean,text)']) f
     WHERE has_function_privilege(papel, f, 'execute')) THEN
    RAISE EXCEPTION '7: função do barramento exposta ao app';
  END IF;
END
$t$;
ROLLBACK;
