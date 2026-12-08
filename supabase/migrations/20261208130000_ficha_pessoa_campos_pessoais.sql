-- UP MIGRATION
-- Descricao: campos pessoais da ficha do contato aprovados pelo dono em 08/12/2026 ("tudo!!!").
--
-- Nao sensiveis (colunas em contacts, mesma visibilidade do contato):
--   time de futebol, signo, naturalidade (cidade + UF), tem filhos, pets, bebidas preferidas,
--   preferencia pessoal de presente e presentes ja recebidos.
-- Sensiveis (colunas em contact_sensitive_personal_data, que ja tem RLS so para a carteira dona
-- do contato e para o gestor, sem admin; ver 20261207140000 e 20261207140100):
--   RG, CNH e saude (alergias, restricoes alimentares, observacoes), cada grupo so com
--   consentimento registrado (data + forma), como a religiao.
-- Mae, pai, conjuge e filhos ja cabem em contact_relatives (relationship_type mae/pai/conjuge/filho).
--
-- Idempotente: ADD COLUMN IF NOT EXISTS e DROP CONSTRAINT IF EXISTS antes de ADD CONSTRAINT.
-- Nao cria tabela, policy nem funcao: as colunas herdam as policies das tabelas.

-- ── Nao sensiveis ────────────────────────────────────────────────────────────
ALTER TABLE public.contacts
  ADD COLUMN IF NOT EXISTS time_futebol text,
  ADD COLUMN IF NOT EXISTS signo text,
  ADD COLUMN IF NOT EXISTS naturalidade_cidade text,
  ADD COLUMN IF NOT EXISTS naturalidade_uf text,
  ADD COLUMN IF NOT EXISTS tem_filhos boolean,
  ADD COLUMN IF NOT EXISTS pets jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS bebidas_preferidas text[] NOT NULL DEFAULT '{}'::text[],
  ADD COLUMN IF NOT EXISTS presente_preferencia text,
  ADD COLUMN IF NOT EXISTS presentes_recebidos text[] NOT NULL DEFAULT '{}'::text[];

COMMENT ON COLUMN public.contacts.time_futebol IS 'Time de futebol (lista do Bitrix UF_CRM_1633540810438 ou texto livre).';
COMMENT ON COLUMN public.contacts.signo IS 'Signo do zodiaco, um dos 12 nomes canonicos.';
COMMENT ON COLUMN public.contacts.naturalidade_uf IS 'UF de nascimento, 2 letras maiusculas.';
COMMENT ON COLUMN public.contacts.pets IS 'Lista de pets: [{"nome": "...", "especie": "..."}].';
COMMENT ON COLUMN public.contacts.presente_preferencia IS 'O que a pessoa gosta de ganhar (e o que evitar).';
COMMENT ON COLUMN public.contacts.presentes_recebidos IS 'Presentes ja dados pela Promo (Bitrix UF_CRM_1639050698).';

ALTER TABLE public.contacts DROP CONSTRAINT IF EXISTS contacts_signo_valido;
ALTER TABLE public.contacts ADD CONSTRAINT contacts_signo_valido CHECK (
  signo IS NULL OR signo IN ('Áries','Touro','Gêmeos','Câncer','Leão','Virgem','Libra',
                             'Escorpião','Sagitário','Capricórnio','Aquário','Peixes')) NOT VALID;
ALTER TABLE public.contacts VALIDATE CONSTRAINT contacts_signo_valido;

ALTER TABLE public.contacts DROP CONSTRAINT IF EXISTS contacts_naturalidade_uf_valida;
ALTER TABLE public.contacts ADD CONSTRAINT contacts_naturalidade_uf_valida CHECK (
  naturalidade_uf IS NULL OR naturalidade_uf ~ '^[A-Z]{2}$') NOT VALID;
ALTER TABLE public.contacts VALIDATE CONSTRAINT contacts_naturalidade_uf_valida;

ALTER TABLE public.contacts DROP CONSTRAINT IF EXISTS contacts_pets_lista;
ALTER TABLE public.contacts ADD CONSTRAINT contacts_pets_lista CHECK (
  jsonb_typeof(pets) = 'array') NOT VALID;
ALTER TABLE public.contacts VALIDATE CONSTRAINT contacts_pets_lista;

-- ── Sensiveis ────────────────────────────────────────────────────────────────
ALTER TABLE public.contact_sensitive_personal_data
  ADD COLUMN IF NOT EXISTS rg_numero text,
  ADD COLUMN IF NOT EXISTS rg_orgao_emissor text,
  ADD COLUMN IF NOT EXISTS rg_uf text,
  ADD COLUMN IF NOT EXISTS cnh_numero text,
  ADD COLUMN IF NOT EXISTS cnh_categoria text,
  ADD COLUMN IF NOT EXISTS cnh_validade date,
  ADD COLUMN IF NOT EXISTS documentos_consentimento_em timestamptz,
  ADD COLUMN IF NOT EXISTS documentos_consentimento_forma text,
  ADD COLUMN IF NOT EXISTS documentos_consentimento_evidencia text,
  ADD COLUMN IF NOT EXISTS saude_alergias text[] NOT NULL DEFAULT '{}'::text[],
  ADD COLUMN IF NOT EXISTS saude_restricoes_alimentares text[] NOT NULL DEFAULT '{}'::text[],
  ADD COLUMN IF NOT EXISTS saude_observacoes text,
  ADD COLUMN IF NOT EXISTS saude_consentimento_em timestamptz,
  ADD COLUMN IF NOT EXISTS saude_consentimento_forma text,
  ADD COLUMN IF NOT EXISTS saude_consentimento_evidencia text;

ALTER TABLE public.contact_sensitive_personal_data
  DROP CONSTRAINT IF EXISTS contact_sensitive_documentos_forma_valida,
  DROP CONSTRAINT IF EXISTS contact_sensitive_documentos_consentimento_obrigatorio,
  DROP CONSTRAINT IF EXISTS contact_sensitive_saude_forma_valida,
  DROP CONSTRAINT IF EXISTS contact_sensitive_saude_consentimento_obrigatorio,
  DROP CONSTRAINT IF EXISTS contact_sensitive_ufs_validas;

ALTER TABLE public.contact_sensitive_personal_data
  ADD CONSTRAINT contact_sensitive_documentos_forma_valida CHECK (
    documentos_consentimento_forma IS NULL
    OR documentos_consentimento_forma IN ('verbal','escrito','digital','outro')),
  ADD CONSTRAINT contact_sensitive_documentos_consentimento_obrigatorio CHECK (
    (rg_numero IS NULL AND cnh_numero IS NULL)
    OR (documentos_consentimento_em IS NOT NULL AND documentos_consentimento_forma IS NOT NULL)),
  ADD CONSTRAINT contact_sensitive_saude_forma_valida CHECK (
    saude_consentimento_forma IS NULL
    OR saude_consentimento_forma IN ('verbal','escrito','digital','outro')),
  ADD CONSTRAINT contact_sensitive_saude_consentimento_obrigatorio CHECK (
    (cardinality(saude_alergias) = 0 AND cardinality(saude_restricoes_alimentares) = 0
     AND saude_observacoes IS NULL)
    OR (saude_consentimento_em IS NOT NULL AND saude_consentimento_forma IS NOT NULL)),
  ADD CONSTRAINT contact_sensitive_ufs_validas CHECK (
    rg_uf IS NULL OR rg_uf ~ '^[A-Z]{2}$');

-- DOWN MIGRATION (Rollback)
/*
ALTER TABLE public.contact_sensitive_personal_data
  DROP CONSTRAINT IF EXISTS contact_sensitive_documentos_forma_valida,
  DROP CONSTRAINT IF EXISTS contact_sensitive_documentos_consentimento_obrigatorio,
  DROP CONSTRAINT IF EXISTS contact_sensitive_saude_forma_valida,
  DROP CONSTRAINT IF EXISTS contact_sensitive_saude_consentimento_obrigatorio,
  DROP CONSTRAINT IF EXISTS contact_sensitive_ufs_validas,
  DROP COLUMN IF EXISTS rg_numero, DROP COLUMN IF EXISTS rg_orgao_emissor, DROP COLUMN IF EXISTS rg_uf,
  DROP COLUMN IF EXISTS cnh_numero, DROP COLUMN IF EXISTS cnh_categoria, DROP COLUMN IF EXISTS cnh_validade,
  DROP COLUMN IF EXISTS documentos_consentimento_em, DROP COLUMN IF EXISTS documentos_consentimento_forma,
  DROP COLUMN IF EXISTS documentos_consentimento_evidencia,
  DROP COLUMN IF EXISTS saude_alergias, DROP COLUMN IF EXISTS saude_restricoes_alimentares,
  DROP COLUMN IF EXISTS saude_observacoes, DROP COLUMN IF EXISTS saude_consentimento_em,
  DROP COLUMN IF EXISTS saude_consentimento_forma, DROP COLUMN IF EXISTS saude_consentimento_evidencia;
ALTER TABLE public.contacts
  DROP CONSTRAINT IF EXISTS contacts_signo_valido,
  DROP CONSTRAINT IF EXISTS contacts_naturalidade_uf_valida,
  DROP CONSTRAINT IF EXISTS contacts_pets_lista,
  DROP COLUMN IF EXISTS time_futebol, DROP COLUMN IF EXISTS signo,
  DROP COLUMN IF EXISTS naturalidade_cidade, DROP COLUMN IF EXISTS naturalidade_uf,
  DROP COLUMN IF EXISTS tem_filhos, DROP COLUMN IF EXISTS pets,
  DROP COLUMN IF EXISTS bebidas_preferidas, DROP COLUMN IF EXISTS presente_preferencia,
  DROP COLUMN IF EXISTS presentes_recebidos;
*/
