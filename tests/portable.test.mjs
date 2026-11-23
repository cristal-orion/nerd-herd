import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { portableEnvironment, prepareState, codexEntry, codexArgs, authSummary,
  runCodex, sessionArgs, workDirectory } from '../app/portable.mjs';
import { deviceQrObserver } from '../app/device-qr.mjs';

const fixture = fileURLToPath(new URL('./fixtures/codex.mjs', import.meta.url));
function drive(t) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'nerd herd & ! test-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  return root;
}

test('account e cache del cliente non vengono ereditati; il profilo reale rimane riconoscibile', t => {
  const root = drive(t);
  const inherited = { HOME: '/customer', USERPROFILE: 'C:\\Users\\customer', PATH: '/usr/bin',
    OPENAI_API_KEY: 'host-secret', OPENAI_BASE_URL: 'https://other.invalid',
    CODEX_HOME: '/host-codex', CODEX_SQLITE_HOME: '/host-codex/db',
    CODEX_THREAD_ID: 'host-thread', NODE_OPTIONS: '--inspect' };
  const env = portableEnvironment(root, inherited);
  assert.equal(env.HOME, inherited.HOME);
  assert.equal(env.USERPROFILE, inherited.USERPROFILE);
  assert.equal(env.OPENAI_API_KEY, undefined);
  assert.equal(env.OPENAI_BASE_URL, undefined);
  assert.equal(env.CODEX_THREAD_ID, undefined);
  assert.equal(env.NODE_OPTIONS, undefined);
  assert.equal(env.CODEX_HOME, path.join(root, 'config/.codex'));
  for (const key of ['TMPDIR', 'TEMP', 'TMP', 'XDG_CACHE_HOME', 'XDG_STATE_HOME']) assert.ok(env[key].startsWith(root));
  assert.equal(inherited.OPENAI_API_KEY, 'host-secret');
});

test('Windows ridirige AppData e usa la sandbox senza elevazione', t => {
  const root = drive(t);
  const env = portableEnvironment(root, { Path: 'C:\\Windows' }, 'win32');
  assert.ok(env.APPDATA.startsWith(root));
  assert.ok(env.LOCALAPPDATA.startsWith(root));
  assert.equal(env.PATH, undefined);
  assert.ok(env.Path.endsWith(';C:\\Windows'));
  assert.ok(codexArgs(['login'], 'win32').includes('windows.sandbox="unelevated"'));
  assert.ok(codexArgs(['login'], 'win32').includes('cli_auth_credentials_store="file"'));
});

test('Windows e Linux hanno database separati ma condividono accesso e sessioni', t => {
  const root = drive(t);
  const linux = portableEnvironment(root, { CODEX_SQLITE_HOME: '/host/db' }, 'linux');
  const win = portableEnvironment(root, { CODEX_SQLITE_HOME: '/host/db' }, 'win32');
  assert.equal(linux.CODEX_HOME, win.CODEX_HOME);
  assert.equal(linux.CODEX_SQLITE_HOME, path.join(root, 'config/.codex-db/linux'));
  assert.equal(win.CODEX_SQLITE_HOME, path.join(root, 'config/.codex-db/win'));
  prepareState(root, linux);
  fs.writeFileSync(path.join(linux.CODEX_SQLITE_HOME, 'state_5.sqlite'), 'linux database sentinel');
  prepareState(root, win);
  assert.deepEqual(fs.readdirSync(win.CODEX_SQLITE_HOME), []);
  assert.equal(fs.readFileSync(path.join(linux.CODEX_SQLITE_HOME, 'state_5.sqlite'), 'utf8'), 'linux database sentinel');
});

test('non cerca mai Codex sul PATH quando manca dal drive', t => {
  const root = drive(t);
  assert.throws(() => codexEntry(root), /assente/);
  assert.throws(() => codexEntry(root, 'linux', 'arm64'), /x64/);
  assert.throws(() => codexEntry(root, 'darwin', 'x64'), /x64/);
});

test('stato account non espone la chiave e distingue verifica fallita', () => {
  const api = authSummary({ code: 0, stdout: '', stderr: 'Logged in using an API key - sk-fake-secret' });
  assert.equal(api.ready, true);
  assert.ok(!JSON.stringify(api).includes('sk-fake-secret'));
  assert.match(api.label, /API/);
  assert.match(authSummary({ code: 0, stderr: 'Logged in using ChatGPT' }).label, /ChatGPT/);
  assert.equal(authSummary({ code: 1 }).ready, false);
  assert.equal(authSummary({ code: 0, error: new Error('timeout') }).ready, false);
});

test('preparazione ripetuta conserva credenziali, sessioni e rapporti', t => {
  const root = drive(t);
  const env = portableEnvironment(root);
  prepareState(root, env);
  const authFile = path.join(env.CODEX_HOME, 'auth.json');
  fs.writeFileSync(authFile, 'test-only-sentinel');
  const report = path.join(root, 'temp/rapporti/report.md');
  fs.writeFileSync(report, 'Existing report');
  prepareState(root, env);
  assert.equal(fs.readFileSync(authFile, 'utf8'), 'test-only-sentinel');
  assert.equal(fs.readFileSync(report, 'utf8'), 'Existing report');
  assert.notEqual(workDirectory(root), workDirectory(root));
});

test('API via stdin, percorsi con spazi/metacaratteri e credenziali solo USB', async t => {
  const root = drive(t);
  const env = portableEnvironment(root, { ...process.env, OPENAI_API_KEY: 'host-secret' });
  prepareState(root, env);
  const entry = path.join(root, 'codex fixture.mjs');
  fs.copyFileSync(fixture, entry);
  const key = 'sk-test-only-$()&!';
  const result = await runCodex(entry, env, root, ['login', '--with-api-key'], { input: key + '\n', capture: true });
  assert.equal(result.code, 0);
  const actual = JSON.parse(result.stdout);
  assert.equal(actual.input, key + '\n');
  assert.ok(!actual.args.join(' ').includes(key));
  assert.equal(actual.inheritedKey, null);
  assert.equal(actual.codexHome, env.CODEX_HOME);
  assert.equal(actual.cwd, root);
  assert.ok(actual.args.includes('cli_auth_credentials_store="file"'));
});

test('timeout del controllo non blocca il menu', async t => {
  const root = drive(t);
  const env = portableEnvironment(root);
  prepareState(root, env);
  const result = await runCodex(fixture, env, root, ['--hang'], { capture: true, timeout: 150 });
  assert.match(result.error.message, /timeout/);
  assert.equal(authSummary(result).ready, false);
});

test('il login mantiene link e codice mentre il QR segue l’output del processo', async t => {
  const root = drive(t);
  const env = portableEnvironment(root);
  prepareState(root, env);
  const qr = [];
  const result = await runCodex(fixture, env, root, ['login', '--device-auth'], {
    capture: true,
    onOutput: deviceQrObserver({ write: text => qr.push(text) }),
  });
  assert.equal(result.code, 0);
  assert.match(result.stderr, /https:\/\/auth.openai.com\/codex\/device/);
  assert.match(result.stdout, /XXXX-YYYY/);
  assert.equal(qr.length, 1);
  assert.match(qr[0], /Scansiona dal telefono/);
});

test('trasferimento su altro percorso ricostruisce tutti i riferimenti', t => {
  const first = drive(t), second = drive(t);
  const env = portableEnvironment(second, portableEnvironment(first));
  const args = sessionArgs(second, path.join(second, 'temp/lavori/test'), 'diagnosi');
  assert.ok(!JSON.stringify(args).includes(first));
  assert.equal(env.CODEX_HOME, path.join(second, 'config/.codex'));
  assert.equal(env.CODEX_SQLITE_HOME, path.join(second, 'config/.codex-db/linux'));
  assert.ok(args.includes('read-only'));
  assert.ok(args.includes('on-request'));
  assert.ok(!args.includes('--dangerously-bypass-approvals-and-sandbox'));
  assert.match(args.at(-1), /diagnosi/);
  assert.ok(args.at(-1).includes(path.join(second, 'config/.claude/skills')));
});
