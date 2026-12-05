import AppKit

@MainActor
final class StoryTextView: NSTextView {
    override var readablePasteboardTypes: [NSPasteboard.PasteboardType] { [.string] }
    override var writablePasteboardTypes: [NSPasteboard.PasteboardType] { [.string] }

    override func readSelection(from pasteboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool {
        guard isEditable, type == .string, let text = pasteboard.string(forType: .string) else { return false }
        prepareToType()
        super.insertText(text.replacingOccurrences(of: "\u{fffc}", with: ""), replacementRange: selectedRange())
        return true
    }

    override func insertText(_ insertString: Any, replacementRange: NSRange) {
        let value = insertString as? String
        let selection = replacementRange.location == NSNotFound ? selectedRange() : replacementRange
        let string = self.string as NSString
        let composing = hasMarkedText()
        let isPair = selection.length == 0 && selection.location > 0 && selection.location <= string.length
            && ((value == "<" && string.character(at: selection.location - 1) == 60)
                || (value == ">" && string.character(at: selection.location - 1) == 62))
        prepareToType()
        if !composing, isPair {
            breakUndoCoalescing()
            let previous = NSRange(location: selection.location - 1, length: 1)
            super.insertText(value == "<" ? "«" : "»", replacementRange: previous)
            breakUndoCoalescing()
        } else {
            super.insertText(insertString, replacementRange: replacementRange)
        }
    }

    private func prepareToType() {
        var attributes = typingAttributes
        guard attributes.removeValue(forKey: .storyItem) != nil else { return }
        attributes.removeValue(forKey: .attachment)
        attributes.removeValue(forKey: .storyNumber)
        attributes.removeValue(forKey: .storyNoteID)
        typingAttributes = attributes
    }
}
