import DreamAtlasCore
import DreamAtlasStorage
import SwiftUI

struct PreferencesView: View {
    @Binding var languagePreference: LanguagePreference
    @Binding var appearance: AppearancePreference
    let referencePhotos: ReferencePhotoLibrary?
    @Environment(AutomaticTagPreferences.self) private var automaticTags
    @Environment(LocalAIPreferences.self) private var localAI
    @Environment(RemoteAIPreferences.self) private var remoteAI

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
        @Bindable var automaticTags = automaticTags
        return Form {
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
            JournalDatabaseSettingsSection(language: language)
            Section(AutomaticTagString.section.text(language)) {
                Toggle(AutomaticTagString.enabled.text(language), isOn: $automaticTags.enabled)
                Picker(AutomaticTagString.model.text(language), selection: $automaticTags.route) {
                    Text(LocalAIString.settings.text(language)).tag(AssistantRoute.local)
                    Text(RemoteAIString.settings.text(language)).tag(AssistantRoute.remote)
                }
                .disabled(!automaticTags.enabled)
                if automaticTags.enabled,
                   JournalAssistantConnection.selected(automaticTags.route, local: localAI, remote: remoteAI) == nil {
                    Text(automaticTags.route == .remote && !remoteAI.cloudConsent.allowed
                         ? RemoteAIString.cloudPermissionRequired.text(language)
                         : JournalAssistantString.configure.text(language))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }
}
