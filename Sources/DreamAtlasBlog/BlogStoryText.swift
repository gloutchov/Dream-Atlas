import DreamAtlasCore

extension StoryDocument {
    var withoutHashtagMarkers: Self {
        // Match the journal’s full text so that a style change inside a tag never changes its meaning.
        var markers = DreamTag.hashtagMarkerOffsets(in: plainText)[...]
        guard !markers.isEmpty else { return self }

        var nextRunOffset = 0
        let visibleRuns = runs.map { run -> StoryRun in
            guard case let .text(text, style) = run else { return run }
            var offset = nextRunOffset
            nextRunOffset += text.utf16.count
            guard let marker = markers.first, marker < nextRunOffset else { return run }

            let visible = text.utf16.filter { _ in
                defer { offset += 1 }
                guard markers.first == offset else { return true }
                markers.removeFirst()
                return false
            }
            return .text(String(decoding: visible, as: UTF16.self), style)
        }
        return replacingRuns(visibleRuns)
    }
}
