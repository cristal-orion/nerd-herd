// Sostituto offline: nessuna chiamata al servizio e nessuna credenziale reale.
const args = process.argv.slice(2);
if (args.includes('--hang')) setInterval(() => {}, 1000);
else if (args.includes('--device-auth')) {
  process.stderr.write('Apri https://auth.openai.com/codex/');
  setTimeout(() => {
    process.stderr.write('device\n');
    process.stdout.write('Codice fittizio: XXXX-YYYY\n');
  }, 20);
}
else {
  let input = '';
  if (args.includes('--with-api-key')) {
    for await (const chunk of process.stdin) input += chunk;
  }
  console.log(JSON.stringify({ args, input, cwd: process.cwd(),
    codexHome: process.env.CODEX_HOME, temp: process.env.TMPDIR,
    inheritedKey: process.env.OPENAI_API_KEY || null }));
}
