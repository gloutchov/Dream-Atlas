import DreamAtlasAI
import DreamAtlasCore
import DreamAtlasWiki

enum JournalAssistantString {
    case assistant, chat, wiki, model, local, remote, configure, archive, clearScope, newChat
    case emptyChat, question, send, prepare, cancel, busy, sources, includeWiki, authorizeWiki, transfer, close
    case analyze, nextDream, wikiEmpty, wikiComplete, wikiUnavailable, suggestedTags, aliases, relations, apply, applyTitle
    case applyMessage, tagsApplied, noTags, sourceUnavailable, budget, emptyQuestion, stale, failure, capacity, reviewText
    case contextOnly, noEntries, reviewed, searchWiki, noWikiResults, clearChat

    func text(_ language: InterfaceLanguage) -> String {
        switch self {
        case .assistant: pick(language, "Chat e wiki", "Chat and Wiki")
        case .chat: pick(language, "Chat", "Chat")
        case .wiki: pick(language, "Wiki", "Wiki")
        case .model: pick(language, "Modello", "Model")
        case .local: pick(language, "Locale", "Local")
        case .remote: pick(language, "Remoto", "Remote")
        case .configure: pick(language, "Attiva l’AI e scegli un modello in Impostazioni.", "Enable AI and choose a model in Settings.")
        case .archive: pick(language, "Tutto il diario", "Entire Journal")
        case .clearScope: pick(language, "Mostra la chat di tutto il diario", "Show the entire journal chat")
        case .newChat: pick(language, "Nuova chat", "New Chat")
        case .emptyChat: pick(language, "Fai una domanda sui sogni o sulle interpretazioni.", "Ask a question about dreams or interpretations.")
        case .question: pick(language, "Domanda", "Question")
        case .send: pick(language, "Invia", "Send")
        case .prepare: pick(language, "Rivedi invio…", "Review and Send…")
        case .cancel: pick(language, "Annulla", "Cancel")
        case .busy: pick(language, "Elaborazione…", "Working…")
        case .sources: pick(language, "Fonti del diario", "Journal Sources")
        case .includeWiki: pick(language, "Includi estratti della wiki", "Include Wiki Excerpts")
        case .authorizeWiki: pick(language, "Autorizzo l’invio degli estratti della wiki e della cronologia che ne deriva", "I authorize sending wiki excerpts and conversation history derived from them")
        case .transfer: pick(language, "Invio al provider remoto", "Send to Remote Provider")
        case .close: pick(language, "Chiudi", "Close")
        case .analyze: pick(language, "Analizza il sogno", "Analyze Dream")
        case .nextDream: pick(language, "Analizza il prossimo sogno", "Analyze Next Dream")
        case .wikiEmpty: pick(language, "Analizza un sogno per creare la prima pagina della wiki.", "Analyze a dream to create the first wiki page.")
        case .wikiComplete: pick(language, "Seleziona un sogno per aggiornare la sua analisi.", "Select a dream to refresh its analysis.")
        case .wikiUnavailable: pick(language, "Impossibile leggere o aggiornare la wiki del diario.", "The journal wiki could not be read or updated.")
        case .suggestedTags: pick(language, "Tag suggeriti", "Suggested Tags")
        case .aliases: pick(language, "Sinonimi suggeriti", "Suggested Synonyms")
        case .relations: pick(language, "Collegamenti suggeriti", "Suggested Relationships")
        case .apply: pick(language, "Salva i tag selezionati", "Save Selected Tags")
        case .applyTitle: pick(language, "Tag del sogno", "Dream Tags")
        case .applyMessage: pick(language, "Scegli quali tag aggiungere al sogno salvato.", "Choose which tags to add to the saved dream.")
        case .tagsApplied: pick(language, "Tag salvati nel diario.", "Tags saved in the journal.")
        case .noTags: pick(language, "Tutti i tag suggeriti sono già nel diario.", "All suggested tags are already in the journal.")
        case .sourceUnavailable: pick(language, "La fonte non è più disponibile.", "The source is no longer available.")
        case .budget: pick(language, "Il testo e il contesto superano il budget. Accorcia la domanda o aumenta il limite nelle impostazioni del modello.", "The text and context exceed the budget. Shorten the question or raise the limit in the model settings.")
        case .emptyQuestion: pick(language, "Scrivi una domanda.", "Enter a question.")
        case .stale: pick(language, "Il diario è cambiato. Riprova con le fonti aggiornate.", "The journal changed. Try again with the updated sources.")
        case .failure: pick(language, "L’elaborazione non è riuscita. Riprova o scegli un altro modello.", "The request failed. Try again or choose a different model.")
        case .capacity: pick(language, "La wiki ha raggiunto il limite di archiviazione.", "The wiki has reached its storage limit.")
        case .reviewText: pick(language, "I dati e le istruzioni mostrati saranno inviati solo dopo la conferma.", "The data and instructions shown here will be sent after confirmation.")
        case .contextOnly: pick(language, "La chat usa i racconti salvati.", "Chat uses saved stories.")
        case .noEntries: pick(language, "Salva un sogno per iniziare.", "Save a dream to get started.")
        case .reviewed: pick(language, "Rivedi tag…", "Review Tags…")
        case .searchWiki: pick(language, "Cerca nella wiki", "Search wiki")
        case .noWikiResults: pick(language, "Nessuna pagina corrispondente.", "No matching wiki pages.")
        case .clearChat: pick(language, "Iniziare una nuova chat per questo ambito?", "Start a new chat for this scope?")
        }
    }

    private func pick(_ language: InterfaceLanguage, _ italian: String, _ english: String) -> String {
        language == .italian ? italian : english
    }

    static func problem(_ error: any Error, language: InterfaceLanguage) -> String {
        let label: Self
        switch error {
        case let issue as LocalAIError: return LocalAIString.issue(issue).text(language)
        case let issue as RemoteAIError: return RemoteAIString.issue(issue).text(language)
        case JournalAssistantError.budget: label = .budget
        case JournalAssistantError.emptyQuestion: label = .emptyQuestion
        case JournalAssistantError.sourceMissing: label = .sourceUnavailable
        case WikiError.staleSources, JournalError.entryChanged: label = .stale
        case WikiError.unavailable: label = .wikiUnavailable
        case WikiError.capacity: label = .capacity
        default: label = .failure
        }
        return label.text(language)
    }
}
