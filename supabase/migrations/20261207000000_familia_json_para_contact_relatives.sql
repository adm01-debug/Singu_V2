-- UP MIGRATION
-- Descrição: família do contato num formato só.
--   - parentes estruturados (cônjuge, filhos, mãe, pai) → public.contact_relatives;
--   - public.contacts.family_info → só observação em texto livre.
--
-- Até aqui family_info recebia texto livre (formulário) e JSON: {"spouse","children"} (Ficha 360)
-- e {"nome_mae","nome_pai"} (importação). Esta migration copia os nomes desses JSON para
-- contact_relatives. NÃO altera nem apaga family_info: o original fica, e o front lê os formatos
-- antigos de forma tolerante (src/lib/familyInfo.ts).
-- Só vira parente o valor com ao menos 2 letras (ex.: só dígitos fica apenas em family_info).
-- Idempotente: não duplica parente já existente (mesmo contato + tipo + nome).

INSERT INTO public.contact_relatives (user_id, contact_id, name, relationship_type, notes)
SELECT c.user_id,
       c.id,
       btrim(p.nome),
       p.tipo,
       'Convertido de contacts.family_info (migration 20261207000000)'
  FROM public.contacts c
 CROSS JOIN LATERAL (
       -- cast protegido: texto livre ou JSON quebrado vira NULL em vez de erro
       SELECT CASE WHEN pg_input_is_valid(c.family_info, 'jsonb') THEN c.family_info::jsonb END AS j
     ) f
 CROSS JOIN LATERAL (
       SELECT 'mae'::text AS tipo, f.j ->> 'nome_mae' AS nome
       UNION ALL SELECT 'pai', f.j ->> 'nome_pai'
       UNION ALL SELECT 'conjuge', f.j ->> 'spouse'
       UNION ALL SELECT 'filho', e.valor
         FROM jsonb_array_elements_text(
                CASE WHEN jsonb_typeof(f.j -> 'children') = 'array' THEN f.j -> 'children' ELSE '[]'::jsonb END
              ) AS e(valor)
     ) p
 WHERE c.user_id IS NOT NULL
   AND c.family_info IS NOT NULL
   AND btrim(c.family_info) LIKE '{%'
   AND jsonb_typeof(f.j) = 'object'
   AND btrim(coalesce(p.nome, '')) ~ '[[:alpha:]].*[[:alpha:]]'
   AND NOT EXISTS (
         SELECT 1 FROM public.contact_relatives r
          WHERE r.contact_id = c.id
            AND r.relationship_type = p.tipo
            AND lower(btrim(r.name)) = lower(btrim(p.nome))
       );

COMMENT ON COLUMN public.contacts.family_info IS
  'Observação livre sobre a família (texto). Parentes estruturados (cônjuge, filhos, mãe, pai…) ficam em '
  'contact_relatives. JSON antigo ({spouse, children} / {nome_mae, nome_pai}) foi copiado para contact_relatives '
  'pela migration 20261207000000 e continua aqui, lido de forma tolerante. Não gravar JSON.';

-- DOWN MIGRATION (Rollback)
-- Remove só os parentes criados por esta migration (family_info nunca foi alterado).
/*
DELETE FROM public.contact_relatives
 WHERE notes = 'Convertido de contacts.family_info (migration 20261207000000)';
COMMENT ON COLUMN public.contacts.family_info IS NULL;
*/
