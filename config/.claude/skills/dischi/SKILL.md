---
name: dischi
description: Spazio su disco esaurito, salute del disco (SMART), errori del filesystem, e la caccia a cosa sta occupando i gigabyte. Usala quando il sintomo è "disco pieno", gli aggiornamenti falliscono per mancanza di spazio, il sistema segnala errori di I/O, o serve capire dove sono finiti i giga.
---

# Dischi: spazio e salute

Due domande distinte, in quest'ordine: **il disco è sano?** e solo dopo **dov'è
finito lo spazio?**. Invertirle è come pulire una casa che sta crollando.

## 1. Salute, prima di tutto

Se il disco sta morendo, non si libera spazio: si copia via tutto.

**Windows:**
```powershell
Get-PhysicalDisk | Select FriendlyName, MediaType, HealthStatus, OperationalStatus
Get-PhysicalDisk | Get-StorageReliabilityCounter |
  Select DeviceId, Wear, ReadErrorsUncorrected, WriteErrorsUncorrected, PowerOnHours
Get-Volume | Where DriveLetter | Select DriveLetter, FileSystem, HealthStatus
```

**Linux:**
```bash
sudo smartctl -H /dev/sda
sudo smartctl -A /dev/sda | grep -Ei 'reallocated|pending|uncorrect|wear|life'
dmesg | grep -iE 'i/o error|ata[0-9]+.*(fail|reset)' | tail
```

Bandierine rosse: `Reallocated_Sector_Ct` o `Current_Pending_Sector` sopra zero e
in crescita, `HealthStatus` non `Healthy`, errori I/O in `dmesg`, un SSD con
`Wear` alto o `Percentage Used` vicino al 100%.

**Se una di queste c'è: fermati.** Riferisci al tecnico, e la prima azione è il
backup dei dati del cliente su un altro supporto — non un chkdsk, non una
pulizia. Un `chkdsk /f` su un disco con settori instabili può finire di
distruggere il filesystem.

## 2. Quanto spazio c'è

```powershell
Get-Volume | Where DriveLetter | Select DriveLetter,
  @{n='Liberi_GB';e={[math]::Round($_.SizeRemaining/1GB,1)}},
  @{n='Tot_GB';e={[math]::Round($_.Size/1GB,1)}},
  @{n='Libero_%';e={[math]::Round(100*$_.SizeRemaining/$_.Size)}}
```

```bash
df -h | grep -vE 'tmpfs|udev'
```

Soglie utili: sotto il **10%** libero Windows rallenta e gli aggiornamenti
iniziano a fallire; sotto **20 GB** su `C:` un major update non ci sta e va in
errore. Su Linux, `/boot` pieno è una causa classica di aggiornamenti bloccati:
guardalo a parte.

## 3. Dove sono finiti i giga

Cerca dall'alto, non file per file.

**Windows** — le cartelle di primo livello di `C:`, poi si scende:
```powershell
Get-ChildItem C:\ -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object {
  $n=$_.FullName
  $s=(Get-ChildItem $n -Recurse -File -Force -ErrorAction SilentlyContinue |
      Measure-Object Length -Sum).Sum
  [pscustomobject]@{Cartella=$n; GB=[math]::Round($s/1GB,2)}
} | Sort GB -Desc | Select -First 12
```
(su un HDD è lento: avvisa il tecnico che ci vogliono minuti)

I soliti colpevoli, in ordine di quanto pesano davvero:
- `C:\Windows\Installer` e `C:\Windows\WinSxS` — **non si cancellano a mano**,
  mai. Si riducono solo con `Dism /Online /Cleanup-Image /StartComponentCleanup`.
- `C:\Windows.old` — la vecchia installazione dopo un major update: si rimuove
  con Pulizia disco, e libera decine di giga.
- Punti di ripristino: `vssadmin list shadowstorage`
- `hiberfil.sys` (quanto la RAM) e `pagefile.sys`
- cartelle utente: Download, cache dei browser, OneDrive
- `AppData\Local\Temp`

**Linux:**
```bash
sudo du -h --max-depth=1 / 2>/dev/null | sort -rh | head -12
sudo du -h --max-depth=1 /var 2>/dev/null | sort -rh | head -8
journalctl --disk-usage
du -sh ~/.cache 2>/dev/null
dpkg -l | grep -c '^ii'; ls /boot/vmlinuz-* 2>/dev/null | wc -l
```
Colpevoli tipici: `/var/log` (journal senza limite), `/var/cache/apt`, kernel
vecchi in `/boot`, snap e flatpak con più revisioni, `~/.cache`.

## 4. Errori del filesystem

Solo **dopo** aver verificato la salute del disco e, se c'è dubbio, dopo il
backup.

**Windows** — prima in sola lettura:
```powershell
Repair-Volume -DriveLetter C -Scan
```
Se segnala errori, la riparazione richiede riavvio (`-OfflineScanAndFix`) e la
decide il tecnico.

Integrità dei file di sistema:
```powershell
sfc /scannow
Dism /Online /Cleanup-Image /RestoreHealth
```

**Linux** — non si controlla un filesystem montato:
```bash
sudo touch /forcefsck        # controllo al prossimo riavvio
# oppure da live USB: sudo fsck -f /dev/sdaX
```

## Cosa riferire

Spazio libero prima e dopo, salute del disco con i valori SMART che contano,
l'elenco di cosa occupa spazio con i giga accanto, e la distinzione tra quello
che si può liberare in sicurezza (vai su `pulizia`) e quello che è dato del
cliente e non si tocca.

Se il disco è in fin di vita, quella è la prima riga del rapporto.
