-- Resgatado de volume Docker orfao (esquema 4799210e9442); NAO e migration.
-- Itens: TRIGGER:espiao_depois, FUNCTION:espiao, TRIGGER:espiao_antes
-- Bancos de origem (exemplos): 191d08798f0e/postgres (+0)

CREATE FUNCTION public.espiao() RETURNS trigger
    LANGUAGE plpgsql
    AS $$ begin insert into public.disparos(op) values (tg_op); return new; end $$;
CREATE TRIGGER espiao_antes BEFORE INSERT ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.espiao();
CREATE TRIGGER espiao_depois AFTER INSERT ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.espiao();
