# Dream Atlas · Modello di sicurezza / Security model

## Italiano

### 1. Controlli implementati

La versione `0.1.0` esegue una UI SwiftUI con il database SwiftData locale `~/Library/Application Support/Dream Atlas/journal.store`. Sincronizzazione CloudKit disabilitata. L’app non apre porte né invia richieste di rete. `UserDefaults` conserva lingua e tema. Il JSON del bundle valida lingua, tema e limiti di titolo e racconto. Se il file manca o è invalido, l’app usa i valori predefiniti e registra un messaggio fisso.

La directory del diario è creata con permessi `0700`. L’app verifica proprietario, tipo, permessi, tipo dei file del database e dei sidecar SQLite. Un lock esclusivo impedisce a una seconda istanza di aprire lo stesso archivio. Ogni scrittura è esplicita, controlla la revisione del record e annulla le modifiche della transazione in caso di errore. L’editor conserva la bozza in memoria. I messaggi di errore dell’app non riportano il testo dei sogni né i dettagli del database.

Il database contiene dati leggibili da chi ha accesso all’account o alle sue copie. Per la copia manuale chiudi il programma e copia l’intera directory. L’app non cifra il diario e M1 non implementa ripristino guidato o cancellazione sicura delle pagine SQLite e delle copie. I test usano contenuti inventati, controllano riapertura, limiti, conflitti, lock, permessi, link simbolici e conservazione della bozza dopo un salvataggio fallito.

La firma ad hoc del bundle serve al collaudo locale. La distribuzione su altri Mac richiede una verifica dei requisiti di Gatekeeper, firma e notarizzazione.

### 2. Controlli pianificati

- **Immagini.** Importazione dai soli file selezionati, limiti configurati per byte e pixel, decodifica prima del salvataggio. Gli export pubblici usano derivati privi di metadati incorporati e anteprima delle immagini effettive.
- **AI.** Disattivata all’installazione. Ollama locale accetta un modello installato sul Mac, con cloud disabilitato. OpenAI e Ollama Cloud hanno impostazioni e consensi espliciti, inviano solo il testo mostrato nel riepilogo, usano HTTPS e limiti di richiesta. Le chiavi sono custodite in Keychain. Correzioni applicate dopo revisione, interpretazioni facoltative conservate separatamente dal racconto. [Dati e conservazione OpenAI](https://developers.openai.com/api/docs/guides/your-data) · [Ollama locale e cloud](https://docs.ollama.com/api/authentication)
- **Blog.** L’esportazione include i soli post e asset scelti. La pubblicazione richiede anteprima e conferma di contenuti e destinazione. Il repository del sito è distinto e GitHub Pages rende pubblica l’edizione. Test con sentinelle private, escaping, credenziali simulate e percorsi avversi. [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

## English

### 1. Implemented controls

Version `0.1.0` runs a SwiftUI interface with a local SwiftData database at `~/Library/Application Support/Dream Atlas/journal.store`. CloudKit sync is disabled. The app opens no ports and sends no network requests. `UserDefaults` stores interface language and appearance. The bundled JSON validates language, appearance, and title and story limits. If the file is missing or invalid, the app uses defaults and logs a fixed message.

The journal directory is created with `0700` permissions. The app checks ownership, type and permissions for the directory, and the types of the database and SQLite sidecars. An exclusive lock prevents a second instance from opening the same archive. Each write is explicit, checks the record revision, and rolls back transactional changes on failure. The editor keeps the draft in memory. App error messages omit dream text and database details.

Anyone with access to the account or copies of its files can read the stored data. For a manual backup, quit the app and copy the whole directory. The app does not encrypt the journal. M1 does not implement guided restore or secure erasure of SQLite pages and copies. Tests use synthetic content and cover reopening, limits, conflicts, locks, permissions, symbolic links, and draft retention after a failed save.

The bundle’s ad hoc signature supports local testing. Distribution to other Macs requires checking Gatekeeper, signing and notarization requirements.

### 2. Planned controls

- **Images.** Import only user-selected files, configured byte and pixel limits, and decode before storage. Public exports use derivatives with embedded metadata removed and preview the actual images.
- **AI.** Disabled at installation. Local Ollama accepts a model installed on the Mac with cloud disabled. OpenAI and Ollama Cloud have separate settings and explicit consent, send only the text shown in the summary, and use HTTPS and request limits. Keys live in Keychain. Edits are applied after review and optional interpretations are stored separately from the story. [OpenAI data and retention](https://developers.openai.com/api/docs/guides/your-data) · [Ollama local and cloud](https://docs.ollama.com/api/authentication)
- **Blog.** Exports include selected posts and assets. Publishing requires preview and confirmation of content and destination. The site uses a separate repository and GitHub Pages makes the edition public. Tests will cover private markers, escaping, simulated credentials and unsafe paths. [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)
