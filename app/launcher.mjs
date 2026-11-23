import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import readline from 'node:readline';
import { Writable } from 'node:stream';
import { deviceQrObserver } from './device-qr.mjs';
import { portableEnvironment, prepareState, codexEntry, authSummary, runCodex,
  workDirectory, sessionArgs } from './portable.mjs';

// Chiude readline prima di cedere il terminale a Codex, anche su Windows.
function ask(prompt, secret = false) {
  if (!process.stdin.isTTY) throw new Error('Il menu richiede un terminale interattivo. Usa --check per la verifica.');
  return new Promise(resolve => {
    let muted = false;
    const output = new Writable({ write(chunk, encoding, done) {
      if (!muted) process.stdout.write(chunk, encoding);
      done();
    } });
    const rl = readline.createInterface({ input: process.stdin, output, terminal: true, historySize: 0 });
    let finished = false;
    const finish = answer => {
      if (finished) return;
      finished = true;
      muted = false;
      rl.close();
      process.stdin.pause();
      if (secret) process.stdout.write('\n');
      resolve(answer);
    };
    rl.on('SIGINT', () => finish(null));
    rl.on('close', () => finish(null));
    rl.question(prompt, finish);
    muted = secret;
  });
}

function showBanner(root) {
  const columns = process.stdout.columns || 80;
  const rows = process.stdout.rows || 24;
  for (const name of ['banner.txt', 'banner-small.txt']) {
    let banner;
    try { banner = fs.readFileSync(path.join(root, name), 'utf8').trimEnd(); }
    catch { continue; }
    const lines = banner.split('\n');
    // Lascia spazio per stato, menu e prompt, senza tagliare il disegno.
    if (Math.max(...lines.map(line => line.length)) <= columns && lines.length + 15 <= rows) {
      process.stdout.write(banner + '\n');
      return;
    }
  }
  console.log('\n  == NERD HERD ==\n');
}

async function main() {
  const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  const flags = process.argv.slice(2);
  if (flags.some(flag => !['--check', '--codex', '--login', '--device-login', '--browser-login'].includes(flag)) || flags.length > 1) {
    throw new Error('Uso: start [--check | --codex | --login | --device-login | --browser-login]');
  }
  if (!flags.includes('--check')) showBanner(root);
  const entry = codexEntry(root);
  const env = portableEnvironment(root);
  prepareState(root, env);
  const invoke = (args, options) => runCodex(entry, env, root, args, options);
  const version = await invoke(['--version'], { capture: true, timeout: 15000 });
  if (version.code !== 0) throw new Error('Codex non parte: pacchetto incompleto o sistema incompatibile. Rilancia setup.sh sul PC di preparazione; su Linux controlla anche il mount noexec.');
  const status = async () => authSummary(await invoke(['login', 'status'], { capture: true, timeout: 15000 }));
  if (flags.includes('--check')) {
    console.log(`Node ${process.version} · ${version.stdout.trim()}\nDrive: ${root}\n${(await status()).label}`);
    console.log('Componenti avviabili e drive scrivibile. Validita online dell’accesso non verificata.');
    return;
  }
  const login = async (browser = false) => {
    console.log('Accesso salvato sulla chiavetta. Il nuovo accesso sostituisce quello precedente.');
    if (!browser) {
      console.log('Scansiona il QR o apri dal telefono il link mostrato da Codex, poi inserisci il codice.');
      console.log('Lascia aperto questo terminale fino alla conferma.');
    }
    const result = await invoke(['login', ...(browser ? [] : ['--device-auth'])],
      !browser && process.stdout.isTTY ? { onOutput: deviceQrObserver() } : undefined);
    if (result.code !== 0) {
      console.log(browser ? 'Login non completato. Puoi riprovare dal menu.' :
        'Login non completato. Verifica che l’accesso con codice dispositivo sia abilitato nelle impostazioni di sicurezza ChatGPT. Puoi riprovare oppure scegliere B per il browser di questo PC.');
    }
    return result.code;
  };
  if (flags.some(flag => ['--login', '--device-login', '--browser-login'].includes(flag))) {
    process.exitCode = await login(flags.includes('--browser-login'));
    return;
  }
  let cwd;
  const launch = async action => {
    if (!(await status()).ready) {
      console.log('\nConfigura prima l’accesso: A per ChatGPT dal telefono, K per API. B usa il browser di questo PC.');
      return;
    }
    cwd ||= workDirectory(root);
    const args = action === 'resume'
      ? ['--cd', cwd, '--sandbox', 'read-only', '--ask-for-approval', 'on-request', 'resume', '--all']
      : sessionArgs(root, cwd, action);
    const result = await runCodex(entry, env, cwd, args);
    if (result.code !== 0) console.log('\nCodex si e’ chiuso con un errore. Controlla il messaggio sopra; puoi riprovare o rifare il login.');
    return result.code;
  };
  if (flags.includes('--codex')) {
    if (!(await status()).ready) throw new Error('Accesso mancante. Avvia senza --codex e configura ChatGPT o API dal menu.');
    process.exitCode = await launch('chat');
    return;
  }
  for (;;) {
    const auth = await status();
    console.log(`\n  NERD HERD / assistenza PC\n  ${process.platform} x64 · ${version.stdout.trim()}\n  ${auth.label}\n  USB: ${root}\n`);
    console.log('  1  Apri Codex                 2  Diagnosi guidata\n  3  Riprendi sessione          4  Rapporto cliente\n  A  ChatGPT dal telefono       B  Browser di questo PC\n  K  Inserisci chiave API       L  Esci dall’account\n  P  Procedure disponibili     0  Chiudi\n');
    const choice = (await ask('  scelta> '))?.trim().toLowerCase();
    if (choice === null || choice === undefined || ['0', 'q', 'exit'].includes(choice)) break;
    if (['1', '2', '3', '4'].includes(choice)) {
      await launch({ 1: 'chat', 2: 'diagnosi', 3: 'resume', 4: 'rapporto' }[choice]);
    } else if (['a', 'd', 'b'].includes(choice)) {
      await login(choice === 'b');
    } else if (choice === 'k') {
      console.log('La chiave viene salvata sulla chiavetta. L’uso API si paga separatamente dall’abbonamento.');
      const key = (await ask('  Chiave API (nascosta, Invio annulla): ', true))?.trim();
      if (!key) continue;
      if (/\s/.test(key) || key === 'YOUR_KEY_HERE') { console.log('Chiave non valida.'); continue; }
      const result = await invoke(['login', '--with-api-key'], { input: `${key}\n`, capture: true, timeout: 30000 });
      console.log(result.code === 0 ? 'Chiave salvata. La disponibilita del servizio sara verificata alla prima richiesta.' : 'Salvataggio non riuscito. Controlla che il drive sia scrivibile e riprova.');
    } else if (choice === 'l') {
      if ((await ask('  Rimuovere l’accesso da questa chiavetta? Scrivi si: '))?.trim().toLowerCase() === 'si') {
        const result = await invoke(['logout'], { capture: true, timeout: 15000 });
        console.log(result.code === 0 ? 'Accesso rimosso dalla chiavetta.' : 'Logout non riuscito.');
      }
    } else if (choice === 'p') {
      const skills = path.join(root, 'config', '.claude', 'skills');
      console.log('\n  ' + fs.readdirSync(skills, { withFileTypes: true }).filter(item => item.isDirectory()).map(item => item.name).sort().join('\n  '));
    } else console.log('Scelta non valida.');
  }
  console.log('\nChiudi le sessioni ed espelli la chiavetta prima di scollegarla.');
}

main().catch(error => { console.error(`\nERRORE: ${error.message}`); process.exitCode = 1; });
