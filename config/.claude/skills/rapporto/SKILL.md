---
name: rapporto
description: Produce il documento finale da consegnare al cliente al termine dell'intervento: scheda della macchina, cosa è stato trovato, cosa è stato fatto, cosa resta da fare, cosa conviene comprare e perché. Usala per chiudere un lavoro, quando il tecnico dice "fai il rapporto", "scrivi il riepilogo" o "prepara la nota per il cliente".
---

# Rapporto di intervento

Il documento che resta al cliente. Deve essere leggibile da chi non è tecnico,
ma senza raccontare balle: se il PC è vecchio e non vale la spesa, si scrive.

## Come scriverlo

**Il cliente non è un tecnico.** "Frammentazione dell'indice MFT" non gli dice
nulla. "Il disco è di tipo meccanico, la tecnologia di quindici anni fa: è il
motivo per cui ci mette due minuti ad accendersi" sì.

**Ogni affermazione con il suo numero.** Non "poca memoria" ma "4 GB di RAM,
mentre Windows 11 ne chiede 8 per lavorare senza rallentare". I numeri li hai
raccolti nella diagnosi: usali.

**Distingui il fatto dall'opinione.** Cosa hai misurato, cosa hai cambiato, cosa
consigli. Sono tre cose diverse e vanno in tre sezioni diverse.

**Non promettere.** Se hai liberato 12 GB e disattivato quattro avvii automatici,
scrivi quello. Non "adesso è veloce".

## Struttura

Salva il file sulla chiavetta (in `temp/rapporti/`), **non** sul PC del cliente,
con un nome tipo `2026-08-09-cognome-cliente.md`.

```markdown
# Rapporto di intervento — <cliente>

Data: <data>          Tecnico: <nome>
Macchina: <marca modello>

## La macchina

| | |
|---|---|
| Sistema | Windows 11 Home 23H2 |
| Processore | Intel i3-4005U, 2 core |
| Memoria | 4 GB |
| Disco | HDD meccanico 500 GB (di cui 12 GB liberi) |
| Batteria | 62% della capacità originale |
| Acceso da | 43 giorni senza riavvio |

## Cosa è stato riscontrato

1. **Il disco è meccanico.** È la causa principale della lentezza: ogni
   operazione aspetta il disco. Un disco a stato solido (SSD) sullo stesso
   computer riduce l'avvio da circa due minuti a una quindicina di secondi.
2. **Memoria insufficiente.** 4 GB con questo sistema significa che il computer
   usa il disco come memoria, e il disco è lento: i due problemi si sommano.
3. **Spazio quasi esaurito.** 12 GB liberi su 500: sotto questa soglia gli
   aggiornamenti di Windows falliscono.
4. **Undici programmi si avviavano insieme al computer**, di cui due antivirus
   diversi installati contemporaneamente — si ostacolano a vicenda.

## Cosa è stato fatto

- liberati **34 GB** rimuovendo aggiornamenti vecchi, componenti superati e file
  temporanei di sistema (nessun documento o foto è stato toccato);
- disattivati 6 avvii automatici non necessari, elencati qui sotto: <elenco>;
- rimosso il secondo antivirus, lasciando <nome>;
- verificata la salute del disco: **nessun errore** al momento.

## Cosa consigliamo

| Intervento | Effetto | Priorità |
|---|---|---|
| Sostituzione disco con SSD 500 GB | La differenza più grande: avvio e programmi | Alta |
| Aggiunta memoria a 8 GB | Elimina il rallentamento con più programmi aperti | Alta |
| Pulizia interna e pasta termica | La ventola gira sempre: si surriscalda | Media |
| Sostituzione batteria | Tiene 40 minuti invece di due ore | Bassa |

I primi due si fanno nello stesso intervento e trasformano questo computer.

## Da sapere

- **I dati non sono stati toccati.** Nessun documento, foto o posta è stato
  spostato o cancellato.
- **Non c'è un backup.** Il disco per ora è sano, ma quando si guasta non c'è
  preavviso: consigliamo una copia dei documenti su un disco esterno o in cloud.
- Il computer non veniva riavviato da 43 giorni: riavviarlo una volta a settimana
  aiuta.
```

## Se la conclusione è "non conviene"

Va scritta, con i conti in chiaro: costo dei componenti più manodopera, contro il
prezzo di una macchina nuova o ricondizionata equivalente. Il cliente ha diritto
di scegliere sapendo i numeri, e un tecnico che lo dice si guadagna la fiducia
per la volta dopo.

## Prima di chiudere

Rileggi il rapporto e togli il gergo che è rimasto. Poi ricorda al tecnico due
cose: **riprendere la chiavetta**, e — se sono state usate credenziali o token —
di custodire il drive: le credenziali sono salvate sulla chiavetta, ma sistema
operativo, browser e strumenti eseguiti possono avere lasciato tracce sul PC.
