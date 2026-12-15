import DreamAtlasBlog
import DreamAtlasCore
import DreamAtlasPages
import Foundation
import Observation

@MainActor @Observable
final class BlogPagesModel {
    let destination: PagesDestination
    private let credentials: PagesCredentials
    private let timeout: Int
    private let history: BlogPublicationHistory
    private(set) var error: PagesError?
    private(set) var historyWriteFailed = false
    private(set) var progress: PagesProgress?
    private(set) var checkingBuild = false
    private(set) var receipt: PagesReceipt?
    private(set) var build: PagesBuildStatus = .waiting
    private var operation: Task<Void, Never>?
    private var connection: (token: String, publisher: PagesPublisher)?

    var working: Bool { progress != nil || checkingBuild }

    init(destination: PagesDestination, timeout: Int, history: BlogPublicationHistory) {
        self.destination = destination
        self.timeout = timeout
        self.history = history
        credentials = PagesCredentials(destination: destination, bundleIdentifier: Bundle.main.bundleIdentifier)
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
                do { try history.stage(site.publicationPosts, commit: result.commit, for: destination) }
                catch { historyWriteFailed = true }
                progress = nil
                checkingBuild = true
                try await checkBuild(for: result, publisher: publisher)
            } catch { show(error) }
        }
    }

    func refresh() {
        guard let receipt, !working else { return }
        error = nil
        checkingBuild = true
        operation = Task {
            defer { checkingBuild = false; operation = nil }
            do { try await checkBuild(for: receipt, publisher: makePublisher()) }
            catch { show(error) }
        }
    }

    func cancel() { operation?.cancel() }

    private func checkBuild(for receipt: PagesReceipt, publisher: PagesPublisher) async throws {
        let result = try await publisher.publicationBuild(commit: receipt.commit, searchRecent: true)
        build = result.status
        do { try history.resolve(commit: receipt.commit, build: result, for: destination) }
        catch { historyWriteFailed = true }
    }

    private func makePublisher() throws -> PagesPublisher {
        do {
            let token = try credentials.read()
            if let connection, connection.token == token { return connection.publisher }
            let publisher = PagesPublisher(destination: destination, token: token, timeout: timeout)
            connection = (token, publisher)
            return publisher
        } catch {
            connection = nil
            throw error
        }
    }

    private func report(_ value: PagesProgress) { progress = value }

    private func show(_ error: Error) {
        if error is CancellationError {
            if case .committing? = progress { self.error = .network }
        } else {
            self.error = (error as? PagesError) ?? .network
        }
    }
}
