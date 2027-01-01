import test from "node:test";
import assert from "node:assert/strict";
import { cpSync, mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fixture } from "./fixture.mjs";

test("snapshot aprovado atende pré-merge sem afirmar source/CI integrados", (t) => {
  const f = fixture(t);
  const home = join(f.root, "fixture-home"),
    store = join(home, ".local/share/repo-maintenance"),
    snapshot = join(store, "snapshots/fixture");
  mkdirSync(snapshot, { recursive: true });
  for (const rel of [
    "scripts",
    ".github",
    "package.json",
    "graphify.local.json",
  ])
    cpSync(join(f.root, rel), join(snapshot, rel), { recursive: true });
  f.write("package.json", '{"scripts":{}}');
  const config = {
    ...f.config,
    snapshot: { root: snapshot, ref: "1".repeat(40) },
  };
  const installed = join(store, "profiles/fixture.json");
  mkdirSync(dirname(installed), { recursive: true });
  writeFileSync(installed, JSON.stringify(config));
  const r = f.run(
    process.execPath,
    [
      join(snapshot, "scripts/automation.mjs"),
      "--root",
      f.root,
      "--config",
      installed,
      "doctor",
      "--static",
    ],
    { env: { ...process.env, HOME: home } },
  );
  assert.equal(r.status, 0, r.stderr + r.stdout);
  const health = JSON.parse(r.stdout);
  assert.equal(health.source, "installed_snapshot");
  assert.equal(health.ciActive, false);
  const outside = join(f.root, "outside.mjs");
  writeFileSync(outside, "process.exit(0)");
  config.entrypoint = outside;
  writeFileSync(installed, JSON.stringify(config));
  const blocked = f.run(
    process.execPath,
    [
      join(snapshot, "scripts/automation.mjs"),
      "--root",
      f.root,
      "--config",
      installed,
      "doctor",
      "--static",
    ],
    { env: { ...process.env, HOME: home } },
  );
  assert.equal(blocked.status, 1);
  assert.match(blocked.stdout, /fora do runtime instalado aprovado/);
});

test("ponte sem entrypoint versionado carrega o cache modular completo", (t) => {
  const f = fixture(t);
  f.install();
  f.write(
    "scripts/automation.mjs",
    'throw new Error("entrypoint original não deve executar");',
  );
  const cached = join(f.root, ".tools/repo-automation/runtime/automation.mjs");
  const result = f.run(process.execPath, [
    cached,
    "--root",
    f.root,
    "--config",
    join(f.root, "scripts/automation.config.json"),
    "hook",
    "reference-transaction",
    "--",
    "prepared",
  ]);
  assert.equal(result.status, 0, result.stderr + result.stdout);
});

test("hashes da ponte protegem helpers cached contra alteração de terceiro", (t) => {
  const f = fixture(t);
  f.install();
  f.write(
    ".tools/repo-automation/runtime/automation/common.mjs",
    'throw new Error("arquivo de terceiro");',
  );
  const doctor = f.cli("doctor", "--static");
  assert.notEqual(doctor.status, 0);
  assert.match(doctor.stdout + doctor.stderr, /ponte divergente/);
  const uninstall = f.cli("uninstall-hooks");
  assert.notEqual(uninstall.status, 0);
  assert.match(uninstall.stdout + uninstall.stderr, /terceiro/);
});

/** Hook instalado: runtime e registro vêm da cópia aprovada (main); a raiz é o ramo que está sendo enviado. */
function installedRuntime(t) {
  const f = fixture(t);
  const home = join(f.root, "fixture-home"),
    store = join(home, ".local/share/repo-maintenance"),
    snapshot = join(store, "snapshots/fixture"),
    installed = join(store, "profiles/fixture.json");
  mkdirSync(snapshot, { recursive: true });
  for (const rel of [
    "scripts",
    ".github",
    "package.json",
    "graphify.local.json",
  ])
    cpSync(join(f.root, rel), join(snapshot, rel), { recursive: true });
  mkdirSync(dirname(installed), { recursive: true });
  writeFileSync(
    installed,
    JSON.stringify({
      ...f.config,
      snapshot: { root: snapshot, ref: "1".repeat(40) },
    }),
  );
  const doctor = () => {
    const r = f.run(
      process.execPath,
      [
        join(snapshot, "scripts/automation.mjs"),
        "--root",
        f.root,
        "--config",
        installed,
        "doctor",
        "--static",
      ],
      { env: { ...process.env, HOME: home } },
    );
    return {
      status: r.status,
      issues: JSON.parse(r.stdout).issues || [],
      raw: r.stderr + r.stdout,
    };
  };
  const registro = (extra = {}) => ({
    id: "manual-novo",
    kind: "legacy",
    files: ["scripts/novo.py"],
    manual: ["python3", "scripts/novo.py"],
    triggers: ["manual"],
    reason: "Carga única, executada à mão com o ok do dono.",
    ...extra,
  });
  return { f, doctor, registro };
}

test("programa novo registrado no próprio ramo passa no hook instalado", (t) => {
  const { f, doctor, registro } = installedRuntime(t);
  assert.equal(doctor().status, 0, "sem mudança o ramo passa");
  f.write("scripts/novo.py", "print('novo')\n");
  f.config.registrations.push(registro());
  f.save();
  const r = doctor();
  assert.equal(r.status, 0, r.raw);
});

test("programa novo sem registro no ramo continua recusado", (t) => {
  const { f, doctor } = installedRuntime(t);
  f.write("scripts/novo.py", "print('novo')\n");
  const r = doctor();
  assert.equal(r.status, 1);
  assert.deepEqual(r.issues, ["script sem registro/gatilho: scripts/novo.py"]);
});

test("registro do ramo segue as mesmas regras: catch-all, arquivo ausente e JSON quebrado reprovam", (t) => {
  const { f, doctor, registro } = installedRuntime(t);
  f.write("scripts/novo.py", "print('novo')\n");
  f.config.registrations.push(registro({ files: ["scripts/**"] }));
  f.save();
  let r = doctor();
  assert.equal(r.status, 1);
  assert.match(r.issues.join("\n"), /arquivos exatos/);
  assert.match(
    r.issues.join("\n"),
    /script sem registro\/gatilho: scripts\/novo\.py/,
  );
  f.config.registrations.pop();
  f.config.registrations.push(
    registro({ files: ["scripts/novo.py", "scripts/sumiu.py"] }),
  );
  f.save();
  r = doctor();
  assert.equal(r.status, 1);
  assert.deepEqual(r.issues, [
    "arquivo ausente: scripts/sumiu.py",
    "registro sem arquivo: manual-novo/scripts/sumiu.py",
  ]);
  f.write("scripts/automation.config.json", "{ quebrado");
  assert.equal(doctor().status, 1);
});
