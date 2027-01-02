-- E673: o Singu declara em `contratos_produzidos` os tipos que publica e ainda não constavam.
-- Aproveita a PR #1161 (não juntada), com número acima do maior da main. `lead.criado` já foi declarado
-- pela 20261231220000. `singu.carteira.transferida` fica de fora: o Singu ainda não o publica.
-- Não cria destino nem envia nada: só descreve o que o Singu emite; para onde vai é decisão do dono.
-- Desfazer (desliga, não apaga): scripts/migration/voltas/20270101221000_contratos_que_o_singu_publica_volta.sql.

set local lock_timeout = '5s';

INSERT INTO public.contratos_produzidos AS c (tipo, versao, dono, chave_negocio) VALUES
  ('empresa.criada',                 1, 'Singu_V2', 'empresa:{singu_empresa_id}:criada'),
  ('empresa.atualizada',             1, 'Singu_V2', 'empresa:{singu_empresa_id}:atualizada:{versao}:{epoch}'),
  ('responsavel.alterado',           1, 'Singu_V2', 'empresa:{singu_empresa_id}:responsavel:{versao}:{epoch}'),
  ('contato.criado',                 1, 'Singu_V2', 'contato:{singu_contato_id}:criado'),
  ('contato.atualizado',             1, 'Singu_V2', 'contato:{singu_contato_id}:atualizado:{versao}:{epoch}'),
  ('fornecedor.chave_pix.validada',  1, 'Singu_V2', NULL),
  ('fornecedor.chave_pix.bloqueada', 1, 'Singu_V2', NULL)
ON CONFLICT (tipo) DO UPDATE
  SET versao = EXCLUDED.versao,
      dono = EXCLUDED.dono,
      chave_negocio = EXCLUDED.chave_negocio,
      -- religa só o que o desfazer deste arquivo desligou; desligamento feito por gente fica
      ativo = c.ativo OR c.ativo_mudou_por IS NOT DISTINCT FROM 'volta 20270101221000',
      ativo_mudou_em = CASE WHEN c.ativo_mudou_por = 'volta 20270101221000' THEN now() ELSE c.ativo_mudou_em END,
      ativo_mudou_por = CASE WHEN c.ativo_mudou_por = 'volta 20270101221000' THEN '20270101221000' ELSE c.ativo_mudou_por END;

DO $prova$
DECLARE v_faltando text;
BEGIN
  SELECT string_agg(t, ', ') INTO v_faltando
    FROM unnest(ARRAY['empresa.criada','empresa.atualizada','responsavel.alterado','contato.criado',
                      'contato.atualizado','fornecedor.chave_pix.validada','fornecedor.chave_pix.bloqueada',
                      'lead.criado']) AS t
   WHERE NOT EXISTS (SELECT 1 FROM public.contratos_produzidos p WHERE p.tipo = t AND p.dono = 'Singu_V2');
  IF v_faltando IS NOT NULL THEN
    RAISE EXCEPTION 'E673: não ficaram declarados: %', v_faltando;
  END IF;
END
$prova$;
