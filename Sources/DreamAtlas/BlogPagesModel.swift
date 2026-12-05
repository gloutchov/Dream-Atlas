import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import Foundation
import Observation

@MainActor @Observable
final class BlogPagesModel {
    let destination: PagesDestination
    private let credentials: PagesCredentials
    private(set) var hasToken = false
    private(set) var error: PagesError?
    private(set) var progress: PagesProgress?
    private(set) var checkingBuild = false
    private(set) var receipt: PagesReceipt?
    private(set) var build: PagesBuildStatus = .waiting
    private var operation: Task<Void, Never>?
    private var publisher: PagesPublisher?

    var working: Bool { progress != nil || checkingBuild }

    init(destination: PagesDestination) {
        self.destination = destination
        credentials = PagesCredentials(destination: destination, bundleIdentifier: Bundle.main.bundleIdentifier)
    }

    func readTokenStatus() {
        do { hasToken = try credentials.exists() }
        catch { self.error = .keychain }
    }

    func saveToken(_ token: String) {
        do {
            try credentials.save(token.trimmingCharacters(in: .whitespacesAndNewlines))
            publisher = nil
            hasToken = true
            error = nil
        } catch { show(error) }
    }

    func removeToken() {
        do {
            try credentials.remove()
            publisher = nil
            hasToken = false
            error = nil
        } catch { show(error) }
    }

    func publish(_ site: BlogSite) {
        guard !working, receipt == nil else { return }
        error = nil
        progress = .checking
        operation = Task {
            defer { progress = nil; checkingBuild = false; operation = nil }
            do {
                let publisher = try makePublisher()
                let result = try await publisher.publish(site) { [weak self] value in
                    await self?.report(value)
                }
                receipt = result
                progress = nil
                checkingBuild = true
                build = try await publisher.buildStatus(for: result)
            } catch { show(error) }
        }
    }

    func refresh() {
        guard let receipt, !working else { return }
        error = nil
        checkingBuild = true
        operation = Task {
            defer { checkingBuild = false; operation = nil }
            do { build = try await makePublisher().buildStatus(for: receipt) }
            catch { show(error) }
        }
    }

    func cancel() { operation?.cancel() }

    private func makePublisher() throws -> PagesPublisher {
        if let publisher { return publisher }
        let opened = try PagesPublisher(destination: destination, token: credentials.read())
        publisher = opened
        return opened
    }

    private func report(_ value: PagesProgress) { progress = value }

    private func show(_ error: Error) {
        if error is CancellationError {
            if progress == .committing { self.error = .network }
        } else {
            self.error = (error as? PagesError) ?? .network
        }
    }
}
