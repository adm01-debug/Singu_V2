import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// bitrix-extract-companies v2-hardened
// verify_jwt=false + x-cron-secret header (for scheduled extraction jobs)
// Webhook vem do ambiente (BITRIX_WEBHOOK_URL). Antes era uma constante com
// o webhook de producao em texto claro, versionado no repo.
const B24_WEBHOOK = Deno.env.get('BITRIX_WEBHOOK_URL') ?? '';
const BATCH_SIZE = 50;
const DELAY_MS = 600;
function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let result = 0;
  for(let i = 0; i < a.length; i++)result |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return result === 0;
}
function requireCronSecret(req) {
  const secret = Deno.env.get('CRON_SECRET');
  if (!secret) return new Response(JSON.stringify({
    error: 'CRON_SECRET not configured'
  }), {
    status: 500,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  const provided = req.headers.get('x-cron-secret');
  if (!provided || !constantTimeEqual(provided, secret)) return new Response(JSON.stringify({
    error: 'Unauthorized'
  }), {
    status: 401,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  return null;
}
function extractFirst(field) {
  if (!field) return null;
  if (Array.isArray(field) && field.length > 0) return field[0].VALUE || null;
  if (typeof field === 'string') return field;
  return null;
}
async function fetchPage(titleFilter, start) {
  const body = {
    select: [
      'ID',
      'TITLE',
      'PHONE',
      'EMAIL',
      'WEB'
    ],
    filter: {
      '%TITLE': titleFilter
    },
    start,
    order: {
      ID: 'ASC'
    }
  };
  if (!B24_WEBHOOK) {
    throw new Error('BITRIX_WEBHOOK_URL ausente: configure a env da edge antes de extrair empresas.');
  }
  const resp = await fetch(`${B24_WEBHOOK}crm.company.list.json`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json'
    },
    body: JSON.stringify(body)
  });
  const data = await resp.json();
  return {
    items: data.result || [],
    total: data.total || 0,
    next: data.next ?? null
  };
}
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': '*',
  'Content-Type': 'application/json'
};
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    status: 204,
    headers: CORS
  });
  // Security: require x-cron-secret header
  const authError = requireCronSecret(req);
  if (authError) return authError;
  const { filter = 'SICOOB PA' } = await req.json().catch(()=>({}));
  const supabase = createClient(Deno.env.get('SUPABASE_URL'), Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'));
  await supabase.from('staging_bitrix_companies').delete().neq('bitrix_id', 0);
  let start = 0;
  let totalExtracted = 0;
  let totalBitrix = 0;
  let pages = 0;
  while(true){
    const { items, total, next } = await fetchPage(filter, start);
    totalBitrix = total;
    pages++;
    if (items.length === 0) break;
    const rows = items.map((c)=>({
        bitrix_id: parseInt(c.ID),
        title: c.TITLE || '',
        phone: extractFirst(c.PHONE),
        email: extractFirst(c.EMAIL),
        web: extractFirst(c.WEB)
      }));
    const { error } = await supabase.from('staging_bitrix_companies').upsert(rows, {
      onConflict: 'bitrix_id'
    });
    if (error) return new Response(JSON.stringify({
      error: error.message,
      pages,
      totalExtracted
    }), {
      status: 500,
      headers: CORS
    });
    totalExtracted += rows.length;
    if (next === null || next === undefined) break;
    start = next;
    await new Promise((r)=>setTimeout(r, DELAY_MS));
  }
  return new Response(JSON.stringify({
    ok: true,
    version: 'v2-hardened',
    filter,
    total_bitrix: totalBitrix,
    total_extracted: totalExtracted,
    pages
  }), {
    headers: CORS
  });
});
