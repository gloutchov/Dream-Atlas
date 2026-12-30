# Dream Atlas · Mappa / Map

## Italiano

```text
Dream-Atlas/
|-- assets/                  # Logo originale, icona macOS .icns e accesso alla risorsa condivisa
|-- Sources/
|   |-- DreamAtlas/          # Diario SwiftUI, lettura, barra di modifica, pannelli e mappa 3D
|   |   |-- JournalView.swift # Toolbar, pannelli del diario e della chat, viste Attivi e Archiviati e conferme
|   |   |-- JournalAssistant*.swift # Chat, selezione del provider, stato della sessione e consensi
|   |   |-- Automatic*Tag*.swift # Impostazioni, conferma all’avvio e generazione dei tag dopo il salvataggio
|   |   |-- CloudAIConsent.swift # Autorizzazione condivisa per AI remota e immagini
|   |   |-- JournalWikiPanel.swift # Pagine e revisione dei tag suggeriti
|   |   |-- InterpretationArchiveView.swift # Consultazione delle interpretazioni salvate
|   |   |-- CorrelationMapView.swift # Panoramica dei sogni attivi, grafi per singola voce e filtri
|   |   |-- CorrelationSpatialGraph.swift # Disposizione e proiezione dei nodi in 3D
|   |   |-- CorrelationCanvas.swift # Disegno, rotazione, zoom e selezione dei nodi
|   |   |-- Blog*.swift     # Titolo del blog, selezione per anno, storico, anteprima WebKit, export e pubblicazione
|   |   |-- JournalDatabaseSettingsSection.swift # Cartella e backup del database in Generali
|   |   |-- ImageGeneration*.swift # Riferimenti, conferma OpenAI, anteprima e inserimento nell’editor
|   |   |-- OpenAIImage*.swift # Attivazione, catalogo e modello delle immagini
|   |   |-- ReferencePhoto*.swift # Impostazioni dell’archivio, modifica e selezione delle foto
|   |   |-- Pages*.swift    # Schermata di configurazione GitHub
|   |   |-- AIStoryLimit*.swift # Limiti di testo separati e controlli condivisi
|   |   `-- LocalAI*.swift   # Preferenze e parametri per provider locale
|   |-- DreamAtlasAI/  # Provider locali e remoti, assistenza, payload limitati di chat, wiki e generazione immagini OpenAI
|   |-- DreamAtlasWiki/ # Ricerca locale, provenienza, stato della wiki e pagine Markdown
|   |-- DreamAtlasBlog/      # Resa HTML/CSS, intestazione comune con link al sito principale, copie delle immagini ed esportazione atomica
|   |   |-- BlogStyles.swift    # Grafica editoriale responsive ed effetti CSS del blog
|   |   |-- BlogImageEncoder.swift # Varianti desktop e mobile con WebP, JPEG e PNG
|   |   |-- BlogWorkspace.swift   # File provvisori privati, limiti disco e pulizia
|   |   `-- BlogStoryText.swift # Resa degli hashtag del racconto senza il prefisso
|   |-- DreamAtlasCore/      # Documento (StoryDocument), bozze, immagini, hashtag, grafo e validazione dei parametri AI
|   |-- DreamAtlasDocument/  # Editor AppKit, testo attorno alle immagini (StoryImageLayout), impaginazione e stampa PDF
|   |-- DreamAtlasPages/     # Client GitHub, conteggio dati inviati, Portachiavi, stato Pages e importazione da Git
|   `-- DreamAtlasStorage/   # Archivio locale e migrazioni SwiftData V1 → V2 → V3 → V4 → V5
|       |-- JournalDatabase*.swift # Posizione del database, bookmark e copie SQLite
|       |-- JournalSchemaV4.swift # Schema precedente con interpretazioni
|       |-- ReferencePhotoLibrary.swift # Record privati delle foto
|       `-- JournalSchemaV5.swift # Stato di archiviazione di sogni e interpretazioni
|-- ThirdParty/libwebp/      # Sorgenti ufficiali libwebp, interfaccia C e avvisi di licenza
|-- Tests/
|   |-- DreamAtlasTests/     # Selezione, anteprima, export e capacità del blog, preferenze AI
|   |-- DreamAtlasAITests/ # Test sintetici per provider, budget, ricerca e cronologia della chat
|   |-- DreamAtlasWikiTests/ # Ingest, provenienza, invalidazione e sicurezza dei file wiki
|   |-- DreamAtlasBlogTests/ # Selezione, conteggio, hashtag, HTML, validazione link, metadati ed export
|   |-- DreamAtlasCoreTests/ # Configurazione, diario, hashtag, immagini sintetiche e grafo
|   |-- DreamAtlasDocumentTests/ # Formattazione, correzioni di selezione, ridimensionamento e PDF multipagina
|   |-- DreamAtlasPagesTests/ # Pubblicazione con GitHub simulato e importazione da clone Git
|   `-- DreamAtlasStorageTests/ # Migrazione, cambio di posizione, backup, archiviazione, allegati, permessi e foto di riferimento
|-- docs/                    # Pagina di presentazione statica dell’app
|   `-- assets/             # Schermate della landing e favicon arrotondata
|   |-- index.html            # Contenuti e collegamenti
|   |-- styles.css / site.js # Layout, prospettiva, navigazione e preferenze
|   |-- assets/              # Icone e schermate con dati sintetici
|   `-- .nojekyll            # Pubblicazione statica compatibile con GitHub Pages
|-- config/                  # Configurazione JSON e metadati bundle
|-- scripts/                 # Build e packaging macOS
|   |-- build-app.sh         # Build e firma ad hoc. --review usa config/review.entitlements
|   `-- package-app.sh       # ZIP, DMG con collegamento ad Applicazioni e SHA256SUMS.txt
|-- .github/
|   |-- dependabot.yml       # Aggiornamenti mensili Swift e GitHub Actions
|   `-- workflows/ci.yml     # Build e test su xcode-27 con Xcode 27.2
|-- Package.swift            # Target, piattaforma e toolchain Swift
|-- VERSION                  # Versione canonica
|-- AGENTS.md / PLAN.md      # Regole operative e piano
|-- README.md / MAP.md       # Avvio e struttura
|-- ISTRUZIONI.md / INSTRUCTIONS.md / SECURITY_MODEL.md
|-- LICENSE                  # Licenza Apache 2.0
|-- skills/ / .agents/skills/ # Skill locali, escluse da Git
`-- .build/                  # Output del compilatore SwiftPM
```

La cartella predefinita del database e dei dati ausiliari è `~/Library/Application Support/Dream Atlas/`. `database-location.plist` registra la cartella scelta e il cambio in attesa. I backup datati di `journal.store` sono nella destinazione selezionata. Lo script stampa il percorso del bundle firmato nella directory temporanea di macOS. Le verifiche sono locali e isolano il database di prova. L’export del blog crea `index.html`, `posts/`, `styles/` e `assets/` con il logo, usato anche come favicon, e le immagini dei racconti scelti nella sottocartella creata nel percorso scelto.

Lo storico `blog-publications.json` resta nella cartella del diario. Le edizioni possono includere `archive.html` con i titoli già pubblicati degli anni precedenti.

GitHub Pages serve `main:/docs` nel repository dedicato scelto dall’utente. La pubblicazione conserva il `CNAME` verificato per i domini HTTPS personalizzati. Le preferenze di macOS conservano la destinazione e il Portachiavi conserva il token.

## English

```text
Dream-Atlas/
|-- assets/                  # Original logo, macOS .icns icon and shared resource lookup
|-- Sources/
|   |-- DreamAtlas/          # SwiftUI journal, reading view, editing toolbar, dialogs and 3D map
|   |   |-- JournalView.swift # Toolbar, journal and chat panels, Active and Archived views, and confirmations
|   |   |-- JournalAssistant*.swift # Chat, provider selection, session state and consent
|   |   |-- Automatic*Tag*.swift # Settings, startup confirmation and tagging after saving
|   |   |-- CloudAIConsent.swift # Shared authorization for remote AI and images
|   |   |-- JournalWikiPanel.swift # Wiki pages and suggested tag review
|   |   |-- InterpretationArchiveView.swift # Reading saved interpretations
|   |   |-- CorrelationMapView.swift # Active dream overview, individual entry graphs and filters
|   |   |-- CorrelationSpatialGraph.swift # 3D node layout and projection
|   |   |-- CorrelationCanvas.swift # Drawing, rotation, zoom and node selection
|   |   |-- Blog*.swift     # Blog title, year selection, history, WebKit preview, export and publishing
|   |   |-- JournalDatabaseSettingsSection.swift # Database folder and backup under General
|   |   |-- ImageGeneration*.swift # References, OpenAI consent, preview and insertion in the editor
|   |   |-- OpenAIImage*.swift # Image generation opt-in, catalog and model selection
|   |   |-- ReferencePhoto*.swift # Library settings, editing and photo selection
|   |   |-- Pages*.swift    # GitHub setup form
|   |   |-- AIStoryLimit*.swift # Independent text limits and shared controls
|   |   `-- LocalAI*.swift   # Preferences and per-provider local parameters
|   |-- DreamAtlasAI/  # Local and remote providers, assistance, bounded chat, wiki and OpenAI image payloads
|   |-- DreamAtlasWiki/ # Local search, provenance, wiki state and Markdown pages
|   |-- DreamAtlasBlog/      # HTML/CSS rendering, shared header with main website link, image derivatives and atomic export
|   |   |-- BlogStyles.swift    # Responsive editorial blog design and CSS effects
|   |   |-- BlogImageEncoder.swift # Desktop and mobile variants in WebP, JPEG and PNG
|   |   |-- BlogWorkspace.swift   # Private working files, free-space checks and cleanup
|   |   `-- BlogStoryText.swift # Blog rendering of story hashtags without the prefix
|   |-- DreamAtlasCore/      # Document (StoryDocument), drafts, images, hashtags, graph and AI parameter validation
|   |-- DreamAtlasDocument/  # AppKit editor, text wrapping around images (StoryImageLayout), pagination and PDF printing
|   |-- DreamAtlasPages/     # GitHub client, upload byte counts, Keychain, Pages status and Git origin import
|   `-- DreamAtlasStorage/   # Local archive and SwiftData V1 → V2 → V3 → V4 → V5 migrations
|       |-- JournalDatabase*.swift # Database location, bookmarks and SQLite snapshots
|       |-- JournalSchemaV4.swift # Previous schema with interpretation storage
|       |-- ReferencePhotoLibrary.swift # Private photo records
|       `-- JournalSchemaV5.swift # Dream and interpretation archive state
|-- ThirdParty/libwebp/      # Upstream libwebp sources, C interface and license notices
|-- Tests/
|   |-- DreamAtlasTests/     # Blog selection, preview, export and capacity checks, AI preferences
|   |-- DreamAtlasAITests/ # Synthetic tests for providers, chat budget, retrieval and history
|   |-- DreamAtlasWikiTests/ # Ingest, provenance, invalidation and wiki file safety
|   |-- DreamAtlasBlogTests/ # Selection, story counts, hashtags, HTML, link validation, metadata and export
|   |-- DreamAtlasCoreTests/ # Configuration, journal, hashtags, synthetic images and graph
|   |-- DreamAtlasDocumentTests/ # Formatting, selection corrections, resizing and multipage PDF
|   |-- DreamAtlasPagesTests/ # Mocked GitHub publishing and Git clone import
|   `-- DreamAtlasStorageTests/ # Migration, relocation, backup, archiving, attachments, permissions and reference photos
|-- docs/                    # Static product website
|   `-- assets/             # Product screenshots and rounded favicon
|   |-- index.html            # Content and links
|   |-- styles.css / site.js # Layout, perspective, navigation and preferences
|   |-- assets/              # Icons and screenshots with synthetic data
|   `-- .nojekyll            # Static publishing compatible with GitHub Pages
|-- config/                  # JSON configuration and bundle metadata
|-- scripts/                 # macOS build and packaging
|   |-- build-app.sh         # Build and ad hoc signing. --review uses config/review.entitlements
|   `-- package-app.sh       # ZIP, DMG with an Applications link, and SHA256SUMS.txt
|-- .github/
|   |-- dependabot.yml       # Monthly Swift and GitHub Actions updates
|   `-- workflows/ci.yml     # Build and test on xcode-27 with Xcode 27.2
|-- Package.swift            # Swift targets, platform and toolchain
|-- VERSION                  # Canonical version
|-- AGENTS.md / PLAN.md      # Operating rules and roadmap
|-- README.md / MAP.md       # Getting started and layout
|-- ISTRUZIONI.md / INSTRUCTIONS.md / SECURITY_MODEL.md
|-- LICENSE                  # Apache 2.0 license
|-- skills/ / .agents/skills/ # Local skills, excluded from Git
`-- .build/                  # SwiftPM compiler output
```

The database and auxiliary files default to `~/Library/Application Support/Dream Atlas/`. `database-location.plist` records the selected folder and any pending change. Dated `journal.store` backups live in the selected destination. The build script prints the signed bundle path in the macOS temporary directory. Checks run locally and isolate the test database. Blog export writes `index.html`, `posts/`, `styles/` and `assets/` with the logo, also used as the favicon, and the selected stories’ images in a new subfolder of the chosen directory.

The `blog-publications.json` history stays in the journal directory. An edition can include `archive.html` with previously published titles from earlier years.

GitHub Pages serves `main:/docs` in the dedicated repository chosen by the user. Publishing preserves a verified `CNAME` for custom HTTPS domains. macOS preferences hold the destination, and Keychain holds the token.
