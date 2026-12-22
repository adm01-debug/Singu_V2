-- Resgatado de volume Docker orfao (esquema 4a66246a9186); NAO e migration.
-- Itens: FUNCTION:vector_in
-- Bancos de origem (exemplos): f7e325bf98c3/mig_base (+0)

CREATE FUNCTION public.vector_in(text) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $_$SELECT $1$_$;
