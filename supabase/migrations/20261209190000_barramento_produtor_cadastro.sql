-- ============================================================================
-- SI-02 — o produtor dos eventos de cadastro que faltava no barramento do Singu
--
-- O que havia (medido em producao, pgxfvjmuubtbowutlide, 09/12/2026):
--   * A fila do kit promo-tarefas existe desde 20261207015200_promo_eventos:
--     `outbox`, `outbox_entregas`, `evento_destinos`, `evento_inbox` e as 4
--     funcoes (`eventos_publicar`, `eventos_reservar_lote`, `eventos_finalizar`,
--     `eventos_receber`).
--   * UM produtor vivo, e nao e de cadastro: o gatilho
--     `pix_accounts_historico_e_eventos` publica `fornecedor.chave_pix.*`
--     (20261207015300). Nunca disparou porque `pix_accounts` tem 0 linhas.
--   * Zero produtores dos tipos que a matriz de integracoes do ecossistema
--     cobra do Singu: `empresa.criada`, `empresa.atualizada`, `contato.*` e
--     `responsavel.alterado` (B-MATRIZ linha 232; Singu_V2.md SI-02).
--
-- Isto fecha esse buraco: os 5 tipos nascem na MESMA transacao do fato, como o
-- kit manda, por gatilho AFTER em `companies` e `contacts`.
--
-- Decisoes, todas medidas antes:
--
-- 1. QUEM E O RESPONSAVEL. `customers.vendedor_id` (a coluna que
--    `transfer_portfolio` atualiza) nao serve: `customers` tem 0 linhas e
--    `customer_ownership_history` tem 12, todas de 04/02/2026 e com nome de
--    teste ("Closer Teste", "Mesmo Vendedor"). O vinculo vivo e
--    `companies.user_id`: em 20.000 linhas amostradas, 9 pessoas respondem por
--    3.607 empresas e 16.393 estao sem responsavel (base importada).
--    Logo `responsavel.alterado` sai da troca de `companies.user_id`. Se
--    `customers` um dia receber linhas, o gatilho equivalente entra ali sem
--    mexer neste.
--
-- 2. POR QUE NAO PUBLICAR TODO UPDATE. `companies` tem 59.833 linhas e 14
--    gatilhos; `contacts`, 24.326 e 21. Enriquecimento (Receita Federal,
--    `lead_score`, `search_vector`) toca a tabela inteira sem mudar cadastro
--    nenhum. Entao `empresa.atualizada` so sai quando muda um campo da LISTA DE
--    IDENTIDADE (abaixo) -- e o evento carrega `campos_alterados`, para o
--    consumidor saber o que olhar sem comparar a copia dele inteira.
--    `porte_rf`, `situacao_rf` e `natureza_juridica` VAO no payload mas NAO na
--    lista: uma varredura da RF nao e mudanca de cadastro.
--
-- 3. CARGA EM MASSA NAO E FATO DE NEGOCIO. ~61% das empresas (1.826 de 3.000
--    amostradas) tem `importacao_bitrix` preenchida. INSERT com essa coluna
--    preenchida nao publica: carga nao e empresa nova, e backfill. Para
--    qualquer outra carga existe a chave de escape
--    `app.bulk_import_mode` (ja usada em 20260609215656), que este gatilho
--    passa a ler -- hoje nenhuma funcao em producao a le.
--
-- 4. O QUE NAO VAI NO PAYLOAD. Nada de inteligencia interna nem dado pessoal
--    sensivel: sem perfil DISC/VAK, sem `emotional_*`, `lead_score`, `notes`,
--    `challenges`, `competitors`, `merge_notes`; no contato, sem `cpf`,
--    `data_nascimento`/`birthday`, `personal_notes`, `family_info`, `hobbies`,
--    `pets`, `relationship_*`. Vao a identidade e os canais de contato, que e
--    o que o consumidor precisa (o Zapp nao guarda copia editavel -- DD-47).
--    Incluir CPF seria decisao de privacidade do dono, nao minha.
--
-- 5. EXCLUSAO E SOFT DELETE. `deleted_at` esta na lista de identidade, entao
--    apagar uma empresa chega como `empresa.atualizada` com
--    `campos_alterados: ["deleted_at"]` e `removida_em` no payload. Um sexto
--    tipo que ninguem assina seria pior que um campo que o consumidor ja le.
--
-- 6. IDEMPOTENCIA. `chave_unica` = `<entidade>:<id>:<acao>` no INSERT e
--    `...:<version>:<epoch de updated_at>` no UPDATE. `version` e monotonica
--    (`increment_version_column`: NEW.version = COALESCE(OLD.version,0)+1), e o
--    segundo pedaco cobre o caso de um UPDATE que grave `version` na mao.
--    Gatilho que roda duas vezes = um evento so, que e o contrato do kit.
--
-- 7. O QUE ESTA MIGRATION NAO RESOLVE, e nao e esquecimento: nada no kit, no
--    despachante nem no painel apaga linha de `outbox`/`outbox_entregas`
--    (conferido: nenhum DELETE nos tres). Com o produtor ligado, a fila passa a
--    crescer de verdade, com rota ou sem rota. Retencao e delecao de dado, que o
--    AGENTS.md secao 8 reserva ao dono -- entao fica registrado, nao feito.
--    Em `contacts` a `version` sobe de 2 em 2 (a tabela tem dois gatilhos que a
--    incrementam, `contacts_increment_version` e `tr_increment_contact_version`);
--    monotonica do mesmo jeito, que e tudo que a chave precisa.
--
-- ESTADO: escrita na branch, NAO APLICADA em producao. DDL em producao e do
-- dono (AGENTS.md secao 8). Sem rota ativa em `evento_destinos` o evento nasce
-- na `outbox` e fica la, sem entrega -- de proposito.
--
-- Idempotente (CREATE OR REPLACE / DROP TRIGGER IF EXISTS).
-- Reversao: ver o rodape.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Payload da empresa
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_evento_empresa_dados(p_row public.companies)
RETURNS jsonb
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT jsonb_strip_nulls(jsonb_build_object(
    'cnpj', nullif(regexp_replace((p_row).cnpj, '\D', '', 'g'), ''),
    'cnpj_base', (p_row).cnpj_base,
    'razao_social', (p_row).razao_social,
    'nome_fantasia', (p_row).nome_fantasia,
    'nome_crm', (p_row).nome_crm,
    'status', (p_row).status::text,
    'ramo_atividade', (p_row).ramo_atividade,
    'grupo_economico', (p_row).grupo_economico,
    'grupo_economico_id', (p_row).grupo_economico_id,
    'is_matriz', (p_row).is_matriz,
    'matriz_id', (p_row).matriz_id,
    'e_cliente', (p_row).is_customer,
    'e_fornecedor', (p_row).is_supplier,
    'e_transportadora', (p_row).is_carrier,
    'website', (p_row).website,
    'inscricao_estadual', (p_row).inscricao_estadual,
    'inscricao_municipal', (p_row).inscricao_municipal,
    'natureza_juridica', (p_row).natureza_juridica,
    'porte_rf', (p_row).porte_rf,
    'situacao_rf', (p_row).situacao_rf,
    'regime_tributario', (p_row).regime_tributario,
    'responsavel_id', (p_row).user_id,
    'criada_em', (p_row).created_at,
    'atualizada_em', (p_row).updated_at,
    'removida_em', (p_row).deleted_at,
    'versao_registro', (p_row).version
  ));
$$;
COMMENT ON FUNCTION public.fn_evento_empresa_dados(public.companies) IS
  'SI-02: identidade da empresa no evento. Sem inteligencia interna (DISC/VAK, lead_score, notes).';

-- ----------------------------------------------------------------------------
-- 2. Payload do contato
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_evento_contato_dados(p_row public.contacts)
RETURNS jsonb
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT jsonb_strip_nulls(jsonb_build_object(
    'nome_completo', (p_row).full_name,
    'primeiro_nome', (p_row).first_name,
    'ultimo_nome', (p_row).last_name,
    'apelido', (p_row).apelido,
    'nome_tratamento', (p_row).nome_tratamento,
    'cargo', CASE WHEN (p_row).role_title IS NOT NULL THEN (p_row).role_title ELSE (p_row).cargo END,
    'departamento', (p_row).departamento,
    'email', (p_row).email,
    'telefone', (p_row).phone,
    'whatsapp', (p_row).whatsapp,
    'linkedin', (p_row).linkedin,
    'instagram', (p_row).instagram,
    'responsavel_id', (p_row).user_id,
    'criado_em', (p_row).created_at,
    'atualizado_em', (p_row).updated_at,
    'removido_em', (p_row).deleted_at,
    'versao_registro', (p_row).version
  ));
$$;
COMMENT ON FUNCTION public.fn_evento_contato_dados(public.contacts) IS
  'SI-02: identidade e canais do contato. Sem CPF, nascimento, notas pessoais nem perfil comportamental.';

-- ----------------------------------------------------------------------------
-- 3. A carga em massa nao publica
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_evento_cadastro_em_carga()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  SELECT lower(coalesce(current_setting('app.bulk_import_mode', true), '')) IN ('true', 'on', '1');
$$;
COMMENT ON FUNCTION public.fn_evento_cadastro_em_carga() IS
  'SI-02: chave de escape para carga em massa. SET app.bulk_import_mode = true na sessao e nenhum evento de cadastro sai.';

-- ----------------------------------------------------------------------------
-- 4. Gatilho da empresa
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_companies_eventos_cadastro()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  -- Lista de identidade: o que, mudando, e mudanca de cadastro para os outros
  -- sistemas. Campos de enriquecimento ficam fora de proposito (ver cabecalho).
  v_identidade text[] := ARRAY[
    'cnpj', 'cnpj_base', 'razao_social', 'nome_fantasia', 'nome_crm', 'status',
    'ramo_atividade', 'grupo_economico_id', 'is_customer', 'is_supplier',
    'is_carrier', 'is_matriz', 'matriz_id', 'deleted_at'
  ];
  v_alterados jsonb;
  v_selo text;
BEGIN
  IF public.fn_evento_cadastro_em_carga() THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    -- Carga do Bitrix e backfill, nao empresa nova.
    IF NEW.importacao_bitrix IS NOT NULL OR NEW.deleted_at IS NOT NULL THEN
      RETURN NEW;
    END IF;
    PERFORM public.eventos_publicar(
      'empresa.criada',
      'singu',
      public.fn_evento_empresa_dados(NEW),
      jsonb_build_object('singu_empresa_id', NEW.id::text),
      'empresa:' || NEW.id::text || ':criada'
    );
    RETURN NEW;
  END IF;

  v_selo := coalesce(NEW.version, 0)::text || ':' ||
            date_part('epoch', coalesce(NEW.updated_at, now()))::bigint::text;

  SELECT coalesce(jsonb_agg(k ORDER BY k), '[]'::jsonb)
    INTO v_alterados
    FROM unnest(v_identidade) AS k
   WHERE to_jsonb(NEW) -> k IS DISTINCT FROM to_jsonb(OLD) -> k;

  IF jsonb_array_length(v_alterados) > 0 THEN
    PERFORM public.eventos_publicar(
      'empresa.atualizada',
      'singu',
      public.fn_evento_empresa_dados(NEW) || jsonb_build_object('campos_alterados', v_alterados),
      jsonb_build_object('singu_empresa_id', NEW.id::text),
      'empresa:' || NEW.id::text || ':atualizada:' || v_selo
    );
  END IF;

  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    PERFORM public.eventos_publicar(
      'responsavel.alterado',
      'singu',
      jsonb_strip_nulls(jsonb_build_object(
        'cnpj', nullif(regexp_replace(coalesce(NEW.cnpj, ''), '\D', '', 'g'), ''),
        'razao_social', NEW.razao_social,
        'nome_crm', NEW.nome_crm,
        'responsavel_anterior_id', OLD.user_id,
        'responsavel_anterior_nome', (SELECT p.full_name FROM public.profiles p WHERE p.id = OLD.user_id),
        'responsavel_id', NEW.user_id,
        'responsavel_nome', (SELECT p.full_name FROM public.profiles p WHERE p.id = NEW.user_id),
        'alterado_em', coalesce(NEW.updated_at, now())
      )),
      jsonb_build_object('singu_empresa_id', NEW.id::text),
      'empresa:' || NEW.id::text || ':responsavel:' || v_selo
    );
  END IF;

  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.trg_companies_eventos_cadastro() FROM PUBLIC, anon, authenticated;
COMMENT ON FUNCTION public.trg_companies_eventos_cadastro() IS
  'SI-02: publica empresa.criada, empresa.atualizada e responsavel.alterado na outbox do kit promo-tarefas.';

-- ----------------------------------------------------------------------------
-- 5. Gatilho do contato
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_contacts_eventos_cadastro()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_identidade text[] := ARRAY[
    'company_id', 'full_name', 'first_name', 'last_name', 'apelido', 'cargo',
    'role_title', 'departamento', 'email', 'phone', 'whatsapp', 'deleted_at'
  ];
  v_alterados jsonb;
  v_selo text;
BEGIN
  IF public.fn_evento_cadastro_em_carga() THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF NEW.bitrix_contact_id IS NOT NULL OR NEW.deleted_at IS NOT NULL THEN
      RETURN NEW;                                    -- sincronismo do Bitrix e backfill
    END IF;
    PERFORM public.eventos_publicar(
      'contato.criado',
      'singu',
      public.fn_evento_contato_dados(NEW),
      jsonb_strip_nulls(jsonb_build_object(
        'singu_contato_id', NEW.id::text,
        'singu_empresa_id', NEW.company_id::text
      )),
      'contato:' || NEW.id::text || ':criado'
    );
    RETURN NEW;
  END IF;

  v_selo := coalesce(NEW.version, 0)::text || ':' ||
            date_part('epoch', coalesce(NEW.updated_at, now()))::bigint::text;

  SELECT coalesce(jsonb_agg(k ORDER BY k), '[]'::jsonb)
    INTO v_alterados
    FROM unnest(v_identidade) AS k
   WHERE to_jsonb(NEW) -> k IS DISTINCT FROM to_jsonb(OLD) -> k;

  IF jsonb_array_length(v_alterados) > 0 THEN
    PERFORM public.eventos_publicar(
      'contato.atualizado',
      'singu',
      public.fn_evento_contato_dados(NEW) || jsonb_build_object('campos_alterados', v_alterados),
      jsonb_strip_nulls(jsonb_build_object(
        'singu_contato_id', NEW.id::text,
        'singu_empresa_id', NEW.company_id::text
      )),
      'contato:' || NEW.id::text || ':atualizado:' || v_selo
    );
  END IF;

  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.trg_contacts_eventos_cadastro() FROM PUBLIC, anon, authenticated;
COMMENT ON FUNCTION public.trg_contacts_eventos_cadastro() IS
  'SI-02: publica contato.criado e contato.atualizado na outbox do kit promo-tarefas.';

-- ----------------------------------------------------------------------------
-- 6. Os gatilhos. Nome com z_ para rodarem depois dos AFTER que ja existem
--    (a ordem e alfabetica): o evento sai por ultimo, com a linha final.
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS z_eventos_cadastro_companies ON public.companies;
CREATE TRIGGER z_eventos_cadastro_companies
  AFTER INSERT OR UPDATE ON public.companies
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_companies_eventos_cadastro();

DROP TRIGGER IF EXISTS z_eventos_cadastro_contacts ON public.contacts;
CREATE TRIGGER z_eventos_cadastro_contacts
  AFTER INSERT OR UPDATE ON public.contacts
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_contacts_eventos_cadastro();

-- ============================================================================
-- Reversao:
--   DROP TRIGGER IF EXISTS z_eventos_cadastro_companies ON public.companies;
--   DROP TRIGGER IF EXISTS z_eventos_cadastro_contacts ON public.contacts;
--   DROP FUNCTION IF EXISTS public.trg_companies_eventos_cadastro();
--   DROP FUNCTION IF EXISTS public.trg_contacts_eventos_cadastro();
--   DROP FUNCTION IF EXISTS public.fn_evento_empresa_dados(public.companies);
--   DROP FUNCTION IF EXISTS public.fn_evento_contato_dados(public.contacts);
--   DROP FUNCTION IF EXISTS public.fn_evento_cadastro_em_carga();
-- Nada do kit (as 4 tabelas e as 4 funcoes de 20261207015200) e tocado aqui.
-- ============================================================================
