# Dream Atlas

## Italiano

Dream Atlas è un diario onirico privato per Mac. La versione `0.3.0` aggiunge una mappa per esplorare i sogni collegati da hashtag comuni. I racconti, le immagini e le didascalie restano in un database SwiftData locale.

### Avvio locale

Servono macOS 14 o successivo e una toolchain Xcode con Swift 6. Dalla root del progetto, esegui:

```sh
open "$(bash scripts/build-app.sh)"
```

Usa **Nuovo sogno** per aprire un racconto. Scrivi `#casa` nel testo oppure usa **Aggiungi tag**. Con **Aggiungi immagine** puoi scegliere un JPEG o PNG e scrivere una didascalia. Premi **Salva**, poi cerca `#casa` per filtrare il diario per quel tag. Per esplorare i collegamenti di un sogno salvato, selezionalo e apri **Mappa** dalla barra degli strumenti. Apri **Dream Atlas → Impostazioni** per scegliere lingua e tema. Le preferenze si conservano fra gli avvii. I valori iniziali e i limiti si configurano in `config/app.config.json` prima della build.

### Sviluppo e distribuzione

- `swift test` verifica configurazione, diario, importazione di immagini, migrazione del database e mappa con dati sintetici e archivi temporanei. Compila anche l’app in debug.
- `bash scripts/build-app.sh` genera e verifica un bundle con firma ad hoc nella directory temporanea di macOS, fuori da eventuali cartelle del progetto sincronizzate da Finder.
- La build è destinata al Mac di sviluppo. Le modalità di distribuzione e il formato degli artifact sono nel piano.
- I sogni restano in `~/Library/Application Support/Dream Atlas/`. SwiftData usa l’archivio locale con iCloud disabilitato. Consulta il modello di sicurezza per permessi, copie e limiti.

Licenza [Apache 2.0](LICENSE). [Manuale italiano](ISTRUZIONI.md) · [Manuale inglese](INSTRUCTIONS.md) · [Sicurezza](SECURITY_MODEL.md) · [Mappa](MAP.md) · [Piano](PLAN.md)

## English

Dream Atlas is a private dream journal for Mac. Version `0.3.0` adds a map for exploring dreams connected by shared hashtags. Stories, images and captions stay in a local SwiftData database.

### Local launch

You need macOS 14 or later and an Xcode toolchain with Swift 6. From the project root, run:

```sh
open "$(bash scripts/build-app.sh)"
```

Choose **New Dream** to open a story. Type `#casa` in the story or use **Add Tag**. Use **Add Image** to select a JPEG or PNG and write a caption. Click **Save**, then search for `#casa` to filter the journal by that tag. To explore connections from a saved dream, select it and open **Map** from the toolbar. Open **Dream Atlas → Settings** to choose a language and appearance. Your preferences persist across launches. Set defaults and limits in `config/app.config.json` before building.

### Development and distribution

- `swift test` checks configuration, journal, image import, database migration and the map with synthetic data and temporary archives. It also builds the app in debug mode.
- `bash scripts/build-app.sh` creates and verifies an ad hoc signed bundle in the macOS temporary directory, outside any Finder-synced project folders.
- The bundle is for the development Mac. See the roadmap for distribution and packaging.
- Dreams stay in `~/Library/Application Support/Dream Atlas/`. SwiftData uses the local archive with iCloud disabled. See the security model for permissions, copies and limits.

[Apache 2.0](LICENSE) license. [Italian manual](ISTRUZIONI.md) · [English manual](INSTRUCTIONS.md) · [Security](SECURITY_MODEL.md) · [Map](MAP.md) · [Roadmap](PLAN.md)
