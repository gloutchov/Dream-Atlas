import DreamAtlasCore
import SwiftUI

struct JournalActions {
    let newDream: @MainActor () -> Void
    let save: @MainActor () -> Void
    let canSave: Bool
    let printPost: @MainActor () -> Void
    let canPrint: Bool
}

private struct JournalActionsKey: FocusedValueKey {
    typealias Value = JournalActions
}

extension FocusedValues {
    var journalActions: JournalActions? {
        get { self[JournalActionsKey.self] }
        set { self[JournalActionsKey.self] = newValue }
    }
}

struct JournalCommands: Commands {
    let language: InterfaceLanguage
    @FocusedValue(\.journalActions) private var actions

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(InterfaceString.newDream.text(in: language)) { actions?.newDream() }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(actions == nil)
        }
        CommandGroup(replacing: .saveItem) {
            Button(InterfaceString.save.text(in: language)) { actions?.save() }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(actions?.canSave != true)
        }
        CommandGroup(replacing: .printItem) {
            Button(StoryString.printPost.text(in: language)) { actions?.printPost() }
                .keyboardShortcut("p", modifiers: .command)
                .disabled(actions?.canPrint != true)
        }
    }
}
