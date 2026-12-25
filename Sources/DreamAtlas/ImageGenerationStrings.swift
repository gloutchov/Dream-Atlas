import DreamAtlasAI
import DreamAtlasCore

enum ImageGenerationString {
    case settings, enable, loadModels, model, modelsLoaded, noModels, setup
    case story, chooseStory, generate, upload, addReferences, references, reference(Int), comment, remove, noReferences
    case prompt, review, reviewTitle, consent, consentWithPhotos, send, waiting, stop, interruption, back, close, cancel
    case result, caption, save, saved, importing, input(OpenAIImageInputError), remote(RemoteAIError), journal(JournalError)

    func text(_ language: InterfaceLanguage) -> String {
        let pair: (String, String)
        switch self {
        case .settings: pair = ("Generazione immagini", "Image Generation")
        case .enable: pair = ("Attiva la generazione con OpenAI", "Enable OpenAI image generation")
        case .loadModels: pair = ("Carica modelli di immagine", "Load image models")
        case .model: pair = ("Modello di immagine", "Image model")
        case .modelsLoaded: return RemoteAIString.verified.text(language)
        case .noModels: pair = ("Il catalogo di questa chiave non contiene modelli di immagine compatibili.",
                                "The catalog for this key has no compatible image models.")
        case .setup: pair = ("In Impostazioni → AI remota → OpenAI, salva la chiave e scegli un modello di immagine.",
                             "In Settings → Remote AI → OpenAI, save the key and choose an image model.")
        case .story: pair = ("Racconto da illustrare", "Story to illustrate")
        case .chooseStory: pair = ("Scegli un racconto", "Choose a story")
        case .generate: pair = ("Genera immagine…", "Generate Image…")
        case .upload: pair = ("Carica dal Mac…", "Upload from Mac…")
        case .addReferences: pair = ("Aggiungi foto…", "Add Photos…")
        case .references: pair = ("Foto di riferimento", "Reference photos")
        case let .reference(number): pair = ("Foto \(number)", "Photo \(number)")
        case .comment: pair = ("Commento (facoltativo)", "Comment (optional)")
        case .remove: pair = ("Rimuovi foto", "Remove photo")
        case .noReferences: pair = ("Nessuna foto allegata", "No reference photos attached")
        case .prompt: pair = ("Prompt", "Prompt")
        case .review: pair = ("Rivedi invio…", "Review Request…")
        case .reviewTitle: pair = ("Controlla la richiesta", "Review the request")
        case .consent: pair = ("OpenAI riceverà il prompt qui sotto. L’API può addebitare questa richiesta.",
                               "OpenAI will receive the prompt below. This API request may incur a charge.")
        case .consentWithPhotos: pair = ("OpenAI riceverà il prompt e le foto qui sotto. L’API può addebitare questa richiesta.",
                                         "OpenAI will receive the prompt and photos below. This API request may incur a charge.")
        case .send: pair = ("Invia a OpenAI", "Send to OpenAI")
        case .waiting: return RemoteAIString.running.text(language)
        case .stop: pair = ("Interrompi", "Stop")
        case .interruption: pair = ("Interrompere ferma l’attesa su questo Mac. OpenAI potrebbe aver già ricevuto la richiesta.",
                                     "Stopping cancels the wait on this Mac. OpenAI may already have received the request.")
        case .back: pair = ("Indietro", "Back")
        case .close: pair = ("Chiudi", "Close")
        case .cancel: pair = ("Annulla", "Cancel")
        case .result: pair = ("Anteprima immagine", "Image preview")
        case .caption: pair = ("Didascalia (facoltativa)", "Caption (optional)")
        case .save: pair = ("Salva nel racconto", "Save to Story")
        case .saved: pair = ("Immagine salvata nel racconto.", "Image saved to the story.")
        case .importing: pair = ("Importazione immagine…", "Importing image…")
        case .input(.emptyPrompt): pair = ("Scrivi un prompt per generare l’immagine.", "Enter a prompt to generate an image.")
        case .input(.promptLimit): pair = ("Il prompt con i commenti è troppo lungo.", "The prompt and comments are too long.")
        case .input(.commentLimit): pair = ("Un commento è troppo lungo.", "One of the comments is too long.")
        case .input(.referenceCount): pair = ("Troppe foto di riferimento.", "Too many reference photos.")
        case .input(.referenceBytes): pair = ("Le foto superano la dimensione totale consentita.", "The photos exceed the combined size limit.")
        case .remote(.credential): pair = ("Verifica la chiave OpenAI, i permessi del progetto e l’eventuale verifica dell’organizzazione.",
                                           "Check the OpenAI key, project permissions, and any organization verification requirement.")
        case let .remote(error): return RemoteAIString.issue(error).text(language)
        case let .journal(error): return InterfaceString(error: error).text(in: language)
        }
        return language == .italian ? pair.0 : pair.1
    }
}
