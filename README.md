# Nerd Herd

Codex per l’assistenza PC, avviabile da chiavetta USB con abbonamento ChatGPT
oppure chiave API. Node e Codex sono inclusi: il PC ospite non deve avere npm,
Node, Python o Codex installati. Il menu è in italiano e apre la TUI ufficiale
di Codex nel terminale.

## Preparazione

Sul tuo PC **Linux x64**, con internet, `curl`, `unzip`, `tar` e `sha256sum`:

```bash
bash setup.sh --prova ./prova-drive
```

Prepara una cartella completa con i componenti per **Linux x64 e Windows x64**.
Le versioni sono fissate nel setup (Node 22.22.0, Codex 0.174.0). I download Node
sono verificati con i checksum ufficiali; npm verifica l’integrità dei pacchetti.

Per preparare direttamente una chiavetta già montata:

```bash
bash setup.sh /media/tuo-utente/NERDHERD
```

Il setup non formatta il drive. Consigliata una chiavetta USB 3 da almeno 4 GB,
formattata exFAT per condividerla tra Windows e Linux. I symlink vengono risolti
durante la copia. Su Linux il mount deve consentire l’esecuzione (`exec`): un
mount `noexec` blocca anche i binari portabili.

## Accesso una volta, sulla chiavetta

Avvia la cartella preparata sul tuo PC:

```bash
bash prova-drive/start.sh
```

- **A — ChatGPT dal telefono (predefinito):** il terminale mostra un QR,
  il link e il codice dispositivo. Scansiona il QR dal telefono, accedi al tuo
  account e inserisci il codice. Il QR apre la pagina; il codice va inserito
  a mano. Il link testuale rimane disponibile come alternativa.
  Lascia il terminale aperto fino alla conferma. L'accesso con codice dispositivo
  va abilitato nelle impostazioni di sicurezza ChatGPT, se disponibile per il
  tuo account. Il tasto D resta un alias dello stesso metodo.

  Il QR è generato localmente con una libreria inclusa nel drive, senza servizi
  esterni. Se il terminale è troppo stretto, allarga la finestra prima del login.
- **B — Browser di questo PC:** alternativa esplicita che apre il browser locale.
- **K — Chiave API:** inseriscila nel campo nascosto. Viene passata a Codex via
  stdin e salvata sul drive, senza scriverla nella riga di comando.

L’accesso rimane in `config/.codex/auth.json`, con memorizzazione su file
esplicitamente selezionata. Le successive aperture riutilizzano quell’accesso.
Se hai preparato una cartella locale, copia **tutta `prova-drive`, inclusi i
file nascosti**, sulla chiavetta dopo il login. Non basta copiare questo repo.

Il login del Codex installato sul tuo PC non viene importato automaticamente:
accedi dal launcher portabile per inizializzare la chiavetta. Le vecchie chiavi
in `config/env.sh` / `env.bat` non vengono più caricate: usa K.

Il metodo scelto sostituisce quello precedente; l’API **ha fatturazione a
consumo separata dall’abbonamento ChatGPT**. L’accesso salvato non garantisce
credito disponibile o validità online: scadenza, revoca o impostazioni
dell’account possono richiedere un nuovo login. Dettagli nella
[documentazione ufficiale sull’autenticazione](https://learn.chatgpt.com/docs/auth).

`auth.json` contiene credenziali in chiaro: chi legge la chiavetta può usarle.
Un PC compromesso può leggerle anche durante l’utilizzo. Non condividere il
drive autenticato; dal menu **L** puoi rimuoverne l’accesso.

## Sul PC da assistere

**Windows:** apri la cartella sulla chiavetta e fai doppio clic su `start.bat`.

**Linux:** esegui `bash /percorso/chiavetta/start.sh`.

Il menu mostra lo stato dell’accesso salvato e permette di aprire Codex, avviare
la diagnosi guidata, scegliere una sessione da riprendere o preparare il rapporto.
Per un rapporto con il contesto della diagnosi, riprendi quella sessione e chiedi
di scriverlo. L’opzione Rapporto apre una nuova chat e chiede quali risultati usare.

La ripresa mostra le sessioni presenti sul drive: scegli quella del cliente
corretto. Se il drive ha cambiato lettera o percorso, verifica i vecchi riferimenti
prima di eseguire comandi. Ogni avvio crea una cartella di lavoro distinta.

Opzioni disponibili su entrambi i lanciatori:

| Opzione | Funzione |
|---|---|
| `--check` | Verifica avvio dei componenti, scrittura e stato locale del login, senza chiamare il modello |
| `--codex` | Apre direttamente Codex se l’accesso è salvato |
| `--login` | Login ChatGPT con codice dispositivo, da completare sul telefono |
| `--device-login` | Alias di `--login` |
| `--browser-login` | Login alternativo dal browser di questo PC |

Serve internet per usare il modello. Nessun autorun: il lanciatore va aperto
manualmente. Al termine chiudi le sessioni ed espelli il drive.

## Dati e permessi

```text
prova-drive/
├── start.bat / start.sh
├── app/                       menu e gestione ambiente
├── bin/{win,linux}/            Node portabile
├── tools/{win,linux}/codex/     Codex con binari nativi separati
├── config/
│   ├── .codex/                 credenziali, istruzioni e sessioni Codex
│   ├── .codex-db/{linux,win}/   database SQLite separati per sistema
│   └── .claude/skills/         procedure condivise, utilizzate da Codex
└── temp/
    ├── lavori/                cartelle di lavoro
    └── rapporti/              documenti per i clienti
```

Le procedure coprono diagnosi, PC lento, dischi, rete, avvio, pulizia, sospetto
malware e rapporto. Le regole sono in `config/.codex/AGENTS.md`: diagnosi in sola
lettura, interventi spiegati e confermati dal tecnico, tutela dei dati del cliente.
Codex parte con sandbox `read-only` e approvazioni `on-request`. Scrivere un
rapporto o modificare il PC può richiedere approvazione.

Il launcher indirizza configurazione Codex, cache e temporanei sul drive; su
Windows anche AppData. Non modifica HOME o USERPROFILE del cliente. Non promette
assenza di tracce: sistema operativo, browser del login e programmi eseguiti
dall’agente possono lasciare log o altri dati sul PC.

Su Windows seleziona la sandbox **unelevated**, evitando la preparazione della
sandbox elevated che crea utenti e regole di sistema. La modalità unelevated
è meno isolata e può comunque applicare permessi ACL; policy aziendali o il
filesystem del drive possono impedirne l’utilizzo. Il launcher non installa
WSL e non disattiva automaticamente la sandbox. Vedi la
[documentazione Windows](https://learn.chatgpt.com/docs/windows/windows-sandbox).

La base prevista è Windows 11; Windows 10 aggiornato è supportato da Codex su
base best effort. ARM, macOS e sistemi a 32 bit non sono inclusi. Git, strumenti
SMART e altri programmi di diagnosi non sono inclusi: se mancano, l’agente deve
segnalarlo e chiedere prima di installare qualcosa.

## Sviluppo e verifica

```bash
npm ci --prefix app
node --test tests/*.test.mjs
bash -n setup.sh start.sh
bash prova-drive/start.sh --check
```

I test offline verificano isolamento delle credenziali, input API via stdin,
percorsi con spazi, cambio del percorso USB, timeout e conservazione dei dati.
Il setup verifica anche la presenza dei binari Windows nativi, ma non li esegue
da Linux. Prima dell’uso operativo serve una prova su Windows reale e sul drive
exFAT effettivo, oltre al login con il tuo account.

Ripetere il setup conserva credenziali, rapporti e configurazioni, aggiorna il
launcher e le procedure, e verifica i pacchetti già presenti. Per cambiare
versione prepara una nuova cartella: il setup non rimuove installazioni esistenti.
`--with-claude` conserva la possibilità di includere anche i pacchetti Claude;
il menu di questa versione è dedicato a Codex.

## Crediti e licenza

Derivato da [portable-agent-usb](https://github.com/bnovik0v/portable-agent-usb).
Licenza [MIT](LICENSE).
