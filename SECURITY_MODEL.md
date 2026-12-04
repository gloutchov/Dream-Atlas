# Dream Atlas · Modello di sicurezza / Security model

## Italiano

### 1. Base implementata

La versione `0.0.0` esegue una UI nativa SwiftUI. Legge il JSON di configurazione dal bundle, valida i valori con enumerazioni tipizzate e usa lingua e tema di sistema se il file è assente o invalido. Il log riporta un messaggio fisso in presenza del fallback. `UserDefaults` conserva le due preferenze. La base non apre porte, non usa servizi di rete e non gestisce credenziali, sogni o allegati. I test coprono configurazione invalida e risoluzione della lingua.

La firma ad hoc del bundle serve al collaudo locale. La distribuzione su altri Mac richiede una verifica dei requisiti di Gatekeeper, firma e notarizzazione.

### 2. Controlli pianificati

- **Diario.** Database locale in Application Support, sincronizzazione iCloud disabilitata e salvataggi transazionali. L’app documenterà permessi, restore e comportamento dei backup. Il database sarà accessibile a chi ha accesso al relativo account o a copie dei suoi file.
- **Immagini.** Importazione dai soli file selezionati, limiti configurati per byte e pixel, decodifica prima del salvataggio. Gli export pubblici usano derivati privi di metadati incorporati e anteprima delle immagini effettive.
- **AI.** Disattivata all’installazione. Ollama locale accetta un modello installato sul Mac, con cloud disabilitato. OpenAI e Ollama Cloud hanno impostazioni e consensi espliciti, inviano solo il testo mostrato nel riepilogo, usano HTTPS e limiti di richiesta. Le chiavi sono custodite in Keychain. Correzioni applicate dopo revisione, interpretazioni facoltative conservate separatamente dal racconto. [Dati e conservazione OpenAI](https://developers.openai.com/api/docs/guides/your-data) · [Ollama locale e cloud](https://docs.ollama.com/api/authentication)
- **Blog.** L’esportazione include i soli post e asset scelti. La pubblicazione richiede anteprima e conferma di contenuti e destinazione. Il repository del sito è distinto e GitHub Pages rende pubblica l’edizione. Test con sentinelle private, escaping, credenziali simulate e percorsi avversi. [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

## English

### 1. Implemented baseline

Version `0.0.0` runs a native SwiftUI interface. It reads a bundled JSON configuration, validates values with typed enums, and uses the system language and appearance when the file is absent or invalid. Fallback emits a fixed log message. `UserDefaults` stores the two interface preferences. The baseline uses no listening ports, network services, credentials, dreams, or attachments. Tests cover invalid configuration and language selection.

The bundle’s ad hoc signature supports local testing. Distribution to other Macs requires checking Gatekeeper, signing and notarization requirements.

### 2. Planned controls

- **Journal.** Local database in Application Support, iCloud sync disabled, and transactional saves. The app will document permissions, restore and backup behavior. Anyone with access to the relevant account or file copies can potentially read the database.
- **Images.** Import only user-selected files, configured byte and pixel limits, and decode before storage. Public exports use derivatives with embedded metadata removed and preview the actual images.
- **AI.** Disabled at installation. Local Ollama accepts a model installed on the Mac with cloud disabled. OpenAI and Ollama Cloud have separate settings and explicit consent, send only the text shown in the summary, and use HTTPS and request limits. Keys live in Keychain. Edits are applied after review and optional interpretations are stored separately from the story. [OpenAI data and retention](https://developers.openai.com/api/docs/guides/your-data) · [Ollama local and cloud](https://docs.ollama.com/api/authentication)
- **Blog.** Exports include selected posts and assets. Publishing requires preview and confirmation of content and destination. The site uses a separate repository and GitHub Pages makes the edition public. Tests will cover private markers, escaping, simulated credentials and unsafe paths. [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)
