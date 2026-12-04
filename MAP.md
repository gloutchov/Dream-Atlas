# Dream Atlas · Mappa / Map

## Italiano

```text
Dream-Atlas/
|-- Sources/
|   |-- DreamAtlas/          # Avvio SwiftUI, diario, editor, stringhe e impostazioni
|   |-- DreamAtlasCore/      # Configurazione, regole dei sogni e stato dell'editor
|   `-- DreamAtlasStorage/   # Schema SwiftData, archivio locale e scritture
|-- Tests/
|   |-- DreamAtlasCoreTests/ # Configurazione, ricerca, date e bozza
|   `-- DreamAtlasStorageTests/ # Database temporanei, revisioni e permessi
|-- config/                  # Configurazione JSON e metadati bundle
|-- scripts/build-app.sh     # Build e firma ad hoc del bundle locale
|-- Package.swift            # Target, piattaforma e toolchain Swift
|-- VERSION                  # Versione canonica
|-- AGENTS.md / PLAN.md      # Regole operative e piano
|-- README.md / MAP.md       # Avvio e struttura
|-- ISTRUZIONI.md / INSTRUCTIONS.md / SECURITY_MODEL.md
|-- LICENSE                  # Licenza Apache 2.0
|-- skills/ / .agents/skills/ # Skill locali, escluse da Git
`-- .build/                  # Output del compilatore SwiftPM
```

Il diario operativo si trova in `~/Library/Application Support/Dream Atlas/`. Lo script stampa il percorso del bundle firmato nella directory temporanea di macOS. Le verifiche sono locali e isolano il database di prova.

## English

```text
Dream-Atlas/
|-- Sources/
|   |-- DreamAtlas/          # SwiftUI entry point, journal, editor, strings and settings
|   |-- DreamAtlasCore/      # Configuration, dream rules and editor state
|   `-- DreamAtlasStorage/   # SwiftData schema, local archive and writes
|-- Tests/
|   |-- DreamAtlasCoreTests/ # Configuration, search, dates and draft state
|   `-- DreamAtlasStorageTests/ # Temporary databases, revisions and permissions
|-- config/                  # JSON configuration and bundle metadata
|-- scripts/build-app.sh     # Local bundle build and ad hoc signing
|-- Package.swift            # Swift targets, platform and toolchain
|-- VERSION                  # Canonical version
|-- AGENTS.md / PLAN.md      # Operating rules and roadmap
|-- README.md / MAP.md       # Getting started and layout
|-- ISTRUZIONI.md / INSTRUCTIONS.md / SECURITY_MODEL.md
|-- LICENSE                  # Apache 2.0 license
|-- skills/ / .agents/skills/ # Local skills, excluded from Git
`-- .build/                  # SwiftPM compiler output
```

The live journal is in `~/Library/Application Support/Dream Atlas/`. The build script prints the signed bundle path in the macOS temporary directory. Checks run locally and isolate the test database.
