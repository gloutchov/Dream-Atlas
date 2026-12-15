import DreamAtlasCore
import Foundation
import Testing

@Test func usesEffectiveUnicodeTagsAndCountsEachLinkedDreamOnce() throws {
    let story = "#CITTÀ #citta\u{0300} #privato #isolato"
    var edits = DreamTagEdits()
    try edits.remove("privato", in: story, limit: 128)
    try edits.add("#Luna", in: story, limit: 128)
    let origin = summary("Origine", body: story, edits: edits)
    let city = summary("Città di carta", body: "#città #CITTÀ")
    let moon = summary("Luna di carta", body: "#luna #città")
    let unrelated = summary("Altra voce", body: "#privato #citta")
    let graph = CorrelationGraph(entries: [origin, moon, unrelated, city, city])

    let neighborhood = try #require(graph.neighborhood(of: origin.id, preferredTag: "privato"))
    #expect(neighborhood.sharedTags.map(\.name) == ["città", "luna"])
    #expect(neighborhood.sharedTags.map(\.dreamCount) == [2, 1])
    #expect(neighborhood.activeTag?.name == "città")
    #expect(neighborhood.relatedDreams.map(\.id) == [moon.id, city.id])
}

@Test func canRecenterAcrossACycleWithoutShowingSelfLinks() throws {
    let first = summary("Primo", body: "#mare #luna")
    let second = summary("Secondo", body: "#mare #porta")
    let third = summary("Terzo", body: "#porta #luna")
    let graph = CorrelationGraph(entries: [first, second, third])

    let fromFirst = try #require(graph.neighborhood(of: first.id, preferredTag: "mare"))
    #expect(fromFirst.relatedDreams.map(\.id) == [second.id])
    let fromSecond = try #require(graph.neighborhood(of: second.id, preferredTag: fromFirst.activeTag?.name))
    #expect(fromSecond.relatedDreams.map(\.id) == [first.id])
    #expect(graph.neighborhood(of: second.id, preferredTag: "porta")?.relatedDreams.map(\.id) == [third.id])
    #expect(graph.neighborhood(of: third.id, preferredTag: "luna")?.relatedDreams.map(\.id) == [first.id])
}

@Test func keepsIsolatedDreamsAvailableAndRejectsAnUnknownCenter() throws {
    let withoutTags = summary("Senza tag")
    let isolated = summary("Sogno isolato", body: "#unico")
    let graph = CorrelationGraph(entries: [withoutTags, isolated])

    for dream in [withoutTags, isolated] {
        let neighborhood = try #require(graph.neighborhood(of: dream.id, preferredTag: "unico"))
        #expect(neighborhood.dream.id == dream.id)
        #expect(neighborhood.sharedTags.isEmpty)
        #expect(neighborhood.activeTag == nil)
        #expect(neighborhood.relatedDreams.isEmpty)
    }
    #expect(graph.neighborhood(of: UUID()) == nil)
}

@Test func textAndTagFiltersOnlyNarrowTheActiveBranch() throws {
    let origin = summary("Origine con città", body: "#luna #mare")
    let city = summary("La città inventata", body: "#luna #nebbia")
    let bridge = summary("Un ponte", body: "#luna")
    let sea = summary("Altra città", body: "#mare #nebbia")
    let graph = CorrelationGraph(entries: [origin, city, bridge, sea])
    let links = try #require(graph.neighborhood(of: origin.id, preferredTag: "luna"))
    let locale = Locale(identifier: "it_IT")
    #expect(links.matchingDreams(" CITTA ", locale: locale).map(\.id) == [city.id])
    #expect(links.matchingDreams("#nebbia", locale: locale).map(\.id) == [city.id])
    #expect(links.matchingDreams(" ", locale: locale).map(\.id) == [city.id, bridge.id])
    #expect(links.matchingDreams("#mare", locale: locale).isEmpty)
}

private func summary(_ title: String, body: String = "", edits: DreamTagEdits = DreamTagEdits()) -> DreamSummary {
    DreamSummary(id: UUID(), title: title, date: Date(timeIntervalSince1970: 0), body: body, tagEdits: edits)
}

@Test func combinesSharedTagsInALargeArchiveWithoutRepeatingDreams() throws {
    let origin = DreamSummary(id: UUID(), title: "Center", date: Date(), body: "#city #moon", tagEdits: .init())
    let related = (0..<3_000).map { index in
        DreamSummary(id: UUID(), title: "Synthetic \(index)", date: Date(), body: "#city #moon", tagEdits: .init())
    }
    let graph = CorrelationGraph(entries: [origin] + related)
    let neighborhood = try #require(graph.neighborhood(of: origin.id))
    #expect(neighborhood.sharedTags.map(\.name) == ["city", "moon"])
    #expect(graph.relatedDreams(of: origin.id, tags: neighborhood.sharedTags).map(\.id) == related.map(\.id))
}
