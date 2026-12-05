import DreamAtlasCore

enum InterfaceString {
    case journal, language, appearance, system, light, dark, italian, english
    case newDream, search, noDreams, noResults, chooseDream, title, date, body, save, delete
    case changed, discard, cancel, discardTitle, deleteTitle, deleteMessage, retry, openingArchive
    case emptyTitle, titleTooLong, bodyTooLong, archiveUnavailable, archiveInUse, saveFailed, deleteFailed, entryChanged
    case openFailed, tags, tagName, addTag, removeTag, invalidTag, tooManyTagEdits
    case images, image, addImage, importingImage, caption, removeImage, removeImageTitle
    case imageUnreadable, invalidImage, imageTooLarge, tooManyImages, captionTooLong
    case map, correlationMap, close, openInJournal, returnToOrigin, sharedTags, relatedDreams
    case filterRelatedDreams, connectedThrough, centerOnDream, dreamHasNoTags, noSharedTags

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
        case (.search, .italian): "Cerca testo o #tag"
        case (.search, .english): "Find text or #tag"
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
        case (.openFailed, .italian): "Impossibile aprire questo sogno."
        case (.openFailed, .english): "Couldn’t open this dream."
        case (.tags, .italian): "Tag"
        case (.tags, .english): "Tags"
        case (.tagName, .italian): "Nome del tag"
        case (.tagName, .english): "Tag name"
        case (.addTag, .italian): "Aggiungi tag"
        case (.addTag, .english): "Add Tag"
        case (.removeTag, .italian): "Rimuovi tag"
        case (.removeTag, .english): "Remove Tag"
        case (.invalidTag, .italian): "Usa fino a 48 caratteri tra lettere, numeri e trattini bassi."
        case (.invalidTag, .english): "Use up to 48 characters made of letters, numbers, and underscores."
        case (.tooManyTagEdits, .italian): "Hai raggiunto il limite di modifiche ai tag."
        case (.tooManyTagEdits, .english): "You’ve reached the limit for tag edits."
        case (.images, .italian): "Immagini"
        case (.images, .english): "Images"
        case (.image, .italian): "Immagine"
        case (.image, .english): "Image"
        case (.addImage, .italian): "Aggiungi immagine"
        case (.addImage, .english): "Add Image"
        case (.importingImage, .italian): "Importazione immagine…"
        case (.importingImage, .english): "Importing image…"
        case (.caption, .italian): "Didascalia"
        case (.caption, .english): "Caption"
        case (.removeImage, .italian): "Rimuovi immagine"
        case (.removeImage, .english): "Remove Image"
        case (.removeImageTitle, .italian): "Rimuovere l’immagine da questo sogno?"
        case (.removeImageTitle, .english): "Remove the image from this dream?"
        case (.imageUnreadable, .italian): "Impossibile leggere il file selezionato."
        case (.imageUnreadable, .english): "Couldn’t read the selected file."
        case (.invalidImage, .italian): "Immagine non valida. Scegli un file JPEG o PNG statico."
        case (.invalidImage, .english): "Invalid image. Choose a static JPEG or PNG file."
        case (.imageTooLarge, .italian): "L’immagine supera il limite. Scegli un file più piccolo."
        case (.imageTooLarge, .english): "The image exceeds the limit. Choose a smaller file."
        case (.tooManyImages, .italian): "Hai raggiunto il limite di immagini per questo sogno."
        case (.tooManyImages, .english): "You’ve reached the image limit for this dream."
        case (.captionTooLong, .italian): "Accorcia la didascalia e riprova."
        case (.captionTooLong, .english): "Shorten the caption and try again."
        case (.map, .italian): "Mappa"
        case (.map, .english): "Map"
        case (.correlationMap, .italian): "Mappa delle correlazioni"
        case (.correlationMap, .english): "Correlation Map"
        case (.close, .italian): "Chiudi"
        case (.close, .english): "Close"
        case (.openInJournal, .italian): "Apri nel diario"
        case (.openInJournal, .english): "Open in Journal"
        case (.returnToOrigin, .italian): "Torna al sogno iniziale"
        case (.returnToOrigin, .english): "Return to Starting Dream"
        case (.sharedTags, .italian): "Tag condivisi"
        case (.sharedTags, .english): "Shared Tags"
        case (.relatedDreams, .italian): "Sogni collegati"
        case (.relatedDreams, .english): "Related Dreams"
        case (.filterRelatedDreams, .italian): "Filtra i sogni collegati"
        case (.filterRelatedDreams, .english): "Filter Related Dreams"
        case (.connectedThrough, .italian): "collegato tramite"
        case (.connectedThrough, .english): "connected through"
        case (.centerOnDream, .italian): "Centra la mappa su questo sogno."
        case (.centerOnDream, .english): "Center the map on this dream."
        case (.dreamHasNoTags, .italian): "Questo sogno non ha tag"
        case (.dreamHasNoTags, .english): "This Dream Has No Tags"
        case (.noSharedTags, .italian): "Nessun sogno con tag in comune"
        case (.noSharedTags, .english): "No Dreams Share These Tags"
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
        case .openFailed: self = .openFailed
        case .invalidTag: self = .invalidTag
        case .tooManyTagEdits: self = .tooManyTagEdits
        case .imageUnreadable: self = .imageUnreadable
        case .invalidImage: self = .invalidImage
        case .imageTooLarge: self = .imageTooLarge
        case .tooManyImages: self = .tooManyImages
        case .captionTooLong: self = .captionTooLong
        }
    }
}
