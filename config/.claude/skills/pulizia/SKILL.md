---
name: pulizia
description: Recupero di spazio su disco in sicurezza: cache di sistema, temporanei, aggiornamenti vecchi, log, kernel obsoleti. Stima sempre quanto si libera PRIMA di cancellare e chiede conferma voce per voce. Usala quando serve spazio, dopo aver individuato con la skill dischi dov'è finito.
---

# Pulizia in sicurezza

Regola d'oro: **prima si misura, poi si chiede, poi si cancella.** Mai il
contrario. E mai dati del cliente.

## Cosa non si tocca. Mai.

Prima di tutto il resto, l'elenco delle cose da cui stare lontano:

- documenti, foto, video, musica, download del cliente — **anche se sembrano
  spazzatura, anche se sono duplicati, anche se serve spazio**;
- profili dei browser (segnalibri, password salvate, sessioni aperte);
- archivi di posta (`.pst`, `.ost`, Thunderbird);
- `C:\Windows\WinSxS` e `C:\Windows\Installer` a mano: cancellarli **rompe** gli
  aggiornamenti e le disinstallazioni. Si riducono solo con `Dism`;
- punti di ripristino, se non c'è un backup: sono l'unica via d'uscita se
  l'intervento va storto;
- cartelle di programmi che non riconosci.

Se lo spazio serve e non basta la pulizia sicura, la risposta è "servono altri
X GB, ecco cosa occupa spazio tra i dati del cliente" — e decide lui.

## 1. Stima, senza cancellare niente

Presenta al tecnico una tabella: voce, giga recuperabili, rischio. Solo dopo si
procede, una voce per volta.

**Windows:**
```powershell
$voci = @(
  @{N='Temp utente';    P="$env:LOCALAPPDATA\Temp"},
  @{N='Temp sistema';   P="$env:WINDIR\Temp"},
  @{N='Update scaricati';P="$env:WINDIR\SoftwareDistribution\Download"},
  @{N='Windows.old';    P='C:\Windows.old'},
  @{N='Cestino';        P='C:\$Recycle.Bin'},
  @{N='Prefetch';       P="$env:WINDIR\Prefetch"},
  @{N='Report errori';  P="$env:LOCALAPPDATA\Microsoft\Windows\WER"}
)
$voci | ForEach-Object {
  $s = 0
  if (Test-Path $_.P) {
    $s = (Get-ChildItem $_.P -Recurse -File -Force -ErrorAction SilentlyContinue |
          Measure-Object Length -Sum).Sum
  }
  [pscustomobject]@{Voce=$_.N; GB=[math]::Round($s/1GB,2); Percorso=$_.P}
} | Sort GB -Desc | Format-Table -Auto

vssadmin list shadowstorage           # punti di ripristino
```

**Linux:**
```bash
du -sh /var/cache/apt/archives 2>/dev/null
journalctl --disk-usage
du -sh ~/.cache 2>/dev/null
ls /boot/vmlinuz-* | wc -l                    # kernel installati
apt-get autoremove --dry-run | tail -5
snap list --all 2>/dev/null | awk '/disabled/{print $1, $3}'
du -sh /var/tmp /tmp 2>/dev/null
```

## 2. Le operazioni sicure, in ordine di resa

Chiedi conferma per ognuna. Dopo ognuna, ridì quanto spazio è libero adesso.

**Windows**

Temporanei (sicuro; i file in uso danno errore e si saltano):
```powershell
Remove-Item "$env:LOCALAPPDATA\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$env:WINDIR\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
```

Aggiornamenti già installati (sicuro, si riscaricano se servono):
```powershell
Stop-Service wuauserv, bits
Remove-Item "$env:WINDIR\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
Start-Service wuauserv, bits
```

Componenti superati — **il vero recuperone su Windows** (spesso 5-15 GB), lento
ma sicuro:
```powershell
Dism /Online /Cleanup-Image /StartComponentCleanup
```
`/ResetBase` recupera ancora di più ma **impedisce di disinstallare gli
aggiornamenti già installati**: proponilo solo se il tecnico lo vuole
esplicitamente.

`Windows.old` (decine di giga, ma è la strada per tornare alla versione
precedente di Windows: se l'aggiornamento è recente, avvisa):
```powershell
cleanmgr /sageset:1     # il tecnico spunta le voci
cleanmgr /sagerun:1
```

Ibernazione — libera quanto la RAM, ma **disattiva l'avvio rapido e
l'ibernazione**: solo con consenso e solo su desktop.
```powershell
powercfg /hibernate off
```

**Linux**

```bash
sudo apt-get clean                      # cache dei .deb
sudo apt-get autoremove --purge         # pacchetti orfani e kernel vecchi
sudo journalctl --vacuum-size=200M      # log di sistema
rm -rf ~/.cache/thumbnails/*
sudo rm -rf /var/tmp/*
```

Revisioni vecchie di snap (recupera molto, ma vanno lette prima):
```bash
snap list --all | awk '/disabled/{print $1, $3}'
# poi, voce per voce: sudo snap remove <nome> --revision=<num>
```

## 3. Programmi da disinstallare

Non disinstallare niente da solo. Elenca i candidati e spiega perché, poi decide
il tecnico (e il cliente):

```powershell
Get-Package | Sort Name | Select Name, Version | Format-Table -Auto
Get-CimInstance Win32_Product | Select Name, InstalledDate | Sort InstalledDate
```

Candidati veri: **un secondo antivirus** (due insieme sono una causa concreta di
lentezza), toolbar dei browser, software di produttori preinstallato che il
cliente non ha mai aperto, versioni multiple dello stesso runtime. Ma un
programma che non conosci può essere quello con cui il cliente lavora: chiedi.

## 4. Dopo

Riferisci: spazio libero **prima e dopo**, cosa hai cancellato voce per voce,
cosa hai deliberatamente lasciato e perché, e cosa resta occupato tra i dati del
cliente (con i numeri, così può decidere lui).

Se il disco è tornato sotto il 10% libero nonostante tutto, la pulizia non è la
soluzione: serve un disco più grande, e va scritto nel `rapporto`.
