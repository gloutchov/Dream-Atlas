import DreamAtlasCore

enum StoryString {
    case edit, cancelEditing, bold, italic, underline, quote, fontSize, alignment, left, center, right, justified
    case superscript, subscriptText, link, address, notes, addNote, editNote, image, addImage, caption, moveImage
    case imagePlacement, imageBlock, imageLeft, imageRight
    case exportPDF, printPost, output, done

    func text(in language: InterfaceLanguage) -> String {
        let pair: (String, String)
        switch self {
        case .edit: pair = ("Modifica", "Edit")
        case .cancelEditing: pair = ("Annulla modifica", "Cancel Editing")
        case .bold: pair = ("Grassetto", "Bold")
        case .italic: pair = ("Corsivo", "Italic")
        case .underline: pair = ("Sottolineato", "Underline")
        case .quote: pair = ("Citazione", "Quote")
        case .fontSize: pair = ("Dimensione del testo", "Font Size")
        case .alignment: pair = ("Allineamento", "Alignment")
        case .left: pair = ("Sinistra", "Left")
        case .center: pair = ("Centro", "Center")
        case .right: pair = ("Destra", "Right")
        case .justified: pair = ("Giustificato", "Justified")
        case .superscript: pair = ("Apice", "Superscript")
        case .subscriptText: pair = ("Pedice", "Subscript")
        case .link: pair = ("Collegamento web", "Web Link")
        case .address: pair = ("Indirizzo web", "Web Address")
        case .notes: pair = ("Note a piè di pagina", "Footnotes")
        case .addNote: pair = ("Inserisci nota", "Insert Footnote")
        case .editNote: pair = ("Modifica nota", "Edit Footnote")
        case .image: pair = ("Immagine", "Image")
        case .addImage: pair = ("Inserisci immagine…", "Insert Image…")
        case .caption: pair = ("Modifica didascalia", "Edit Caption")
        case .moveImage: pair = ("Sposta al cursore", "Move to Cursor")
        case .imagePlacement: pair = ("Disposizione", "Layout")
        case .imageBlock: pair = ("Su una riga separata", "On a Separate Line")
        case .imageLeft: pair = ("Immagine a sinistra", "Image on the Left")
        case .imageRight: pair = ("Immagine a destra", "Image on the Right")
        case .exportPDF: pair = ("Esporta PDF…", "Export PDF…")
        case .printPost: pair = ("Stampa…", "Print…")
        case .output: pair = ("Esporta o stampa", "Export or Print")
        case .done: pair = ("Applica", "Apply")
        }
        return language == .italian ? pair.0 : pair.1
    }

    init(placement: StoryImagePlacement) {
        switch placement {
        case .block: self = .imageBlock
        case .left: self = .imageLeft
        case .right: self = .imageRight
        }
    }

    init(alignment: StoryAlignment) {
        switch alignment {
        case .left: self = .left
        case .center: self = .center
        case .right: self = .right
        case .justified: self = .justified
        }
    }
}
