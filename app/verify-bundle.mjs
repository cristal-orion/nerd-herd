import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';

const root = path.resolve(process.argv[2]);
const expected = process.argv[3];
for (const [platform, target, triple] of [
  ['linux', 'linux', 'x86_64-unknown-linux-musl'],
  ['win', 'win32', 'x86_64-pc-windows-msvc'],
]) {
  const pkg = path.join(root, 'tools', platform, 'codex', 'node_modules', '@openai', 'codex', 'package.json');
  const metadata = JSON.parse(fs.readFileSync(pkg, 'utf8'));
  if (metadata.version !== expected) throw new Error(`Codex ${platform}: versione ${metadata.version}, attesa ${expected}. Prepara una nuova cartella per aggiornare senza sovrascrivere i dati.`);
  const require = createRequire(pkg);
  let vendor;
  try { vendor = path.join(path.dirname(require.resolve(`@openai/codex-${target}-x64/package.json`)), 'vendor'); }
  catch { vendor = path.join(path.dirname(pkg), 'vendor'); }
  const executable = platform === 'win' ? 'codex.exe' : 'codex';
  const candidates = ['bin', 'codex'].map(dir => path.join(vendor, triple, dir, executable));
  const binary = candidates.find(file => fs.existsSync(file));
  if (!binary || fs.statSync(binary).size < 1024) throw new Error(`Binario nativo Codex ${platform} mancante. Non basta il wrapper JavaScript.`);
  const handle = fs.openSync(binary, 'r');
  const magic = Buffer.alloc(4);
  fs.readSync(handle, magic, 0, 4, 0);
  fs.closeSync(handle);
  if (platform === 'win' ? magic.toString('ascii', 0, 2) !== 'MZ' : !magic.equals(Buffer.from([127,69,76,70]))) {
    throw new Error(`Formato binario errato per ${platform}`);
  }
  console.log(`Codex ${platform} ${metadata.version}: wrapper e binario nativo presenti`);
}
if (!fs.existsSync(path.join(root, 'bin', 'win', 'node-v22.22.0-win-x64', 'node.exe'))) {
  throw new Error('Node Windows mancante');
}
