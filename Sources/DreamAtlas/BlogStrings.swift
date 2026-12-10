import DreamAtlasBlog
import DreamAtlasCore

enum BlogString: Equatable {
    case blog, siteTitle, defaultSiteTitle, savedDreams, noDreams, selectionHelp, selectAll, preview, home, export, choose, destination
    case close, previewPrompt, loadingPreview, previewFailed, previewRetry, generating, exporting, saved, reveal, loadFailed
    case invalidTitle, noPosts, tooManyPosts(Int), imageInputLimit, sizeLimit, invalidImage, exportFailed

    init(error: BlogError, limits: BlogLimits) {
        switch error {
        case .noPosts: self = .noPosts
        case .invalidTitle: self = .invalidTitle
        case .tooManyPosts: self = .tooManyPosts(limits.postCount)
        case .imageInputLimit: self = .imageInputLimit
        case .sizeLimit: self = .sizeLimit
        case .invalidImage: self = .invalidImage
        case .invalidPath, .exportFailed: self = .exportFailed
        }
    }

    func text(in language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.blog, _): "Blog"
        case (.siteTitle, .italian): "Titolo del sito"
        case (.siteTitle, .english): "Site title"
        case (.defaultSiteTitle, .italian): "Titolo del Blog"
        case (.defaultSiteTitle, .english): "Blog Title"
        case (.savedDreams, .italian): "Sogni salvati"
        case (.savedDreams, .english): "Saved dreams"
        case (.noDreams, .italian): "Salva un sogno per aggiungerlo al blog."
        case (.noDreams, .english): "Save a dream to add it to the blog."
        case (.selectionHelp, .italian): "Ogni racconto selezionato include tutte le sue immagini e didascalie."
        case (.selectionHelp, .english): "Each selected story includes all its images and captions."
        case (.selectAll, .italian): "Seleziona tutto"
        case (.selectAll, .english): "Select all"
        case (.preview, .italian): "Genera anteprima"
        case (.preview, .english): "Generate preview"
        case (.home, .italian): "Pagina iniziale"
        case (.home, .english): "Home page"
        case (.export, .italian): "Esporta sito…"
        case (.export, .english): "Export site…"
        case (.choose, .italian): "Esporta qui"
        case (.choose, .english): "Export here"
        case (.destination, .italian): "Scegli dove creare la cartella del sito"
        case (.destination, .english): "Choose where to create the site folder"
        case (.close, .italian): "Chiudi"
        case (.close, .english): "Close"
        case (.previewPrompt, .italian): "Genera un’anteprima per rivedere il sito prima di esportarlo."
        case (.previewPrompt, .english): "Generate a preview to review the site before exporting."
        case (.loadingPreview, .italian): "Caricamento dell’anteprima…"
        case (.loadingPreview, .english): "Loading preview…"
        case (.previewFailed, .italian): "Impossibile caricare l’anteprima."
        case (.previewFailed, .english): "The preview could not load."
        case (.previewRetry, .italian): "Premi Pagina iniziale per riprovare."
        case (.previewRetry, .english): "Click Home page to try again."
        case (.generating, .italian): "Creazione dell’anteprima…"
        case (.generating, .english): "Generating preview…"
        case (.exporting, .italian): "Esportazione del sito…"
        case (.exporting, .english): "Exporting site…"
        case (.saved, .italian): "Sito esportato"
        case (.saved, .english): "Site exported"
        case (.reveal, .italian): "Mostra nel Finder"
        case (.reveal, .english): "Show in Finder"
        case (.loadFailed, .italian): "Impossibile leggere un sogno selezionato. Riprova."
        case (.loadFailed, .english): "A selected dream could not be read. Try again."
        case (.invalidTitle, .italian): "Inserisci un titolo di massimo \(BlogRenderer.titleLimit) caratteri."
        case (.invalidTitle, .english): "Enter a title of up to \(BlogRenderer.titleLimit) characters."
        case (.noPosts, .italian): "Seleziona almeno un sogno salvato."
        case (.noPosts, .english): "Select at least one saved dream."
        case let (.tooManyPosts(limit), .italian): "Troppi racconti selezionati (massimo \(limit)). Deseleziona alcuni racconti."
        case let (.tooManyPosts(limit), .english): "Too many stories selected (maximum \(limit)). Deselect some stories."
        case (.imageInputLimit, .italian): "Le immagini dei racconti scelti superano il limite di dimensione. Deseleziona alcuni racconti."
        case (.imageInputLimit, .english): "Images in the selected stories exceed the size limit. Deselect some stories."
        case (.sizeLimit, .italian): "I file del sito superano il limite di dimensione. Deseleziona alcuni racconti."
        case (.sizeLimit, .english): "The site files exceed the size limit. Deselect some stories."
        case (.invalidImage, .italian): "Impossibile preparare un’immagine nei racconti selezionati. Controlla la selezione."
        case (.invalidImage, .english): "An image in the selected stories could not be prepared. Check your selection."
        case (.exportFailed, .italian): "Impossibile creare il sito nella cartella scelta."
        case (.exportFailed, .english): "The site could not be created in the selected folder."
        }
    }
}
