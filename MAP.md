# Dream Atlas · Mappa / Map

## Italiano

```text
Dream-Atlas/
|-- assets/                  # Logo originale, icona macOS .icns e accesso alla risorsa condivisa
|-- Sources/
|   |-- DreamAtlas/          # Diario SwiftUI, lettura, barra di modifica, pannelli e mappa
|   |   `-- Blog*.swift     # Selezione, anteprima WebKit, export e pubblicazione
|   |-- DreamAtlasBlog/      # Resa HTML/CSS, copie delle immagini ed esportazione atomica
|   |-- DreamAtlasCore/      # Documento (StoryDocument), bozze, immagini, hashtag e grafo
|   |-- DreamAtlasDocument/  # Editor AppKit, testo attorno alle immagini (StoryImageLayout), impaginazione e stampa PDF
|   |-- DreamAtlasPages/     # Client GitHub, token nel Portachiavi e stato Pages
|   `-- DreamAtlasStorage/   # Archivio locale e migrazioni SwiftData V1 → V2 → V3
|-- Tests/
|   |-- DreamAtlasBlogTests/ # Selezione, HTML, metadati, percorsi e cartelle di export
|   |-- DreamAtlasCoreTests/ # Configurazione, diario, hashtag, immagini sintetiche e grafo
|   |-- DreamAtlasDocumentTests/ # Formattazione, input AppKit e PDF multipagina
|   |-- DreamAtlasPagesTests/ # Pubblicazione, concorrenza e stato con GitHub simulato
|   `-- DreamAtlasStorageTests/ # Migrazione, allegati, revisioni, permessi e aggiornamento della mappa
|-- config/                  # Configurazione JSON e metadati bundle
|-- scripts/build-app.sh     # Build e firma ad hoc del bundle locale. --review usa config/review.entitlements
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

GitHub Pages serve `main:/docs` nel repository dedicato all’edizione pubblica.

## English

```text
Dream-Atlas/
|-- assets/                  # Original logo, macOS .icns icon and shared resource lookup
|-- Sources/
|   |-- DreamAtlas/          # SwiftUI journal, reading view, editing toolbar, dialogs and map
|   |   `-- Blog*.swift     # Selection, WebKit preview, export and publishing
|   |-- DreamAtlasBlog/      # HTML/CSS rendering, image derivatives and atomic export
|   |-- DreamAtlasCore/      # Document (StoryDocument), drafts, images, hashtags and graph
|   |-- DreamAtlasDocument/  # AppKit editor, text wrapping around images (StoryImageLayout), pagination and PDF printing
|   |-- DreamAtlasPages/     # GitHub client, Keychain token and Pages status
|   `-- DreamAtlasStorage/   # Local archive and SwiftData V1 → V2 → V3 migrations
|-- Tests/
|   |-- DreamAtlasBlogTests/ # Selection, HTML, metadata, paths and export folders
|   |-- DreamAtlasCoreTests/ # Configuration, journal, hashtags, synthetic images and graph
|   |-- DreamAtlasDocumentTests/ # Formatting, AppKit input and multipage PDF
|   |-- DreamAtlasPagesTests/ # Publishing, concurrency and status with mocked GitHub
|   `-- DreamAtlasStorageTests/ # Migration, attachments, revisions, permissions and map updates
|-- config/                  # JSON configuration and bundle metadata
|-- scripts/build-app.sh     # Local bundle build and ad hoc signing. --review uses config/review.entitlements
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

GitHub Pages serves `main:/docs` in the dedicated repository for the public edition.
