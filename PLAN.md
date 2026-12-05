# Dream Atlas · Piano / Roadmap

## Italiano

### 1. Base e obiettivo

App nativa per macOS 14 o successivo, avviata direttamente sul diario. SwiftUI per l’interfaccia, SwiftData per il database locale. Il progetto usa la toolchain Apple e separa editor, archivio, grafo, blog e provider. La base `0.0.0` contiene il bundle di sviluppo, lingua e aspetto automatici con override persistenti, configurazione validata e test locali. C1 consegna il diario locale, C2 aggiunge immagini e hashtag e C3 introduce la mappa delle correlazioni. Le milestone M4–M7 sono pianificate.

### 2. Sequenza esecutiva

Ogni riga prevede un incremento minore `+0.1.0`. I tag sono riservati alla chiusura dopo il controllo del commit. Guide citate nella tabella: `README.md`, `ISTRUZIONI.md` e `INSTRUCTIONS.md`.

| Milestone | Branch, versione, checkpoint | Consegna e criteri di accettazione | Verifiche e documentazione |
| --- | --- | --- | --- |
| C1 · Diario locale | `milestone/1-diario` · `0.1.0` · `milestone/C1` | Creazione, ricerca, riapertura, modifica ed eliminazione dei sogni in un database SwiftData locale. Le scritture controllano la revisione e l’editor conserva la bozza in caso di errore. | Riapertura del database, CRUD, ricerca, convalida e collaudo del bundle Mac. Guide, sicurezza e mappa aggiornate. |
| C2 · Immagini e hashtag | `milestone/2-immagini-tag` · `0.2.0` · `milestone/C2` | Importazione di JPEG e PNG con didascalia, rilevamento degli hashtag nel racconto, modifiche manuali ai tag e filtro esatto. Migrazione dell’archivio dalla `0.1.0`. | Allegati validi e corrotti, limiti, persistenza, hashtag Unicode e duplicati, verifica dell’editor. Guide, sicurezza e mappa aggiornate. |
| C3 · Mappa delle correlazioni | `milestone/3-mappa` · `0.3.0` · `milestone/C3` | Dal sogno selezionato si esplora un tag condiviso alla volta, si filtrano i sogni collegati e si può spostare il centro su un’altra voce. Ogni collegamento mostra il tag che lo spiega. | Cicli, nodi isolati, filtri e aggiornamento della mappa al cambio dei tag. Guide, sicurezza e mappa del repository aggiornate. |
| M4 · Blog statico | `milestone/4-blog` · `0.4.0` · `milestone/C4` | Selezionare i post e gli asset, vedere l’anteprima di una home onirica e delle pagine dei racconti, esportare un sito responsive. | Mobile/desktop, tema chiaro e scuro, HTML sicuro, URL relativi, assenza di bozze, dati privati e metadati incorporati. Guide, sicurezza, mappa. |
| M5 · GitHub Pages | `milestone/5-pages` · `0.5.0` · `milestone/C5` | Dopo l’anteprima, pubblicare i file scelti in un repository per il blog con conferma esplicita, stato e link. Gestire aggiornamenti concorrenti ed errori. | Controlli con GitHub simulato, verifica anonima del sito sotto sottopercorso con soli dati sintetici e con autorizzazione. Guide, sicurezza, mappa. |
| M6 · AI con Ollama locale | `milestone/6-ollama` · `0.6.0` · `milestone/C6` | Attivare l’AI locale su richiesta, correggere ortografia e grammatica con confronto delle modifiche, chiedere spunti di interpretazione separati dal testo. | Model adapter simulato, annullamento, timeout, istruzioni malevole nel testo trattate come dati, prova su Mac con modello locale e fixture. Guide, sicurezza, mappa. |
| M7 · OpenAI e Ollama Cloud | `milestone/7-ai-remota` · `0.7.0` · `milestone/C7` | Scegliere provider e modello, salvare la chiave nel Portachiavi e approvare il testo prima di un invio remoto. Riutilizzare i due flussi AI senza fallback automatico alla rete. | Keychain simulato, controllo dei dati in uscita, errori sanificati e prova esterna facoltativa con consenso e testo sintetico. Guide, sicurezza, mappa. |

**Verifiche C1.** Quindici test Swift Testing superati su Mac Apple Silicon con macOS 27.2.1, compresa la riapertura di un database su disco. Nel bundle di collaudo con sandbox e archivio sintetico separato sono stati verificati salvataggio, ricerca, riavvio, annullamento dei dialoghi e scorciatoie native. UI controllata in italiano con tema scuro e in inglese con tema chiaro. Il pacchetto ZIP `0.1.0` per Apple Silicon è stato estratto e verificato con firma ad hoc e SHA-256. La verifica su macOS 14, target minimo di build, resta aperta. Il pacchetto è destinato ai Mac Apple Silicon e la firma ad hoc è priva di notarizzazione.

**Verifiche C2.** Ventiquattro test Swift Testing superati su Mac Apple Silicon con macOS 27.2.1, compresi migrazione di un database V1, riapertura di immagini e didascalie, rimozione degli allegati e filtro per hashtag. Editor verificato con dati sintetici in italiano scuro e inglese chiaro. Il progettista ha confermato l’esito positivo del collaudo interattivo della copia di revisione con archivio separato. ZIP locale `0.2.0` estratto e verificato con firma ad hoc e SHA-256. Il pacchetto è per Apple Silicon e la firma ad hoc è priva di notarizzazione. Il collaudo su macOS 14 resta aperto.

**Verifiche C3.** Ventinove test Swift Testing superati su Mac Apple Silicon con macOS 27.2.1, compresi cicli, nodi isolati, filtri e aggiornamento dei collegamenti dopo salvataggi ed eliminazioni. Nella finestra SwiftUI con dati sintetici sono stati verificati cambio di tag, immissione nel filtro, cambio del sogno al centro, ritorno all’origine e destinazione di **Apri nel diario**, in italiano scuro e inglese chiaro. Avviata la copia di revisione con sandbox e cinque sogni sintetici. Estratto e verificato lo ZIP locale `0.3.0` per Apple Silicon, con firma ad hoc e SHA-256. Restano da verificare la navigazione da tastiera e con VoiceOver nel bundle e l’esecuzione su macOS 14.

### 3. Chiusura

1. Verificare base e checkpoint precedente, creare il branch dedicato e tenere i commit locali fino alla revisione.
2. Completare implementazione, test automatici, smoke test Mac e verifiche documentali applicabili. Sincronizzare versione e documenti. Annotare i limiti e i test differiti con il motivo.
3. Congelare il commit e presentare hash, diff da `main`, esiti e limiti. Attendere l’approvazione sul commit prima di pubblicare, integrare, creare tag o rimuovere branch. Un nuovo commit va sottoposto a nuovo controllo secondo `AGENTS.md`.
4. Registrare `C<numero>` con riepilogo, limiti, versione e tag. Verificare merge e CI necessaria, push di `main` e checkpoint, e tag versione quando previsto. Generare release, artifact macOS e checksum quando previsti. Verificare la destinazione prima di rimuovere il branch approvato o iniziare la milestone successiva.

## English

### 1. Baseline and goal

A native app for macOS 14 or later that opens directly to the journal. SwiftUI provides the interface and SwiftData manages the local database. The project uses Apple’s toolchain and separates editing, storage, graph, blog and providers. The `0.0.0` baseline includes the development bundle, system language and appearance with persistent overrides, validated configuration, and local tests. C1 delivers the local journal, C2 adds images and hashtags, and C3 introduces the correlation map. Milestones M4–M7 are planned.

### 2. Implementation sequence

Each row targets a `+0.1.0` minor increment. Tags are reserved for closeout after commit review. Guides in the table are `README.md`, `ISTRUZIONI.md` and `INSTRUCTIONS.md`.

| Milestone | Branch, version, checkpoint | Delivery and acceptance criteria | Checks and documentation |
| --- | --- | --- | --- |
| C1 · Local journal | `milestone/1-diario` · `0.1.0` · `milestone/C1` | Create, search, reopen, edit and delete dreams in a local SwiftData database. Writes check the revision and the editor keeps the draft on failure. | Database reopen, CRUD, search, validation and Mac bundle smoke test. Guides, security and map updated. |
| C2 · Images and hashtags | `milestone/2-immagini-tag` · `0.2.0` · `milestone/C2` | Captioned JPEG and PNG import, hashtag detection in the story, manual tag edits, and exact tag filtering. Archive migration from `0.1.0`. | Valid and corrupt attachments, limits, persistence, Unicode hashtags and duplicates, editor smoke. Updated guides, security model and map. |
| C3 · Correlation map | `milestone/3-mappa` · `0.3.0` · `milestone/C3` | Explore one shared tag at a time from the selected dream, filter related dreams and center the map on another entry. Each connection shows the tag that explains it. | Cycles, isolated nodes, filters and map updates after tag edits. Updated guides, security model and repository map. |
| M4 · Static blog | `milestone/4-blog` · `0.4.0` · `milestone/C4` | Select posts and assets, preview a dreamlike home page and story pages, and export a responsive site. | Mobile and desktop, light and dark modes, safe HTML, relative URLs, and exclusion of drafts, private data and embedded metadata. Guides, security, map. |
| M5 · GitHub Pages | `milestone/5-pages` · `0.5.0` · `milestone/C5` | After preview, publish the selected files to a blog repository with explicit confirmation, status and a link. Handle concurrent updates and errors. | Mocked GitHub, anonymous site check under a subpath with synthetic data and consent. Guides, security, map. |
| M6 · Local AI with Ollama | `milestone/6-ollama` · `0.6.0` · `milestone/C6` | Enable local AI on request, review spelling and grammar suggestions, and request interpretations kept separate from the story. | Mocked model adapter, cancellation, timeouts, hostile instructions in text treated as data, and Mac smoke with a local model and fixtures. Guides, security, map. |
| M7 · OpenAI and Ollama Cloud | `milestone/7-ai-remota` · `0.7.0` · `milestone/C7` | Choose a provider and model, save the key in Keychain, and approve the text before sending it remotely. Reuse both AI flows without automatic network fallback. | Mocked Keychain, outbound data checks, sanitized errors and optional live test with consent and synthetic text. Guides, security, map. |

**C1 checks.** Fifteen Swift Testing tests passed on Apple Silicon with macOS 27.2.1, including reopening an on-disk database. The sandboxed test bundle with a separate synthetic archive verified saving, searching, relaunching, cancelling dialogs and native shortcuts. Checked the UI in Italian with dark mode and English with light mode. Extracted the `0.1.0` ZIP for Apple Silicon and verified its ad hoc signature and SHA-256. Testing on macOS 14, the minimum build target, remains pending. The package is for Apple Silicon Macs and its ad hoc signature is not notarized.

**C2 checks.** Twenty-four Swift Testing tests passed on Apple Silicon with macOS 27.2.1, including V1 database migration, reopening images and captions, attachment removal, and hashtag filtering. Checked the editor with synthetic data in Italian dark mode and English light mode. The project owner confirmed the interactive smoke test on the review copy with a separate archive. Extracted the local `0.2.0` ZIP and verified the ad hoc signature and SHA-256. The package is for Apple Silicon and its ad hoc signature is not notarized. Testing on macOS 14 remains pending.

**C3 checks.** Twenty-nine Swift Testing tests passed on Apple Silicon with macOS 27.2.1, including cycles, isolated nodes, filters and link updates after saves and deletions. The SwiftUI window with synthetic data verified switching tags, typing a filter, recentering a dream, returning to the origin and the **Open in Journal** destination in Italian dark mode and English light mode. Launched the sandboxed review copy with five synthetic dreams. Extracted the local Apple Silicon `0.3.0` ZIP and verified its ad hoc signature and SHA-256. Keyboard and VoiceOver navigation in the bundle and testing on macOS 14 remain pending.

### 3. Closeout

1. Verify the starting point and previous checkpoint, create the dedicated branch, and keep commits local until review.
2. Finish implementation, automated tests, Mac smoke and applicable documentation checks. Synchronize version and documents. Record limits and deferred checks with their reasons.
3. Freeze the commit and present its hash, diff from `main`, results and limits. Wait for approval of that commit before publication, integration, tagging or branch removal. Follow `AGENTS.md` for review of any new commit.
4. Record `C<number>` with the summary, limits, version and tag. Verify the merge and required CI, push of `main` and checkpoint, and a version tag when applicable. Produce the release, macOS artifacts and checksums when planned. Verify the destination before removing the approved branch or starting the next milestone.
