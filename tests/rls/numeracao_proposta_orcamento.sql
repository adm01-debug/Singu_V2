-- Migration 20270101122000: proposta e orçamento têm numeração própria.
--   1. usuário logado e service_role conseguem o número da proposta, e dois seguidos não se repetem;
--   2. anônimo não usa nem lê a numeração, e usuário logado não a altera.
BEGIN;
DO $n$
DECLARE a text; b text; papel text; s text;
BEGIN
  FOREACH papel IN ARRAY ARRAY['authenticated', 'service_role'] LOOP
    EXECUTE format('SET LOCAL ROLE %I', papel);
    a := public.generate_proposal_number(); b := public.generate_proposal_number();
    RESET ROLE;
    IF a !~ '^PROP-\d{4}-\d{5}$' OR a = b THEN RAISE EXCEPTION '1. número de proposta inesperado para %: % e %', papel, a, b; END IF;
  END LOOP;
  FOREACH s IN ARRAY ARRAY['public.proposal_number_seq', 'public.quote_number_seq'] LOOP
    IF has_sequence_privilege('anon', s, 'USAGE') OR has_sequence_privilege('anon', s, 'SELECT') OR has_sequence_privilege('anon', s, 'UPDATE') THEN
      RAISE EXCEPTION '2. anônimo alcança %', s;
    END IF;
    IF has_sequence_privilege('authenticated', s, 'UPDATE') OR NOT has_sequence_privilege('authenticated', s, 'USAGE')
       OR NOT has_sequence_privilege('service_role', s, 'USAGE') THEN
      RAISE EXCEPTION '2. permissão de % diferente da esperada', s;
    END IF;
  END LOOP;
END $n$;
ROLLBACK;
