import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { spawn } from 'node:child_process';

export function portableEnvironment(root, inherited = process.env, platform = process.platform) {
  const env = { ...inherited };
  // Non ereditare account, endpoint o stato di un'altra sessione Codex.
  for (const key of Object.keys(env)) {
    if (/^(CODEX_|OPENAI_|CHATGPT_|NODE_OPTIONS$|NODE_PATH$)/i.test(key)) delete env[key];
  }
  const join = (...parts) => path.join(root, ...parts);
  Object.assign(env, {
    CODEX_HOME: join('config', '.codex'),
    // I binari Windows e Linux non condividono i checksum delle migrazioni SQLite.
    CODEX_SQLITE_HOME: join('config', '.codex-db', platform === 'win32' ? 'win' : 'linux'),
    CLAUDE_CONFIG_DIR: join('config', '.claude'),
    XDG_CONFIG_HOME: join('config'), XDG_CACHE_HOME: join('temp', 'cache'),
    XDG_DATA_HOME: join('temp', 'data'), XDG_STATE_HOME: join('temp', 'state'),
    TMPDIR: join('temp'), TMP: join('temp'), TEMP: join('temp'),
    NPM_CONFIG_CACHE: join('temp', 'npm-cache'), NODE_COMPILE_CACHE: join('temp', 'node-cache'),
    NERD_HERD_ROOT: root, NERD_HERD_REPORTS: join('temp', 'rapporti'),
  });
  if (platform === 'win32') {
    env.APPDATA = join('temp', 'appdata');
    env.LOCALAPPDATA = join('temp', 'localappdata');
  }
  // HOME/USERPROFILE restano quelli veri: la diagnosi deve riconoscere il PC.
  const pathKey = Object.keys(env).find(key => key.toUpperCase() === 'PATH') || 'PATH';
  env[pathKey] = `${path.dirname(process.execPath)}${platform === 'win32' ? ';' : ':'}${env[pathKey] || ''}`;
  return env;
}

export function prepareState(root, env) {
  for (const dir of ['config/.codex', 'temp', 'temp/rapporti', 'temp/lavori',
    'temp/cache', 'temp/data', 'temp/state', 'temp/npm-cache', 'temp/node-cache',
    'temp/appdata', 'temp/localappdata']) {
    fs.mkdirSync(path.join(root, dir), { recursive: true, mode: 0o700 });
  }
  const probe = path.join(env.TMPDIR, `.write-check-${process.pid}`);
  try {
    fs.writeFileSync(probe, '', { flag: 'wx', mode: 0o600 });
    fs.unlinkSync(probe);
    fs.accessSync(env.CODEX_HOME, fs.constants.W_OK);
    fs.mkdirSync(env.CODEX_SQLITE_HOME, { recursive: true, mode: 0o700 });
    fs.accessSync(env.CODEX_SQLITE_HOME, fs.constants.W_OK);
  } catch {
    throw new Error('Chiavetta non scrivibile: impossibile salvare accesso, sessioni e rapporti.');
  }
}

export function codexEntry(root, platform = process.platform, arch = process.arch) {
  if (arch !== 'x64' || !['linux', 'win32'].includes(platform)) {
    throw new Error('Questa chiavetta supporta Windows e Linux x64.');
  }
  const entry = path.join(root, 'tools', platform === 'win32' ? 'win' : 'linux',
    'codex', 'node_modules', '@openai', 'codex', 'bin', 'codex.js');
  if (!fs.existsSync(entry)) throw new Error('Codex portabile assente: esegui setup.sh sul PC di preparazione.');
  return entry;
}

export function authSummary(result) {
  // login status puo' includere parte della chiave: mai mostrarne l'output grezzo.
  if (result.error) return { ready: false, label: 'Verifica accesso non riuscita' };
  if (result.code !== 0) return { ready: false, label: 'Accesso da configurare' };
  const output = `${result.stdout}\n${result.stderr}`;
  if (/API key/i.test(output)) return { ready: true, label: 'Chiave API salvata · consumo separato' };
  if (/ChatGPT/i.test(output)) return { ready: true, label: 'Abbonamento ChatGPT · accesso salvato' };
  return { ready: true, label: 'Accesso salvato' };
}

export function codexArgs(args, platform = process.platform) {
  const config = ['-c', 'cli_auth_credentials_store="file"'];
  // La sandbox elevated crea utenti/regole sul PC: il launcher non la seleziona.
  if (platform === 'win32') config.push('-c', 'windows.sandbox="unelevated"');
  return [...config, ...args];
}

export function runCodex(entry, env, cwd, args, { input, capture = false, timeout = 0, onOutput } = {}) {
  return new Promise(resolve => {
    const child = spawn(process.execPath, [entry, ...codexArgs(args)], {
      env, cwd, shell: false,
      stdio: [input === undefined ? (capture ? 'ignore' : 'inherit') : 'pipe',
        capture || onOutput ? 'pipe' : 'inherit', capture || onOutput ? 'pipe' : 'inherit'],
    });
    let stdout = '', stderr = '', error;
    child.stdout?.setEncoding('utf8');
    child.stderr?.setEncoding('utf8');
    child.stdout?.on('data', chunk => {
      stdout = (stdout + chunk).slice(-65536);
      if (!capture) process.stdout.write(chunk);
      onOutput?.(chunk, 'stdout');
    });
    child.stderr?.on('data', chunk => {
      stderr = (stderr + chunk).slice(-65536);
      if (!capture) process.stderr.write(chunk);
      onOutput?.(chunk, 'stderr');
    });
    child.on('error', err => { error = err; });
    const onInterrupt = () => { child.kill('SIGINT'); };
    process.on('SIGINT', onInterrupt);
    const timer = timeout ? setTimeout(() => {
      error = new Error('timeout');
      child.kill();
    }, timeout) : undefined;
    child.on('close', code => {
      clearTimeout(timer);
      process.removeListener('SIGINT', onInterrupt);
      resolve({ code: code ?? 1, stdout, stderr, error });
    });
    if (input !== undefined) {
      child.stdin.on('error', () => {});
      child.stdin.end(input);
    }
  });
}

export function workDirectory(root) {
  const host = os.hostname().replace(/[^a-zA-Z0-9_-]/g, '_').slice(0,60);
  return fs.mkdtempSync(path.join(root, 'temp', 'lavori', `${host}-`));
}

export function sessionArgs(root, cwd, action = 'chat') {
  const procedures = path.join(root, 'config', '.claude', 'skills');
  const reports = path.join(root, 'temp', 'rapporti');
  const context = `Sei Nerd Herd, assistenza PC. Il PC da diagnosticare e' quello ospite. ` +
    `La cartella di lavoro ${JSON.stringify(cwd)} e' sulla chiavetta. ` +
    `Leggi le procedure in ${JSON.stringify(procedures)}. ` +
    `Salva i rapporti in ${JSON.stringify(reports)} solo dopo conferma del tecnico. ` +
    `Diagnosi in sola lettura; proponi le modifiche una per una e attendi conferma. `;
  const task = action === 'diagnosi' ? 'Usa la procedura diagnosi e raccogli il sintomo.' :
    action === 'rapporto' ? 'Usa la procedura rapporto. Chiedi quali risultati o sessione usare; non inventare interventi.' :
      'Chiedi al tecnico di quale assistenza ha bisogno.';
  return ['--cd', cwd, '--sandbox', 'read-only', '--ask-for-approval', 'on-request', context + task];
}
