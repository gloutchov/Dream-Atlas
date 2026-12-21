import DreamAtlasCore

enum InterpretationString {
    case archive, all, generate, save, openDream, choose, empty(archived: Bool), loadFailed, linked(Int), deleteWarning
    case delete, deleteTitle, deleteMessage
    case search, map, openInterpretation, filterRelated, noSharedTags, center, returnToOrigin

    func text(_ language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.archive, .italian): "Interpretazioni"
        case (.archive, .english): "Interpretations"
        case (.all, .italian): "Tutte le interpretazioni"
        case (.all, .english): "All Interpretations"
        case (.generate, .italian): "Genera interpretazione…"
        case (.generate, .english): "Generate Interpretation…"
        case (.save, .italian): "Salva interpretazione"
        case (.save, .english): "Save Interpretation"
        case (.openDream, .italian): "Apri sogno"
        case (.openDream, .english): "Open Dream"
        case (.choose, .italian): "Scegli un’interpretazione"
        case (.choose, .english): "Choose an Interpretation"
        case (.empty(archived: false), .italian): "Nessuna interpretazione attiva"
        case (.empty(archived: false), .english): "No Active Interpretations"
        case (.empty(archived: true), .italian): "Nessuna interpretazione archiviata"
        case (.empty(archived: true), .english): "No Archived Interpretations"
        case (.loadFailed, .italian): "Impossibile leggere l’archivio delle interpretazioni"
        case (.loadFailed, .english): "The interpretation archive could not be read"
        case let (.linked(count), .italian): "Interpretazioni (\(count))"
        case let (.linked(count), .english): "Interpretations (\(count))"
        case (.deleteWarning, .italian): "Verranno eliminate anche le interpretazioni salvate per questo sogno."
        case (.deleteWarning, .english): "Saved interpretations for this dream will also be deleted."
        case (.delete, .italian): "Elimina interpretazione"
        case (.delete, .english): "Delete Interpretation"
        case (.deleteTitle, .italian): "Eliminare questa interpretazione?"
        case (.deleteTitle, .english): "Delete this interpretation?"
        case (.deleteMessage, .italian): "L’interpretazione sarà rimossa definitivamente dal diario."
        case (.deleteMessage, .english): "This interpretation will be permanently removed from the journal."
        case (.search, .italian): "Cerca interpretazioni o #tag"
        case (.search, .english): "Find interpretations or #tag"
        case (.map, .italian): "Mappa delle interpretazioni"
        case (.map, .english): "Interpretation Map"
        case (.openInterpretation, .italian): "Apri interpretazione"
        case (.openInterpretation, .english): "Open Interpretation"
        case (.filterRelated, .italian): "Filtra le interpretazioni collegate"
        case (.filterRelated, .english): "Filter Related Interpretations"
        case (.noSharedTags, .italian): "Nessun tag condiviso con altre interpretazioni"
        case (.noSharedTags, .english): "No Tags Shared with Other Interpretations"
        case (.center, .italian): "Centra la mappa su questa interpretazione."
        case (.center, .english): "Center the map on this interpretation."
        case (.returnToOrigin, .italian): "Torna all’interpretazione iniziale"
        case (.returnToOrigin, .english): "Return to Starting Interpretation"
        }
    }
}
