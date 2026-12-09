import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M39 Product Description Generator v2-hardened
// verify_jwt=true
const TEMPLATES = {
  catalogo: `Crie uma descri\u00e7\u00e3o comercial atraente para cat\u00e1logo de brindes promocionais.\nDados do produto: {product_data}\nA descri\u00e7\u00e3o deve ter 2-3 frases, destacar benef\u00edcios para personaliza\u00e7\u00e3o corporativa e uso di\u00e1rio.\nN\u00e3o use superlativos exagerados. Tom profissional e objetivo.`,
  ecommerce: `Crie uma descri\u00e7\u00e3o para e-commerce de brinde promocional.\nDados: {product_data}\nInclua: descri\u00e7\u00e3o curta (1 frase), descri\u00e7\u00e3o longa (3-4 frases), 5 bullet points de caracter\u00edsticas.`,
  whatsapp: `Crie uma descri\u00e7\u00e3o curta e direta para enviar via WhatsApp.\nDados: {product_data}\nM\u00e1ximo 3 linhas. Use emojis moderadamente. Tom amig\u00e1vel e profissional.`,
  social: `Crie uma legenda para post de rede social sobre este brinde.\nDados: {product_data}\nTom engajante, com CTA. Inclua hashtags relevantes.`
};
function buildProductData(product) {
  const parts = [];
  if (product.name) parts.push(`Nome: ${product.name}`);
  if (product.material) parts.push(`Material: ${product.material}`);
  if (product.color) parts.push(`Cor: ${product.color}`);
  if (product.size) parts.push(`Tamanho: ${product.size}`);
  if (product.weight) parts.push(`Peso: ${product.weight}`);
  if (product.capacity) parts.push(`Capacidade: ${product.capacity}`);
  if (product.engraving_methods) parts.push(`Grava\u00e7\u00e3o: ${product.engraving_methods}`);
  if (product.min_quantity) parts.push(`Qtd m\u00ednima: ${product.min_quantity}`);
  if (product.price_range) parts.push(`Faixa de pre\u00e7o: ${product.price_range}`);
  if (product.category) parts.push(`Categoria: ${product.category}`);
  if (product.features) parts.push(`Caracter\u00edsticas: ${product.features}`);
  return parts.join('\n');
}
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    }
  });
  if (req.method === 'GET') return new Response(JSON.stringify({
    templates: Object.keys(TEMPLATES),
    fields: [
      'name',
      'material',
      'color',
      'size',
      'weight',
      'capacity',
      'engraving_methods',
      'min_quantity',
      'price_range',
      'category',
      'features'
    ],
    version: 'v2-hardened'
  }), {
    headers: {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*'
    }
  });
  try {
    const { product, template = 'catalogo', custom_prompt } = await req.json();
    if (!product) return new Response(JSON.stringify({
      error: 'product object required'
    }), {
      status: 400
    });
    const productData = buildProductData(product);
    const prompt = custom_prompt || TEMPLATES[template]?.replace('{product_data}', productData) || TEMPLATES.catalogo.replace('{product_data}', productData);
    const url = `${Deno.env.get('SUPABASE_URL')}/functions/v1/llm-gateway`;
    try {
      const r = await fetch(url, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({
          model: 'claude-haiku-4-5-20251001',
          provider: 'anthropic',
          messages: [
            {
              role: 'system',
              content: 'Voc\u00ea \u00e9 um copywriter especializado em brindes promocionais brasileiros. Escreva em PT-BR.'
            },
            {
              role: 'user',
              content: prompt
            }
          ],
          temperature: 0.7,
          max_tokens: 500,
          workspace_id: ''
        })
      });
      const d = await r.json();
      return new Response(JSON.stringify({
        description: d.content || d.choices?.[0]?.message?.content || '',
        template,
        product_data: productData,
        model_used: 'claude-haiku-4-5-20251001',
        version: 'v2-hardened'
      }), {
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*'
        }
      });
    } catch  {
      const fallback = `${product.name || 'Produto'} - ${product.material ? `Fabricado em ${product.material}` : 'Material premium'}${product.color ? `, cor ${product.color}` : ''}. Ideal para personaliza\u00e7\u00e3o corporativa${product.engraving_methods ? ` com ${product.engraving_methods}` : ''}. ${product.min_quantity ? `Quantidade m\u00ednima: ${product.min_quantity} unidades.` : ''}`;
      return new Response(JSON.stringify({
        description: fallback,
        template: 'fallback',
        note: 'LLM unavailable, using template'
      }), {
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*'
        }
      });
    }
  } catch (e) {
    return new Response(JSON.stringify({
      error: e instanceof Error ? e.message : 'Error'
    }), {
      status: 500
    });
  }
});
