# Dream Atlas

## Italiano

Dream Atlas è un progetto di diario onirico privato per Mac. La versione `0.0.0` apre la finestra nativa del diario e consente di impostare lingua e aspetto. Il primo salvataggio dei sogni è previsto dalla milestone M1.

### Avvio locale

Servono macOS 14 o successivo e una toolchain Xcode con Swift 6. Dalla root del progetto, esegui:

```sh
open "$(bash scripts/build-app.sh)"
```

Apri **Dream Atlas → Impostazioni** per scegliere lingua e tema. Le preferenze si conservano fra gli avvii. Per modificare i valori iniziali di una build, usa `config/app.config.json`.

### Sviluppo e distribuzione

- `swift test` esegue i test del modulo condiviso e compila l’app in debug.
- `bash scripts/build-app.sh` genera un bundle locale in `.build/` con firma ad hoc.
- La build è destinata al Mac di sviluppo. Le modalità di distribuzione e il formato degli artifact sono nel piano.
- La base salva solo le preferenze di interfaccia in `UserDefaults`. Consulta il modello di sicurezza per gli impegni relativi a dati e rete.

Licenza [Apache 2.0](LICENSE). [Manuale italiano](ISTRUZIONI.md) · [Manuale inglese](INSTRUCTIONS.md) · [Sicurezza](SECURITY_MODEL.md) · [Mappa](MAP.md) · [Piano](PLAN.md)

## English

Dream Atlas is a private dream journal project for Mac. Version `0.0.0` opens the native journal window and lets you set the interface language and appearance. Dream storage is planned for milestone M1.

### Local launch

You need macOS 14 or later and an Xcode toolchain with Swift 6. From the project root, run:

```sh
open "$(bash scripts/build-app.sh)"
```

Open **Dream Atlas → Settings** to choose a language and appearance. Your preferences persist across launches. To change the defaults for a build, edit `config/app.config.json`.

### Development and distribution

- `swift test` runs the shared module’s tests and builds the app in debug mode.
- `bash scripts/build-app.sh` creates an ad hoc signed local bundle in `.build/`.
- The bundle is for the development Mac. See the roadmap for distribution and packaging.
- The baseline stores only interface preferences in `UserDefaults`. See the security model for planned data and network controls.

[Apache 2.0](LICENSE) license. [Italian manual](ISTRUZIONI.md) · [English manual](INSTRUCTIONS.md) · [Security](SECURITY_MODEL.md) · [Map](MAP.md) · [Roadmap](PLAN.md)
