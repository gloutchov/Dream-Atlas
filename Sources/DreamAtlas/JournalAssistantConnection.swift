import DreamAtlasAI
import DreamAtlasCore

enum AssistantRoute: String, CaseIterable { case local, remote }

struct JournalAssistantConnection: Equatable {
    enum Destination: Equatable {
        case local(LocalAIProvider, port: Int)
        case remote(RemoteAIPreferences.Selection)
    }

    let destination: Destination
    let model: String
    let limits: LocalAILimits

    var route: AssistantRoute {
        switch destination {
        case .local: .local
        case .remote: .remote
        }
    }

    var provider: String {
        switch destination {
        case let .local(provider, _): provider.name
        case let .remote(selection): selection.provider.name
        }
    }

    var host: String {
        switch destination {
        case let .local(_, port): "127.0.0.1:\(port)"
        case let .remote(selection): selection.provider.host
        }
    }

    @MainActor static func selected(_ route: AssistantRoute, local: LocalAIPreferences,
                                     remote: RemoteAIPreferences) -> Self? {
        switch route {
        case .local:
            guard local.enabled, let model = local.model else { return nil }
            return Self(destination: .local(local.provider, port: local.port), model: model, limits: local.limits)
        case .remote:
            guard let selection = remote.activeSelection else { return nil }
            return Self(destination: .remote(selection), model: selection.model, limits: remote.limits)
        }
    }

    @MainActor func client(local: LocalAIPreferences, remote: RemoteAIPreferences) throws -> any DreamAIClient {
        guard Self.selected(route, local: local, remote: remote) == self else { throw CancellationError() }
        switch destination {
        case let .local(_, port): return try local.client(port: port)
        case let .remote(selection): return try remote.client(for: selection)
        }
    }
}
