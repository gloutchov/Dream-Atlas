# Dream Atlas · Manuale

## 1. Requisiti e installazione

La versione `0.25.1` richiede macOS 14 o successivo. I pacchetti per Apple Silicon sono disponibili nella [release più recente su GitHub](https://github.com/gloutchov/Dream-Atlas/releases/latest) per chi ha accesso al repository. Apri il DMG, trascina **Dream Atlas** in **Applicazioni** ed espelli il disco. Se usi lo ZIP, estrailo e sposta **Dream Atlas.app** in **Applicazioni**. Per controllare i download, metti i due pacchetti e `SHA256SUMS.txt` nella stessa cartella ed esegui `shasum -a 256 -c SHA256SUMS.txt`. Il bundle ha firma ad hoc senza notarizzazione, quindi macOS può mostrare un avviso di Gatekeeper.

Per compilare dai sorgenti serve una toolchain Xcode con Swift 6. Apri Terminale nella cartella del progetto ed esegui `open "$(bash scripts/build-app.sh)"`.

Per fare prove con un archivio separato, esegui `bash scripts/build-app.sh --review` e apri **Dream Atlas Review** dal percorso stampato. Crea un sogno di esempio con **Nuovo sogno** alla prima apertura della copia.

## 2. Primo avvio e preferenze

Il logo è visibile accanto al titolo **Dream Atlas** nella barra della finestra. La stessa illustrazione, con angoli arrotondati e trasparenti, è l’icona di Dream Atlas nel Finder e nel Dock.

L’app apre la finestra del diario. In **Dream Atlas → Impostazioni** puoi scegliere **Lingua** e **Aspetto**. Per esempio, seleziona **Italiano** e **Scuro**, chiudi l’app e riaprila. Le scelte persistono. **Come il sistema** segue le preferenze di macOS, con interfaccia in inglese se la lingua preferita è diversa dall’italiano.

### Posizione del database e backup

In **Impostazioni → Generali → Database del diario** trovi il percorso di `journal.store`. **Cambia cartella…** permette di scegliere una cartella su un disco locale. Al riavvio l’app crea al suo interno una sottocartella **Dream Atlas**, con un suffisso numerico se serve, e copia il database prima di iniziare a usarlo. La copia originale resta dov’è. Le modifiche salvate prima di uscire sono incluse nel cambio. Puoi usare **Annulla cambio** prima del riavvio.

**Crea backup…** salva una copia autonoma di `journal.store` in una sottocartella datata nella destinazione scelta. Puoi lasciare l’app aperta. Il backup include i sogni e le interpretazioni salvati, i tag, le immagini inserite nel diario, le note e le didascalie. Wiki, foto di riferimento, storico del blog, preferenze, chiavi e bozze aperte sono fuori dal database. Conserva le copie in una posizione privata.

Se la copia per il cambio di cartella fallisce, l’app riapre il database attuale e indica il cambio ancora in attesa. Se manca il database già impostato su un disco esterno, ricollega il disco e scegli **Riprova**.

## 3. Scrittura e ricerca

Sotto **Diario**, scegli **Attivi** o **Archiviati**. Il contatore della barra laterale mostra tutte le voci della vista scelta, anche durante una ricerca.

1. Seleziona **Nuovo sogno** oppure premi `⌘N`. Inserisci il titolo, scegli la data se diversa da oggi e scrivi nel campo **Racconto**.
2. Premi **Salva** oppure `⌘S`. Per esempio, salva un sogno intitolato «La città sull’acqua». Puoi salvare un titolo e completare il racconto più tardi.
3. Usa **Cerca testo o #tag** per trovare il sogno con `citta`, con una frase del racconto o con una data. La ricerca di testo ignora maiuscole e accenti e accetta anche il formato `AAAA-MM-GG`.
4. Seleziona un sogno salvato per leggerlo e copiarne il testo. Premi **Modifica**, subito a destra di **Nuovo sogno**. **Salva** torna alla lettura. **Annulla modifica** chiede conferma se ci sono cambiamenti da scartare. L’app chiede la stessa conferma se passi a un’altra voce con una bozza aperta. In lettura, usa **Archivia** per spostare il sogno in **Archiviati**. Ritrovalo lì con la ricerca e usa **Ripristina** per riportarlo tra gli attivi. Per eliminarlo definitivamente, usa **Elimina sogno** (il cestino) e conferma. La cancellazione vale anche per le interpretazioni collegate, comprese quelle archiviate.

I sogni archiviati sono esclusi dalla mappa del Diario e dalle nuove edizioni del blog, compresa la pagina **Cosa ti sei perso…**. Le copie già esportate o pubblicate conservano i contenuti dell’edizione originale.

## 4. Formattazione, link e note

L’area **Racconto** segue la larghezza e l’altezza della finestra. Note e tag scorrono nel riquadro sottostante. Trascina il divisore per regolare lo spazio tra i due riquadri.

- Usa i pulsanti **Grassetto**, **Corsivo**, **Sottolineato**, **Apice** e **Pedice** sulla selezione. Senza selezione, il formato si applica al testo che digiti. Il menu con i punti cambia la dimensione. **Allineamento** agisce sui paragrafi e offre sinistra, centro, destra e giustificato.
- Premi il pulsante di citazione `"` per attivare o disattivare rientro e corsivo per il paragrafo. Per un dialogo, digita `<<` e `>>` per ottenere `«` e `»`. `⌘Z` riporta il testo allo stato precedente al secondo tasto.
- Seleziona le parole che devono diventare un link, apri **Collegamento web** e inserisci un indirizzo `https://` o `http://`. Per rimuoverlo, applica il campo vuoto alla selezione. In sola lettura, un clic apre il browser.
- Posiziona il cursore dopo la frase e premi **Inserisci nota**. Le note sono numerate per ordine di lettura. Il pulsante accanto a una nota permette di modificarla. Per toglierla, seleziona e cancella il richiamo nel testo, poi salva.

## 5. Immagini e hashtag

- Scrivi `#casa` nel **Racconto** per vederlo comparire sotto **Tag**. Con **Aggiungi tag** puoi aggiungere un tag senza modificare il testo. Usa il pulsante di rimozione accanto a un tag per toglierlo dal sogno. Se compare nel racconto, il testo rimane intatto e il tag resta escluso finché non lo aggiungi di nuovo. Salva per conservare le modifiche.
- Scrivi un solo hashtag, per esempio `#casa`, in **Cerca testo o #tag** per filtrare il diario per il tag intero. I tag usano fino a 48 caratteri tra lettere Unicode, numeri e trattini bassi. `#CASA` e `#casa` coincidono, mentre `#città` e `#citta` sono distinti.
- Posiziona il cursore e usa **Immagine → Inserisci immagine…** per scegliere un JPEG o PNG statico. Sotto il nome dell’immagine puoi scegliere **Modifica didascalia** o **Sposta al cursore**.
- Apri **Immagine → nome dell’immagine → Disposizione**. Scegli **Immagine a sinistra** o **Immagine a destra** per far scorrere il testo di fianco e poi a tutta larghezza sotto la foto. Usa **Su una riga separata** per l’impaginazione a blocchi. Per rimuoverla, selezionala nel testo e premi Canc. Le modifiche diventano definitive con **Salva**. Le immagini delle versioni precedenti appaiono in fondo al racconto, nell’ordine in cui erano state inserite. Il diario conserva una copia ridimensionata.

### Generare un’immagine nell’editor

1. In **Impostazioni → AI remota**, seleziona **OpenAI** e salva la chiave API nel Portachiavi. In **Generazione immagini**, premi **Carica modelli di immagine**, scegli un modello disponibile e abilita **Attiva la generazione con OpenAI**. La scelta si conserva sul Mac. La funzione ha un’attivazione e un modello propri e richiede **Autorizza l’invio di dati all’AI remota**. Il catalogo viene letto su richiesta per la chiave configurata. L’accesso può dipendere dai permessi del progetto e dalla verifica dell’organizzazione. [Generazione immagini OpenAI](https://developers.openai.com/api/docs/guides/image-generation) · [Fatturazione API](https://help.openai.com/en/articles/9039756-managing-billing-for-chatgpt-and-the-api-platform)
2. Apri **Modifica** o **Nuovo sogno**, posiziona il cursore nel racconto e scegli **Immagine → Genera immagine…**. Il prompt parte dal testo corrente dell’editor, comprese le modifiche della bozza, e puoi riscriverlo. **Aggiungi foto…** accetta riferimenti facoltativi JPEG e PNG con un **Commento** per foto. Con la configurazione predefinita puoi allegare fino a quattro foto, per un massimo di 8 MiB complessivi dopo la conversione locale.
3. Premi **Rivedi invio…** per controllare modello, destinazione, prompt e foto con i rispettivi commenti. **Invia a OpenAI** autorizza quella singola richiesta, che può comportare costi API. **Interrompi** ferma l’attesa su questo Mac. OpenAI potrebbe aver già ricevuto la richiesta. I limiti di byte e il timeout sono configurabili in `config/app.config.json`.
4. Rivedi il risultato, aggiungi eventualmente una **Didascalia** e premi **Inserisci nel testo**. L’immagine entra nella bozza al cursore e puoi spostarla o cambiarne la **Disposizione** dal menu **Immagine**. Premi **Salva** nell’editor per conservarla. Se la bozza è cambiata durante l’elaborazione, riapri **Genera immagine…** dalla versione aggiornata. Il blog usa l’immagine salvata con il racconto. Prima di pubblicare rivedi anche i dettagli personali riconoscibili nell’illustrazione. Prompt, foto e commenti di riferimento restano fuori dai file del blog.

## 6. Mappa delle correlazioni

1. Premi **Mappa** nella barra degli strumenti o `⌘⇧M`. Il grafo 3D si apre sempre con tutti i sogni attivi. Include i sogni isolati e mostra i tag condivisi come nodi che collegano i racconti.
2. Trascina il grafo per ruotarlo in due direzioni. Usa il gesto di ingrandimento del trackpad o il cursore **Zoom**. I pulsanti di rotazione consentono di girare la vista anche da tastiera. **Ripristina mappa** torna alla panoramica completa, azzera i filtri e riposiziona la camera.
3. Premi un nodo tag o sceglilo da **Tag condivisi** per limitare il grafo al tag. Usa **Cerca testo o #tag** per cercare per titolo, testo, data o hashtag. La lista permette di consultare i sogni anche quando le etichette dei nodi non hanno spazio sul grafo.
4. Premi un nodo sogno o una voce in lista per concentrarti sulle sue correlazioni. La vista del singolo sogno mostra fino a 24 tag e 60 sogni collegati alla volta. **Apri nel diario** apre il sogno al centro. In presenza di una bozza modificata, l’app chiede conferma prima di cambiare sogno. Con la navigazione da tastiera attiva, usa `Tab` per passare ai controlli, `Spazio` per attivarli ed `Esc` per chiudere.

Il grafo usa i tag salvati. Dopo aver modificato un tag, salva e riapri la mappa. Puoi aprire anche un sogno isolato dal grafo.

## 7. PDF e stampa

Apri il sogno salvato in lettura e scegli **Esporta o stampa**. **Esporta PDF…** permette di scegliere dove salvare il file. **Stampa…** oppure `⌘P` apre il pannello di stampa di macOS. PDF e stampa usano la stessa impaginazione. Ogni immagine e la sua didascalia occupano un blocco separato. Le note sono a piè di pagina. Una nota lunga può continuare sulle pagine successive. I link web nel PDF restano cliccabili.

## 8. Blog statico

1. Imposta il **Titolo del sito** in **Dream Atlas → Impostazioni → Blog**, oppure modificalo nella finestra **Blog**. Il titolo si conserva sul Mac. Lascia il campo vuoto per usare **Titolo del Blog**. Compila **Indirizzo del sito principale** con un URL HTTPS per mostrare la casetta a destra nella stessa intestazione di logo e titolo. L’intestazione compare nella home, nei racconti e nell’archivio. Lascia questo indirizzo vuoto per nascondere la casetta. Seleziona i racconti sotto **Sogni salvati**. Viene usata l’ultima versione salvata di ogni sogno.
2. All’apertura tutte le caselle sono vuote. Usa **Seleziona tutto** per spuntare tutti i racconti o togliere tutte le spunte. Il trattino indica una selezione parziale. Premendo la casella in questo stato selezioni tutti i racconti. Ogni racconto selezionato include tutte le sue immagini e didascalie. Deselezionando il racconto le escludi dall’edizione. Il sito riprende la formattazione del racconto e include i richiami alle note, con le note al fondo della pagina. Su schermi larghi il testo affianca le immagini secondo la disposizione salvata. Su schermi stretti le immagini sono su righe separate.
3. Premi **Genera anteprima**. Nell’intestazione il logo e il titolo sono a sinistra. Nella home il sogno più recente occupa un riquadro panoramico. Gli **Altri racconti** compaiono in una griglia che si adatta allo schermo. Per i racconti senza copertina, il blog disegna un’illustrazione celeste in CSS. La grafica segue l’aspetto chiaro o scuro e la preferenza di movimento del browser. In fondo all’elenco trovi il totale dei racconti dell’edizione, incluso quello in evidenza. Apri un racconto dal titolo o dalla copertina per rivedere testo, note, link e didascalie. Usa **Tutti i racconti** o **Pagina iniziale** per tornare alla home. Il browser mostra l’icona di Dream Atlas nella scheda della home e dei racconti, sia dall’export locale sia dopo la pubblicazione. I link web, compresa la casetta, si aprono nel browser dal sito esportato o pubblicato. L’anteprima resta offline. Se cambi titolo, indirizzo del sito principale o selezione, genera una nuova anteprima. Se l’anteprima segnala un errore di caricamento, premi **Pagina iniziale** per ricaricarla. Durante la preparazione o l’export, **Interrompi** ferma l’operazione e conserva la selezione.
4. Premi **Esporta sito…**, scegli una cartella e conferma con **Esporta qui**. L’app crea una nuova sottocartella e aggiunge un suffisso al nome se esiste già. Usa **Mostra nel Finder** e apri `index.html` in un browser. Mantieni insieme tutte le cartelle e i file del sito. La grafica segue il tema del sistema o del browser e si adatta anche agli schermi piccoli.

Nel testo dei racconti e negli estratti del blog, gli hashtag riconosciuti compaiono come parole. Per esempio, `#mare` diventa `mare`. Il testo nel diario conserva il `#`. Per aggiornare un’edizione esistente, genera una nuova anteprima e riesporta o ripubblica.

L’app prepara le immagini di tutti i racconti scelti, inclusi quelli già scritti, quando premi **Genera anteprima**. Le copie hanno il lato lungo di massimo 1.600 pixel per desktop e 720 per gli schermi stretti, con valori modificabili in configurazione. Il blog usa WebP quando produce un file più piccolo e altrimenti usa JPEG o PNG. Proporzioni, trasparenze, orientamento e didascalie sono conservati. Il diario conserva gli allegati usati nell’editor e nei PDF. Per aggiornare le immagini di un sito già pubblicato, genera una nuova edizione e pubblicala.

L’anteprima e l’export dipendono dallo spazio su disco disponibile. Se manca spazio, libera spazio o riduci la selezione e riprova. Se l’edizione supera i limiti di GitHub Pages, puoi comunque usare **Esporta sito…**. Chiunque abbia una copia della cartella esportata può leggere il contenuto scelto, compresi testo, URL e pixel delle immagini.

#### Riutilizzare le foto di riferimento

In **Impostazioni → Foto di riferimento**, premi **Aggiungi foto…**, scegli un JPEG o PNG, scrivi un **Nome** e un eventuale **Commento**, quindi premi **Salva**. Da **Modifica foto…** puoi aggiornare nome e commento o usare **Sostituisci foto…**. Il cestino chiede conferma prima di rimuovere la copia dall’archivio. Le illustrazioni già salvate nei racconti restano nel diario. Il limite predefinito è di 24 foto e 48 MiB complessivi, inclusi i dati dell’archivio.

Da **Genera immagine…**, apri **Scegli dall’archivio** e premi **Allega** sulle singole foto. La selezione parte vuota. Puoi usare anche **Aggiungi foto…** per allegare foto dal Mac per questa sola richiesta. I due gruppi condividono il limite della richiesta. Se modifichi un commento nell’editor, la modifica vale per la singola richiesta. Il nome in archivio serve a riconoscere la foto sul Mac. Se una foto allegata cambia o viene rimossa, l’app la toglie dalla selezione e chiede di rivedere l’invio.

### Selezione per anno del sogno

La lista **Sogni salvati** raggruppa i racconti per anno della data impostata nell’editor. Usa la spunta accanto all’anno per selezionare il gruppo e le spunte dei singoli racconti per rifinire la selezione. Funziona anche con i sogni già salvati e quelli inediti.

Per aggiungere **Cosa ti sei perso…**, seleziona la casella e genera l’anteprima. La pagina elenca i titoli dei sogni attivi omessi dall’edizione che Dream Atlas ha registrato dopo una pubblicazione confermata sullo stesso sito GitHub Pages, anche nell’anno corrente. I titoli sono raggruppati per anno della prima pubblicazione registrata. Se chiudi mentre Pages sta elaborando, torna nel Blog e premi **Verifica pubblicazioni in attesa**. Rivedi l’archivio in anteprima prima di pubblicare. Lo storico parte dalle pubblicazioni registrate da Dream Atlas 0.15.0.

### Pubblicazione su GitHub Pages

1. Prepara un repository pubblico dedicato al blog, con un ramo predefinito `main` e un file vuoto `/docs/.nojekyll`. In GitHub Pages scegli **Deploy from a branch**, ramo **main**, cartella **/docs**. Puoi usare l’indirizzo predefinito o un dominio HTTPS configurato in **Settings → Pages → Custom domain**. Con un dominio personalizzato GitHub aggiunge `/docs/CNAME`. Dream Atlas ne verifica il contenuto e lo conserva nelle nuove edizioni. Tieni gli altri file mantenuti a mano fuori da `/docs`.
2. Apri **Dream Atlas → Impostazioni → GitHub**. La stessa configurazione si apre da **Pubblica su GitHub…** al primo tentativo, dopo aver generato l’anteprima. Inserisci il proprietario GitHub, il nome del repository e l’ID numerico. **Trova l’ID del repository su GitHub** apre i dati pubblici del repository nel browser. Copia il valore del campo `id`.
3. Se hai già un clone del blog, scegli **Importa da un clone Git…** e seleziona la cartella del clone. L’app propone proprietario e nome da `origin` per URL GitHub HTTPS o SSH. Controlla i valori, completa l’ID e salva. Puoi sempre inserire i dati a mano, anche senza Git.
4. Usa **Crea un token su GitHub** per generare un token con accesso granulare limitato al tuo repository del blog. Imposta **Contents** su **Read and write** e **Pages** su **Read-only**. Incolla il token e premi **Salva impostazioni GitHub**. Le preferenze locali conservano la destinazione e il Portachiavi conserva il token. Per sostituirlo, incolla il nuovo token e salva. Per eliminarlo dal Mac, usa **Rimuovi token**. Da GitHub puoi revocarlo.
5. Genera l’anteprima e controlla ogni racconto scelto. Premi **Pubblica su GitHub…**, verifica destinazione, contenuti e dimensione complessiva in MB, poi premi **Pubblica**. Durante e dopo l’invio, la schermata mostra i MB dei file trasmessi in quel tentativo. I file già presenti su GitHub e riutilizzati non aumentano il contatore. Ogni edizione sostituisce il contenuto del sito. Le edizioni precedenti possono restare nella cronologia del repository pubblico. Il diario, le bozze e i racconti deselezionati con le loro immagini restano nel Mac.
6. Se GitHub sta ancora elaborando il sito, premi **Aggiorna stato**. Al termine **Apri il blog** carica la home con l’identificativo dell’edizione pubblicata. Se il repository è cambiato durante l’operazione, controlla il contenuto pubblicato e genera una nuova anteprima prima di ritentare.

[Configurazione di GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site) · [Token GitHub](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens)

## 9. AI locale

L’AI è facoltativa e parte disattivata. Avvia il server del provider sullo stesso Mac, all’indirizzo locale `127.0.0.1`, e prepara un modello per la generazione di testo.

| Provider | Porta predefinita | Preparazione |
| --- | --- | --- |
| Ollama | `11434` | Installa un modello locale e disattiva il cloud. Puoi aggiungere `"disable_ollama_cloud": true` a `~/.ollama/server.json` e riavviare Ollama, oppure avviare `OLLAMA_NO_CLOUD=1 ollama serve` quando la porta è libera. [Modalità solo locale](https://docs.ollama.com/faq#how-do-i-disable-ollama-cloud-features) |
| LM Studio | `1234` | Avvia il server dalla scheda **Developer** e carica un modello locale GGUF o MLX per la chat. Se hai attivato l’autenticazione, usa la chiave del server. [Server di LM Studio](https://lmstudio.ai/docs/cli/serve/server-start) |
| Unsloth Studio | `8888` | Avvia l’API locale e carica un modello GGUF per la chat. Crea una chiave di sola inferenza in **Settings → API**. Se avvii Studio da riga di comando, usa `--disable-tools`. [API locale di Unsloth](https://unsloth.ai/docs/basics/api) |
| Colibrì | `8000` | Avvia `coli serve` su `127.0.0.1` con un modello chat locale già caricato. Se hai configurato una chiave, inseriscila nell’app. [API di Colibrì](https://github.com/JustVugg/colibri/blob/main/docs/api.md) |
| Strata Desktop | `8791` | Installa Strata Desktop su Apple Silicon con macOS 15 o successivo e carica un modello nativo per la chat. In **Serving** copia la porta dell’indirizzo su questo Mac. Se hai configurato una chiave per quell’API, inseriscila in Dream Atlas. Verificato con Strata Desktop 0.2.29. [Strata per Mac](https://github.com/Niko1221/Strata/blob/main/docs/MAC.md) |

1. Apri **Dream Atlas → Impostazioni → AI locale** e scegli **Provider** e **Porta locale**. Se serve, inserisci la **Chiave API locale** e premi **Salva chiave**. Le chiavi sono nel Portachiavi, associate al provider e alla porta. **Rimuovi chiave** elimina la chiave della porta indicata.
2. Premi **Verifica e carica modelli** per aggiornare l’elenco, scegli un **Modello locale** e abilita **Attiva l’AI locale**. Dream Atlas usa i modelli già disponibili sul server. L’app conserva porta e modello per ciascun provider e riprende le preferenze Ollama già salvate.
3. Apri un racconto salvato in lettura. Nel menu con il nome del provider scegli **Correggi ortografia e grammatica…** oppure **Chiedi spunti di interpretazione…**. Premi **Elabora in locale** per inviare il testo al servizio su questo Mac. **Interrompi** annulla l’operazione dal lato dell’app.
4. Per correggere, confronta **Originale** e **Proposta**. **Apri la proposta nell’editor** crea una bozza con la correzione. Salvala dopo averla riletta. Gli spunti appaiono in un pannello separato e si perdono alla chiusura.

Per correggere una frase nell’editor, selezionala e premi **Correggi selezione…**. Seleziona solo testo, lasciando fuori immagini e richiami delle note. Premi **Elabora in locale**, confronta le versioni e scegli **Applica alla selezione**. Puoi annullare la sostituzione con `⌘Z`. Premi **Salva** per conservarla nel diario.

In **Impostazioni → AI locale**, puoi modificare **Limite testo AI (byte UTF-8)** e premere **Salva**. Il valore iniziale è 6.000 e puoi impostare da 128 a 24.000 byte. Per esempio, un testo di 8.420 byte può essere elaborato impostando un limite di 12.000, se il modello ha spazio sufficiente nel contesto. La finestra di elaborazione mostra la dimensione del testo quando supera il limite. Per la correzione vale anche il limite iniziale di 60 frammenti formattati.

In **Avanzate**, puoi salvare la temperatura (0–1), il massimo di token della risposta (64–8.192) e il timeout (10–300 secondi) per il provider locale selezionato. Con Ollama puoi anche impostare la finestra di contesto (512–131.072 token) o lasciare il campo vuoto per usare la configurazione del server. Per gli altri provider regola il contesto nelle opzioni del modello nel server. Una finestra più ampia può richiedere più memoria. **Ripristina predefiniti** ripristina i valori della sezione in cui lo premi.

Se la verifica fallisce, controlla il servizio, la porta, la chiave, il modello e la configurazione solo locale. Se il modello non entra in memoria, selezionane uno più piccolo. Usa server locali fidati.

### Interpretazioni salvate

Apri un sogno salvato e scegli **Genera interpretazione…** dal menu del provider locale. Premi **Elabora in locale**, rileggi testo e tag suggeriti, poi premi **Salva interpretazione**. Ogni salvataggio aggiunge una voce allo storico. Se chiudi l’anteprima, la proposta viene scartata. Per generarne una nuova, torna al sogno e ripeti l’operazione.

Apri il tab **Interpretazioni** accanto a **Diario**. Puoi visualizzare, cercare e aprire i risultati salvati anche con l’AI disattivata. Dal diario usa **Interpretazioni (N)** per vedere le letture associate al sogno. Da una lettura, **Apri sogno** torna al racconto originale. La barra **Mappa delle interpretazioni** apre il grafo 3D dei tag proposti dal modello. I nodi riaprono le interpretazioni nell’archivio.

La barra laterale di **Interpretazioni** mostra quante interpretazioni ci sono in **Attivi** o **Archiviati**. La ricerca filtra la lista e lascia visibile il totale della vista. Seleziona una voce e usa **Archivia**. In **Archiviati** puoi cercarla e premere **Ripristina**. La mappa mostra le interpretazioni attive. Usa **Elimina interpretazione** (il cestino) e conferma per rimuovere la singola lettura.

Sogni e interpretazioni hanno stati di archiviazione indipendenti. **Apri sogno** raggiunge il racconto anche se è archiviato. Testo e tag delle interpretazioni restano nell’archivio locale e sono esclusi dal blog.

### AI remota

In **Impostazioni → AI remota**, il campo **Limite testo AI (byte UTF-8)** ha gli stessi valori ammessi della scheda locale e si salva indipendentemente. Se il modello segnala un contesto insufficiente, scegli un modello con un contesto più ampio o un testo più breve.

1. Apri **Dream Atlas → Impostazioni → AI remota**. Scegli OpenAI, Grok, Gemini o Claude. Inserisci la chiave API di quel provider e premi **Salva chiave**. Ogni chiave viene conservata separatamente nel Portachiavi del Mac. **Rimuovi chiave** la cancella dal Mac dopo conferma.
2. Per Claude, compila l’**ID workspace** se la chiave lo richiede. Premi **Verifica accesso e carica modelli**. Se hai appena incollato la chiave, **Salva chiave e carica modelli** esegue entrambi i passaggi. La verifica usa la chiave per leggere il catalogo del provider. Scegli una voce in **Modello remoto**. La scelta si salva subito e l’elenco riflette l’accesso consentito dalla tua chiave. Per le funzioni testuali abilita **Attiva l’AI remota**. Attiva **Autorizza l’invio di dati all’AI remota** per autorizzare il provider scelto a ricevere i dati necessari alle funzioni che usi, inclusi i tag automatici se scegli il modello remoto. L’autorizzazione vale anche per le illustrazioni di OpenAI. Puoi revocarla in qualsiasi momento dalla stessa scheda.
3. Apri un sogno salvato e usa **Assistenza AI** per correzioni, spunti o interpretazioni. Per correggere solo una parte di una bozza, selezionala e usa **Correggi selezione…**. Se hai configurato entrambe le modalità, scegli **AI remota** nella finestra di elaborazione. Controlla provider, indirizzo, modello e **Testo da inviare**, poi premi **Invia al provider**. Il pulsante avvia questa elaborazione dopo la revisione del testo. La richiesta può comportare costi sul tuo account.

Il testo inviato segue le regole del provider scelto. L’app esclude immagini, note e metadati del diario. Le interpretazioni accettate si salvano nel diario locale con la procedura abituale. **Interrompi** ferma l’attesa su questo Mac. Il provider potrebbe aver già ricevuto il testo. Disattiva **Attiva l’AI remota** per togliere l’opzione dai flussi di assistenza.

Per OpenAI usa una [chiave della piattaforma API](https://developers.openai.com/api/docs/guides/api-keys). La [fatturazione API](https://help.openai.com/en/articles/9039756-managing-billing-for-chatgpt-and-the-api-platform) è separata dall’abbonamento ChatGPT. Ogni altro provider usa la propria chiave API.

### Tag automatici

In **Impostazioni → Generali → Tag automatici** attiva **Aggiungi tag ai racconti senza tag**. In **AI per i tag** scegli **AI locale**, la scelta iniziale. Puoi selezionare **AI remota** se hai configurato un modello remoto e autorizzato l’invio di dati in **Impostazioni → AI remota**. Se il modello che hai scelto è indisponibile, i racconti restano da elaborare.

All’avvio, l’app chiede se vuoi aggiungere tag ai racconti attivi già salvati che hanno testo e sono senza tag, inclusi quelli di un diario ripristinato. Quando premi **Salva** su un racconto attivo senza tag, il salvataggio termina subito e l’AI propone e applica i tag in background. Gli hashtag nel racconto e i tag aggiunti a mano contano come tag esistenti. Se riapri e modifichi il racconto prima della risposta, la proposta precedente viene scartata. Puoi interrompere l’elaborazione dalla barra di stato. I nuovi tag appaiono nel diario e nella mappa come i tag aggiunti a mano.

### Chat e wiki del diario

1. Premi **Chat e wiki**, accanto al comando della barra laterale sinistra, per aprire o chiudere il pannello a destra. I due pannelli si comandano separatamente. Quando la barra strumenti è compatta, i due comandi compaiono nel menu `»`. Puoi anche premere `⌥⌘S` per mostrare o nascondere la barra laterale sinistra. Nel menu **Modello** scegli il modello locale o remoto configurato in Impostazioni.
2. Seleziona un sogno per parlare del racconto salvato e delle interpretazioni collegate. Selezionando un’interpretazione passi all’ambito del sogno a cui appartiene. Usa il pulsante **Mostra la chat di tutto il diario** per togliere la selezione. Nell’ambito **Tutto il diario** l’app cerca sul Mac fra sogni e interpretazioni, inclusi quelli archiviati, e prepara gli estratti pertinenti. **Fonti del diario** permette di riaprire le voci citate.
3. Con un modello remoto e l’autorizzazione cloud attiva, nella chat di un singolo sogno premi **Invia**. Per l’intero diario, **Rivedi invio…** mostra l’indirizzo del provider, il modello, le istruzioni, la cronologia selezionata e gli estratti. La revisione si apre anche prima di un’analisi remota nella wiki. Attiva **Includi estratti della wiki** per prepararli e conferma separatamente l’invio degli estratti o della cronologia che ne deriva.
4. Le conversazioni sono distinte per sogno e intero diario. Restano in memoria durante l’uso e vengono azzerate quando cambia l’archivio. **Nuova chat** consente di azzerare la conversazione corrente dopo conferma. La finestra di contesto e il limite AI regolabile determinano quanto testo entra in ogni richiesta.

Nella scheda **Wiki**, premi **Analizza il sogno** per generare una pagina relativa alla selezione oppure **Analizza il prossimo sogno** per elaborare una voce ancora priva di pagina. Ogni analisi può proporre tag anche partendo da un sogno senza tag, indicare sinonimi e motivare collegamenti tra fonti. Le pagine restano nella wiki locale dopo la chiusura dell’app. **Rivedi tag…** apre la proposta. Seleziona i tag che vuoi aggiungere e premi **Salva i tag selezionati**.

L’app aggiorna indice, pagine tematiche e registro quando completa un’analisi. Se il testo, il titolo o la data di una fonte cambiano, o la fonte viene eliminata, l’app ritira le pagine che la citano. Puoi poi analizzare di nuovo il sogno. Le pagine Markdown sono nella sottocartella privata `wiki/` dell’archivio. Il file `current` identifica l’edizione che contiene `index.md` e `log.md`.

## 10. Aggiornamento, copie e rimozione

Per aggiornare Dream Atlas, chiudi l’app e sostituisci il bundle in **Applicazioni** con quello della nuova release. Se usi la compilazione da sorgenti, ripeti lo script e apri il nuovo bundle. La posizione predefinita del database è `~/Library/Application Support/Dream Atlas/`. Prima di aggiornare, salva un backup del database. Per una copia completa dei file locali chiudi tutte le istanze e copia in uno spazio privato la cartella in Application Support e l’eventuale cartella esterna del database. Il diario usa lo schema SwiftData V5, introdotto con la versione `0.19.0`. Gli archivi con schemi V1–V4 vengono migrati automaticamente a V5 al primo avvio; sogni e interpretazioni esistenti prima della migrazione a V5 restano attivi. Per tornare alla versione precedente, non riaprire con essa l’archivio migrato: a programma chiuso ripristina una copia integra dell’intera cartella fatta prima dell’aggiornamento, conservando separatamente anche l’archivio aggiornato. Se rimuovi il bundle, il database rimane nella posizione attiva e gli altri file locali restano nella Libreria utente. macOS conserva a parte le preferenze dell’app. Passando dalla `0.6.0` alla `0.6.1`, il nuovo identificatore dell’app richiede di reimpostare lingua e tema se personalizzati e di configurare nuovamente GitHub, incluso il token.

Per ripristinare un backup del database, prendi nota della **Posizione attuale** e chiudi tutte le istanze. Metti al sicuro il file `journal.store` attuale e gli eventuali file `journal.store-wal`, `journal.store-shm` e `journal.store-journal` spostandoli insieme in una cartella separata. Copia il `journal.store` del backup nella posizione attiva e riapri Dream Atlas.

## 11. Problemi e limiti

Se `swift` non è disponibile o indica una toolchain precedente, seleziona l’installazione Xcode corretta e verifica con `swift --version`. La firma ad hoc permette il collaudo sulla macchina di sviluppo. Una copia trasferita può essere soggetta ai controlli di Gatekeeper.

Se il salvataggio fallisce, il testo resta nell’editor. Correggi l’errore e riprova oppure copia il testo prima di chiudere. Salva esplicitamente prima di uscire dall’app. I limiti iniziali sono 160 caratteri per il titolo e 256 KiB UTF-8 per il racconto. Se il diario è aperto in un’altra istanza, chiudi quell’istanza e seleziona **Riprova**.

I limiti iniziali sono 8 immagini, 128 note e 128 modifiche manuali ai tag per sogno. Ogni immagine può avere fino a 8 MiB e 20 milioni di pixel in ingresso. La copia nel diario ha il lato lungo di massimo 2.048 pixel e la didascalia può avere fino a 300 caratteri. Ogni nota può occupare fino a 16 KiB UTF-8. Il documento formattato ha un limite separato di 4 MiB, esclusi i file immagine. Chi compila l’app può regolare questi valori, i margini e il formato della pagina in `config/app.config.json`. Il formato predefinito è A4.

I provider AI remoti sono nel [piano](PLAN.md). I dati gestiti da questa versione sono indicati nel [modello di sicurezza](SECURITY_MODEL.md).
