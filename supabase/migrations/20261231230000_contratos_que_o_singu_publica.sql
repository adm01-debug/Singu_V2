-- =============================================================================
-- E673 — o Singu declara quais contratos publica (kit de eventos 0.23.0)
--
-- Por que existe (medido em producao, pgxfvjmuubtbowutlide, 30/12/2026, so SELECT):
--   * o kit 0.23.0 manda cada emissor provar, no proprio banco, que todo tipo que
--     publica esta em `contratos_produzidos`. A tabela estava VAZIA: 0 de 8.
--   * o Singu publica 8 tipos (7 no codigo + `lead.criado` na 20261231220000), mas
--     o unico destino configurado, `finance`, aceita so os 2 de chave PIX.
--     Resultado medido: 3.910 eventos perdidos por `sem_destino`
--     (3.606 `responsavel.alterado`, 255 `contato.criado`, 49 `contato.atualizado`).
--     Ninguem soube que 3.606 empresas trocaram de responsavel.
--
-- O que faz:
--   1. registra os 7 tipos que o codigo publica hoje, com versao e chave de negocio
--      conferidas no produtor (20261209190000) e no registro do kit
--      (promo-tarefas/contratos/registro.json).
--   2. NAO registra `lead.criado`: quem o publica e a 20261231220000, que ainda nao
--      esta em producao. O registro dela vai junto com ela, onde o emissor existe.
--   3. NAO registra `singu.carteira.transferida`: o kit diz, no proprio schema,
--      que e contrato do CONSUMIDOR e "o Singu ainda NAO publica este evento".
--      Registrar aqui diria que o Singu publica algo que ele nao emite.
--
-- Esta migration NAO cria destino nem liga envio a ninguem. Ela so descreve o que
-- o Singu emite; quem escolhe para onde vai e o dono.
-- =============================================================================

INSERT INTO public.contratos_produzidos (tipo, versao, dono, chave_negocio) VALUES
  ('empresa.criada',                1, 'Singu_V2', 'empresa:{singu_empresa_id}:criada'),
  ('empresa.atualizada',            1, 'Singu_V2', 'empresa:{singu_empresa_id}:atualizada:{versao}:{epoch}'),
  ('responsavel.alterado',          1, 'Singu_V2', 'empresa:{singu_empresa_id}:responsavel:{versao}:{epoch}'),
  ('contato.criado',                1, 'Singu_V2', 'contato:{singu_contato_id}:criado'),
  ('contato.atualizado',            1, 'Singu_V2', 'contato:{singu_contato_id}:atualizado:{versao}:{epoch}'),
  ('fornecedor.chave_pix.validada', 1, 'Singu_V2', NULL),
  ('fornecedor.chave_pix.bloqueada',1, 'Singu_V2', NULL)
ON CONFLICT (tipo) DO UPDATE
  SET versao = EXCLUDED.versao,
      dono = EXCLUDED.dono,
      chave_negocio = EXCLUDED.chave_negocio;

-- Conferencia: todo tipo registrado como do Singu precisa estar no codigo dele.
DO $$
DECLARE v_faltando text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema = 'public' AND table_name = 'contratos_produzidos') THEN
    RAISE EXCEPTION 'E673: a tabela contratos_produzidos nao existe (a 20261226190000 nao rodou)';
  END IF;

  SELECT string_agg(t, ', ') INTO v_faltando
    FROM unnest(ARRAY['empresa.criada','empresa.atualizada','responsavel.alterado',
                      'contato.criado','contato.atualizado',
                      'fornecedor.chave_pix.validada','fornecedor.chave_pix.bloqueada']) AS t
   WHERE NOT EXISTS (SELECT 1 FROM public.contratos_produzidos c
                      WHERE c.tipo = t AND c.dono = 'Singu_V2');
  IF v_faltando IS NOT NULL THEN
    RAISE EXCEPTION 'E673: nao ficaram registrados: %', v_faltando;
  END IF;
END $$;