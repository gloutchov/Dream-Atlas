import DreamAtlasCore

enum InterfaceString {
    case journal, language, appearance, system, light, dark, italian, english
    case newDream, search, noDreams, noResults, chooseDream, title, date, body, save, delete
    case changed, discard, cancel, discardTitle, deleteTitle, deleteMessage, retry, openingArchive
    case emptyTitle, titleTooLong, bodyTooLong, archiveUnavailable, archiveInUse, saveFailed, deleteFailed, entryChanged

    func text(in language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.journal, .italian): "Diario"
        case (.journal, .english): "Journal"
        case (.language, .italian): "Lingua"
        case (.language, .english): "Language"
        case (.appearance, .italian): "Aspetto"
        case (.appearance, .english): "Appearance"
        case (.system, .italian): "Come il sistema"
        case (.system, .english): "System default"
        case (.light, .italian): "Chiaro"
        case (.light, .english): "Light"
        case (.dark, .italian): "Scuro"
        case (.dark, .english): "Dark"
        case (.italian, _): "Italiano"
        case (.english, _): "English"
        case (.newDream, .italian): "Nuovo sogno"
        case (.newDream, .english): "New Dream"
        case (.search, .italian): "Cerca nel diario"
        case (.search, .english): "Search Journal"
        case (.noDreams, .italian): "Nessun sogno salvato"
        case (.noDreams, .english): "No Saved Dreams"
        case (.noResults, .italian): "Nessun risultato"
        case (.noResults, .english): "No Results"
        case (.chooseDream, .italian): "Seleziona un sogno"
        case (.chooseDream, .english): "Select a Dream"
        case (.title, .italian): "Titolo"
        case (.title, .english): "Title"
        case (.date, .italian): "Data"
        case (.date, .english): "Date"
        case (.body, .italian): "Racconto"
        case (.body, .english): "Story"
        case (.save, .italian): "Salva"
        case (.save, .english): "Save"
        case (.delete, .italian): "Elimina sogno"
        case (.delete, .english): "Delete Dream"
        case (.changed, .italian): "Modifiche da salvare"
        case (.changed, .english): "Unsaved Changes"
        case (.discard, .italian): "Scarta modifiche"
        case (.discard, .english): "Discard Changes"
        case (.cancel, .italian): "Annulla"
        case (.cancel, .english): "Cancel"
        case (.discardTitle, .italian): "Scartare le modifiche a questo sogno?"
        case (.discardTitle, .english): "Discard changes to this dream?"
        case (.deleteTitle, .italian): "Eliminare questo sogno?"
        case (.deleteTitle, .english): "Delete this dream?"
        case (.deleteMessage, .italian): "Il sogno e le eventuali modifiche aperte saranno rimossi dal diario."
        case (.deleteMessage, .english): "The dream and any open edits will be removed from the journal."
        case (.retry, .italian): "Riprova"
        case (.retry, .english): "Try Again"
        case (.openingArchive, .italian): "Apro il diario…"
        case (.openingArchive, .english): "Opening Journal…"
        case (.emptyTitle, .italian): "Inserisci un titolo."
        case (.emptyTitle, .english): "Enter a title."
        case (.titleTooLong, .italian): "Accorcia il titolo e riprova."
        case (.titleTooLong, .english): "Shorten the title and try again."
        case (.bodyTooLong, .italian): "Accorcia il racconto e riprova."
        case (.bodyTooLong, .english): "Shorten the story and try again."
        case (.archiveUnavailable, .italian): "Impossibile aprire il diario locale."
        case (.archiveUnavailable, .english): "Couldn’t open the local journal."
        case (.archiveInUse, .italian): "Il diario è aperto in un’altra istanza di Dream Atlas."
        case (.archiveInUse, .english): "The journal is open in another instance of Dream Atlas."
        case (.saveFailed, .italian): "Salvataggio non riuscito. La bozza è ancora nell’editor."
        case (.saveFailed, .english): "Couldn’t save. Your draft is still in the editor."
        case (.deleteFailed, .italian): "Non è stato possibile eliminare il sogno."
        case (.deleteFailed, .english): "Couldn’t delete the dream."
        case (.entryChanged, .italian): "Il sogno salvato è cambiato. Copia eventuali modifiche prima di riaprire il diario."
        case (.entryChanged, .english): "The saved dream has changed. Copy any edits before reopening the journal."
        }
    }

    init(error: JournalError) {
        switch error {
        case .emptyTitle: self = .emptyTitle
        case .titleTooLong: self = .titleTooLong
        case .bodyTooLong: self = .bodyTooLong
        case .archiveUnavailable: self = .archiveUnavailable
        case .archiveInUse: self = .archiveInUse
        case .saveFailed: self = .saveFailed
        case .deleteFailed: self = .deleteFailed
        case .entryChanged: self = .entryChanged
        }
    }
}
