import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';
import {
  CATALOG_DB_COLUMNS,
  MAX_CANDIDATES_PER_CONTACT,
  MIN_CANDIDATES_PER_CONTACT,
  buildCatalog,
  buildFallbackOrder,
  buildKeywordIndex,
  candidatesFor,
  fromDbRow,
  keywordsFrom,
  normalizeText,
  priceOf,
  targetScoreForPrice,
  type ProductRow,
} from '../../supabase/functions/generate-offer-suggestions/catalog';

function product(overrides: Partial<ProductRow> & { name: string }): ProductRow {
  return {
    category_name: 'Brindes',
    sale_price: 100,
    stock_quantity: 10,
    order_count: 0,
    ...overrides,
  };
}

describe('normalizeText e keywordsFrom', () => {
  it('remove acento e caixa para o casamento entre nome de produto e conversa', () => {
    expect(normalizeText('Caneca Café PREMIUM')).toBe('caneca cafe premium');
    expect(keywordsFrom('Copo Térmico 500ml')).toContain('termico');
  });

  it('descarta palavras curtas que nao discriminam produto', () => {
    const tokens = keywordsFrom('de com kit cor caneca');
    expect(tokens).not.toContain('de');
    expect(tokens).not.toContain('kit');
    expect(tokens).toContain('caneca');
  });
});

describe('leitura de public.products', () => {
  it('só pede colunas que existem na tabela do Singu', () => {
    const tipos = readFileSync(resolve(__dirname, '../../src/integrations/supabase/types.ts'), 'utf8');
    const inicio = tipos.indexOf('\n      products: {\n        Row: {');
    const existentes = tipos.slice(inicio, tipos.indexOf('}', inicio)).split('\n').map((l) => l.trim().split(':')[0]);
    expect(existentes).toContain('sku');
    for (const coluna of CATALOG_DB_COLUMNS.split(', ')) expect(existentes).toContain(coluna);
  });

  it('leva preço, estoque e o que está em metadata para o motor', () => {
    const lido = fromDbRow({
      name: 'Squeeze Inox', category: 'Squeeze | Garrafas', unit_price: 42, stock_qty: 7,
      metadata: { order_count: 3, target_audience: ['academias'], use_cases: null, key_benefits: null, tags: [{ name: 'fitness' }] },
    });
    expect(priceOf(lido)).toBe(42);
    expect(lido.stock_quantity).toBe(7);
    expect(buildFallbackOrder([lido])).toEqual([0]);
    const [item] = buildCatalog([lido]);
    expect(item.category).toBe('Squeeze | Garrafas');
    expect(item.keywords).toEqual(expect.arrayContaining(['squeeze', 'garrafas', 'academias', 'fitness']));
  });

  it('aceita produto sem metadata', () => {
    const lido = fromDbRow({ name: 'Caneta', category: null, unit_price: 2, stock_qty: null, metadata: null });
    expect(buildCatalog([lido])).toHaveLength(1);
  });
});

describe('buildCatalog', () => {
  it('mapeia produto real e ignora linha sem nome', () => {
    const catalog = buildCatalog([
      product({ name: 'Caneca plástica PP 400ml', category_name: 'Bebidas', sale_price: 11.44 }),
      product({ name: '   ' }),
    ]);
    expect(catalog).toHaveLength(1);
    expect(catalog[0].name).toBe('Caneca plástica PP 400ml');
    expect(catalog[0].category).toBe('Bebidas');
  });

  it('usa categoria neutra quando o ERP nao informa categoria', () => {
    const catalog = buildCatalog([product({ name: 'Squeeze 500ml', category_name: null })]);
    expect(catalog[0].category).toBe('Outros');
  });

  it('aproveita target_audience/use_cases do ERP como palavra-chave', () => {
    const catalog = buildCatalog([
      product({
        name: 'Kit Corporativo',
        target_audience: ['eventos corporativos'],
        use_cases: ['onboarding'],
      }),
    ]);
    expect(catalog[0].keywords).toContain('corporativos');
    expect(catalog[0].keywords).toContain('onboarding');
  });

  it('escala a exigencia de relacionamento com o preco do produto', () => {
    expect(targetScoreForPrice(40)).toBe(45);
    expect(targetScoreForPrice(120)).toBe(55);
    expect(targetScoreForPrice(300)).toBe(65);
    expect(targetScoreForPrice(900)).toBe(75);
    expect(targetScoreForPrice(null)).toBe(55);
  });

  it('usa suggested_price quando o ERP nao tem sale_price', () => {
    expect(priceOf(product({ name: 'Sem sale', sale_price: null, suggested_price: 85 }))).toBe(85);
    expect(priceOf(product({ name: 'Sem preco', sale_price: null, suggested_price: null }))).toBeNull();
    const catalog = buildCatalog([product({ name: 'Brinde caro', sale_price: null, suggested_price: 900 })]);
    expect(catalog[0].targetScore).toBe(75);
  });

  it('le tags jsonb do ERP como palavra-chave', () => {
    const catalog = buildCatalog([
      product({ name: 'Kit Boas-Vindas', tags: [{ name: 'home office' }, 'sustentavel'] }),
    ]);
    expect(catalog[0].keywords).toContain('office');
    expect(catalog[0].keywords).toContain('sustentavel');
  });
});

describe('candidatesFor', () => {
  const products = [
    product({ name: 'Caneca Personalizada', order_count: 900 }),
    product({ name: 'Garrafa Térmica 500ml', order_count: 5 }),
    product({ name: 'Camiseta Polo', order_count: 400 }),
    product({ name: 'Pen Drive 8GB', order_count: 300 }),
    product({ name: 'Agenda Executiva', order_count: 200 }),
    product({ name: 'Squeeze 750ml', order_count: 100 }),
    product({ name: 'Chaveiro Metal', order_count: 50 }),
  ];
  const catalog = buildCatalog(products);
  const index = buildKeywordIndex(catalog);
  const fallback = buildFallbackOrder(products);

  it('prioriza o produto que casa com o contexto do contato', () => {
    const chosen = candidatesFor(normalizeText('quero uma garrafa termica para o time'), catalog, index, fallback);
    expect(chosen[0].name).toBe('Garrafa Térmica 500ml');
  });

  it('completa com os produtos de maior giro quando o contexto nao casa nada', () => {
    const chosen = candidatesFor(normalizeText('assunto sem relacao alguma'), catalog, index, fallback);
    expect(chosen).toHaveLength(MIN_CANDIDATES_PER_CONTACT);
    expect(chosen.map((item) => item.name)).toContain('Caneca Personalizada');
  });

  it('nunca devolve mais que o teto de candidatos por contato', () => {
    const many = Array.from({ length: 40 }, (_item, position) =>
      product({ name: `Caneca Modelo ${position}` }),
    );
    const bigCatalog = buildCatalog(many);
    const chosen = candidatesFor('caneca', bigCatalog, buildKeywordIndex(bigCatalog), buildFallbackOrder(many));
    expect(chosen.length).toBeLessThanOrEqual(MAX_CANDIDATES_PER_CONTACT);
  });
});

describe('buildFallbackOrder', () => {
  it('ordena por giro e ignora produto sem preco valido', () => {
    const rows = [
      product({ name: 'Sem preco', sale_price: null, suggested_price: null, order_count: 9999 }),
      product({ name: 'Gira muito', sale_price: 10, order_count: 800 }),
      product({ name: 'Gira pouco', sale_price: 10, order_count: 1 }),
    ];
    const order = buildFallbackOrder(rows);
    expect(order[0]).toBe(1);
    expect(order).not.toContain(0);
  });
});
