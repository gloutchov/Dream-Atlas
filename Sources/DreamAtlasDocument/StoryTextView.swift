import AppKit

@MainActor
final class StoryTextView: NSTextView {
    let imageLayout = StoryImageLayout()
    private var updatingImages = false

    func refreshImageLayout() {
        guard !updatingImages else { return }
        updatingImages = true
        defer { updatingImages = false }
        let hadImages = !imageLayout.pictures.isEmpty
        imageLayout.update(in: self)
        let imageBottom = imageLayout.pictures.last?.frame.maxY ?? 0
        let imageHeight = ceil(imageBottom + textContainerInset.height * 2)
        let viewportHeight = enclosingScrollView?.contentSize.height ?? 0
        let previousMinimum = minSize.height
        minSize.height = max(viewportHeight, imageHeight)
        if frame.height < minSize.height {
            setFrameSize(NSSize(width: frame.width, height: minSize.height))
        } else if frame.height == previousMinimum, minSize.height < previousMinimum,
                  let layoutManager, let textContainer {
            layoutManager.ensureLayout(for: textContainer)
            let textHeight = ceil(layoutManager.usedRect(for: textContainer).maxY + textContainerInset.height * 2)
            setFrameSize(NSSize(width: frame.width, height: max(minSize.height, textHeight)))
        }
        if hadImages || !imageLayout.pictures.isEmpty { needsDisplay = true }
    }

    override func setFrameSize(_ newSize: NSSize) {
        let changedWidth = newSize.width != frame.width
        super.setFrameSize(newSize)
        if changedWidth { refreshImageLayout() }
    }

    override func resize(withOldSuperviewSize oldSize: NSSize) {
        super.resize(withOldSuperviewSize: oldSize)
        if superview?.frame.height != oldSize.height { refreshImageLayout() }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let origin = textContainerOrigin
        for picture in imageLayout.pictures {
            let target = picture.frame.offsetBy(dx: origin.x, dy: origin.y)
            guard dirtyRect.intersects(target) else { continue }
            picture.image.draw(in: target, from: .zero, operation: .sourceOver, fraction: 1,
                               respectFlipped: true, hints: nil)
            if isEditable, NSIntersectionRange(selectedRange(), picture.anchor).length > 0 {
                NSColor.controlAccentColor.setStroke()
                NSBezierPath(rect: target.insetBy(dx: -1, dy: -1)).stroke()
            }
        }
    }

    override func mouseDown(with event: NSEvent) {
        let position = convert(event.locationInWindow, from: nil)
        let origin = textContainerOrigin
        if let picture = imageLayout.pictures.first(where: {
            $0.frame.offsetBy(dx: origin.x, dy: origin.y).contains(position)
        }) {
            window?.makeFirstResponder(self)
            setSelectedRange(picture.anchor)
            needsDisplay = true
        } else {
            super.mouseDown(with: event)
        }
    }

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
