import DreamAtlasCore
import DreamAtlasDocument
import SwiftUI

struct StoryToolbar: View {
    let controller: StoryTextController
    let selection: StorySelection
    let size: Int
    let images: [DreamImage]
    let story: StoryDocument
    let canInsertImage: Bool
    let canInsertNote: Bool
    let language: InterfaceLanguage
    let addImage: () -> Void
    let generateImage: () -> Void
    let editCaption: (DreamImage) -> Void
    let addNote: () -> Void
    let editLink: () -> Void
    var proofreadSelection: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                glyph(.bold, icon: "bold", active: selection.style.bold) {
                    let bold = !selection.style.bold
                    controller.formatSelection { $0.bold = bold }
                }
                glyph(.italic, icon: "italic", active: selection.style.italic) {
                    let italic = !selection.style.italic
                    controller.formatSelection { $0.italic = italic }
                }
                glyph(.underline, icon: "underline", active: selection.style.underline) {
                    let underline = !selection.style.underline
                    controller.formatSelection { $0.underline = underline }
                }
                character(.quote, symbol: "\"", active: selection.paragraph.quote) {
                    let quote = !selection.paragraph.quote
                    controller.formatParagraphs { $0.quote = quote }
                }
                Menu {
                    ForEach(StoryAlignment.allCases, id: \.self) { alignment in
                        Button {
                            controller.formatParagraphs { $0.alignment = alignment }
                        } label: {
                            if alignment == selection.paragraph.alignment {
                                Label(text(StoryString(alignment: alignment)), systemImage: "checkmark")
                            } else {
                                Text(text(StoryString(alignment: alignment)))
                            }
                        }
                    }
                } label: {
                    Label(text(.alignment), systemImage: alignmentIcon).labelStyle(.iconOnly)
                }
                .help(text(.alignment))
                Menu {
                    let sizes = Set([8, 10, 11, 12, 14, 16, 18, 20, 24, 28, 32, 36, 48, 60, 72, size]).sorted()
                    ForEach(sizes, id: \.self) { pointSize in
                        Button(pointSize.formatted() + " pt") { controller.formatSelection { $0.fontSize = pointSize } }
                    }
                } label: {
                    Text((selection.style.fontSize ?? size).formatted() + " pt")
                }
                .accessibilityLabel(text(.fontSize))
                .help(text(.fontSize))
            }
            HStack(spacing: 5) {
                character(.superscript, symbol: "x²", active: selection.style.baseline == .superscript) {
                    let baseline: StoryBaseline = selection.style.baseline == .superscript ? .normal : .superscript
                    controller.formatSelection { $0.baseline = baseline }
                }
                character(.subscriptText, symbol: "x₂", active: selection.style.baseline == .subscriptText) {
                    let baseline: StoryBaseline = selection.style.baseline == .subscriptText ? .normal : .subscriptText
                    controller.formatSelection { $0.baseline = baseline }
                }
                glyph(.link, icon: "link", active: selection.style.link != nil, action: editLink)
                    .keyboardShortcut("k", modifiers: .command)
                    .disabled(!selection.hasText)
                Menu {
                    Button(text(.addImage), action: addImage).disabled(!canInsertImage)
                    Button(ImageGenerationString.generate.text(language), action: generateImage).disabled(!canInsertImage)
                    if !images.isEmpty { Divider() }
                    ForEach(Array(images.enumerated()), id: \.element.id) { index, image in
                        Menu(image.caption.isEmpty ? text(.image) + " " + (index + 1).formatted() : image.caption) {
                            Menu(text(.imagePlacement)) {
                                ForEach(StoryImagePlacement.allCases, id: \.self) { placement in
                                    Button {
                                        controller.setPlacement(placement, of: image)
                                    } label: {
                                        let title = text(StoryString(placement: placement))
                                        if placement == story.placement(of: image.id) {
                                            Label(title, systemImage: "checkmark")
                                        } else {
                                            Text(title)
                                        }
                                    }
                                }
                            }
                            Button(text(.caption)) { editCaption(image) }
                            Button(text(.moveImage)) { controller.moveImage(image, to: selection.range.location) }
                        }
                    }
                } label: {
                    Label(text(.image), systemImage: "photo").labelStyle(.iconOnly)
                }
                .help(text(.image))
                glyph(.addNote, icon: "text.append", active: false, action: addNote)
                    .disabled(!canInsertNote)
                if let proofreadSelection {
                    let title = LocalAIString.proofreadSelection.text(language)
                    Button(title, systemImage: "text.badge.checkmark", action: proofreadSelection)
                        .labelStyle(.iconOnly)
                        .help(title)
                        .disabled(!selection.canProofread)
                }
            }
        }
    }

    private func glyph(_ title: StoryString, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(text(title), systemImage: icon, action: action)
            .labelStyle(.iconOnly)
            .tint(active ? .accentColor : nil)
            .accessibilityAddTraits(active ? .isSelected : [])
            .help(text(title))
    }

    private func character(_ title: StoryString, symbol: String, active: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol).font(.body.weight(.medium)).frame(minWidth: 13)
        }
        .tint(active ? .accentColor : nil)
        .accessibilityLabel(text(title))
        .accessibilityAddTraits(active ? .isSelected : [])
        .help(text(title))
    }

    private var alignmentIcon: String {
        switch selection.paragraph.alignment {
        case .left: "text.alignleft"
        case .center: "text.aligncenter"
        case .right: "text.alignright"
        case .justified: "text.justify"
        }
    }

    private func text(_ string: StoryString) -> String { string.text(in: language) }
}
