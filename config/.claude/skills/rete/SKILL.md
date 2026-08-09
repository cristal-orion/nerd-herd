---
name: rete
description: Il PC non naviga, "internet non va", i siti non si aprono ma il WiFi è connesso, DNS che non risolve, proxy rimasto impostato. Risale lo stack a strati: scheda, indirizzo IP, gateway, DNS, HTTPS. Usala quando il sintomo riguarda la connettività.
---

# Rete: non naviga

Si sale a strati e si smette al primo che è rotto. Non partire dai DNS: nove
volte su dieci il problema è più in basso.

> Nota: se il PC del cliente non ha rete, **non hai rete nemmeno tu** — questo
> agente ha bisogno di internet. Lavora con l'hotspot del telefono, oppure
> raccogli l'output dei comandi e ragionaci quando la connessione c'è.

## Strato 1 — la scheda esiste ed è attiva?

**Windows:**
```powershell
Get-NetAdapter | Select Name, InterfaceDescription, Status, LinkSpeed
```
`Disconnected` su Ethernet = cavo o porta. `Disabled` = disattivata, si riattiva
con `Enable-NetAdapter`. Se la scheda **non compare affatto**, è un problema di
driver: `Get-PnpDevice -Class Net -Status Error`.

**Linux:**
```bash
ip -brief link
rfkill list          # WiFi bloccato dall'interruttore fisico o software
lspci -nnk | grep -A3 -i net    # driver caricato?
```

Sui portatili controlla l'interruttore fisico del WiFi e il tasto Fn: sembra
banale, è una causa reale.

## Strato 2 — ha un indirizzo IP sensato?

```powershell
Get-NetIPAddress -AddressFamily IPv4 | Select InterfaceAlias, IPAddress, PrefixLength
Get-NetIPConfiguration | Select InterfaceAlias, IPv4Address, IPv4DefaultGateway, DnsServer
```
```bash
ip -brief addr; ip route
```

Un indirizzo che inizia per **169.254** (Windows) o l'assenza di IP significa
**DHCP fallito**: il PC non ha parlato col router. Cause: cavo, WiFi associato ma
senza autenticazione, DHCP del router esaurito o spento.

Rinnovo del lease (è una modifica, chiedi):
```powershell
ipconfig /release; ipconfig /renew
```
```bash
sudo dhclient -r && sudo dhclient
```

## Strato 3 — il gateway risponde?

```powershell
$gw = (Get-NetIPConfiguration | Where IPv4DefaultGateway).IPv4DefaultGateway.NextHop
Test-Connection $gw -Count 3
```
```bash
ping -c3 "$(ip route | awk '/default/{print $3; exit}')"
```

Se il gateway non risponde, il problema è **tra PC e router**: non è il PC. Se
risponde, la rete locale funziona e si sale.

## Strato 4 — si esce verso internet? (senza DNS)

```powershell
Test-Connection 1.1.1.1 -Count 3
```
```bash
ping -c3 1.1.1.1
```

IP raggiungibile ma nomi che non si risolvono = **è il DNS**, strato 5. Nemmeno
l'IP raggiungibile = router, linea, o firewall locale.

## Strato 5 — il DNS risolve?

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4 | Select InterfaceAlias, ServerAddresses
Resolve-DnsName google.com
Clear-DnsClientCache
```
```bash
resolvectl status | grep -A2 'DNS Servers'
getent hosts google.com; dig +short google.com
```

Se i server DNS impostati sono strani (un IP pubblico messo da qualcuno, o l'IP
di un servizio che non esiste più), è un sintomo: guarda anche il file **hosts**,
che è il punto dove il malware dirotta i domini:

- Windows: `C:\Windows\System32\drivers\etc\hosts`
- Linux: `/etc/hosts`

Righe che puntano `google.com`, banche o siti di antivirus a IP arbitrari →
passa a `malware-sospetto`.

## Strato 6 — HTTPS passa ma i siti no

Due colpevoli classici in assistenza:

**Proxy rimasto impostato** (dopo un lavoro, una VPN aziendale, un adware):
```powershell
netsh winhttp show proxy
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' |
  Select ProxyEnable, ProxyServer
```
```bash
env | grep -i proxy; cat /etc/environment | grep -i proxy
```

**Data e ora sbagliate.** Un orologio fuori di giorni fa fallire tutti i
certificati TLS: il sintomo è "nessun sito si apre, tutti danno errore di
sicurezza".
```powershell
Get-Date; w32tm /query /status
```
```bash
timedatectl
```

## Ultima risorsa: reset dello stack (Windows)

Solo se tutto il resto è escluso, e **solo con il consenso esplicito del
tecnico**: scollega VPN e configurazioni di rete personalizzate, e richiede
riavvio.

```powershell
netsh winsock reset
netsh int ip reset
ipconfig /flushdns
```

Prima di lanciarlo, avvisa che si perdono le impostazioni di rete personalizzate
e che serve riavviare.

## Cosa riferire

Il primo strato che si è rotto, con l'output che lo dimostra, e da che lato sta
il problema: **PC**, **router/rete locale**, o **linea del provider**. È la
distinzione che al cliente serve davvero, perché decide chi deve chiamare.
