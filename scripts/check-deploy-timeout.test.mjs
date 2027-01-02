import { describe, test } from 'node:test';
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { cpSync, existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const slugs = ['health', 'system-health', 'voice-ai-health', 'email-pipeline-health'];
// VERIFY_DEPLOY_SCRIPT só existe para provar que este teste reprova uma cópia adulterada do script.
const ORIGEM = process.env.VERIFY_DEPLOY_SCRIPT || join(root, 'scripts/migration/functions/verify-deploy.sh');

// Prova, com o curl de verdade, que o prazo de 75 s do verify-deploy.sh é respeitado e que não há
// retry escondido somando espera. Por padrão o relógio roda em escala 1:10: o curl de teste confere
// que o script pediu exatamente `--max-time 75`, troca por 7.5 e o servidor local atrasa 1/10 do
// tempo. Esperar 76 s de relógio não provava nada a mais sobre o script (só sobre o curl) e custava
// 75 s em todo CI. A fronteira exata 74 s/76 s continua coberta, simulada, em
// check-publish-gates.test.mjs; aqui as respostas ficam a 0,5 s do limite para não oscilar em
// máquina carregada. Para a prova em tempo real (18/74/76 s): DEPLOY_TIMEOUT_TEMPO_REAL=1.
const TEMPO_REAL = process.env.DEPLOY_TIMEOUT_TEMPO_REAL === '1';
const ESCALA = TEMPO_REAL ? 1 : 10;
const CASOS = TEMPO_REAL ? [18, 74, 76] : [18, 70, 80];
const LIMITE = 75; // HEALTH_TIMEOUT_SECONDS do verify-deploy.sh
const REF = 'fixtureprojectref000'; // ref de mentira no formato de um project-ref real (o script valida o formato)
// Folga para o custo fixo do script (CLI falsa, 4 curls, 4 validações). Um retry somaria LIMITE/ESCALA inteiro.
// O comparativo e com o relogio do processo filho: o tempo de arranque do node, que varia
// demais na maquina de CI carregada, nao entra na conta do script.
const TETO = LIMITE / ESCALA + (TEMPO_REAL ? 15 : 5);
const RODAPE = 'FIM';

// Curl real, somente loopback; provas independentes executadas em paralelo.
describe('Prazo real dos health checks', { concurrency: true }, () => {
for (const seconds of CASOS) {
  test(`Publicação com curl real e resposta local em ${seconds}s${TEMPO_REAL ? '' : ' (escala 1:10)'}`, {
    timeout: 95000,
  }, async t => {
    const dir = mkdtempSync(join(tmpdir(), 'singu-deploy-timeout-'));
    t.after(() => rmSync(dir, { recursive: true, force: true }));
    const server = createServer((req, res) => {
      assert.equal(req.method, 'GET');
      assert.equal(req.headers.authorization, 'Bearer fixture-user');
      assert.equal(req.headers.apikey, 'fixture-anon');
      const delay = req.url.endsWith('/email-pipeline-health') ? (seconds * 1000) / ESCALA : 0;
      const timer = setTimeout(() => {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end('{"status":"healthy"}');
      }, delay);
      res.on('close', () => clearTimeout(timer));
    });
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    t.after(() => { server.closeAllConnections(); server.close(); });
    const port = server.address().port;
    const scripts = join(dir, 'scripts/migration/functions');
    const bin = join(dir, 'bin');
    mkdirSync(scripts, { recursive: true });
    mkdirSync(bin);
    // Função local de verdade = pasta com index.ts (pasta vazia não conta para o script).
    for (const slug of slugs) {
      mkdirSync(join(dir, 'supabase/functions', slug), { recursive: true });
      writeFileSync(join(dir, 'supabase/functions', slug, 'index.ts'), 'export {};\n');
    }
    const script = join(scripts, 'verify-deploy.sh');
    cpSync(ORIGEM, script);
    // O script carrega a biblioteca comum da pasta de cima (scripts/migration/_lib.sh), quando ela existe.
    const lib = join(root, 'scripts/migration/_lib.sh');
    if (existsSync(lib)) cpSync(lib, join(dir, 'scripts/migration/_lib.sh'));
    // .cjs: as duas CLI falsas sao CommonJS mesmo dentro da pasta, que herda o "type": "module"
    // do package.json do repositorio (sem isso o node recusa `require`); o nome sem extensao fica
    // como atalho, porque o node 20 nao acha `curl.cjs` ao chamar `curl` (o 22+ acha).
    writeFileSync(join(bin, 'supabase.cjs'), `#!/usr/bin/env node
      process.stdout.write(${JSON.stringify(JSON.stringify(slugs.map(slug => ({ slug, status: 'ACTIVE' }))))});
    `, { mode: 0o755 });
    writeFileSync(join(bin, 'curl.cjs'), `#!/usr/bin/env node
      const { spawnSync } = require('node:child_process');
      const { existsSync } = require('node:fs');
      const args = process.argv.slice(2).map(arg => arg.replace(
        'https://${REF}.supabase.co/functions/v1', 'http://127.0.0.1:${port}'));
      // O script tem de pedir exatamente o prazo combinado; só então o relógio é reduzido pela escala.
      const i = args.indexOf('--max-time');
      if (i === -1 || args[i + 1] !== '${LIMITE}') {
        console.error('curl de teste: esperado --max-time ${LIMITE}, veio ' + (i === -1 ? 'nada' : args[i + 1]));
        process.exit(2);
      }
      args[i + 1] = String(${LIMITE} / ${ESCALA});
      const curlBin = existsSync('/usr/bin/curl') ? '/usr/bin/curl' : 'curl';
      const result = spawnSync(curlBin, args, { stdio: 'inherit' });
      if (result.error) throw result.error;
      process.exit(result.status ?? 1);
    `, { mode: 0o755 });
    // Atalho sem extensao (o que o script chama): o node 20 nao tenta `.cjs` sozinho.
    for (const nome of ['supabase', 'curl']) {
      writeFileSync(join(bin, nome), `#!/usr/bin/env bash\nexec node "$(dirname "$0")/${nome}.cjs" "$@"\n`, { mode: 0o755 });
    }
    // O bash grava a hora de parede do fim no proprio stderr; /usr/bin/time nao serve
    // (nao esta em toda imagem) e o relogio do pai mede o arranque do node, que balanca na CI.
    // -e desliga o exit ao primeiro erro do shell (a hora de fim e gravada mesmo quando o script falha);
    // -f desliga a expansao de nome (nenhum glob, nenhuma leitura de diretorio no arranque).
    const start = performance.now();
    const child = spawn('bash', ['-c', `printf '${RODAPE} %s\\n' "$(date +%s.%N)" >&2; bash -ef "$1" --project-ref "$2"; s=$?; printf '${RODAPE} %s\\n' "$(date +%s.%N)" >&2; exit $s`,
      'prova', script, REF], {
      env: { ...process.env, PATH: `${bin}:${process.env.PATH}`,
        HEALTH_JWT: 'fixture-user', SUPABASE_ANON_KEY: 'fixture-anon' },
    });
    t.after(() => { if (child.exitCode === null) child.kill(); });
    let stdout = '', stderr = '';
    child.stdout.on('data', data => { stdout += data; });
    child.stderr.on('data', data => { stderr += data; });
    const status = await new Promise((resolve, reject) => {
      child.on('error', reject);
      child.on('close', resolve);
    });
    const total = (performance.now() - start) / 1000;
    const marcas = [...stderr.matchAll(new RegExp(`^${RODAPE} ([0-9.]+)$`, 'gm'))].map(m => Number(m[1]));
    assert.equal(marcas.length, 2, `o filho nao gravou as duas horas; durou ${total}s\n${stdout}${stderr}`);
    const [comeco, fim] = marcas;
    assert.ok(fim > comeco, `hora de fim anterior ao comeco; durou ${total}s`);
    const elapsed = fim - comeco;
    // Curl e servidor rodam na mesma maquina: 2 s a menos que o esperado ja seria um --max-time errado.
    const PISO = Math.max(0, seconds / ESCALA - (TEMPO_REAL ? 2 : 0.2));
    if (seconds < LIMITE) {
      assert.equal(status, 0, stdout + stderr);
      assert.equal((stdout.match(/HTTP 200, healthy/g) ?? []).length, 4);
      assert.ok(elapsed >= PISO && elapsed < TETO, `Duração: ${elapsed}s (relógio do pai: ${total}s)`);
    } else {
      assert.equal(status, 1, stdout + stderr);
      assert.match(stderr, /curl: \(28\)/);
      assert.match(stderr, /não consegui consultar email-pipeline-health/);
      assert.doesNotMatch(stdout, /^OK -/m);
      assert.ok(elapsed >= Math.max(0, LIMITE / ESCALA - (TEMPO_REAL ? 2 : 0.2)) && elapsed < TETO,
        `Duração: ${elapsed}s (relógio do pai: ${total}s)`);
    }
  });
}
});
