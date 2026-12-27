-- Prazo de lead em hora útil sem feriado nacional (migration 20270101140000), fixo e móvel.
BEGIN;
DO $prova$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT * FROM (VALUES
      ('véspera de Ano-Novo, sexta feriado', '2026-12-31 17:30-03', 1, '2027-01-04 08:30-03'),
      ('chega no feriado', '2027-01-01 10:00-03', 1, '2027-01-04 09:00-03'),
      ('carnaval, segunda e terça', '2027-02-05 17:00-03', 2, '2027-02-10 09:00-03'),
      ('Sexta-feira Santa', '2027-03-25 17:30-03', 1, '2027-03-29 08:30-03'),
      ('Corpus Christi, quinta', '2027-05-26 17:30-03', 1, '2027-05-28 08:30-03'),
      ('dia comum', '2027-01-11 06:00-03', 1, '2027-01-11 09:00-03')) t(caso, inicio, horas, esperado) LOOP
    IF public.fn_prazo_horas_uteis(r.inicio::timestamptz, r.horas) IS DISTINCT FROM r.esperado::timestamptz THEN
      RAISE EXCEPTION '%: esperado %, veio %', r.caso, r.esperado, public.fn_prazo_horas_uteis(r.inicio::timestamptz, r.horas);
    END IF;
  END LOOP;
END $prova$;
SELECT 'feriado_no_prazo: OK' AS result;
ROLLBACK;
