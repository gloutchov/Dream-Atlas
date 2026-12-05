# Dream Atlas · Manuale

## 1. Requisiti e installazione

La versione `0.4.0` richiede macOS 14 o successivo e la toolchain Xcode con Swift 6. Apri Terminale nella cartella del progetto, esegui `bash scripts/build-app.sh` e apri il bundle `Dream Atlas.app` dal percorso restituito. Puoi compilarlo e aprirlo in un passaggio con `open "$(bash scripts/build-app.sh)"`.

## 2. Primo avvio e preferenze

L’app apre la finestra del diario. In **Dream Atlas → Impostazioni** puoi scegliere **Lingua** e **Aspetto**. Per esempio, seleziona **Italiano** e **Scuro**, chiudi l’app e riaprila. Le scelte persistono. **Come il sistema** segue le preferenze di macOS, con interfaccia in inglese se la lingua preferita è diversa dall’italiano.

## 3. Scrittura e ricerca

1. Seleziona **Nuovo sogno** oppure premi `⌘N`. Inserisci il titolo, scegli la data se diversa da oggi e scrivi nel campo **Racconto**.
2. Premi **Salva** oppure `⌘S`. Per esempio, salva un sogno intitolato «La città sull’acqua». Puoi salvare un titolo e completare il racconto più tardi.
3. Usa **Cerca testo o #tag** per trovare il sogno con `citta`, con una frase del racconto o con una data. La ricerca di testo ignora maiuscole e accenti e accetta anche il formato `AAAA-MM-GG`.
4. Seleziona un sogno salvato per leggerlo e copiarne il testo. Premi **Modifica** per apportare cambiamenti. **Salva** torna alla lettura. **Annulla modifica** chiede conferma se ci sono cambiamenti da scartare. L’app chiede la stessa conferma se passi a un’altra voce con una bozza aperta. Per eliminare il sogno selezionato usa il cestino e conferma.

## 4. Formattazione, link e note

- Usa i pulsanti **Grassetto**, **Corsivo**, **Sottolineato**, **Apice** e **Pedice** sulla selezione. Senza selezione, il formato si applica al testo che digiti. Il menu con i punti cambia la dimensione. **Allineamento** agisce sui paragrafi e offre sinistra, centro, destra e giustificato.
- Premi il pulsante di citazione `"` per attivare o disattivare rientro e corsivo per il paragrafo. Per un dialogo, digita `<<` e `>>` per ottenere `«` e `»`. `⌘Z` riporta il testo allo stato precedente al secondo tasto.
- Seleziona le parole che devono diventare un link, apri **Collegamento web** e inserisci un indirizzo `https://` o `http://`. Per rimuoverlo, applica il campo vuoto alla selezione. In sola lettura, un clic apre il browser.
- Posiziona il cursore dopo la frase e premi **Inserisci nota**. Le note sono numerate per ordine di lettura. Il pulsante accanto a una nota permette di modificarla. Per toglierla, seleziona e cancella il richiamo nel testo, poi salva.

## 5. Immagini e hashtag

- Scrivi `#casa` nel **Racconto** per vederlo comparire sotto **Tag**. Con **Aggiungi tag** puoi aggiungere un tag senza modificare il testo. Usa il pulsante di rimozione accanto a un tag per toglierlo dal sogno. Se compare nel racconto, il testo rimane intatto e il tag resta escluso finché non lo aggiungi di nuovo. Salva per conservare le modifiche.
- Scrivi un solo hashtag, per esempio `#casa`, in **Cerca testo o #tag** per filtrare il diario per il tag intero. I tag usano fino a 48 caratteri tra lettere Unicode, numeri e trattini bassi. `#CASA` e `#casa` coincidono, mentre `#città` e `#citta` sono distinti.
- Posiziona il cursore e usa **Immagine → Inserisci immagine…** per scegliere un JPEG o PNG statico. Sotto il nome dell’immagine puoi scegliere **Modifica didascalia** o **Sposta al cursore**. Per rimuoverla, selezionala nel testo e premi Canc. Le modifiche diventano definitive con **Salva**. Le immagini delle versioni precedenti appaiono in fondo al racconto, nell’ordine in cui erano state inserite. Il diario conserva una copia ridimensionata.

## 6. Mappa delle correlazioni

1. Seleziona un sogno salvato nel diario e premi **Mappa** nella barra degli strumenti o `⌘⇧M`.
2. Scegli un tag sotto **Tag condivisi**. Il numero sul pulsante indica quanti altri sogni hanno quel tag. La mappa espande un tag alla volta e mostra la parola chiave su ogni collegamento. Usa **Filtra i sogni collegati** per restringere il ramo per titolo, testo, data o hashtag.
3. Premi un sogno collegato per metterlo al centro della mappa. **Torna al sogno iniziale** riporta alla partenza. **Apri nel diario** apre nel diario il sogno al centro. Se hai una bozza aperta con modifiche, l’app chiede conferma prima di passare a un altro sogno.
4. Con la navigazione da tastiera di macOS attiva, usa `Tab` e `Maiusc-Tab` per spostarti tra i controlli, `Spazio` per attivarli ed `Esc` per chiudere. VoiceOver può leggere il tag selezionato, il numero di sogni associati e il tag di ciascun collegamento.

La mappa usa i tag salvati. Per esempio, con «La casa sull’acqua» e «Il cortile» entrambi associati a `#casa`, scegli il tag per passare da un sogno all’altro. Se togli un tag, salva e riapri la mappa per vedere i collegamenti aggiornati. Un sogno senza tag in comune rimane consultabile nella mappa.

## 7. PDF e stampa

Apri il sogno salvato in lettura e scegli **Esporta o stampa**. **Esporta PDF…** permette di scegliere dove salvare il file. **Stampa…** oppure `⌘P` apre il pannello di stampa di macOS. PDF e stampa usano la stessa impaginazione, con immagini e didascalie al loro posto e note a piè di pagina. Una nota lunga può continuare sulle pagine successive. I link web nel PDF restano cliccabili.

## 8. Aggiornamento, copie e rimozione

Per provare una build successiva chiudi l’app, ripeti lo script e apri il nuovo bundle. Il diario resta in `~/Library/Application Support/Dream Atlas/`. Prima di aggiornare alla `0.4.0`, chiudi tutte le istanze e copia l’intera cartella su uno spazio privato. Il database precedente viene migrato al primo avvio. Per tornare alla versione precedente serve la copia fatta prima dell’aggiornamento. Se rimuovi il bundle, l’archivio rimane nella Libreria utente. macOS conserva a parte le preferenze dell’app.

## 9. Problemi e limiti

Se `swift` non è disponibile o indica una toolchain precedente, seleziona l’installazione Xcode corretta e verifica con `swift --version`. La firma ad hoc permette il collaudo sulla macchina di sviluppo. Una copia trasferita può essere soggetta ai controlli di Gatekeeper.

Se il salvataggio fallisce, il testo resta nell’editor. Correggi l’errore e riprova oppure copia il testo prima di chiudere. Salva esplicitamente prima di uscire dall’app. I limiti iniziali sono 160 caratteri per il titolo e 256 KiB UTF-8 per il racconto. Se il diario è aperto in un’altra istanza, chiudi quell’istanza e seleziona **Riprova**.

I limiti iniziali sono 8 immagini, 128 note e 128 modifiche manuali ai tag per sogno. Ogni immagine può avere fino a 8 MiB e 20 milioni di pixel in ingresso. La copia nel diario ha il lato lungo di massimo 2.048 pixel e la didascalia può avere fino a 300 caratteri. Ogni nota può occupare fino a 16 KiB UTF-8. Il documento formattato ha un limite separato di 4 MiB, esclusi i file immagine. Chi compila l’app può regolare questi valori, i margini e il formato della pagina in `config/app.config.json`. Il formato predefinito è A4.

Sito e AI sono nel [piano](PLAN.md). I dati gestiti da questa versione sono indicati nel [modello di sicurezza](SECURITY_MODEL.md).
