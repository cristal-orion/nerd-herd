---
name: avvio
description: Il PC non si avvia bene, si blocca al logo, ci mette minuti, mostra schermate blu o kernel panic, si spegne da solo, o dà errori nei log di sistema. Legge i log del boot e dei crash, i servizi in errore, l'integrità dei file di sistema. Usala per problemi di avvio, blocchi e crash ricorrenti.
---

# Avvio, blocchi e crash

Il sistema si sta almeno avviando (se no, questa chiavetta non serve: ci vuole un
supporto di ripristino). Quindi qui si legge **perché ci mette tanto** o **perché
crolla**.

## 1. Quanto ci mette, e per colpa di chi

**Linux:**
```bash
systemd-analyze
systemd-analyze blame | head -15
systemd-analyze critical-chain
systemctl --failed
```
Un servizio che va in timeout aggiunge 90 secondi tondi all'avvio: è il pattern
più riconoscibile. Cerca `TimeoutStartSec` nei log del servizio incriminato.

**Windows** — il tempo di boot sta nell'evento 100:
```powershell
Get-WinEvent -LogName 'Microsoft-Windows-Diagnostics-Performance/Operational' `
  -MaxEvents 10 | Where Id -in 100,101,102 |
  Select TimeCreated, Id, @{n='Msg';e={$_.Message.Split("`n")[0]}}
Get-Service | Where {$_.StartType -eq 'Automatic' -and $_.Status -ne 'Running'} |
  Select Name, DisplayName
```

## 2. Cos'è successo l'ultima volta che è crollato

Questa è la domanda che risolve i crash: **gli errori appena prima dello
spegnimento**, non quelli di adesso.

**Windows** — spegnimenti anomali (1001 = BugCheck/BSOD, 41 = spegnimento
brusco, 6008 = arresto inatteso):
```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,1001,6008} -MaxEvents 15 |
  Select TimeCreated, Id, @{n='Msg';e={$_.Message.Split("`n")[0]}}

# errori e critici delle ultime 48 ore
Get-WinEvent -FilterHashtable @{LogName='System'; Level=1,2;
  StartTime=(Get-Date).AddDays(-2)} -MaxEvents 40 |
  Select TimeCreated, Id, ProviderName, @{n='Msg';e={$_.Message.Split("`n")[0]}}
```

I minidump dei BSOD stanno in `C:\Windows\Minidump`: elencali con data e
dimensione. **Non provare ad analizzarli** senza gli strumenti giusti; il codice
di stop nell'evento 1001 dice già molto (`MEMORY_MANAGEMENT` e
`IRQL_NOT_LESS_OR_EQUAL` puntano a RAM o driver, `WHEA_UNCORRECTABLE_ERROR` a
hardware, `CRITICAL_PROCESS_DIED` a file di sistema o disco).

**Linux** — il boot precedente:
```bash
journalctl --list-boots | tail -5
journalctl -b -1 -p err --no-pager | tail -40
journalctl -k -b -1 | grep -iE 'panic|oops|hardware error|mce' | tail
dmesg -T --level=err,crit | tail -20
```

## 3. Hardware o software?

Alcuni indizi separano le due cose, e cambiano completamente il preventivo:

**RAM difettosa** — BSOD casuali con codici diversi ogni volta, `MCE` nei log
kernel, corruzione di file senza motivo. Verifica reale: `mdsched.exe` su Windows
(richiede riavvio) o memtest86+ da avviabile. È l'unico modo: non si diagnostica
la RAM leggendo log.

**Disco che muore** — blocchi lunghi con il led disco fisso, `CRITICAL_PROCESS_DIED`,
errori I/O in `dmesg`. Vai su `dischi`, sezione salute.

**Surriscaldamento** — si spegne da solo senza log di errore, sempre sotto
carico, mai da fermo. Vedi la sezione temperature di `pc-lento`.

**Alimentatore o batteria** — si spegne di colpo senza traccia nei log (evento
41 senza BugCheck). Sui portatili controlla anche la salute della batteria:
```powershell
powercfg /batteryreport /output "$env:TEMP\batteria.html"
```

**Driver** — crash sempre nello stesso momento (all'apertura di un programma,
collegando una periferica), con lo stesso codice. Su Windows:
```powershell
Get-PnpDevice -Status Error, Degraded, Unknown |
  Select Class, FriendlyName, Status, InstanceId
```

## 4. Integrità del sistema

Solo dopo aver escluso il disco morente (un `sfc` su un disco instabile è tempo
perso, o peggio).

**Windows:**
```powershell
sfc /scannow
Dism /Online /Cleanup-Image /ScanHealth
Dism /Online /Cleanup-Image /RestoreHealth
```

**Linux:**
```bash
sudo apt-get install -f --dry-run     # dipendenze rotte
sudo dpkg --audit
sudo debsums -c 2>/dev/null | head    # se debsums è installato
```

## 5. Aggiornamento andato male

Un crash che è iniziato "da quando si è aggiornato" ha una data:
```powershell
Get-HotFix | Sort InstalledOn -Desc | Select -First 10 HotFixID, InstalledOn
```
```bash
grep -E ' (install|upgrade) ' /var/log/dpkg.log | tail -20
```
Se la data combacia col primo crash, hai il colpevole. La disinstallazione
dell'aggiornamento la decide il tecnico.

## Cosa riferire

Quando è iniziato, con che frequenza, l'errore ricorrente con il suo codice, e
soprattutto **la separazione tra hardware e software** — perché è quella che
decide se il lavoro è una riparazione da mezz'ora o un preventivo per un
componente. Se serve un test di RAM o un backup prima di procedere, mettilo come
prima cosa da fare.
