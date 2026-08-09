---
name: pc-lento
description: Procedura per il PC lento, che si impalla, con la ventola sempre accesa o che ci mette minuti ad avviarsi. Controlla in ordine disco (HDD vs SSD, salute, spazio), RAM e swap, programmi all'avvio, processi che divorano CPU o memoria, temperature e throttling termico, stato degli aggiornamenti. Usala per il sintomo più comune dell'assistenza.
---

# PC lento

È il caso più frequente e quello in cui si sbaglia più spesso, perché la
tentazione è "pulisco i temporanei e via". Quasi mai è quello.

Se non l'hai già fatto, fai prima la skill `diagnosi`: qui servono i dati della
macchina.

## L'ordine giusto

Segui questa sequenza. Se ne trovi una che spiega il sintomo, fermati lì e
riferisci: non continuare a cercare altre cause per fare volume.

### 1. È un disco meccanico?

**Windows:** `Get-PhysicalDisk | Select FriendlyName, MediaType`
**Linux:** `lsblk -d -o NAME,ROTA,MODEL` (ROTA=1 → meccanico)

Se sì, su Windows 10/11 hai finito: **la causa è quella.** Un HDD da 5400 giri su
un sistema moderno rende la macchina inusabile a prescindere da quanto è pulita.
La risposta è un SSD, non un intervento software. Dillo con il costo in mente:
è la spesa che cambia davvero la vita al cliente.

Se dopo averlo detto il tecnico vuole comunque migliorare il possibile, continua
con i punti sotto — ma senza promettere miracoli.

### 2. Il disco è sano?

```powershell
Get-PhysicalDisk | Get-StorageReliabilityCounter |
  Select DeviceId, Wear, ReadErrorsTotal, Temperature
Get-Volume | Where DriveLetter | Select DriveLetter, HealthStatus
```

```bash
sudo smartctl -H /dev/sda            # se manca: apt install smartmontools
sudo smartctl -A /dev/sda | grep -Ei 'reallocated|pending|wear|error'
dmesg | grep -iE 'i/o error|ata.*fail' | tail
```

Settori riallocati che crescono, errori I/O nel log, `HealthStatus` diverso da
`Healthy`: **fermati e avvisa.** Un disco che sta morendo va copiato prima di
essere toccato. Ogni altro intervento può peggiorare le cose.

### 3. Quanta RAM resta, e si sta usando lo swap?

**Windows:**
```powershell
Get-CimInstance Win32_OperatingSystem |
  Select @{n='Tot_GB';e={[math]::Round($_.TotalVisibleMemorySize/1MB,1)}},
         @{n='Liberi_GB';e={[math]::Round($_.FreePhysicalMemory/1MB,1)}}
Get-CimInstance Win32_PageFileUsage | Select Name, AllocatedBaseSize, CurrentUsage
```

**Linux:** `free -h` e `vmstat 1 5` (guarda le colonne `si`/`so`: se non sono
zero, sta paginando su disco e la macchina è in ginocchio).

4 GB o meno con Windows 10/11: la macchina è sotto specifica. 8 GB con Chrome e
Teams aperti: al limite. Dì il numero, non l'impressione.

### 4. Chi mangia la memoria e la CPU

**Windows:**
```powershell
Get-Process | Sort WS -Desc | Select -First 12 Name, Id,
  @{n='RAM_MB';e={[math]::Round($_.WS/1MB)}}, CPU
```

**Linux:** `ps aux --sort=-%mem | head -13` e `ps aux --sort=-%cpu | head -13`

Cerca i sospetti veri: decine di processi del browser, due antivirus installati
insieme (causa classica e sottovalutata), servizi di aggiornamento di software
che il cliente non usa più, backup in cloud che sta risincronizzando tutto.

### 5. Cosa parte all'avvio

**Windows** — tre posti diversi, guardali tutti:
```powershell
Get-CimInstance Win32_StartupCommand | Select Name, Command, Location
Get-ScheduledTask | Where State -eq 'Ready' |
  Where {$_.Triggers.CimClass.CimClassName -match 'Logon|Boot'} |
  Select TaskName, TaskPath
```
più la cartella `shell:startup` dell'utente.

**Linux:**
```bash
systemd-analyze; systemd-analyze blame | head -15
systemctl --failed
ls ~/.config/autostart/ 2>/dev/null
```

Su Windows `systemd-analyze` non c'è; l'equivalente per il tempo di avvio è
l'evento 100 del log diagnostico:
```powershell
Get-WinEvent -LogName 'Microsoft-Windows-Diagnostics-Performance/Operational' `
  -MaxEvents 5 | Where Id -eq 100 | Select TimeCreated, Message
```

Disattivare un avvio automatico è una modifica: proponila una per una, spiegando
cosa smette di partire. Non disattivare mai antivirus, driver o servizi di
sistema per "guadagnare velocità".

### 6. Si sta surriscaldando? (throttling termico)

Un portatile con la ventola sempre al massimo e le prestazioni che crollano dopo
qualche minuto è **sporco dentro**, non lento per software.

**Windows:**
```powershell
Get-CimInstance -Namespace root/WMI -ClassName MSAcpi_ThermalZoneTemperature |
  Select InstanceName, @{n='C';e={[math]::Round($_.CurrentTemperature/10-273.15,1)}}
```
(spesso non supportato dal firmware: se dà errore non insistere, si valuta a
orecchio e con la temperatura percepita sulla scocca)

**Linux:** `sensors`, oppure `cat /sys/class/thermal/thermal_zone*/temp`

Sopra gli 85-90 °C sotto carico su un portatile: pasta termica secca e ventola
intasata. È un intervento fisico, e va nel rapporto.

Controlla anche il **piano di alimentazione**, che sui portatili in assistenza è
spesso su "risparmio energia":
```powershell
powercfg /getactivescheme
powercfg /batteryreport /output "$env:TEMP\batteria.html"
```

### 7. Aggiornamenti bloccati

Un Windows Update che gira in loop da settimane tiene disco e CPU occupati in
permanenza:
```powershell
Get-WinEvent -LogName System -MaxEvents 200 |
  Where ProviderName -match 'WindowsUpdate' | Select TimeCreated, Id, LevelDisplayName
```
```bash
journalctl -u unattended-upgrades --since '7 days ago' | tail -20
```

## Cosa riferire

Chiudi con: **la causa** (una, quella principale), i numeri che la dimostrano,
cosa si può fare via software adesso, e cosa richiede una spesa o un intervento
fisico. Se la conclusione è "questa macchina ha bisogno di un SSD e di 8 GB di
RAM", scrivilo: è la risposta utile.

Per le modifiche di pulizia vai su `pulizia`; per il documento finale su
`rapporto`.
