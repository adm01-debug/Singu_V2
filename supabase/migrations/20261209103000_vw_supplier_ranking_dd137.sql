-- DD-137: expoe rapidez de resposta e flexibilidade na view de ranking do fornecedor
-- (entram na nota com peso; sem elas a tela nao consegue mostrar os componentes).
-- CREATE OR REPLACE preserva a ordem das colunas existentes e so acrescenta no fim.

CREATE OR REPLACE VIEW public.vw_supplier_ranking AS
SELECT
  RANK() OVER (ORDER BY ss.score_geral DESC NULLS LAST) AS ranking,
  co.nome_crm AS fornecedor,
  co.cnpj,
  s.homologado,
  ss.score_geral,
  ss.score_preco,
  ss.score_prazo,
  ss.score_qualidade,
  ss.score_entrega,
  ss.classificacao,
  ss.segment_code,
  ss.trend,
  ss.total_avaliacoes,
  ss.ultima_avaliacao,
  ss.score_change,
  sqc.color AS segment_color,
  s.id AS supplier_id,
  s.company_id,
  e.score_rapidez,
  e.score_flexibilidade
FROM suppliers s
JOIN companies co ON co.id = s.company_id AND co.deleted_at IS NULL
LEFT JOIN supplier_scores ss ON ss.supplier_id = s.id
LEFT JOIN supplier_qualification_config sqc ON sqc.segment_code = ss.segment_code
LEFT JOIN (
  SELECT supplier_id,
         ROUND(AVG(nota_rapidez_resposta), 2) AS score_rapidez,
         ROUND(AVG(nota_flexibilidade), 2)   AS score_flexibilidade
  FROM supplier_evaluations
  GROUP BY supplier_id
) e ON e.supplier_id = s.id
ORDER BY ss.score_geral DESC NULLS LAST;

COMMENT ON VIEW public.vw_supplier_ranking IS 'DD-137: ranking do fornecedor. score_rapidez/score_flexibilidade = media 0-100 das avaliacoes (NULL = nao medida).'
