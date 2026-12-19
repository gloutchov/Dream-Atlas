import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages

enum BlogString: Equatable {
    case blog, siteTitle, defaultSiteTitle, siteURL, savedDreams, noDreams, selectionHelp, selectAll, preview, home, export, choose, destination
    case close, stop, previewPrompt, loadingPreview, previewFailed, previewRetry, generating(Int, Int), exporting, saved, reveal, loadFailed
    case archive, archiveCount(Int)
    case refreshHistory, historyFailed, historyWaiting
    case invalidTitle, invalidSiteURL, noPosts, insufficientSpace, workspaceFailed, invalidImage, exportFailed, pagesLimit(PagesSizeLimit)

    init(error: BlogError) {
        switch error {
        case .noPosts: self = .noPosts
        case .invalidTitle: self = .invalidTitle
        case .invalidSiteURL: self = .invalidSiteURL
        case .insufficientSpace: self = .insufficientSpace
        case .workspaceFailed: self = .workspaceFailed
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
        case (.siteURL, .italian): "Indirizzo del sito principale"
        case (.siteURL, .english): "Main website URL"
        case (.savedDreams, .italian): "Sogni salvati"
        case (.savedDreams, .english): "Saved dreams"
        case (.noDreams, .italian): "Salva un sogno per aggiungerlo al blog."
        case (.noDreams, .english): "Save a dream to add it to the blog."
        case (.selectionHelp, .italian): "Seleziona per anno del sogno o per racconto. Le immagini e le didascalie seguono il racconto."
        case (.selectionHelp, .english): "Select by dream year or by story. Images and captions follow their story."
        case (.selectAll, .italian): "Seleziona tutto"
        case (.selectAll, .english): "Select all"
        case (.archive, .italian): "Includi «Cosa ti sei perso…»"
        case (.archive, .english): "Include “What you missed…”"
        case let (.archiveCount(count), .italian): "Titoli nell’archivio pubblico: \(count)"
        case let (.archiveCount(count), .english): "Titles in the public archive: \(count)"
        case (.refreshHistory, .italian): "Verifica pubblicazioni in attesa"
        case (.refreshHistory, .english): "Check pending publications"
        case (.historyFailed, .italian): "Impossibile aggiornare lo storico delle pubblicazioni."
        case (.historyFailed, .english): "The publication history could not be updated."
        case (.historyWaiting, .italian): "Alcune pubblicazioni sono ancora in attesa di conferma da GitHub Pages."
        case (.historyWaiting, .english): "Some editions are still awaiting confirmation from GitHub Pages."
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
        case (.stop, .italian): "Interrompi"
        case (.stop, .english): "Stop"
        case (.previewPrompt, .italian): "Genera un’anteprima per rivedere il sito prima di esportarlo."
        case (.previewPrompt, .english): "Generate a preview to review the site before exporting."
        case (.loadingPreview, .italian): "Caricamento dell’anteprima…"
        case (.loadingPreview, .english): "Loading preview…"
        case (.previewFailed, .italian): "Impossibile caricare l’anteprima."
        case (.previewFailed, .english): "The preview could not load."
        case (.previewRetry, .italian): "Premi Pagina iniziale per riprovare."
        case (.previewRetry, .english): "Click Home page to try again."
        case let (.generating(done, total), .italian): "Creazione anteprima: \(done) di \(total)"
        case let (.generating(done, total), .english): "Generating preview: \(done) of \(total)"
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
        case (.invalidSiteURL, .italian): "Correggi l’indirizzo HTTPS in Impostazioni → Blog."
        case (.invalidSiteURL, .english): "Correct the HTTPS address in Settings → Blog."
        case (.noPosts, .italian): "Seleziona almeno un sogno salvato."
        case (.noPosts, .english): "Select at least one saved dream."
        case (.insufficientSpace, .italian): "Spazio su disco insufficiente. Libera spazio o riduci la selezione."
        case (.insufficientSpace, .english): "Not enough disk space. Free up space or select fewer stories."
        case (.workspaceFailed, .italian): "Impossibile preparare i file temporanei del blog."
        case (.workspaceFailed, .english): "The temporary blog files could not be prepared."
        case (.invalidImage, .italian): "Impossibile preparare un’immagine nei racconti selezionati. Controlla la selezione."
        case (.invalidImage, .english): "An image in the selected stories could not be prepared. Check your selection."
        case (.exportFailed, .italian): "Impossibile creare il sito nella cartella scelta."
        case (.exportFailed, .english): "The site could not be created in the selected folder."
        case let (.pagesLimit(limit), _): BlogPagesString.issue(.editionTooLarge(limit)).text(in: language)
        }
    }
}
