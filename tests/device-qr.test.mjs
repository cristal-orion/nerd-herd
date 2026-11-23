import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { stripVTControlCharacters } from 'node:util';
import { deviceQrObserver, terminalQr } from '../app/device-qr.mjs';

const require = createRequire(new URL('../app/package.json', import.meta.url));
const jsQR = require('jsqr');
const link = 'https://auth.openai.com/codex/device';

test('il QR stampato si decodifica nel link corretto con un decoder indipendente', () => {
  const text = terminalQr(link);
  const rows = stripVTControlCharacters(text).split('\n').filter(row => /^[█▀▄ ]+$/.test(row));
  const scale = 6;
  const width = rows[0].length * scale, height = rows.length * 2 * scale;
  const pixels = new Uint8ClampedArray(width * height * 4);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const character = rows[Math.floor(y / (2 * scale))][Math.floor(x / scale)];
      const top = Math.floor(y / scale) % 2 === 0;
      const white = character === '█' || character === (top ? '▀' : '▄');
      const i = (y * width + x) * 4;
      pixels[i] = pixels[i + 1] = pixels[i + 2] = white ? 255 : 0;
      pixels[i + 3] = 255;
    }
  }
  assert.equal(jsQR(pixels, width, height)?.data, link);
  assert.ok(text.includes('\x1b[97;40m'));
});

test('riconosce link spezzati fra chunk e sequenze colore, una sola volta', () => {
  const found = [];
  const observer = deviceQrObserver({ render: url => { found.push(url); return 'QR'; }, write: () => {} });
  observer('\x1b[3', 'stderr');
  observer('2mhttps://auth.openai.com/cod', 'stderr');
  assert.deepEqual(found, []);
  observer('ex/device\x1b[0m\nCodice: XXXX-YYYY\n', 'stderr');
  observer(link + '\n', 'stdout');
  assert.deepEqual(found, [link]);
});

test('ignora URL estranee e conserva il login anche se il QR fallisce', () => {
  const messages = [];
  const observer = deviceQrObserver({ render: () => { throw Error('QR unavailable'); }, write: text => messages.push(text) });
  observer('https://auth.openai.com.evil.invalid/codex/device\nhttps://auth.openai.com/other\n');
  assert.equal(messages.length, 0);
  observer(link + '\n');
  assert.match(messages[0], /apri dal telefono il link/);
});

test('il terminale stretto mostra il fallback invece di un QR spezzato', () => {
  assert.match(terminalQr(link, 20), /Allarga il terminale/);
  assert.ok(!terminalQr(link, 20).includes('█'));
});
