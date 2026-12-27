-- Numeração de proposta e de orçamento: as duas sequências existem em produção, mas nenhuma migration as cria.
--
-- generate_proposal_number (usada por create_proposal e pela tela de modelos) e generate_quote_number pedem o próximo
-- número a elas. Em banco recriado a partir das migrations as duas falham com "relation does not exist".
--
-- Em produção nada muda: IF NOT EXISTS mantém a sequência e o número em que ela está, e as permissões são as de hoje.

CREATE SEQUENCE IF NOT EXISTS public.proposal_number_seq START WITH 1000;
CREATE SEQUENCE IF NOT EXISTS public.quote_number_seq;

REVOKE ALL ON SEQUENCE public.proposal_number_seq, public.quote_number_seq FROM PUBLIC, anon, authenticated;
GRANT USAGE, SELECT ON SEQUENCE public.proposal_number_seq, public.quote_number_seq TO authenticated;
GRANT USAGE, SELECT, UPDATE ON SEQUENCE public.proposal_number_seq, public.quote_number_seq TO service_role;

-- DOWN (só em banco sem proposta nem orçamento; em produção as sequências já existiam antes desta migration):
--   DROP SEQUENCE IF EXISTS public.proposal_number_seq, public.quote_number_seq;
