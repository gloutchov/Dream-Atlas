import DreamAtlasCore

enum JournalDatabaseString {
    case section, location, chooseFolder, createBackup, pending, cancelMove, showBackup
    case relocating, backingUp, backedUp, relocationFailed, chooseFailed, backupFailed, notLocal, ok

    func text(_ language: InterfaceLanguage) -> String {
        let pair: (String, String)
        switch self {
        case .section: pair = ("Database del diario", "Journal Database")
        case .location: pair = ("Posizione attuale", "Current Location")
        case .chooseFolder: pair = ("Cambia cartella…", "Change Folder…")
        case .createBackup: pair = ("Crea backup…", "Create Backup…")
        case .pending:
            pair = ("Al prossimo avvio il database verrà copiato nella nuova cartella. La copia originale resterà al suo posto.",
                    "The database will be copied to the new folder on the next launch. The original copy will stay in place.")
        case .cancelMove: pair = ("Annulla cambio", "Cancel Change")
        case .showBackup: pair = ("Mostra nel Finder", "Show in Finder")
        case .relocating: pair = ("Copio il database nella nuova cartella…", "Copying the database to the new folder…")
        case .backingUp: pair = ("Creazione del backup…", "Creating Backup…")
        case .backedUp: pair = ("Backup del database creato", "Database Backup Created")
        case .relocationFailed:
            pair = ("Non è stato possibile cambiare cartella. Il diario usa ancora il database attuale.",
                    "Couldn’t change folders. The journal is still using the current database.")
        case .chooseFailed:
            pair = ("Impossibile impostare la cartella. Scegli una cartella diversa e verifica i permessi.",
                    "Couldn’t set the folder. Choose a different folder and check its permissions.")
        case .backupFailed:
            pair = ("Impossibile creare il backup. Verifica che la cartella sia accessibile e che ci sia spazio libero.",
                    "Couldn’t create the backup. Check that the folder is accessible and has enough free space.")
        case .notLocal: pair = ("Scegli una cartella su un disco locale.", "Choose a folder on a local disk.")
        case .ok: pair = ("OK", "OK")
        }
        return language == .italian ? pair.0 : pair.1
    }
}
