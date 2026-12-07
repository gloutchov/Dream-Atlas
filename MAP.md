# Dream Atlas · Mappa / Map

## Italiano

```text
Dream-Atlas/
|-- assets/                  # Logo originale, icona macOS .icns e accesso alla risorsa condivisa
|-- Sources/
|   |-- DreamAtlas/          # Diario SwiftUI, lettura, barra di modifica, pannelli e mappa
|   |   |-- Blog*.swift     # Selezione, anteprima WebKit, export e pubblicazione
|   |   |-- Pages*.swift    # Schermata di configurazione GitHub
|   |   `-- Ollama*.swift   # Impostazioni, confronto per racconto o selezione e spunti di interpretazione
|   |-- DreamAtlasAI/        # Trasporto Ollama, controllo cloud e risposte strutturate
|   |-- DreamAtlasBlog/      # Resa HTML/CSS, copie delle immagini ed esportazione atomica
|   |   `-- BlogStoryText.swift # Resa degli hashtag del racconto senza il prefisso
|   |-- DreamAtlasCore/      # Documento (StoryDocument), bozze, immagini, hashtag e grafo
|   |-- DreamAtlasDocument/  # Editor AppKit, testo attorno alle immagini (StoryImageLayout), impaginazione e stampa PDF
|   |-- DreamAtlasPages/     # Client GitHub, preferenze locali, Portachiavi, stato Pages e importazione origin da Git
|   `-- DreamAtlasStorage/   # Archivio locale e migrazioni SwiftData V1 → V2 → V3
|-- Tests/
|   |-- DreamAtlasAITests/   # Trasporto simulato, limiti e protezione dei dati del diario
|   |-- DreamAtlasBlogTests/ # Selezione, resa degli hashtag, HTML, metadati e cartelle di export
|   |-- DreamAtlasCoreTests/ # Configurazione, diario, hashtag, immagini sintetiche e grafo
|   |-- DreamAtlasDocumentTests/ # Formattazione, correzioni di selezione, ridimensionamento e PDF multipagina
|   |-- DreamAtlasPagesTests/ # Pubblicazione con GitHub simulato e importazione da clone Git
|   `-- DreamAtlasStorageTests/ # Migrazione, allegati, revisioni, permessi e aggiornamento della mappa
|-- config/                  # Configurazione JSON e metadati bundle
|-- scripts/                 # Build e packaging macOS
|   |-- build-app.sh         # Build e firma ad hoc. --review usa config/review.entitlements
|   `-- package-app.sh       # ZIP, DMG con collegamento ad Applicazioni e SHA256SUMS.txt
|-- .github/
|   |-- dependabot.yml       # Aggiornamenti mensili Swift e GitHub Actions
|   `-- workflows/ci.yml     # Build e test macOS, solo workflow_dispatch finché il repo è privato
|-- Package.swift            # Target, piattaforma e toolchain Swift
|-- VERSION                  # Versione canonica
|-- AGENTS.md / PLAN.md      # Regole operative e piano
|-- README.md / MAP.md       # Avvio e struttura
|-- ISTRUZIONI.md / INSTRUCTIONS.md / SECURITY_MODEL.md
|-- LICENSE                  # Licenza Apache 2.0
|-- skills/ / .agents/skills/ # Skill locali, escluse da Git
`-- .build/                  # Output del compilatore SwiftPM
```

Il diario operativo si trova in `~/Library/Application Support/Dream Atlas/`. Lo script stampa il percorso del bundle firmato nella directory temporanea di macOS. Le verifiche sono locali e isolano il database di prova. L’export del blog crea `index.html`, `posts/`, `styles/` e `assets/` con il logo e le immagini scelte nella sottocartella creata nel percorso scelto.

GitHub Pages serve `main:/docs` nel repository dedicato scelto dall’utente. Le preferenze di macOS conservano la destinazione e il Portachiavi conserva il token.

## English

```text
Dream-Atlas/
|-- assets/                  # Original logo, macOS .icns icon and shared resource lookup
|-- Sources/
|   |-- DreamAtlas/          # SwiftUI journal, reading view, editing toolbar, dialogs and map
|   |   |-- Blog*.swift     # Selection, WebKit preview, export and publishing
|   |   |-- Pages*.swift    # GitHub setup form
|   |   `-- Ollama*.swift   # Settings, whole-story and selection comparison, and reflection prompts
|   |-- DreamAtlasAI/        # Ollama transport, cloud checks and structured replies
|   |-- DreamAtlasBlog/      # HTML/CSS rendering, image derivatives and atomic export
|   |   `-- BlogStoryText.swift # Blog rendering of story hashtags without the prefix
|   |-- DreamAtlasCore/      # Document (StoryDocument), drafts, images, hashtags and graph
|   |-- DreamAtlasDocument/  # AppKit editor, text wrapping around images (StoryImageLayout), pagination and PDF printing
|   |-- DreamAtlasPages/     # GitHub client, local preferences, Keychain, Pages status and Git origin import
|   `-- DreamAtlasStorage/   # Local archive and SwiftData V1 → V2 → V3 migrations
|-- Tests/
|   |-- DreamAtlasAITests/   # Mocked transport, bounds and journal data protection
|   |-- DreamAtlasBlogTests/ # Selection, hashtag rendering, HTML, metadata and export folders
|   |-- DreamAtlasCoreTests/ # Configuration, journal, hashtags, synthetic images and graph
|   |-- DreamAtlasDocumentTests/ # Formatting, selection corrections, resizing and multipage PDF
|   |-- DreamAtlasPagesTests/ # Mocked GitHub publishing and Git clone import
|   `-- DreamAtlasStorageTests/ # Migration, attachments, revisions, permissions and map updates
|-- config/                  # JSON configuration and bundle metadata
|-- scripts/                 # macOS build and packaging
|   |-- build-app.sh         # Build and ad hoc signing. --review uses config/review.entitlements
|   `-- package-app.sh       # ZIP, DMG with an Applications link, and SHA256SUMS.txt
|-- .github/
|   |-- dependabot.yml       # Monthly Swift and GitHub Actions updates
|   `-- workflows/ci.yml     # macOS build and test, workflow_dispatch only while the repo is private
|-- Package.swift            # Swift targets, platform and toolchain
|-- VERSION                  # Canonical version
|-- AGENTS.md / PLAN.md      # Operating rules and roadmap
|-- README.md / MAP.md       # Getting started and layout
|-- ISTRUZIONI.md / INSTRUCTIONS.md / SECURITY_MODEL.md
|-- LICENSE                  # Apache 2.0 license
|-- skills/ / .agents/skills/ # Local skills, excluded from Git
`-- .build/                  # SwiftPM compiler output
```

The live journal is in `~/Library/Application Support/Dream Atlas/`. The build script prints the signed bundle path in the macOS temporary directory. Checks run locally and isolate the test database. Blog export writes `index.html`, `posts/`, `styles/` and `assets/` with the logo and any selected images in a new subfolder of the chosen directory.

GitHub Pages serves `main:/docs` in the dedicated repository chosen by the user. macOS preferences hold the destination, and Keychain holds the token.
