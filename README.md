# Nerd Herd

**Assistenza PC su una chiavetta USB.** La infili, la avvii, e hai un tecnico AI
che ispeziona la macchina, trova cosa non va, installa quello che serve e ti
scrive il rapporto per il cliente. Quando finisci la stacchi: sul PC non è
rimasto installato niente.

Gira su **Windows 10/11 e Linux** (x64). Nessuna installazione sul computer del
cliente: Node.js, l'agente, la configurazione e i token stanno tutti sul drive.

---

## A cosa serve

Il caso d'uso è il PC portato in riparazione, con il sistema operativo che almeno
si avvia. Al posto di aprire dieci finestre e ricordarsi a memoria l'ordine dei
controlli, colleghi la chiavetta e chiedi: *"questo PC è lentissimo, guarda
perché"*. L'agente esegue i controlli nell'ordine giusto, ti spiega cosa trova,
chiede il permesso prima di toccare qualcosa, e alla fine produce un rapporto
scritto da consegnare al cliente.

Le procedure sono nelle **skill** (`config/.claude/skills/`): sono testo, quindi
le leggi, le correggi e le adatti al tuo modo di lavorare senza toccare codice.

| Skill | Quando |
|---|---|
| `diagnosi` | Punto di partenza: identifica la macchina e smista sul problema giusto |
| `pc-lento` | Il caso più comune: RAM, avvio automatico, disco, temperature |
| `dischi` | Spazio esaurito, salute SMART, cosa sta occupando i giga |
| `rete` | Non naviga: scheda, IP, gateway, DNS, proxy |
| `avvio` | Non parte, parte male, si blocca, errori nei log |
| `pulizia` | Recupero spazio in sicurezza, con stima prima e conferma |
| `malware-sospetto` | Avvii anomali, browser dirottato — segnala, non promette di disinfettare |
| `rapporto` | Il documento finale per il cliente |

## Regole di condotta

Sono in `config/.claude/CLAUDE.md` e valgono su ogni macchina:

- **si guarda prima di toccare**: la diagnosi è in sola lettura, le modifiche si
  chiedono una per una;
- **i dati del cliente non si toccano**: mai cancellare documenti, foto, profili;
- **niente "approva tutto"**: su una macchina che non conosci è l'unica rete di
  sicurezza che hai;
- **si dice cosa esce dal PC**: la diagnosi manda al modello nomi di file, log e
  configurazioni. Il cliente ha diritto di saperlo prima.

## Preparare la chiavetta

Serve una macchina **Linux** con `curl` e `unzip` (la tua, non quella del
cliente) e una chiavetta formattata **exFAT** — è l'unico formato che Windows e
Linux leggono e scrivono entrambi senza trucchi.

```bash
git clone <questo-repo> nerd-herd
cd nerd-herd
bash setup.sh /media/$USER/NERDHERD
```

Scarica Node.js per i due sistemi, installa gli agenti, copia skill e lanciatori,
e alla fine verifica che ogni pezzo sia a posto.

**Serve una chiavetta da almeno 4 GB.** L'occupazione reale è ~2,1 GB, quasi tutta
negli agenti — che vanno duplicati per i due sistemi, e con i symlink risolti
perché exFAT non li supporta:

| | |
|---|---|
| Node.js (Linux + Windows) | ~290 MB |
| Claude Code (Linux + Windows) | ~1,1 GB |
| Codex CLI (Linux + Windows) | ~650 MB |
| skill, regole, lanciatori | < 1 MB |

Se lo spazio è poco, si può togliere uno dei due agenti dalla chiavetta: sono
indipendenti.

**Per provare senza chiavetta** (utile mentre si sviluppa):

```bash
bash setup.sh --prova ./prova-drive
```

Costruisce tutto in una cartella locale invece che sul drive. Verificato così:
il `setup.sh` arriva in fondo e i binari copiati partono col Node portabile
(`claude 2.1.226`, `codex-cli 0.147.0` al momento della prova).

## Accesso

Due strade, conviventi. Se c'è una chiave API, quella vince sull'OAuth.

**Abbonamento (OAuth)** — lanci `claude` o `codex` la prima volta, si apre il
browser, fai login. Il token resta sulla chiavetta e funziona su ogni macchina.

**Chiave API** — la scrivi in `config/env.sh` (Linux) e `config/env.bat`
(Windows).

> Per l'uso professionale conviene la **chiave API a consumo**: la revochi in
> dieci secondi se sospetti che sia girata, la limiti, e la fatturi. Un
> abbonamento personale usato per lavorare su macchine di terzi è un'altra cosa.
>
> E in ogni caso: un PC portato in riparazione è **spesso già compromesso**. Il
> token sulla chiavetta è un file di testo che qualsiasi malware legge. Tienilo
> in conto quando scegli quale credenziale portarti in giro.

## Usarla

**Windows** — infili, apri il drive, doppio clic su `start.bat`.

**Linux** — `bash /media/$USER/NERDHERD/start.sh`

Parte un menu: diagnosi guidata, chat libera, rapporto, o shell nuda per chi sa
già cosa vuole.

## Com'è fatta

```
Chiavetta (exFAT)
├── bin/
│   ├── linux/node-v22.x/      <- Node.js portabile
│   └── win/node-v22.x/
├── tools/
│   ├── linux/{claude-code,codex}/
│   └── win/{claude-code,codex}/
├── config/
│   ├── .claude/
│   │   ├── CLAUDE.md          <- regole di condotta
│   │   └── skills/            <- le procedure di diagnosi
│   ├── AGENTS.md              <- le stesse regole, per codex
│   └── env.sh / env.bat       <- chiavi API (opzionale)
├── temp/                      <- cache e temporanei, tutto qui
├── start.sh                   <- lanciatore Linux
└── start.bat                  <- lanciatore Windows
```

I lanciatori spostano `PATH`, `CLAUDE_CONFIG_DIR`, `TMPDIR`, `APPDATA`,
`LOCALAPPDATA` e `XDG_CONFIG_HOME` sulla chiavetta, così cache, configurazioni e
credenziali non finiscono nel profilo utente del cliente.

Restano tracce a livello di sistema operativo (la cronologia dei dispositivi USB
nel registro di Windows, i log di mount su Linux): sono inevitabili e innocue.

## Limiti, detti chiaramente

- **solo x64.** Su ARM e sui PC a 32 bit non parte: Node.js non ha più build a
  32 bit. Per quelle macchine serve un'altra strada.
- **serve internet sul PC del cliente.** Se il guasto è "non va la rete"
  l'agente non parte: usa l'hotspot del telefono.
- **niente avvio automatico.** Windows blocca l'autorun da USB da anni: il
  lanciatore lo clicchi tu.
- **USB 2.0 è lenta.** L'avvio di Node ci mette qualche secondo. Meglio 3.0.
- **su Windows i pacchetti sono installati da Linux** (`npm --os=win32`). Se
  `claude` va in crash, si lancia `setup-windows.bat` una volta su un Windows.
- **non è un antivirus.** La skill `malware-sospetto` segnala le anomalie, non
  bonifica: per quello serve uno strumento vero.

## Crediti

Parte da [portable-agent-usb](https://github.com/bnovik0v/portable-agent-usb) di
bnovik0v (licenza MIT): da lì vengono l'impianto della chiavetta portabile e la
ridirezione delle variabili d'ambiente. Nerd Herd cambia lo scopo — da agente di
coding portatile a cassetta degli attrezzi per l'assistenza — aggiungendo le
procedure di diagnosi, le regole di condotta e il menu di avvio.

## Licenza

[MIT](LICENSE), come l'originale.
