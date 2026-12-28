import DreamAtlasAI
import DreamAtlasCore

enum RemoteAIString {
    case settings, enabled, model, chooseModel, chooseModelInSettings, workspace
    case cloudPermission, cloudPermissionDetail, cloudPermissionRequired
    case key, keySaved, keyMissing, removeConfirmation, verify, saveAndVerify, verifyHelp, verifying, verified, noModels
    case assistance, processing, consent, preview, send, running, interruption
    case issue(RemoteAIError)

    func text(_ language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.settings, .italian): "AI remota"
        case (.settings, .english): "Remote AI"
        case (.enabled, .italian): "Attiva l’AI remota"
        case (.enabled, .english): "Enable remote AI"
        case (.cloudPermission, .italian): "Autorizza l’invio di dati all’AI remota"
        case (.cloudPermission, .english): "Allow sending data to remote AI"
        case (.cloudPermissionDetail, .italian):
            "Vale per le funzioni AI che usi, inclusi i tag automatici con modello remoto. Testi e prompt possono essere inviati via Internet al provider scelto (OpenAI, Grok, Gemini o Claude). Le foto selezionate vanno a OpenAI dopo la revisione. Gli estratti della wiki e la cronologia che ne deriva richiedono un consenso separato. Le richieste possono comportare costi."
        case (.cloudPermissionDetail, .english):
            "Applies to the AI features you use, including automatic tags with a remote model. Text and prompts may be sent over the internet to your selected provider (OpenAI, Grok, Gemini, or Claude). Selected photos go to OpenAI after review. Wiki excerpts and the history derived from them require separate consent. Requests may incur charges."
        case (.cloudPermissionRequired, .italian): "Autorizza l’invio di dati in Impostazioni → AI remota."
        case (.cloudPermissionRequired, .english): "Allow sending data in Settings → Remote AI."
        case (.model, .italian): "Modello remoto"
        case (.model, .english): "Remote model"
        case (.chooseModel, .italian): "Scegli un modello"
        case (.chooseModel, .english): "Choose a model"
        case (.chooseModelInSettings, .italian): "Carica i modelli e scegline uno in Impostazioni → AI remota."
        case (.chooseModelInSettings, .english): "Load models and choose one in Settings → Remote AI."
        case (.workspace, .italian): "ID workspace Claude (facoltativo)"
        case (.workspace, .english): "Claude workspace ID (optional)"
        case (.key, .italian): "Chiave API"
        case (.key, .english): "API key"
        case (.keySaved, .italian): "Chiave presente nel Portachiavi."
        case (.keySaved, .english): "A key is saved in Keychain."
        case (.keyMissing, .italian): "Chiave da configurare."
        case (.keyMissing, .english): "Enter a key to finish setup."
        case (.removeConfirmation, .italian): "Rimuovere la chiave di questo provider dal Portachiavi?"
        case (.removeConfirmation, .english): "Remove this provider’s key from Keychain?"
        case (.verify, .italian): "Verifica accesso e carica modelli"
        case (.verify, .english): "Check access and load models"
        case (.saveAndVerify, .italian): "Salva chiave e carica modelli"
        case (.saveAndVerify, .english): "Save key and load models"
        case (.verifyHelp, .italian): "Usa la chiave con il provider selezionato per caricare il catalogo dei modelli."
        case (.verifyHelp, .english): "Use the key with the selected provider to load its model catalog."
        case (.verifying, .italian): "Caricamento dei modelli…"
        case (.verifying, .english): "Loading models…"
        case (.verified, .italian): "Catalogo aggiornato. Scegli un modello dall’elenco."
        case (.verified, .english): "Catalog refreshed. Choose a model from the list."
        case (.noModels, .italian): "Il provider non ha restituito modelli testuali disponibili per questa chiave."
        case (.noModels, .english): "The provider returned no available text models for this key."
        case (.assistance, .italian): "Assistenza AI"
        case (.assistance, .english): "AI assistance"
        case (.processing, .italian): "Elaborazione"
        case (.processing, .english): "Processing"
        case (.consent, .italian): "Il testo qui sotto sarà inviato al provider via Internet. La richiesta può comportare costi sul tuo account."
        case (.consent, .english): "The text below will be sent to the provider over the internet. This request may incur charges on your account."
        case (.preview, .italian): "Testo da inviare"
        case (.preview, .english): "Text to send"
        case (.send, .italian): "Invia al provider"
        case (.send, .english): "Send to provider"
        case (.running, .italian): "In attesa del provider…"
        case (.running, .english): "Waiting for the provider…"
        case (.interruption, .italian): "L’interruzione ferma l’attesa su questo Mac. Il provider potrebbe aver già ricevuto il testo."
        case (.interruption, .english): "Stopping cancels the wait on this Mac. The provider may already have received the text."
        case (.issue(.credential), .italian): "Verifica la chiave e i suoi permessi in Impostazioni → AI remota."
        case (.issue(.credential), .english): "Check the key and its permissions in Settings → Remote AI."
        case (.issue(.keychain), .italian): "Impossibile accedere al Portachiavi."
        case (.issue(.keychain), .english): "Could not access Keychain."
        case (.issue(.model), .italian): "Verifica l’ID del modello e l’accesso dal tuo account."
        case (.issue(.model), .english): "Check the model ID and your account’s access."
        case (.issue(.workspace), .italian): "Verifica l’ID del workspace Claude."
        case (.issue(.workspace), .english): "Check the Claude workspace ID."
        case (.issue(.unavailable), .italian): "Provider remoto non disponibile. Riprova più tardi."
        case (.issue(.unavailable), .english): "The remote provider is unavailable. Try again later."
        case (.issue(.timedOut), .italian): "Il provider remoto non ha risposto entro il tempo previsto."
        case (.issue(.timedOut), .english): "The remote provider did not respond in time."
        case (.issue(.contextExceeded), .italian):
            "Il modello ha segnalato un contesto insufficiente. Scegli un modello con un contesto più ampio o prova un testo più breve."
        case (.issue(.contextExceeded), .english):
            "The model reported insufficient context. Choose a model with a larger context window or try a shorter text."
        case (.issue(.rateLimited), .italian): "Il provider ha segnalato un limite di utilizzo. Verifica quota e fatturazione."
        case (.issue(.rateLimited), .english): "The provider reported a usage limit. Check your quota and billing."
        case (.issue(.rejected), .italian): "Il provider ha rifiutato la richiesta. Verifica modello e configurazione."
        case (.issue(.rejected), .english): "The provider rejected the request. Check the model and configuration."
        case (.issue(.invalidResponse), .italian): "Il provider remoto ha restituito una risposta non utilizzabile."
        case (.issue(.invalidResponse), .english): "The remote provider returned an unusable response."
        }
    }
}
