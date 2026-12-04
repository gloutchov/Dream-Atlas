# Dream Atlas

## Italiano

Dream Atlas è un diario onirico privato per Mac. La versione `0.1.0` permette di scrivere, cercare e modificare racconti in un database SwiftData locale. Le voci hanno titolo, data e testo e sono ordinate per data.

### Avvio locale

Servono macOS 14 o successivo e una toolchain Xcode con Swift 6. Dalla root del progetto, esegui:

```sh
open "$(bash scripts/build-app.sh)"
```

Usa **Nuovo sogno** per aprire un racconto, compila il titolo e premi **Salva**. Cerca nel diario per titolo, testo o data. Apri **Dream Atlas → Impostazioni** per scegliere lingua e tema. Le preferenze si conservano fra gli avvii. Valori iniziali e limiti di titolo e testo si configurano in `config/app.config.json` prima della build.

### Sviluppo e distribuzione

- `swift test` esegue i test di configurazione, diario e database su archivi temporanei e compila l’app in debug.
- `bash scripts/build-app.sh` genera e verifica un bundle con firma ad hoc nella directory temporanea di macOS, fuori da eventuali cartelle del progetto sincronizzate da Finder.
- La build è destinata al Mac di sviluppo. Le modalità di distribuzione e il formato degli artifact sono nel piano.
- I sogni restano in `~/Library/Application Support/Dream Atlas/`. SwiftData usa l’archivio locale con iCloud disabilitato. Consulta il modello di sicurezza per permessi, copie e limiti.

Licenza [Apache 2.0](LICENSE). [Manuale italiano](ISTRUZIONI.md) · [Manuale inglese](INSTRUCTIONS.md) · [Sicurezza](SECURITY_MODEL.md) · [Mappa](MAP.md) · [Piano](PLAN.md)

## English

Dream Atlas is a private dream journal for Mac. Version `0.1.0` lets you write, search and edit stories in a local SwiftData database. Each entry has a title, date and body. Entries are sorted by date.

### Local launch

You need macOS 14 or later and an Xcode toolchain with Swift 6. From the project root, run:

```sh
open "$(bash scripts/build-app.sh)"
```

Choose **New Dream** to open a story, fill in a title and click **Save**. Search the journal by title, text or date. Open **Dream Atlas → Settings** to choose a language and appearance. Your preferences persist across launches. Set defaults and title and body limits in `config/app.config.json` before building.

### Development and distribution

- `swift test` runs configuration, journal and database checks with temporary archives and builds the app in debug mode.
- `bash scripts/build-app.sh` creates and verifies an ad hoc signed bundle in the macOS temporary directory, outside any Finder-synced project folders.
- The bundle is for the development Mac. See the roadmap for distribution and packaging.
- Dreams stay in `~/Library/Application Support/Dream Atlas/`. SwiftData uses the local archive with iCloud disabled. See the security model for permissions, copies and limits.

[Apache 2.0](LICENSE) license. [Italian manual](ISTRUZIONI.md) · [English manual](INSTRUCTIONS.md) · [Security](SECURITY_MODEL.md) · [Map](MAP.md) · [Roadmap](PLAN.md)
