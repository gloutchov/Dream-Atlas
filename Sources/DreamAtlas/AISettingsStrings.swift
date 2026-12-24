import DreamAtlasCore
import Foundation

enum AISettingsString {
    case textLimit, advanced, temperature, outputTokens, timeout, context, automatic, serverContext
    case save, reset, invalid, range(Int, Int), overLimit(Int, Int, remote: Bool)

    func text(_ language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.textLimit, .italian): "Limite testo AI (byte UTF-8)"
        case (.textLimit, .english): "AI text limit (UTF-8 bytes)"
        case (.advanced, .italian): "Avanzate"
        case (.advanced, .english): "Advanced"
        case (.temperature, .italian): "Temperatura (0–1)"
        case (.temperature, .english): "Temperature (0–1)"
        case (.outputTokens, .italian): "Token massimi di risposta"
        case (.outputTokens, .english): "Maximum response tokens"
        case (.timeout, .italian): "Timeout (secondi)"
        case (.timeout, .english): "Timeout (seconds)"
        case (.context, .italian): "Finestra di contesto (token)"
        case (.context, .english): "Context window (tokens)"
        case (.automatic, .italian): "Automatico"
        case (.automatic, .english): "Automatic"
        case (.serverContext, .italian): "Imposta la finestra di contesto nel server locale, nelle opzioni del modello."
        case (.serverContext, .english): "Set the context window in the model options on the local server."
        case (.save, .italian): "Salva"
        case (.save, .english): "Save"
        case (.reset, .italian): "Ripristina predefiniti"
        case (.reset, .english): "Restore Defaults"
        case (.invalid, .italian): "Inserisci valori negli intervalli indicati."
        case (.invalid, .english): "Enter values within the indicated ranges."
        case let (.range(lower, upper), _): "\(number(lower, language))–\(number(upper, language))"
        case let (.overLimit(bytes, limit, remote), .italian):
            "Il testo usa \(number(bytes, language)) byte UTF-8. Il limite è \(number(limit, language)) byte. Puoi cambiarlo in Impostazioni → \(remote ? "AI remota" : "AI locale")."
        case let (.overLimit(bytes, limit, remote), .english):
            "The text uses \(number(bytes, language)) UTF-8 bytes. The limit is \(number(limit, language)) bytes. You can change it in Settings → \(remote ? "Remote AI" : "Local AI")."
        }
    }

    private func number(_ value: Int, _ language: InterfaceLanguage) -> String {
        value.formatted(.number.locale(Locale(identifier: language.rawValue)))
    }
}
