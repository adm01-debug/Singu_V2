import { test } from '@playwright/test';
import { loginWithTestUser, readSessionToken } from './support/auth';
import { limparResiduosDeJornada, arquivarContatoDeJornada } from './support/contacts';
import { existsSync, readdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

test('probe higiene', async ({ page }) => {
  await loginWithTestUser(page);
  const dir = join(tmpdir(), 'singu-e2e-auth');
  console.log('DIR_EXISTS=' + existsSync(dir) + ' FILES=' + JSON.stringify(existsSync(dir) ? readdirSync(dir) : []));
  const t = readSessionToken();
  console.log('TOKEN=' + (t.accessToken ? 'ok' : 'vazio') + ' USER=' + t.userId + ' URL=' + t.supabaseUrl);
  if (t.accessToken && t.supabaseUrl) {
    const r = await fetch(`${t.supabaseUrl}/rest/v1/contacts?select=id&user_id=eq.${t.userId}&deleted_at=is.null&limit=500`, { headers: { apikey: t.accessToken, Authorization: `Bearer ${t.accessToken}` } });
    console.log('GET=' + r.status + ' ' + (await r.text()).slice(0, 200));
  }
  console.log('LIMPOS=' + await limparResiduosDeJornada());
});
