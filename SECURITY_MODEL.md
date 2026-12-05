# Dream Atlas · Modello di sicurezza / Security model

## Italiano

### 1. Controlli implementati

La versione `0.4.0` esegue una UI SwiftUI con il database SwiftData locale `~/Library/Application Support/Dream Atlas/journal.store`. Sincronizzazione CloudKit disabilitata. L’app non apre porte né invia richieste di rete. `UserDefaults` conserva lingua e tema. Il JSON del bundle valida lingua, tema, limiti di testo, tag, immagini e note e impostazioni iniziali di impaginazione. Se il file manca o è invalido, l’app usa i valori predefiniti e registra un messaggio fisso.

La mappa genera in memoria un indice dei tag salvati. Il filtro del ramo consulta titolo, data, testo e tag già caricati per il diario. I collegamenti e le ricerche nella mappa non vengono salvati né inviati a servizi esterni.

La directory del diario è creata con permessi `0700`. L’app verifica proprietario, tipo, permessi, tipo dei file del database e dei sidecar SQLite. Un lock esclusivo impedisce a una seconda istanza di aprire lo stesso archivio. Ogni scrittura è esplicita, controlla la revisione del record e annulla le modifiche della transazione in caso di errore. L’editor conserva la bozza in memoria. I messaggi di errore dell’app non riportano il testo dei sogni né i dettagli del database.

Il database contiene testi, tag, note, link, immagini e didascalie leggibili da chi ha accesso all’account o alle sue copie. Per la copia manuale chiudi il programma e copia l’intera directory. Conserva una copia prima della migrazione automatica al nuovo schema. L’archivio è privo di cifratura applicativa e il ripristino resta manuale. L’eliminazione logica lascia possibili residui nelle pagine SQLite e nelle copie. I test usano contenuti inventati e controllano migrazione, riapertura, limiti, conflitti, lock, permessi, link simbolici e conservazione della bozza dopo un salvataggio fallito.

Il formato del racconto usa un documento versionato a campi tipizzati con riferimenti agli allegati dell’archivio. L’app valida gli stili, i riferimenti e i limiti prima del salvataggio e controlla i dati formattati al caricamento. L’editor accetta testo semplice dagli appunti del sistema. I collegamenti ammessi usano HTTP o HTTPS con host e senza credenziali incorporate. In lettura l’app passa l’indirizzo al browser di sistema al clic dell’utente. Il PDF è generato in memoria dal sogno salvato e il pannello di macOS chiede la destinazione. La stampa usa il pannello di sistema e la stampante scelta dall’utente.

L’importazione legge il solo file regolare scelto nel pannello di macOS, con accesso in sola lettura e rifiuto del link simbolico finale. Controlla byte, dimensioni in pixel e decodifica prima di produrre una nuova immagine JPEG o PNG dai pixel. La copia applica l’orientamento originale e conserva i pixel ridimensionati. Esclude il file originale, il percorso, il nome e i metadati incorporati come le coordinate GPS. Test con file sintetici coprono i formati supportati e il rifiuto di file corrotti e oltre limite. Immagini, didascalie e modifiche ai tag seguono la stessa transazione del sogno. Il contenuto visivo e le didascalie possono comunque contenere informazioni personali.

La firma ad hoc del bundle serve al collaudo locale. La distribuzione su altri Mac richiede una verifica dei requisiti di Gatekeeper, firma e notarizzazione.

### 2. Controlli pianificati

- **AI.** Disattivata all’installazione. Ollama locale accetta un modello installato sul Mac, con cloud disabilitato. OpenAI e Ollama Cloud hanno impostazioni e consensi espliciti, inviano solo il testo mostrato nel riepilogo, usano HTTPS e limiti di richiesta. Le chiavi sono custodite in Keychain. Correzioni applicate dopo revisione, interpretazioni facoltative conservate separatamente dal racconto. [Dati e conservazione OpenAI](https://developers.openai.com/api/docs/guides/your-data) · [Ollama locale e cloud](https://docs.ollama.com/api/authentication)
- **Blog.** L’esportazione include i soli post e asset scelti. La pubblicazione richiede anteprima e conferma di contenuti e destinazione. Il repository del sito è distinto e GitHub Pages rende pubblica l’edizione. Test con sentinelle private, escaping, credenziali simulate e percorsi avversi. [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

## English

### 1. Implemented controls

Version `0.4.0` runs a SwiftUI interface with a local SwiftData database at `~/Library/Application Support/Dream Atlas/journal.store`. CloudKit sync is disabled. The app opens no ports and sends no network requests. `UserDefaults` stores interface language and appearance. The bundled JSON validates language, appearance, limits for text, tags, images and notes, and initial page-layout settings. If the file is missing or invalid, the app uses defaults and logs a fixed message.

The map builds an in-memory index of saved tags. Branch filtering uses the titles, dates, stories and tags already loaded for the journal. Map connections and searches are neither stored nor sent to external services.

The journal directory is created with `0700` permissions. The app checks ownership, type and permissions for the directory, and the types of the database and SQLite sidecars. An exclusive lock prevents a second instance from opening the same archive. Each write is explicit, checks the record revision, and rolls back transactional changes on failure. The editor keeps the draft in memory. App error messages omit dream text and database details.

Anyone with access to the account or copies of its files can read stored stories, tags, notes, links, images and captions. For a manual backup, quit the app and copy the whole directory. Keep a copy before the automatic migration to the new schema. The archive lacks app-level encryption and restore is manual. Logical deletion can leave remnants in SQLite pages and copies. Tests use synthetic content and cover migration, reopening, limits, conflicts, locks, permissions, symbolic links, and draft retention after a failed save.

Stories use a versioned document with typed fields and references to attachments in the archive. The app validates styles, references and limits before saving and checks formatted data on read. The editor accepts plain text from the system clipboard. Links must use HTTP or HTTPS with a host and without embedded credentials. In reading mode, clicking a link hands its address to the system browser. PDF export generates data in memory from the saved dream and uses the macOS picker for the destination. Printing uses the system panel and the printer selected by the user.

Image import opens only the regular file chosen in the macOS picker. It uses read-only access and rejects a symbolic link at the selected path. Import checks the byte count, pixel dimensions and decoding before creating a new JPEG or PNG from the pixels. The copy applies the original orientation and keeps the resized pixels. It excludes the original file, path, filename and embedded metadata such as GPS coordinates. Tests with synthetic files cover the supported formats and rejection of corrupt and oversized files. Images, captions and tag edits share the dream’s transaction. Image content and captions can still contain personal information.

The bundle’s ad hoc signature supports local testing. Distribution to other Macs requires checking Gatekeeper, signing and notarization requirements.

### 2. Planned controls

- **AI.** Disabled at installation. Local Ollama accepts a model installed on the Mac with cloud disabled. OpenAI and Ollama Cloud have separate settings and explicit consent, send only the text shown in the summary, and use HTTPS and request limits. Keys live in Keychain. Edits are applied after review and optional interpretations are stored separately from the story. [OpenAI data and retention](https://developers.openai.com/api/docs/guides/your-data) · [Ollama local and cloud](https://docs.ollama.com/api/authentication)
- **Blog.** Exports include selected posts and assets. Publishing requires preview and confirmation of content and destination. The site uses a separate repository and GitHub Pages makes the edition public. Tests will cover private markers, escaping, simulated credentials and unsafe paths. [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)
