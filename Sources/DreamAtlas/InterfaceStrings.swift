import DreamAtlasCore

enum InterfaceString {
    case journal, language, appearance, system, light, dark, italian, english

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
        }
    }
}
