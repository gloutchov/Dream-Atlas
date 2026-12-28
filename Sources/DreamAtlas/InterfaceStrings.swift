import DreamAtlasCore

enum InterfaceString {
    case journal, language, appearance, system, light, dark, italian, english
    case newDream, search, noActiveDreams, noArchivedDreams, noResults, chooseDream, title, date, body, save, delete
    case changed, discard, cancel, discardTitle, deleteTitle, deleteMessage, retry, openingArchive
    case emptyTitle, titleTooLong, bodyTooLong, archiveUnavailable, archiveInUse, saveFailed, deleteFailed, entryChanged
    case openFailed, tags, tagName, addTag, removeTag, invalidTag, tooManyTagEdits
    case images, image, addImage, importingImage, caption, removeImage, removeImageTitle
    case imageUnreadable, invalidImage, imageTooLarge, tooManyImages, captionTooLong
    case map, correlationMap, close, openInJournal, returnToOrigin, sharedTags, relatedDreams
    case allGraphDreams, resetMap
    case rotateLeft, rotateRight, graphZoom, resetCamera, graphLimited, allGraphTags
    case filterRelatedDreams, connectedThrough, centerOnDream, dreamHasNoTags, noSharedTags
    case invalidStory, storyTooLarge, invalidLink, invalidNote, tooManyNotes, exportFailed
    case active, archived, archiveScope, archive, restore, archiveChangeFailed, deleteInterpretationFailed

    func text(in language: InterfaceLanguage) -> String {
        let pair: (String, String)
        switch self {
        case .journal: pair = ("Diario", "Journal")
        case .language: pair = ("Lingua", "Language")
        case .appearance: pair = ("Aspetto", "Appearance")
        case .system: pair = ("Come il sistema", "System default")
        case .light: pair = ("Chiaro", "Light")
        case .dark: pair = ("Scuro", "Dark")
        case .italian: pair = ("Italiano", "Italiano")
        case .english: pair = ("English", "English")
        case .newDream: pair = ("Nuovo sogno", "New Dream")
        case .search: pair = ("Cerca testo o #tag", "Find text or #tag")
        case .noActiveDreams: pair = ("Nessun sogno attivo", "No Active Dreams")
        case .noArchivedDreams: pair = ("Nessun sogno archiviato", "No Archived Dreams")
        case .noResults: pair = ("Nessun risultato", "No Results")
        case .chooseDream: pair = ("Seleziona un sogno", "Select a Dream")
        case .title: pair = ("Titolo", "Title")
        case .date: pair = ("Data", "Date")
        case .body: pair = ("Racconto", "Story")
        case .save: pair = ("Salva", "Save")
        case .delete: pair = ("Elimina sogno", "Delete Dream")
        case .changed: pair = ("Modifiche da salvare", "Unsaved Changes")
        case .discard: pair = ("Scarta modifiche", "Discard Changes")
        case .cancel: pair = ("Annulla", "Cancel")
        case .discardTitle: pair = ("Scartare le modifiche a questo sogno?", "Discard changes to this dream?")
        case .deleteTitle: pair = ("Eliminare questo sogno?", "Delete this dream?")
        case .deleteMessage: pair = ("Il sogno e le eventuali modifiche aperte saranno rimossi definitivamente dal diario.", "The dream and any open edits will be permanently removed from the journal.")
        case .retry: pair = ("Riprova", "Try Again")
        case .openingArchive: pair = ("Apro il diario…", "Opening Journal…")
        case .emptyTitle: pair = ("Inserisci un titolo.", "Enter a title.")
        case .titleTooLong: pair = ("Accorcia il titolo e riprova.", "Shorten the title and try again.")
        case .bodyTooLong: pair = ("Accorcia il racconto e riprova.", "Shorten the story and try again.")
        case .archiveUnavailable: pair = ("Impossibile aprire il diario locale.", "Couldn’t open the local journal.")
        case .archiveInUse: pair = ("Il diario è aperto in un’altra istanza di Dream Atlas.", "The journal is open in another instance of Dream Atlas.")
        case .saveFailed: pair = ("Salvataggio non riuscito. La bozza è ancora nell’editor.", "Couldn’t save. Your draft is still in the editor.")
        case .deleteFailed: pair = ("Non è stato possibile eliminare il sogno.", "Couldn’t delete the dream.")
        case .entryChanged: pair = ("Il sogno salvato è cambiato. Copia eventuali modifiche prima di riaprire il diario.", "The saved dream has changed. Copy any edits before reopening the journal.")
        case .openFailed: pair = ("Impossibile aprire questo sogno.", "Couldn’t open this dream.")
        case .tags: pair = ("Tag", "Tags")
        case .tagName: pair = ("Nome del tag", "Tag name")
        case .addTag: pair = ("Aggiungi tag", "Add Tag")
        case .removeTag: pair = ("Rimuovi tag", "Remove Tag")
        case .invalidTag: pair = ("Usa fino a 48 caratteri tra lettere, numeri e trattini bassi.", "Use up to 48 characters made of letters, numbers, and underscores.")
        case .tooManyTagEdits: pair = ("Hai raggiunto il limite di modifiche ai tag.", "You’ve reached the limit for tag edits.")
        case .images: pair = ("Immagini", "Images")
        case .image: pair = ("Immagine", "Image")
        case .addImage: pair = ("Aggiungi immagine", "Add Image")
        case .importingImage: pair = ("Importazione immagine…", "Importing image…")
        case .caption: pair = ("Didascalia", "Caption")
        case .removeImage: pair = ("Rimuovi immagine", "Remove Image")
        case .removeImageTitle: pair = ("Rimuovere l’immagine da questo sogno?", "Remove the image from this dream?")
        case .imageUnreadable: pair = ("Impossibile leggere il file selezionato.", "Couldn’t read the selected file.")
        case .invalidImage: pair = ("Immagine non valida. Scegli un file JPEG o PNG statico.", "Invalid image. Choose a static JPEG or PNG file.")
        case .imageTooLarge: pair = ("L’immagine supera il limite. Scegli un file più piccolo.", "The image exceeds the limit. Choose a smaller file.")
        case .tooManyImages: pair = ("Hai raggiunto il limite di immagini per questo sogno.", "You’ve reached the image limit for this dream.")
        case .captionTooLong: pair = ("Accorcia la didascalia e riprova.", "Shorten the caption and try again.")
        case .map: pair = ("Mappa", "Map")
        case .rotateLeft: pair = ("Ruota a sinistra", "Rotate Left")
        case .rotateRight: pair = ("Ruota a destra", "Rotate Right")
        case .graphZoom: pair = ("Zoom", "Zoom")
        case .resetCamera: pair = ("Ripristina vista", "Reset View")
        case .graphLimited: pair = ("Il grafo mostra una parte dei risultati. Usa i filtri o la lista per esplorarli tutti.", "The graph shows a subset of the results. Use the filters or list to explore them all.")
        case .allGraphTags: pair = ("Tutti i tag", "All Tags")
        case .correlationMap: pair = ("Mappa delle correlazioni", "Correlation Map")
        case .close: pair = ("Chiudi", "Close")
        case .openInJournal: pair = ("Apri nel diario", "Open in Journal")
        case .returnToOrigin: pair = ("Torna al sogno iniziale", "Return to Starting Dream")
        case .allGraphDreams: pair = ("Tutti i sogni", "All Dreams")
        case .resetMap: pair = ("Ripristina mappa", "Reset Map")
        case .sharedTags: pair = ("Tag condivisi", "Shared Tags")
        case .relatedDreams: pair = ("Sogni collegati", "Related Dreams")
        case .filterRelatedDreams: pair = ("Filtra i sogni collegati", "Filter Related Dreams")
        case .connectedThrough: pair = ("collegato tramite", "connected through")
        case .centerOnDream: pair = ("Centra la mappa su questo sogno.", "Center the map on this dream.")
        case .dreamHasNoTags: pair = ("Questo sogno non ha tag", "This Dream Has No Tags")
        case .noSharedTags: pair = ("Nessun sogno con tag in comune", "No Dreams Share These Tags")
        case .invalidStory: pair = ("Il racconto contiene formattazione o allegati non validi.", "The story contains invalid formatting or attachments.")
        case .storyTooLarge: pair = ("Il racconto formattato supera il limite.", "The formatted story exceeds the size limit.")
        case .invalidLink: pair = ("Inserisci un indirizzo web completo che inizi con https:// o http://.", "Enter a full web address beginning with https:// or http://.")
        case .invalidNote: pair = ("Inserisci una nota entro il limite di lunghezza.", "Enter a footnote within the length limit.")
        case .tooManyNotes: pair = ("Hai raggiunto il limite di note per questo sogno.", "You’ve reached the footnote limit for this dream.")
        case .exportFailed: pair = ("Non è stato possibile preparare o salvare il documento.", "Couldn’t prepare or save the document.")
        case .active: pair = ("Attivi", "Active")
        case .archived: pair = ("Archiviati", "Archived")
        case .archiveScope: pair = ("Stato delle voci", "Entry status")
        case .archive: pair = ("Archivia", "Archive")
        case .restore: pair = ("Ripristina", "Restore")
        case .archiveChangeFailed: pair = ("Impossibile aggiornare lo stato di archiviazione.", "Couldn’t change the archive status.")
        case .deleteInterpretationFailed: pair = ("Impossibile eliminare l’interpretazione.", "Couldn’t delete the interpretation.")
        }
        return language == .italian ? pair.0 : pair.1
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
        case .openFailed: self = .openFailed
        case .invalidTag: self = .invalidTag
        case .tooManyTagEdits: self = .tooManyTagEdits
        case .imageUnreadable: self = .imageUnreadable
        case .invalidImage: self = .invalidImage
        case .imageTooLarge: self = .imageTooLarge
        case .tooManyImages: self = .tooManyImages
        case .captionTooLong: self = .captionTooLong
        case .invalidStory: self = .invalidStory
        case .storyTooLarge: self = .storyTooLarge
        case .invalidLink: self = .invalidLink
        case .invalidNote: self = .invalidNote
        case .tooManyNotes: self = .tooManyNotes
        case .exportFailed: self = .exportFailed
        case .archiveChangeFailed: self = .archiveChangeFailed
        case .deleteInterpretationFailed: self = .deleteInterpretationFailed
        }
    }
}
