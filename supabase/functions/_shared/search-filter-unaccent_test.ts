import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { buildSearchFilter, buildUnaccentSearchFilter } from "./search-filter.ts";

// FRON-052: a busca da carteira era ilike puro e perdia "Joao" para "João".

Deno.test("busca sem acento normaliza cada coluna e mantem o filtro como um valor so", () => {
  assertEquals(
    buildUnaccentSearchFilter("Maria Silva", ["full_name_unaccent"]),
    'public.immutable_unaccent(lower(full_name)).ilike."%Maria Silva%"',
  );
});

Deno.test("busca composta sem acento exige todas as palavras", () => {
  assertEquals(
    buildUnaccentSearchFilter("Maria Silva", ["full_name_unaccent", "email_unaccent"], true),
    'and(or(public.immutable_unaccent(lower(full_name)).ilike."%Maria%",public.immutable_unaccent(lower(email)).ilike."%Maria%"),' +
      'or(public.immutable_unaccent(lower(full_name)).ilike."%Silva%",public.immutable_unaccent(lower(email)).ilike."%Silva%"))',
  );
});

Deno.test("filtro sem acento nao amplia a expressao (virgula e aspas ficam no valor)", () => {
  assertEquals(
    buildUnaccentSearchFilter("Silva,user_id.neq.x", ["full_name_unaccent"]),
    'public.immutable_unaccent(lower(full_name)).ilike."%Silva,user_id.neq.x%"',
  );
  assertEquals(
    buildUnaccentSearchFilter('Maria"', ["full_name_unaccent"]),
    String.raw`public.immutable_unaccent(lower(full_name)).ilike."%Maria\"%"`,
  );
});

Deno.test("filtro antigo continua identico (compatibilidade do proxy)", () => {
  assertEquals(
    buildSearchFilter(" Maria Silva ", ["first_name"]),
    'first_name.ilike."%Maria Silva%"',
  );
});
