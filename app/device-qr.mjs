import qrcode from 'qrcode-terminal';
import { stripVTControlCharacters } from 'node:util';

export function terminalQr(url, columns = 80) {
  let small;
  qrcode.generate(url, { small: true }, output => { small = output.trimEnd(); });
  const rows = small.split('\n');
  // La libreria lascia un modulo di bordo; aggiungiamo una quiet zone di 4.
  const width = rows[0].length + 6;
  if (columns < width) return '\nAllarga il terminale per mostrare il QR, oppure apri il link sopra.\n';
  const white = '█'.repeat(width);
  const padded = [white, white, ...rows.map(row => `███${row}███`), white, white];
  // Colori espliciti: QR nero su bianco anche nei terminali con tema chiaro.
  return '\nScansiona dal telefono per aprire la pagina di accesso:\n' +
    padded.map(row => `\x1b[97;40m${row}\x1b[0m`).join('\n') +
    '\nPoi inserisci il codice dispositivo mostrato da Codex.\n\n';
}

export function deviceQrObserver({ write = text => process.stdout.write(text),
  columns = () => process.stdout.columns || 80, render = terminalQr } = {}) {
  const buffers = new Map();
  const shown = new Set();
  return (chunk, stream = 'stdout') => {
    const raw = ((buffers.get(stream) || '') + chunk).slice(-16384);
    buffers.set(stream, raw);
    const plain = stripVTControlCharacters(raw);
    // Attendi il delimitatore: una URL puo' arrivare in piu' chunk.
    for (const match of plain.matchAll(/https:\/\/[^\s<>"']+(?=[\s<>"'])/g)) {
      const link = match[0];
      let url;
      try { url = new URL(link); } catch { continue; }
      if (url.hostname !== 'auth.openai.com' || url.port || url.username || url.password ||
        !/^\/codex\/device\/?$/.test(url.pathname) || shown.has(link)) continue;
      shown.add(link);
      try { write(render(link, columns())); }
      catch { write('\nQR non disponibile: apri dal telefono il link mostrato da Codex.\n'); }
    }
  };
}
