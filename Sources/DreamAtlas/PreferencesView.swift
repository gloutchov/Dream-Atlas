import DreamAtlasCore
import DreamAtlasStorage
import SwiftUI

struct PreferencesView: View {
    @Binding var languagePreference: LanguagePreference
    @Binding var appearance: AppearancePreference
    let referencePhotos: ReferencePhotoLibrary?

    private var language: InterfaceLanguage { languagePreference.resolved() }

    var body: some View {
        TabView {
            general.tabItem { Label(BlogPagesString.general.text(in: language), systemImage: "gearshape") }
            PagesSettingsView(language: language)
                .tabItem { Label("GitHub", systemImage: "globe") }
            BlogSettingsView(language: language)
                .tabItem { Label(BlogString.blog.text(in: language), systemImage: "doc.richtext") }
            LocalAISettingsView(language: language)
                .tabItem { Label(LocalAIString.settings.text(language), systemImage: "cpu") }
            RemoteAISettingsView(language: language)
                .tabItem { Label(RemoteAIString.settings.text(language), systemImage: "cloud") }
            ReferencePhotoSettingsView(language: language, library: referencePhotos)
                .tabItem { Label(ReferencePhotoString.title.text(language), systemImage: "photo.on.rectangle") }
        }
        .frame(width: 560, height: 440)
    }

    private var general: some View {
        Form {
            Picker(InterfaceString.language.text(in: language), selection: $languagePreference) {
                Text(InterfaceString.system.text(in: language)).tag(LanguagePreference.system)
                Text(InterfaceString.italian.text(in: language)).tag(LanguagePreference.italian)
                Text(InterfaceString.english.text(in: language)).tag(LanguagePreference.english)
            }
            Picker(InterfaceString.appearance.text(in: language), selection: $appearance) {
                Text(InterfaceString.system.text(in: language)).tag(AppearancePreference.system)
                Text(InterfaceString.light.text(in: language)).tag(AppearancePreference.light)
                Text(InterfaceString.dark.text(in: language)).tag(AppearancePreference.dark)
            }
        }
        .formStyle(.grouped)
    }
}
