// A política de segurança do index.html só deixa o app falar com o Supabase de produção. No build dos testes ela passa a
// só deixar falar com o backend descartável: continua valendo por inteiro, e a produção fica proibida também no navegador.
import { readFileSync, writeFileSync } from 'node:fs';

const PRODUCAO = 'https://pgxfvjmuubtbowutlide.supabase.co';
const local = new URL(process.env.VITE_SUPABASE_URL ?? '');
if (!['127.0.0.1', 'localhost'].includes(local.hostname)) throw new Error(`o backend descartável tem de ser local: ${local.origin}`);

const html = readFileSync('dist/index.html', 'utf8');
if (!html.includes(`connect-src 'self' ${PRODUCAO} ${PRODUCAO.replace('https', 'wss')}`)) {
  throw new Error('connect-src do index.html mudou; ajuste scripts/ci/backend-descartavel/csp.mjs');
}
writeFileSync(
  'dist/index.html',
  html.replaceAll(PRODUCAO.replace('https', 'wss'), local.origin.replace('http', 'ws')).replaceAll(PRODUCAO, local.origin),
);
