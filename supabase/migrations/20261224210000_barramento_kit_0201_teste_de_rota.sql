-- =============================================================================
-- Barramento do Singu: conferencia de que o kit 0.23.0 esta no lugar
--
-- HISTORICO (importante): aqui havia o corpo do kit 0.20.1 (20261224210000
-- original, preservado na tag de arquivo `arquivo/20261231/
-- resgate-1168-before-fix`). Ela NAO entra em producao: a producao ja roda o
-- kit 0.23.0 (20261226190000), e o corpo de 0.20.1 regride tres pontos ja
-- corrigidos depois:
--
--   1. `evento_inbox_processar` perde o despacho para
--      `public.eventos_tratador_do_sistema` (o tratador do sistema) e volta a
--      carimbar `processado_em` mesmo quando nao ha tratador: evento sem
--      tratador passaria a ficar preso como se tivesse sido processado.
--   2. `eventos_reprocessar_entrada` volta a exigir `processado_em` para dizer
--      que ja existe, invertendo a regra de reprocessamento.
--   3. O ponto 6 dela apaga e recria o gatilho `trg_evento_inbox_processar`,
--      que no Singu aplica compras, orcamentos e ligacoes (20261217090000).
--
-- Como o numero desta migration e anterior ao da 20261226190000, um `db push`
-- que a aplicasse depois de tudo desfaria correcoes. Por isso ela nao cria nem
-- recria funcao, tabela, gatilho ou policy: so confere que o kit esta no lugar
-- e falha ruidosamente se alguem tentar usa-la para voltar o barramento.
-- =============================================================================

do $$
declare
  v_faltando text[] := '{}';
begin
  if to_regprocedure('public.eventos_tratador_do_sistema(uuid)') is null then
    v_faltando := v_faltando || 'eventos_tratador_do_sistema(uuid)'::text;
  end if;

  if to_regprocedure('public.evento_inbox_processar(uuid, text)') is null then
    v_faltando := v_faltando || 'evento_inbox_processar(uuid, text)'::text;
  elsif position('eventos_tratador_do_sistema' in
                (select pg_get_functiondef('public.evento_inbox_processar(uuid, text)'::regprocedure))) = 0 then
    v_faltando := v_faltando || 'evento_inbox_processar sem o despacho para o tratador do sistema'::text;
  end if;

  if to_regprocedure('public.eventos_receber(uuid, text, text, timestamptz, jsonb, jsonb, text)') is null then
    v_faltando := v_faltando || 'eventos_receber de 7 argumentos'::text;
  end if;

  if to_regprocedure('public.eventos_publicar(text, text, jsonb, jsonb, text, int)') is null then
    v_faltando := v_faltando || 'eventos_publicar'::text;
  elsif (select pg_get_function_result('public.eventos_publicar(text, text, jsonb, jsonb, text, int)'::regprocedure)) <> 'text' then
    v_faltando := v_faltando || 'eventos_publicar nao devolve text'::text;
  end if;

  if to_regprocedure('public.fn_chave_pix_publicar_evento(public.pix_accounts, text)') is null then
    v_faltando := v_faltando || 'fn_chave_pix_publicar_evento'::text;
  elsif (select pg_get_function_result('public.fn_chave_pix_publicar_evento(public.pix_accounts, text)'::regprocedure)) <> 'text' then
    v_faltando := v_faltando || 'fn_chave_pix_publicar_evento nao devolve text'::text;
  end if;

  if not exists (select 1 from pg_trigger where tgname = 'trg_evento_inbox_processar' and tgenabled <> 'D') then
    v_faltando := v_faltando || 'gatilho trg_evento_inbox_processar ativo'::text;
  end if;

  if cardinality(v_faltando) > 0 then
    raise exception 'barramento: kit 0.23.0 incompleto, faltando: %', array_to_string(v_faltando, '; ')
      using errcode = 'P0001';
  end if;

  raise notice 'barramento: kit 0.23.0 conferido, nada a fazer (a 20261226190000 e a dona do barramento)';
end $$;

-- Desfazer: nao ha o que desfazer — esta migration nao altera o banco. O corpo
-- antigo (kit 0.20.1) esta na tag arquivo/20261231/resgate-1168-before-fix.
