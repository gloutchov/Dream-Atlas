# Dream Atlas · Manuale

## 1. Requisiti e installazione

La versione `0.1.0` richiede macOS 14 o successivo e la toolchain Xcode con Swift 6. Apri Terminale nella cartella del progetto, esegui `bash scripts/build-app.sh` e apri il bundle `Dream Atlas.app` dal percorso restituito. Puoi compilarlo e aprirlo in un passaggio con `open "$(bash scripts/build-app.sh)"`.

## 2. Primo avvio e preferenze

L’app apre la finestra del diario. In **Dream Atlas → Impostazioni** puoi scegliere **Lingua** e **Aspetto**. Per esempio, seleziona **Italiano** e **Scuro**, chiudi l’app e riaprila. Le scelte persistono. **Come il sistema** segue le preferenze di macOS, con interfaccia in inglese se la lingua preferita è diversa dall’italiano.

## 3. Scrittura e ricerca

1. Seleziona **Nuovo sogno** oppure premi `⌘N`. Inserisci il titolo, scegli la data se diversa da oggi e scrivi nel campo **Racconto**.
2. Premi **Salva** oppure `⌘S`. Per esempio, salva un sogno intitolato «La città sull’acqua». Puoi salvare un titolo e completare il racconto più tardi.
3. Usa **Cerca nel diario** per trovare il sogno con `citta`, con una frase del racconto o con una data. La ricerca ignora maiuscole e accenti e accetta anche il formato `AAAA-MM-GG`.
4. Seleziona un sogno per leggerlo o modificarlo. Aprendo un altro sogno o iniziandone uno nuovo, l’app chiede conferma se restano modifiche da salvare. Per eliminare la voce selezionata usa il cestino e conferma.

## 4. Aggiornamento, copie e rimozione

Per provare una build successiva chiudi l’app, ripeti lo script e apri il nuovo bundle. Il diario resta in `~/Library/Application Support/Dream Atlas/`. Per conservarne una copia manuale, chiudi tutte le istanze e copia l’intera cartella su uno spazio privato. Se rimuovi il bundle, l’archivio rimane nella Libreria utente. macOS conserva a parte le preferenze dell’app.

## 5. Problemi e limiti

Se `swift` non è disponibile o indica una toolchain precedente, seleziona l’installazione Xcode corretta e verifica con `swift --version`. La firma ad hoc permette il collaudo sulla macchina di sviluppo. Una copia trasferita può essere soggetta ai controlli di Gatekeeper.

Se il salvataggio fallisce, il testo resta nell’editor. Correggi l’errore e riprova oppure copia il testo prima di chiudere. Salva esplicitamente prima di uscire dall’app. I limiti iniziali sono 160 caratteri per il titolo e 256 KiB UTF-8 per il racconto. Se il diario è aperto in un’altra istanza, chiudi quell’istanza e seleziona **Riprova**.

Immagini, hashtag, mappa, sito e AI sono nel [piano](PLAN.md). I dati gestiti da questa versione sono indicati nel [modello di sicurezza](SECURITY_MODEL.md).
