# Dream Atlas

## Italiano

Dream Atlas è un diario onirico privato per Mac. La versione `0.25.1` permette di scrivere racconti formattati con immagini, link e note, esportarli in PDF o stamparli. La sezione **Blog** permette di rivedere un sito con i racconti scelti e tutte le loro immagini e didascalie, esportarlo in locale e pubblicarlo su GitHub Pages in un repository dedicato scelto dall’utente. Le immagini del blog sono ridimensionate e compresse in locale anche per i racconti già scritti. Il diario conserva i propri allegati. La scheda del browser usa l’icona di Dream Atlas. La home presenta il sogno più recente in un riquadro panoramico, seguito dalla griglia dei racconti. Il blog segue l’aspetto chiaro o scuro del browser. Il totale dei racconti dell’edizione include quello in evidenza. Puoi scegliere i racconti per anno del sogno e includere un archivio dei titoli già pubblicati e omessi dall’edizione. Le barre laterali di Diario e Interpretazioni mostrano il totale delle voci in Attivi o Archiviati. In Diario e Interpretazioni puoi archiviare, ripristinare ed eliminare le voci. Nel blog gli hashtag compaiono come parole, per esempio `#mare` diventa `mare`. La mappa 3D si apre con tutti i sogni attivi e mostra i collegamenti tramite i tag condivisi. Il diario usa un database SwiftData locale.

### Pagina di presentazione

Apri [la landing](docs/index.html) con `open docs/index.html` dalla cartella del progetto. La pagina segue lingua e aspetto del browser e permette di cambiarli dall’intestazione. L’intestazione rimane visibile mentre scorri e offre i link Home, Novità, Funzionalità e Privacy First. La navigazione scorre fino alla sezione scelta e segue la preferenza di movimento del sistema. La sezione **Novità** presenta i tag automatici e il backup del database. Il repository e la [release più recente](https://github.com/gloutchov/Dream-Atlas/releases/latest) sono pubblici. Non serve un account GitHub per consultarli; le operazioni di pubblicazione del blog richiedono invece le credenziali e i permessi del repository di destinazione.

### Avvio locale

Servono macOS 14 o successivo e una toolchain Xcode con Swift 6. Dalla root del progetto, esegui:

```sh
open "$(bash scripts/build-app.sh)"
```

Usa **Nuovo sogno** per scrivere un racconto, oppure selezionane uno salvato e premi **Modifica** accanto a **Nuovo sogno**. La barra di formattazione contiene citazioni, link, immagini e note. Dal menu dell’immagine, **Disposizione** permette di affiancarle al testo a sinistra o a destra. Dopo **Salva**, usa **Esporta o stampa** per creare una copia impaginata. Cerca `#casa` per filtrare il diario e apri **Mappa** per esplorare i collegamenti. In **Blog** spunta i sogni salvati uno alla volta o usa **Seleziona tutto**. Poi usa **Genera anteprima** ed **Esporta sito…**. **Dream Atlas → Impostazioni** conserva lingua e tema fra gli avvii. In **Impostazioni → Blog** puoi salvare il titolo del sito e aggiungere un indirizzo HTTPS per mostrare una casetta a destra nell’intestazione del blog, sulla stessa riga del logo e del titolo. Nella scheda **GitHub** puoi configurare la pubblicazione. La destinazione resta nelle preferenze locali e il token nel Portachiavi. La pubblicazione conserva il dominio personalizzato configurato su GitHub Pages. I valori iniziali e i limiti si configurano in `config/app.config.json` prima della build.

**Impostazioni → AI locale** permette di scegliere tra Ollama, LM Studio, Unsloth Studio, Colibrì e Strata. Puoi generare e salvare interpretazioni con tag tematici, esplorarle nel grafo 3D dedicato, chiedere spunti su un racconto salvato o confrontare una proposta di correzione per l’intero racconto o per il testo selezionato nell’editor. [Configurazione e uso](ISTRUZIONI.md#9-ai-locale)

**Impostazioni → AI remota** supporta OpenAI, Grok, Gemini e Claude con chiavi personali nel Portachiavi. Una preferenza in questa scheda autorizza l’invio di dati alle funzioni AI remote. I flussi che rileggono l’intero diario o usano materiale della wiki mostrano la richiesta da confermare. Le schede AI locale e AI remota consentono di regolare i rispettivi limiti di testo. In AI locale → Avanzate puoi regolare i parametri del provider selezionato. [Configurazione e consenso](ISTRUZIONI.md#ai-remota)

Usa **Chat e wiki**, accanto al comando della barra laterale sinistra, per parlare del sogno selezionato o cercare estratti in tutto il diario. La wiki locale raccoglie temi, proposte di tag e collegamenti con le fonti. Puoi rivedere e salvare nel diario i tag che scegli. [Chat e wiki del diario](ISTRUZIONI.md#chat-e-wiki-del-diario)

**Impostazioni → Generali → Tag automatici** permette di scegliere AI locale o remota per i racconti attivi senza tag. All’avvio conferma l’elaborazione dei racconti già salvati. Dopo **Salva** l’app aggiunge i tag in background.

Nell’editor, **Immagine → Genera immagine…** usa OpenAI per illustrare la bozza. Puoi modificare il prompt e allegare foto dal Mac o da **Impostazioni → Foto di riferimento**, dove gestisci le copie locali con nome e commento. Scegli le foto per ogni richiesta. Rivedi l’invio, inserisci l’illustrazione al cursore e salva il racconto. [Generare un’immagine nell’editor](ISTRUZIONI.md#generare-unimmagine-nelleditor)

### Sviluppo e distribuzione

- `swift test` verifica diario, immagini, migrazione, mappa, editor, impaginazione PDF ed esportazione e pubblicazione del blog con dati sintetici, archivi temporanei e GitHub simulato. Copre anche l’importazione da un clone Git sintetico e i provider AI locali con trasporto simulato. Compila anche l’app in debug.
- `swift build` compila il prodotto eseguibile.
- `DREAM_ATLAS_LARGE_EDITION_STORIES=72 swift test -c release --filter measuresLargeBlogEditionUsingOneSavedStoryAtATime` misura una generazione sintetica oltre 96 MiB in ingresso e in uscita e riporta il picco di memoria del processo.
- La CI in `.github/workflows/ci.yml` ripete `swift build` e `swift test` sul runner `xcode-27`, con Xcode 27.2. Parte al push su `main`, sulle pull request verso `main` e su avvio manuale. Non parte se la modifica tocca solo file Markdown o la cartella `docs/`.
- Dependabot (`.github/dependabot.yml`) controlla ogni mese Swift e le GitHub Actions. Oggi `Package.swift` non dichiara dipendenze esterne, quindi non apre PR finché non se ne aggiunge una.
- `bash scripts/build-app.sh` genera e verifica un bundle con firma ad hoc nella directory temporanea di macOS, fuori da eventuali cartelle del progetto sincronizzate da Finder.
- `bash scripts/build-app.sh --review` prepara **Dream Atlas Review**, con sandbox e archivio di prova separato dal diario principale.
- `bash scripts/package-app.sh` crea ZIP, DMG e `SHA256SUMS.txt` dalla stessa build e stampa la cartella dei pacchetti. Per installare dal DMG, aprilo e trascina **Dream Atlas** in **Applicazioni**. La firma ad hoc è priva di notarizzazione.
- In **Impostazioni → Generali → Database del diario** puoi cambiare la cartella del database al prossimo avvio e creare un backup dei sogni e delle interpretazioni salvati. La posizione predefinita è `~/Library/Application Support/Dream Atlas/`. SwiftData usa il database locale con iCloud disabilitato. Consulta il modello di sicurezza per permessi, copie e limiti.

Licenza [Apache 2.0](LICENSE). [Manuale italiano](ISTRUZIONI.md) · [Manuale inglese](INSTRUCTIONS.md) · [Sicurezza](SECURITY_MODEL.md) · [Mappa](MAP.md) · [Piano](PLAN.md)

## English

Dream Atlas is a private dream journal for Mac. Version `0.25.1` lets you write rich stories with images, links and footnotes, then export them as PDFs or print them. The **Blog** section previews a site with selected stories and all their images and captions, exports it locally and publishes it to GitHub Pages in a dedicated repository of your choice. The app resizes and compresses blog images locally for saved stories, including older ones. The journal keeps its attachments. The browser tab uses the Dream Atlas icon. The home page presents the newest dream in a panoramic feature, followed by the story grid. The blog follows the browser’s light or dark appearance. The edition total includes the featured story. You can select stories by dream year and include an archive of previously published titles omitted from the edition. The Journal and Interpretations sidebars show the total in Active or Archived. In Journal and Interpretations, you can archive, restore and delete entries. In the blog, hashtags appear as words, so `#sea` appears as `sea`. The 3D map opens with all active dreams and shows their connections through shared tags. The journal uses a local SwiftData database.

### Product website

Open [the product website](docs/index.html) by running `open docs/index.html` from the project folder. The page follows browser language and appearance, with overrides in the header. The header remains visible as you scroll and links to Home, What’s New, Features and Privacy First. Navigation scrolls to the chosen section and respects the system motion preference. The **What’s New** section introduces automatic journal tags and database backups. The repository and [latest release](https://github.com/gloutchov/Dream-Atlas/releases/latest) are publicly accessible. No GitHub account is needed to view them; publishing the blog requires credentials and permissions for the destination repository.

### Local launch

You need macOS 14 or later and an Xcode toolchain with Swift 6. From the project root, run:

```sh
open "$(bash scripts/build-app.sh)"
```

Choose **New Dream** to write a story or select a saved one and click **Edit** beside **New Dream**. The formatting toolbar includes quotes, links, images and footnotes. Use **Layout** in an image’s menu to wrap text beside it. After clicking **Save**, use **Export or Print** to create a paginated copy. Search for `#casa` to filter the journal and open **Map** to explore connections. In **Blog**, check saved dreams individually or use **Select all**, then use **Generate preview** and **Export site…**. **Dream Atlas → Settings** keeps language and appearance preferences across launches. Use **Settings → Blog** to save the site title and add an HTTPS address for the house icon on the right of the blog header, aligned with the logo and title on the left. Use the **GitHub** tab to set up publishing. The destination lives in local preferences and the token in Keychain. Publishing preserves the custom domain configured in GitHub Pages. Set defaults and limits in `config/app.config.json` before building.

Use **Settings → Local AI** to choose Ollama, LM Studio, Unsloth Studio, Colibrì or Strata. Generate and save interpretations with thematic tags, explore them in their own 3D graph, ask for reflection prompts on a saved story, or compare a proofreading suggestion for the whole story or selected text in the editor. [Setup and use](INSTRUCTIONS.md#9-local-ai)

**Settings → Remote AI** supports OpenAI, Grok, Gemini and Claude with personal API keys in Keychain. A preference in this tab authorizes sending data to remote AI features. Workflows that search the entire journal or use wiki material show a request for review. Set separate text limits in Local AI and Remote AI, and adjust the selected local provider’s parameters in Local AI → Advanced. [Setup and consent](INSTRUCTIONS.md#remote-ai)

Use **Chat and Wiki**, beside the left sidebar toggle, to discuss the selected dream or search for excerpts across the journal. The private wiki keeps themes, tag suggestions and linked sources. Review the tags and save the ones you choose to the journal. [Journal chat and wiki](INSTRUCTIONS.md#journal-chat-and-wiki)

Under **Settings → General → Automatic Tags**, choose local or remote AI for active stories without tags. At startup, confirm processing for existing stories. After you click **Save**, the app adds tags in the background.

In the editor, **Image → Generate Image…** uses OpenAI to illustrate the draft. Edit the prompt and attach photos from your Mac or from **Settings → Reference Photos**, where you manage local copies with names and comments. Choose the photos for each request. Review the request, insert the illustration at the cursor, and save the story. [Generating an image in the editor](INSTRUCTIONS.md#generating-an-image-in-the-editor)

### Development and distribution

- `swift test` checks the journal, images, migration, map, editor, PDF layout and blog export and publishing with synthetic data, temporary archives and mocked GitHub responses. It also checks import from a synthetic Git clone and local AI providers with mocked transport. The test command builds the app in debug mode.
- `swift build` compiles the executable product.
- `DREAM_ATLAS_LARGE_EDITION_STORIES=72 swift test -c release --filter measuresLargeBlogEditionUsingOneSavedStoryAtATime` measures a synthetic edition over 96 MiB in input and output and reports the process peak memory.
- CI in `.github/workflows/ci.yml` repeats `swift build` and `swift test` on the `xcode-27` runner, with Xcode 27.2. It runs on push to `main`, on pull requests targeting `main`, and when started manually. It does not run when a change touches only Markdown files or the `docs/` folder.
- Dependabot (`.github/dependabot.yml`) checks Swift and GitHub Actions monthly. `Package.swift` currently declares no external dependencies, so it opens no pull requests until one is added.
- `bash scripts/build-app.sh` creates and verifies an ad hoc signed bundle in the macOS temporary directory, outside any Finder-synced project folders.
- `bash scripts/build-app.sh --review` creates **Dream Atlas Review** with App Sandbox and a test archive separate from the main journal.
- `bash scripts/package-app.sh` creates the ZIP, DMG and `SHA256SUMS.txt` from the same build and prints the package directory. To install from the DMG, open it and drag **Dream Atlas** to **Applications**. The ad hoc signature has no notarization.
- Under **Settings → General → Journal Database**, you can change the database folder on the next launch and back up saved dreams and interpretations. The default location is `~/Library/Application Support/Dream Atlas/`. SwiftData uses the local database with iCloud disabled. See the security model for permissions, copies and limits.

[Apache 2.0](LICENSE) license. [Italian manual](ISTRUZIONI.md) · [English manual](INSTRUCTIONS.md) · [Security](SECURITY_MODEL.md) · [Map](MAP.md) · [Roadmap](PLAN.md)
