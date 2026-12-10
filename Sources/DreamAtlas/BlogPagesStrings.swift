import DreamAtlasCore
import DreamAtlasPages
import Foundation

enum BlogPagesString {
    case start, heading, summary(Int, Int, Int), exposure, tokenHeading, token, savedToken
    case createToken, tokenHelp, removeToken, confirmRemoval, close, cancel, stop, confirm
    case general, configure, destinationHeading, owner, repository, repositoryID, findID, importGit, importFailed
    case saveSettings, settingsSaved
    case checking, uploading(Int, Int, Int), committing(Int), uploaded(Int), checkingBuild, checkBuild, waiting, built, failed, openSite
    case issue(PagesError)

    func text(in language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.start, .italian): "Pubblica su GitHub…"
        case (.start, .english): "Publish on GitHub…"
        case (.heading, .italian): "Pubblica su GitHub Pages"
        case (.heading, .english): "Publish on GitHub Pages"
        case let (.summary(posts, files, bytes), .italian): "Racconti: \(posts) · File del sito: \(files) · Dimensione: \(megabytes(bytes, in: language))"
        case let (.summary(posts, files, bytes), .english): "Stories: \(posts) · Site files: \(files) · Size: \(megabytes(bytes, in: language))"
        case (.exposure, .italian):
            "Questa edizione sarà pubblica. La pubblicazione sostituisce il sito precedente. Le edizioni precedenti possono restare nella cronologia Git."
        case (.exposure, .english):
            "This edition will be public. Publishing replaces the previous site. Previous editions may remain in Git history."
        case (.general, .italian): "Generali"
        case (.general, .english): "General"
        case (.configure, .italian): "Configura GitHub Pages"
        case (.configure, .english): "Set up GitHub Pages"
        case (.destinationHeading, .italian): "Repository del blog"
        case (.destinationHeading, .english): "Blog repository"
        case (.owner, .italian): "Proprietario GitHub"
        case (.owner, .english): "GitHub owner"
        case (.repository, .italian): "Nome del repository"
        case (.repository, .english): "Repository name"
        case (.repositoryID, .italian): "ID numerico del repository"
        case (.repositoryID, .english): "Numeric repository ID"
        case (.findID, .italian): "Trova l’ID del repository su GitHub"
        case (.findID, .english): "Find the repository ID on GitHub"
        case (.importGit, .italian): "Importa da un clone Git…"
        case (.importGit, .english): "Import from a Git clone…"
        case (.importFailed, .italian): "Nessun origin GitHub valido. Inserisci il repository a mano."
        case (.importFailed, .english): "No valid GitHub origin. Enter the repository manually."
        case (.saveSettings, .italian): "Salva impostazioni GitHub"
        case (.saveSettings, .english): "Save GitHub settings"
        case (.settingsSaved, .italian): "Impostazioni salvate"
        case (.settingsSaved, .english): "Settings saved"
        case (.tokenHeading, .italian): "Accesso a GitHub"
        case (.tokenHeading, .english): "GitHub access"
        case (.token, .italian): "Token GitHub con accesso granulare"
        case (.token, .english): "Fine-grained GitHub token"
        case (.savedToken, .italian): "Token salvato nel Portachiavi"
        case (.savedToken, .english): "Token saved in Keychain"
        case (.createToken, .italian): "Crea un token su GitHub"
        case (.createToken, .english): "Create a token on GitHub"
        case (.tokenHelp, .italian): "Limita il token al repository del blog. Imposta Contents su Read and write e Pages su Read-only."
        case (.tokenHelp, .english): "Limit the token to the blog repository. Set Contents to Read and write and Pages to Read-only."
        case (.removeToken, .italian): "Rimuovi token"
        case (.removeToken, .english): "Remove token"
        case (.confirmRemoval, .italian): "Rimuovere il token dal Portachiavi?"
        case (.confirmRemoval, .english): "Remove the token from Keychain?"
        case (.close, .italian): "Chiudi"
        case (.close, .english): "Close"
        case (.cancel, .italian): "Annulla"
        case (.cancel, .english): "Cancel"
        case (.stop, .italian): "Interrompi"
        case (.stop, .english): "Stop"
        case (.confirm, .italian): "Pubblica edizione pubblica"
        case (.confirm, .english): "Publish public edition"
        case (.checking, .italian): "Verifica del repository…"
        case (.checking, .english): "Checking the repository…"
        case let (.uploading(done, total, bytes), .italian): "File elaborati: \(done) di \(total) · \(sent(bytes, in: language))"
        case let (.uploading(done, total, bytes), .english): "Files processed: \(done) of \(total) · \(sent(bytes, in: language))"
        case let (.committing(bytes), .italian): "Aggiornamento dell’edizione… \(sent(bytes, in: language))"
        case let (.committing(bytes), .english): "Updating the edition… \(sent(bytes, in: language))"
        case let (.uploaded(bytes), _): sent(bytes, in: language)
        case (.checkingBuild, .italian): "Verifica dello stato su GitHub Pages…"
        case (.checkingBuild, .english): "Checking GitHub Pages status…"
        case (.checkBuild, .italian): "Aggiorna stato"
        case (.checkBuild, .english): "Refresh status"
        case (.waiting, .italian): "Edizione inviata. GitHub Pages sta elaborando il sito."
        case (.waiting, .english): "Edition submitted. GitHub Pages is preparing the site."
        case (.built, .italian): "Edizione pubblicata"
        case (.built, .english): "Edition published"
        case (.failed, .italian): "GitHub Pages ha segnalato un errore nella pubblicazione."
        case (.failed, .english): "GitHub Pages reported a publishing error."
        case (.openSite, .italian): "Apri il blog"
        case (.openSite, .english): "Open blog"
        case (.issue(.credential), .italian): "Controlla il token e i permessi Contents e Pages."
        case (.issue(.credential), .english): "Check the token and its Contents and Pages permissions."
        case (.issue(.keychain), .italian): "Impossibile accedere al token nel Portachiavi."
        case (.issue(.keychain), .english): "Could not access the token in Keychain."
        case (.issue(.destination), .italian): "Il repository di destinazione non corrisponde alla configurazione del blog."
        case (.issue(.destination), .english): "The destination repository does not match the blog configuration."
        case (.issue(.setup), .italian): "Configura GitHub Pages su main, cartella /docs, con un indirizzo HTTPS valido."
        case (.issue(.setup), .english): "Set up GitHub Pages on main in /docs with a valid HTTPS address."
        case (.issue(.customDomain), .italian): "Il file /docs/CNAME deve corrispondere al dominio configurato in GitHub Pages."
        case (.issue(.customDomain), .english): "The /docs/CNAME file must match the domain configured in GitHub Pages."
        case (.issue(.protectedFolder), .italian): "La cartella /docs contiene file estranei al blog o manca il file .nojekyll."
        case (.issue(.protectedFolder), .english): "The /docs folder contains files outside the blog or is missing .nojekyll."
        case (.issue(.conflict), .italian): "Il repository è cambiato durante l’operazione. Controlla l’edizione pubblicata prima di riprovare."
        case (.issue(.conflict), .english): "The repository changed during the operation. Check the published edition before trying again."
        case (.issue(.rateLimit), .italian): "GitHub ha limitato le richieste. Attendi prima di riprovare."
        case (.issue(.rateLimit), .english): "GitHub rate-limited the requests. Wait before trying again."
        case (.issue(.network), .italian): "Comunicazione con GitHub interrotta. Verifica lo stato del blog prima di riprovare."
        case (.issue(.network), .english): "Communication with GitHub was interrupted. Check the blog status before trying again."
        case (.issue(.invalidResponse), .italian): "GitHub ha restituito una risposta inattesa."
        case (.issue(.invalidResponse), .english): "GitHub returned an unexpected response."
        case (.issue(.editionTooLarge(.site)), .italian): "L’edizione supera il limite di 1 GB di GitHub Pages. Puoi esportarla in locale."
        case (.issue(.editionTooLarge(.site)), .english): "The edition exceeds the 1 GB GitHub Pages limit. You can export it locally."
        case (.issue(.editionTooLarge(.file)), .italian): "Un file supera il limite di 100 MiB di GitHub. Puoi esportare il sito in locale."
        case (.issue(.editionTooLarge(.file)), .english): "A file exceeds the 100 MiB GitHub limit. You can export the site locally."
        case (.issue(.editionTooLarge(.tree)), .italian): "L’elenco dei file è troppo grande per GitHub. Puoi esportare il sito in locale."
        case (.issue(.editionTooLarge(.tree)), .english): "The file list is too large for GitHub. You can export the site locally."
        case (.issue(.editionUnavailable), .italian): "Impossibile leggere i file dell’edizione. Genera una nuova anteprima."
        case (.issue(.editionUnavailable), .english): "The edition files could not be read. Generate a fresh preview."
        }
    }

    private func sent(_ bytes: Int, in language: InterfaceLanguage) -> String {
        let size = megabytes(bytes, in: language)
        return language == .italian ? "Inviati: \(size)" : "Uploaded: \(size)"
    }

    private func megabytes(_ bytes: Int, in language: InterfaceLanguage) -> String {
        let small = (1..<10_000).contains(bytes)
        let value = (small ? 0.01 : Double(bytes) / 1_000_000)
            .formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: language.rawValue)))
        return "\(small ? "<" : "")\(value) MB"
    }
}
