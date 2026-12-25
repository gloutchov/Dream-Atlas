import DreamAtlasCore
import DreamAtlasStorage

enum ReferencePhotoString {
    case title, add, edit, replace, save, cancel, remove, confirmRemoval, removalDetail
    case name, comment, choose, usePhoto, added, empty, emptyPicker, damaged, importPhoto
    case issue(ReferencePhotoLibraryError)

    func text(_ language: InterfaceLanguage) -> String {
        let pair: (String, String)
        switch self {
        case .title: pair = ("Foto di riferimento", "Reference Photos")
        case .add: pair = ("Aggiungi foto…", "Add Photo…")
        case .edit: pair = ("Modifica foto…", "Edit Photo…")
        case .replace: pair = ("Sostituisci foto…", "Replace Photo…")
        case .save: pair = ("Salva", "Save")
        case .cancel: pair = ("Annulla", "Cancel")
        case .remove: pair = ("Rimuovi", "Remove")
        case .confirmRemoval: pair = ("Rimuovere questa foto dall’archivio?", "Remove this photo from the library?")
        case .removalDetail: pair = ("Le illustrazioni già salvate nei racconti restano nel diario.",
                                     "Illustrations already saved to stories stay in the journal.")
        case .name: pair = ("Nome", "Name")
        case .comment: pair = ("Commento (facoltativo)", "Comment (optional)")
        case .choose: pair = ("Scegli dall’archivio", "Choose from Library")
        case .usePhoto: pair = ("Allega", "Attach")
        case .added: pair = ("Allegata", "Attached")
        case .empty: pair = ("Nessuna foto nell’archivio", "No photos in the library")
        case .emptyPicker: pair = ("Aggiungi foto riutilizzabili in Impostazioni → Foto di riferimento.",
                                   "Add reusable photos under Settings → Reference Photos.")
        case .damaged: pair = ("Foto illeggibile", "Unreadable photo")
        case .importPhoto: pair = ("Scegli foto…", "Choose Photo…")
        case .issue(.unavailable): pair = ("Impossibile accedere all’archivio delle foto.",
                                           "The reference photo library could not be accessed.")
        case .issue(.damaged): pair = ("Impossibile leggere questa foto.", "This photo could not be read.")
        case .issue(.changed): pair = ("Una foto d’archivio è cambiata o è stata rimossa. Controlla di nuovo la selezione.",
                                       "A library photo has changed or been removed. Review your selection again.")
        case .issue(.name): pair = ("Inserisci un nome valido per la foto.", "Enter a valid name for the photo.")
        case .issue(.comment): pair = ("Il commento è troppo lungo.", "The comment is too long.")
        case .issue(.capacity): pair = ("L’archivio ha raggiunto il limite. Rimuovi una foto o scegline una più piccola.",
                                        "The library has reached its limit. Remove a photo or choose a smaller one.")
        }
        return language == .italian ? pair.0 : pair.1
    }
}
