# Dream Atlas · Manuale

## 1. Requisiti e installazione

La versione `0.2.0` richiede macOS 14 o successivo e la toolchain Xcode con Swift 6. Apri Terminale nella cartella del progetto, esegui `bash scripts/build-app.sh` e apri il bundle `Dream Atlas.app` dal percorso restituito. Puoi compilarlo e aprirlo in un passaggio con `open "$(bash scripts/build-app.sh)"`.

## 2. Primo avvio e preferenze

L’app apre la finestra del diario. In **Dream Atlas → Impostazioni** puoi scegliere **Lingua** e **Aspetto**. Per esempio, seleziona **Italiano** e **Scuro**, chiudi l’app e riaprila. Le scelte persistono. **Come il sistema** segue le preferenze di macOS, con interfaccia in inglese se la lingua preferita è diversa dall’italiano.

## 3. Scrittura e ricerca

1. Seleziona **Nuovo sogno** oppure premi `⌘N`. Inserisci il titolo, scegli la data se diversa da oggi e scrivi nel campo **Racconto**.
2. Premi **Salva** oppure `⌘S`. Per esempio, salva un sogno intitolato «La città sull’acqua». Puoi salvare un titolo e completare il racconto più tardi.
3. Usa **Cerca testo o #tag** per trovare il sogno con `citta`, con una frase del racconto o con una data. La ricerca di testo ignora maiuscole e accenti e accetta anche il formato `AAAA-MM-GG`.
4. Seleziona un sogno per leggerlo o modificarlo. Aprendo un altro sogno o iniziandone uno nuovo, l’app chiede conferma se restano modifiche da salvare. Per eliminare la voce selezionata usa il cestino e conferma.

## 4. Immagini e hashtag

- Scrivi `#casa` nel **Racconto** per vederlo comparire sotto **Tag**. Con **Aggiungi tag** puoi aggiungere un tag senza modificare il testo. Usa il pulsante di rimozione accanto a un tag per toglierlo dal sogno. Se compare nel racconto, il testo rimane intatto e il tag resta escluso finché non lo aggiungi di nuovo. Salva per conservare le modifiche.
- Scrivi un solo hashtag, per esempio `#casa`, in **Cerca testo o #tag** per filtrare il diario per il tag intero. I tag usano fino a 48 caratteri tra lettere Unicode, numeri e trattini bassi. `#CASA` e `#casa` coincidono, mentre `#città` e `#citta` sono distinti.
- Con **Aggiungi immagine** scegli un JPEG o PNG statico. L’anteprima appare sotto **Immagini**, con il campo **Didascalia** facoltativo. Per togliere la foto usa il cestino accanto alla didascalia e conferma. **Salva** registra immagini, rimozioni e didascalie. L’app conserva una copia ridimensionata nel diario e lascia il file originale al suo posto.

## 5. Aggiornamento, copie e rimozione

Per provare una build successiva chiudi l’app, ripeti lo script e apri il nuovo bundle. Il diario resta in `~/Library/Application Support/Dream Atlas/`. Per conservarne una copia manuale, chiudi tutte le istanze e copia l’intera cartella su uno spazio privato. Fai una copia prima di aggiornare dalla versione `0.1.0`. La `0.2.0` migra il database al primo avvio. Per usare di nuovo la `0.1.0` serve la copia precedente. Se rimuovi il bundle, l’archivio rimane nella Libreria utente. macOS conserva a parte le preferenze dell’app.

## 6. Problemi e limiti

Se `swift` non è disponibile o indica una toolchain precedente, seleziona l’installazione Xcode corretta e verifica con `swift --version`. La firma ad hoc permette il collaudo sulla macchina di sviluppo. Una copia trasferita può essere soggetta ai controlli di Gatekeeper.

Se il salvataggio fallisce, il testo resta nell’editor. Correggi l’errore e riprova oppure copia il testo prima di chiudere. Salva esplicitamente prima di uscire dall’app. I limiti iniziali sono 160 caratteri per il titolo e 256 KiB UTF-8 per il racconto. Se il diario è aperto in un’altra istanza, chiudi quell’istanza e seleziona **Riprova**.

I limiti iniziali sono 8 immagini e 128 modifiche manuali ai tag per sogno. Ogni immagine può avere fino a 8 MiB e 20 milioni di pixel in ingresso. La copia nel diario ha il lato lungo di massimo 2.048 pixel e la didascalia può avere fino a 300 caratteri. Chi compila l’app può regolare questi valori in `config/app.config.json`.

Mappa, sito e AI sono nel [piano](PLAN.md). I dati gestiti da questa versione sono indicati nel [modello di sicurezza](SECURITY_MODEL.md).
