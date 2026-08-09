---
name: diagnosi
description: Punto di partenza per ogni PC in assistenza. Identifica la macchina (sistema, CPU, RAM, disco, batteria, temperature), raccoglie il sintomo dal tecnico e smista sulla procedura giusta. Usala per prima quando il tecnico dice "guarda questo PC", "vedi cosa non va", "è lento", "non parte", "non naviga", o quando non sai ancora con che macchina hai a che fare.
---

# Diagnosi iniziale

Obiettivo: in cinque minuti sapere **che macchina è** e **dove sta il problema**,
senza aver modificato niente.

## 1. Capisci su cosa stai girando

Prima di tutto il sistema, perché ogni comando dopo cambia:

- se esiste `C:\Windows` o la variabile `%WINDIR%` → Windows
- se esiste `/proc/version` → Linux

Su Windows preferisci **PowerShell** a `cmd`: `powershell -NoProfile -Command "..."`.
Attenzione: `wmic` è deprecato e su Windows 11 recenti non c'è più — usa
`Get-CimInstance`.

## 2. Scheda della macchina

Raccogli questi dati e mostrali al tecnico in una tabella compatta. Sono la base
di tutto il resto: senza, stai indovinando.

**Windows** (PowerShell):

```powershell
# sistema, versione, da quanto è accesa
Get-CimInstance Win32_OperatingSystem |
  Select Caption, Version, BuildNumber, OSArchitecture, LastBootUpTime,
         @{n='RAM_GB';e={[math]::Round($_.TotalVisibleMemorySize/1MB,1)}},
         @{n='RAM_libera_GB';e={[math]::Round($_.FreePhysicalMemory/1MB,1)}}

# modello e CPU
Get-CimInstance Win32_ComputerSystem | Select Manufacturer, Model, TotalPhysicalMemory
Get-CimInstance Win32_Processor | Select Name, NumberOfCores, MaxClockSpeed

# dischi: MediaType distingue SSD da HDD ed è il dato più importante di tutti
Get-PhysicalDisk | Select FriendlyName, MediaType, HealthStatus,
  @{n='GB';e={[math]::Round($_.Size/1GB)}}
Get-Volume | Where DriveLetter | Select DriveLetter, FileSystem, HealthStatus,
  @{n='Liberi_GB';e={[math]::Round($_.SizeRemaining/1GB,1)}},
  @{n='Tot_GB';e={[math]::Round($_.Size/1GB,1)}}

# batteria (portatili): confronta la capacità di progetto con quella attuale
Get-CimInstance Win32_Battery | Select EstimatedChargeRemaining, BatteryStatus
```

**Linux**:

```bash
cat /etc/os-release | head -3; uname -srm; uptime
grep -m1 'model name' /proc/cpuinfo; nproc
free -h
lsblk -d -o NAME,ROTA,SIZE,MODEL      # ROTA=1 significa disco meccanico
df -h / /home
cat /sys/class/power_supply/BAT*/capacity 2>/dev/null
sensors 2>/dev/null || cat /sys/class/thermal/thermal_zone*/temp
```

## 3. Le quattro cose che spiegano la maggior parte dei guasti

Guardale sempre, anche se il tecnico ti ha già detto qual è il problema. Sono in
ordine di quanto spesso sono la vera causa:

**Disco meccanico (HDD) invece di SSD.** Su Windows `MediaType` di
`Get-PhysicalDisk`, su Linux `ROTA=1` in `lsblk`. Se è un HDD e la macchina è
lenta, hai già trovato la causa principale: nessuna pulizia software la
sistemerà. Diglielo subito.

**Disco pieno.** Sotto il 10% libero, e sotto i 20 GB su Windows, il sistema
rallenta e gli aggiornamenti falliscono. Vai su `dischi`.

**RAM insufficiente.** Con 4 GB o meno su Windows 10/11 la macchina *è* lenta,
non "sembra". Guarda anche quanto swap/pagefile sta usando.

**Salute del disco.** `HealthStatus` diverso da `Healthy`, o SMART con settori
riallocati, cambia tutto: prima di qualunque altro intervento si fa il backup.
Su Linux `sudo smartctl -H /dev/sdX`, su Windows
`Get-PhysicalDisk | Get-StorageReliabilityCounter`.

Se una di queste è compromessa, dillo prima di continuare: le altre indagini
possono essere inutili.

## 4. Chiedi il sintomo e smista

Fatti descrivere dal tecnico cosa lamenta il cliente, poi passa alla procedura:

| Sintomo | Skill |
|---|---|
| lento, si impalla, ventola sempre alta | `pc-lento` |
| spazio esaurito, "disco pieno" | `dischi` |
| non naviga, niente internet, DNS | `rete` |
| non si avvia, si blocca al logo, schermate blu | `avvio` |
| pubblicità, home page cambiata, processi strani | `malware-sospetto` |
| serve spazio, ripulire | `pulizia` |

Se il sintomo è vago ("va male"), parti da `pc-lento`: copre il caso più comune.

## 5. Non ancora

In questa fase **non** installare niente, non cancellare niente, non cambiare
impostazioni. Serve solo il quadro. Le modifiche vengono dopo, una per una, con
il permesso del tecnico.

Quando hai finito i controlli, chiudi con tre righe: com'è la macchina, cosa
sospetti, cosa proponi di guardare adesso.
