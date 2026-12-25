import AppKit
import DreamAtlasCore

package struct StorySelection: Equatable {
    package var style = StoryStyle()
    package var paragraph = StoryStyle()
    package var hasText = false
    package var canProofread = false
    package var range = NSRange(location: 0, length: 0)

    package init() {}
}

package struct StoryTextExcerpt: Identifiable {
    package let id = UUID()
    package let story: StoryDocument
    fileprivate let range: NSRange
    fileprivate let revision: UUID
}

@MainActor
package final class StoryTextController: NSObject, NSTextViewDelegate {
    private let limits: StoryLimits
    private weak var view: StoryTextView?
    private var storage: NSTextStorage?
    private var renumbering = false
    private var revision = UUID()
    package var changed: ((StoryDocument, [DreamImage]) -> Void)?
    package var selectionChanged: ((StorySelection) -> Void)?

    package init(limits: StoryLimits) {
        self.limits = limits
    }

    package func makeView(draft: DreamDraft, editable: Bool, label: String) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        let storage = NSTextStorage()
        self.storage = storage
        revision = UUID()
        let layout = NSLayoutManager()
        let container = StoryTextContainer(size: NSSize(width: scroll.contentView.bounds.width,
                                                         height: .greatestFiniteMagnitude))
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        let text = StoryTextView(frame: scroll.contentView.bounds, textContainer: container)
        text.isRichText = true
        text.importsGraphics = false
        text.allowsUndo = editable
        text.isEditable = editable
        text.isSelectable = true
        text.drawsBackground = false
        text.isAutomaticLinkDetectionEnabled = false
        text.isAutomaticQuoteSubstitutionEnabled = false
        text.smartInsertDeleteEnabled = false
        text.usesFindBar = false
        text.textContainerInset = NSSize(width: limits.textInset, height: limits.textInset)
        text.isVerticallyResizable = true
        text.isHorizontallyResizable = false
        text.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        text.autoresizingMask = [.width]
        text.textContainer?.widthTracksTextView = true
        text.textContainer?.lineFragmentPadding = 0
        text.setAccessibilityLabel(label)
        text.textStorage?.setAttributedString(StoryPresentation.render(draft, limits: limits))
        text.typingAttributes = StoryPresentation.attributes(StoryStyle(), limits: limits)
        text.setSelectedRange(NSRange(location: 0, length: 0))
        text.delegate = self
        scroll.documentView = text
        view = text
        text.refreshImageLayout()
        return scroll
    }

    package func setEditable(_ editable: Bool, label: String) {
        view?.isEditable = editable
        view?.setAccessibilityLabel(label)
    }

    package var selection: StorySelection {
        guard let view, let storage = view.textStorage else { return StorySelection() }
        let range = view.selectedRange()
        var result = StorySelection()
        result.range = range
        result.style = range.length > 0 && range.location < storage.length
            ? StoryPresentation.style(from: storage.attributes(at: range.location, effectiveRange: nil))
            : StoryPresentation.style(from: view.typingAttributes)
        let paragraph = (storage.string as NSString).paragraphRange(for: range)
        result.paragraph = paragraph.location < storage.length
            ? StoryPresentation.style(from: storage.attributes(at: paragraph.location, effectiveRange: nil))
            : result.style
        result.hasText = range.length > 0 && containsText(in: range, storage: storage)
        result.canProofread = result.hasText && proofreadable(range, view: view, storage: storage)
        return result
    }

    package func selectedExcerpt() -> StoryTextExcerpt? {
        guard let view, let storage = view.textStorage else { return nil }
        let range = view.selectedRange()
        guard proofreadable(range, view: view, storage: storage) else { return nil }
        let story = StoryPresentation.read(storage.attributedSubstring(from: range)).story
        return StoryTextExcerpt(story: story, range: range, revision: revision)
    }

    package func applyProofreading(_ story: StoryDocument, to excerpt: StoryTextExcerpt, bodyLimit: Int) throws {
        guard excerpt.revision == revision, let view, view.isEditable, let storage = view.textStorage,
              let range = bounded(excerpt.range, in: storage) else { throw JournalError.entryChanged }
        guard story.runs.count == excerpt.story.runs.count,
              zip(story.runs, excerpt.story.runs).allSatisfy({ runs in
                  guard case let .text(revised, style) = runs.0, case let .text(original, originalStyle) = runs.1 else {
                      return false
                  }
                  return style == originalStyle && !revised.contains("\u{fffc}") && !revised.contains("\0")
                      && revised.filter(\.isNewline) == original.filter(\.isNewline)
              }) else { throw JournalError.invalidStory }

        let replacement = StoryPresentation.render(DreamDraft(richStory: story), limits: limits)
        let updated = NSMutableAttributedString(attributedString: storage)
        updated.replaceCharacters(in: range, with: replacement)
        let revised = StoryPresentation.read(updated)
        guard revised.story.plainText.utf8.count <= bodyLimit else { throw JournalError.bodyTooLong }
        try revised.story.validate(images: revised.images, limits: limits)
        _ = try revised.story.encoded(limits: limits)
        guard replace(range, with: replacement, caret: range.location + replacement.length) else {
            throw JournalError.invalidStory
        }
    }

    private func proofreadable(_ range: NSRange, view: NSTextView, storage: NSAttributedString) -> Bool {
        guard view.isEditable, !view.hasMarkedText(), view.selectedRanges.count == 1,
              range.length > 0, let range = bounded(range, in: storage) else { return false }
        let source = storage.string as NSString
        guard source.rangeOfComposedCharacterSequences(for: range) == range else { return false }
        let text = source.substring(with: range)
        return !text.contains("\u{fffc}") && text.contains(where: { !$0.isWhitespace })
    }

    package func formatSelection(_ change: (inout StoryStyle) -> Void) {
        guard let view else { return }
        changeStyle(in: view.selectedRange(), change)
    }

    package func formatParagraphs(_ change: (inout StoryStyle) -> Void) {
        guard let view else { return }
        let range = (view.string as NSString).paragraphRange(for: view.selectedRange())
        changeStyle(in: range, change)
    }

    package func setLink(_ input: String, in range: NSRange) throws {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let url = StoryWebLink.url(text)
        guard text.isEmpty || url != nil else { throw JournalError.invalidLink }
        guard let view, let storage = view.textStorage, let range = bounded(range, in: storage),
              range.length > 0, containsText(in: range, storage: storage) else { return }
        changeStyle(in: range) { $0.link = url?.absoluteString }
    }

    @discardableResult
    package func insertImage(_ image: DreamImage, at location: Int) -> Bool {
        guard let view, let storage = view.textStorage else { return false }
        let offset = min(max(0, location), storage.length)
        let imageRun = imageInsertion(image, at: offset, in: storage)
        return replace(NSRange(location: offset, length: 0), with: imageRun, caret: offset + imageRun.length)
    }

    package func setPlacement(_ placement: StoryImagePlacement, of image: DreamImage) {
        guard let storage = view?.textStorage, let anchor = imageAnchor(image.id, in: storage),
              placement != anchor.placement else { return }
        replace(anchor.range, with: StoryPresentation.imageRun(image, placement: placement, limits: limits),
                caret: NSMaxRange(anchor.range))
    }

    package func moveImage(_ image: DreamImage, to location: Int) {
        guard let storage = view?.textStorage, let anchor = imageAnchor(image.id, in: storage) else { return }
        let old = anchor.range
        guard !NSLocationInRange(location, old), NSMaxRange(old) != location else { return }
        let relocated = NSMutableAttributedString(attributedString: storage)
        let offset = min(max(0, location - (location > old.location ? old.length : 0)), storage.length - old.length)
        relocated.deleteCharacters(in: old)
        let run = imageInsertion(image, at: offset, in: relocated, placement: anchor.placement)
        relocated.insert(run, at: offset)
        replace(NSRange(location: 0, length: storage.length), with: relocated, caret: offset + run.length)
    }

    package func updateImage(_ image: DreamImage) {
        guard let storage = view?.textStorage, let anchor = imageAnchor(image.id, in: storage) else { return }
        replace(anchor.range, with: StoryPresentation.imageRun(image, placement: anchor.placement, limits: limits),
                caret: NSMaxRange(anchor.range))
    }

    private func imageAnchor(_ id: UUID, in storage: NSAttributedString)
        -> (range: NSRange, placement: StoryImagePlacement)? {
        var placement = StoryImagePlacement.block
        guard let anchor = range(in: storage, matching: { item in
            guard case let .image(image, value) = item, image.id == id else { return false }
            placement = value
            return true
        }) else { return nil }
        return (anchor, placement)
    }

    package func setNote(_ note: StoryNote, at location: Int) {
        guard let view, let storage = view.textStorage else { return }
        let old = range(in: storage, matching: { if case let .note(item) = $0 { item.id == note.id } else { false } })
        let target = old ?? NSRange(location: min(max(0, location), storage.length), length: 0)
        replace(target, with: StoryPresentation.noteRun(note, number: 1, limits: limits), caret: target.location + 1)
    }

    package func textDidChange(_ notification: Notification) {
        guard !renumbering, let storage = view?.textStorage else { return }
        revision = UUID()
        renumberNotes(in: storage)
        view?.refreshImageLayout()
        let result = StoryPresentation.read(storage)
        changed?(result.story, result.images)
        publishSelection()
    }

    package func textViewDidChangeSelection(_ notification: Notification) {
        view?.needsDisplay = true
        if let view, view.typingAttributes[.storyItem] != nil {
            var style = StoryPresentation.style(from: view.typingAttributes)
            style.link = nil
            view.typingAttributes = StoryPresentation.attributes(style, limits: limits)
        }
        publishSelection()
    }

    package func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        if !textView.isEditable,
           let text = (link as? URL)?.absoluteString ?? link as? String,
           let url = StoryWebLink.url(text) {
            NSWorkspace.shared.open(url)
        }
        return true
    }

    private func publishSelection() { selectionChanged?(selection) }

    private func changeStyle(in range: NSRange, _ change: (inout StoryStyle) -> Void) {
        guard let view, view.isEditable, let storage = view.textStorage,
              let range = bounded(range, in: storage) else { return }
        if range.length > 0 {
            guard view.shouldChangeText(in: range, replacementString: nil) else { return }
            storage.beginEditing()
            storage.enumerateAttributes(in: range) { attributes, subrange, _ in
                var style = StoryPresentation.style(from: attributes)
                change(&style)
                var replacement = StoryPresentation.attributes(style, limits: limits)
                if let item = attributes[.storyItem] {
                    for key in [NSAttributedString.Key.storyItem, .attachment, .storyNumber] {
                        replacement[key] = attributes[key]
                    }
                    replacement[.storyItem] = item
                    replacement.removeValue(forKey: .link)
                }
                storage.setAttributes(replacement, range: subrange)
            }
            storage.endEditing()
            view.didChangeText()
        }
        var typing = StoryPresentation.style(from: view.typingAttributes)
        change(&typing)
        if range.length > 0 { typing.link = nil }
        view.typingAttributes = StoryPresentation.attributes(typing, limits: limits)
        publishSelection()
    }

    private func imageInsertion(_ image: DreamImage, at offset: Int, in document: NSAttributedString,
                                placement: StoryImagePlacement = .block) -> NSAttributedString {
        let string = document.string as NSString
        let attributes = StoryPresentation.attributes(StoryStyle(), limits: limits)
        let inserted = NSMutableAttributedString()
        if offset > 0 && !isLineBreak(string.character(at: offset - 1)) {
            inserted.append(NSAttributedString(string: "\n", attributes: attributes))
        }
        inserted.append(StoryPresentation.imageRun(image, placement: placement, limits: limits))
        if offset == string.length || !isLineBreak(string.character(at: offset)) {
            inserted.append(NSAttributedString(string: "\n", attributes: attributes))
        }
        return inserted
    }

    private func isLineBreak(_ character: unichar) -> Bool {
        character == 10 || character == 13 || character == 0x2028 || character == 0x2029
    }

    @discardableResult
    private func replace(_ range: NSRange, with replacement: NSAttributedString, caret: Int) -> Bool {
        guard let view, view.isEditable, let storage = view.textStorage else { return false }
        view.breakUndoCoalescing()
        guard view.shouldChangeText(in: range, replacementString: replacement.string) else { return false }
        storage.replaceCharacters(in: range, with: replacement)
        view.setSelectedRange(NSRange(location: min(caret, storage.length), length: 0))
        view.didChangeText()
        view.breakUndoCoalescing()
        return true
    }

    private func renumberNotes(in storage: NSTextStorage) {
        var edits: [(NSRange, NSAttributedString)] = []
        var number = 0
        storage.enumerateAttributes(in: NSRange(location: 0, length: storage.length)) { attributes, range, _ in
            guard let item = attributes[.storyItem] as? StoryItemValue, case let .note(note) = item.item else { return }
            number += 1
            if attributes[.storyNumber] as? Int != number {
                edits.append((range, StoryPresentation.noteRun(note, number: number, limits: limits)))
            }
        }
        guard !edits.isEmpty else { return }
        renumbering = true
        storage.beginEditing()
        for (range, marker) in edits {
            storage.setAttributes(marker.attributes(at: 0, effectiveRange: nil), range: range)
        }
        storage.endEditing()
        renumbering = false
    }

    private func bounded(_ range: NSRange, in storage: NSAttributedString) -> NSRange? {
        guard range.location >= 0, range.location <= storage.length, range.length >= 0,
              range.length <= storage.length - range.location else { return nil }
        return range
    }

    private func containsText(in range: NSRange, storage: NSAttributedString) -> Bool {
        var found = false
        storage.enumerateAttribute(.storyItem, in: range) { value, _, stop in
            if value == nil { found = true; stop.pointee = true }
        }
        return found
    }

    private func range(in storage: NSAttributedString, matching test: (StoryItem) -> Bool) -> NSRange? {
        var match: NSRange?
        storage.enumerateAttribute(.storyItem, in: NSRange(location: 0, length: storage.length)) { value, range, stop in
            if let value = value as? StoryItemValue, test(value.item) {
                match = range
                stop.pointee = true
            }
        }
        return match
    }
}
